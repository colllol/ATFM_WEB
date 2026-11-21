-- Thay TOAN BO function cung ten trong PACKAGE BODY ATFM.DAY_WORKING.
-- Khong chay file nay nhu mot CREATE FUNCTION doc lap; khong doi spec/API/DLL.
-- Chi lay LETTER_TYPE=CNL; VAN BO QUA dong da co trong T_FLIGHTCANCEL.
-- MOVEFINISH=1 chi khi dung chuyen da ton tai trong T_CANCELED_FLIGHTS.
-- Giu mapping 25 cot: ETD/ETA/VIA nguyen ban, STT=1; khong sua ban dich da co.
-- Khong DELETE nguon/dich, khong them cleanup 62 ngay vao nhanh huy.
-- Trung khoa nguon/dich: tra 30 + ERR, rollback TOAN BO luot chuyen huy.
-- Khoa dich SHARE ROW EXCLUSIVE NOWAIT, khoa cac dong nguon du dieu kien.
-- Khoa giu den khi caller COMMIT/ROLLBACK; ham khong tu COMMIT.
-- Ma tra ve: 0=thanh cong; 30=loi input/khoa/trung/ghi du lieu/log.

FUNCTION REMOVE_CANCELED_FLIGHTS_NEW
(
    DATE_FLY DATE,
    ERR      OUT VARCHAR2
) RETURN NUMBER
IS
    v_target_date    DATE;
    v_step           VARCHAR2(100);
    v_error_text     VARCHAR2(4000);
    v_key            VARCHAR2(1000);
    v_target_rowid   ROWID;
    v_target_count   PLS_INTEGER;
    v_selected_count PLS_INTEGER := 0;
    v_inserted_count PLS_INTEGER := 0;
    v_marked_count   PLS_INTEGER := 0;

    CURSOR c_source IS
        SELECT g.ID, g.FLIGHT_ID, g.FLIGHT_PK, g.PERM_ID, g.PERMNBR, g.OPER_ID,
               g.PERMTYPE, g.FLIGHT_TYPE, g.PURPOSE, g.CRAFT_ID, g.MTOW,
               g.VALIDHOURS, g.DATE_OLD, g.FLIGHTDATE, g.FLIGHTNBR,
               g.REGISTRATION, g.FROM_AIRP, g.TO_AIRP, g.ETD, g.ETA,
               g.ATD, g.ATA, g.VIA, g.CRAFT_TYPE, g.REMARK, g.MOVEFINISH
        FROM T_DAY_FLIGHTS_GOINGON g
        WHERE g.FLIGHTDATE >= v_target_date
          AND g.FLIGHTDATE <  v_target_date + 1
          AND NVL(UPPER(TRIM(g.LETTER_TYPE)), '#') = 'CNL'
          AND g.FLIGHT_ID IS NOT NULL
          -- Khong chi loc MOVEFINISH=0: cho phep kiem tra/chay lai an toan.
          AND NOT EXISTS
          (
              SELECT 1 FROM T_FLIGHTCANCEL b
              WHERE b.FLIGHTDATE = TO_CHAR(g.FLIGHTDATE, 'DD-Mon-YY')
                AND b.CALLSIGN = g.FLIGHTNBR
                AND b.FROM_AIRP = g.FROM_AIRP
                AND b.TO_AIRP = g.TO_AIRP
          )
        ORDER BY g.ID
        FOR UPDATE OF g.MOVEFINISH NOWAIT;

    TYPE t_sources IS TABLE OF c_source%ROWTYPE;
    TYPE t_id_map IS TABLE OF NUMBER INDEX BY VARCHAR2(1000);
    TYPE t_count_map IS TABLE OF PLS_INTEGER INDEX BY VARCHAR2(1000);
    TYPE t_rowid_map IS TABLE OF ROWID INDEX BY VARCHAR2(1000);
    v_sources       t_sources;
    v_source        c_source%ROWTYPE;
    v_source_ids    t_id_map;
    v_target_counts t_count_map;
    v_target_rowids t_rowid_map;

    FUNCTION flight_key
    (
        p_flight_id NUMBER, p_flightdate DATE, p_callsign VARCHAR2,
        p_from_airp VARCHAR2, p_to_airp VARCHAR2
    ) RETURN VARCHAR2
    IS
        l_call VARCHAR2(100) := NVL(UPPER(TRIM(p_callsign)), '#');
        l_from VARCHAR2(100) := NVL(UPPER(TRIM(p_from_airp)), '#');
        l_to   VARCHAR2(100) := NVL(UPPER(TRIM(p_to_airp)), '#');
    BEGIN
        RETURN TO_CHAR(p_flight_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,''')
            || '|' || TO_CHAR(TRUNC(p_flightdate), 'YYYYMMDD')
            || '|' || LENGTH(l_call) || ':' || l_call
            || '|' || LENGTH(l_from) || ':' || l_from
            || '|' || LENGTH(l_to) || ':' || l_to;
    END flight_key;
BEGIN
    ERR := NULL;
    IF DATE_FLY IS NULL THEN
        ERR := 'DATE_FLY IS REQUIRED' || CHR(10);
        RETURN 30;
    END IF;

    v_target_date := TRUNC(DATE_FLY);
    SAVEPOINT REMOVE_CANCELED_NEW_BEGIN;
    BEGIN
        v_step := 'LOCK CANCELED TARGET';
        LOCK TABLE T_CANCELED_FLIGHTS IN SHARE ROW EXCLUSIVE MODE NOWAIT;

        v_step := 'LOCK AND READ CANCELED SOURCE';
        OPEN c_source;
        FETCH c_source BULK COLLECT INTO v_sources;
        CLOSE c_source;
        v_selected_count := v_sources.COUNT;

        -- Kiem tra het nguon truoc INSERT; khong DISTINCT de che nhom trung.
        v_step := 'CHECK CANCELED SOURCE KEYS';
        FOR i IN 1 .. v_sources.COUNT LOOP
            v_source := v_sources(i);
            IF v_source.ID IS NULL OR TRIM(v_source.FLIGHTNBR) IS NULL
               OR TRIM(v_source.FROM_AIRP) IS NULL OR TRIM(v_source.TO_AIRP) IS NULL THEN
                RAISE_APPLICATION_ERROR(-20071,
                    'Missing source ID/CALLSIGN/FROM/TO; ID=' || v_source.ID
                    || '; FLIGHT_ID=' || v_source.FLIGHT_ID);
            END IF;
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            IF v_source_ids.EXISTS(v_key) THEN
                RAISE_APPLICATION_ERROR(-20072,
                    'Duplicate eligible canceled source; ID=' || v_source_ids(v_key)
                    || ',' || v_source.ID || '; KEY=' || v_key);
            END IF;
            v_source_ids(v_key) := v_source.ID;
        END LOOP;

        -- Doc dich mot lan theo ngay; ban da co duoc giu nguyen moi noi dung/trang thai.
        v_step := 'READ CANCELED TARGET';
        FOR c IN
        (
            SELECT c.ROWID AS target_rowid, c.FLIGHT_ID, c.FLIGHTDATE,
                   c.FLIGHTNBR, c.FROM_AIRP, c.TO_AIRP
            FROM T_CANCELED_FLIGHTS c
            WHERE c.FLIGHTDATE >= v_target_date
              AND c.FLIGHTDATE <  v_target_date + 1
        ) LOOP
            v_key := flight_key(c.FLIGHT_ID, c.FLIGHTDATE,
                c.FLIGHTNBR, c.FROM_AIRP, c.TO_AIRP);
            IF v_target_counts.EXISTS(v_key) THEN
                v_target_counts(v_key) := v_target_counts(v_key) + 1;
            ELSE
                v_target_counts(v_key) := 1;
                v_target_rowids(v_key) := c.target_rowid;
            END IF;
        END LOOP;

        v_step := 'CHECK CANCELED TARGET KEYS';
        FOR i IN 1 .. v_sources.COUNT LOOP
            v_source := v_sources(i);
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            IF v_target_counts.EXISTS(v_key) AND v_target_counts(v_key) > 1 THEN
                RAISE_APPLICATION_ERROR(-20073,
                    'Duplicate canceled target; ID=' || v_source.ID
                    || '; COUNT=' || v_target_counts(v_key) || '; KEY=' || v_key);
            END IF;
        END LOOP;

        FOR i IN 1 .. v_sources.COUNT LOOP
            v_source := v_sources(i);
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            v_step := 'INSERT CANCELED ID=' || v_source.ID;
            IF NOT v_target_counts.EXISTS(v_key) THEN
                INSERT INTO T_CANCELED_FLIGHTS
                (
                    FLIGHT_ID, FLIGHT_PK, PERM_ID, PERMNBR, OPER_ID,
                    PERMTYPE, FLIGHT_TYPE, PURPOSE, CRAFT_ID, MTOW,
                    VALIDHOURS, DATE_OLD, FLIGHTDATE, FLIGHTNBR,
                    REGISTRATION, FROM_AIRP, TO_AIRP, ETD, ETA,
                    ATD, ATA, VIA, CRAFT_TYPE, REMARK, STT
                )
                VALUES
                (
                    v_source.FLIGHT_ID, v_source.FLIGHT_PK, v_source.PERM_ID,
                    v_source.PERMNBR, v_source.OPER_ID, v_source.PERMTYPE,
                    v_source.FLIGHT_TYPE, v_source.PURPOSE, v_source.CRAFT_ID,
                    v_source.MTOW, v_source.VALIDHOURS, v_source.DATE_OLD,
                    v_source.FLIGHTDATE, v_source.FLIGHTNBR, v_source.REGISTRATION,
                    v_source.FROM_AIRP, v_source.TO_AIRP, v_source.ETD, v_source.ETA,
                    v_source.ATD, v_source.ATA, v_source.VIA, v_source.CRAFT_TYPE,
                    v_source.REMARK, 1
                )
                RETURNING ROWID INTO v_target_rowid;
                IF SQL%ROWCOUNT <> 1 THEN
                    RAISE_APPLICATION_ERROR(-20074, 'Unexpected canceled INSERT count; ID=' || v_source.ID);
                END IF;
                v_inserted_count := v_inserted_count + 1;
                v_target_counts(v_key) := 1;
                v_target_rowids(v_key) := v_target_rowid;
            END IF;

            -- Xac nhan du khoa dich va bo loc huy, ke ca source da co MOVEFINISH=1.
            v_step := 'VERIFY CANCELED ID=' || v_source.ID;
            v_target_rowid := v_target_rowids(v_key);
            SELECT COUNT(*) INTO v_target_count
            FROM T_CANCELED_FLIGHTS c
            WHERE c.ROWID = v_target_rowid
              AND c.FLIGHT_ID = v_source.FLIGHT_ID
              AND c.FLIGHTDATE >= v_target_date
              AND c.FLIGHTDATE <  v_target_date + 1
              AND UPPER(TRIM(c.FLIGHTNBR)) = UPPER(TRIM(v_source.FLIGHTNBR))
              AND UPPER(TRIM(c.FROM_AIRP)) = UPPER(TRIM(v_source.FROM_AIRP))
              AND UPPER(TRIM(c.TO_AIRP)) = UPPER(TRIM(v_source.TO_AIRP))
              AND NOT EXISTS
              (
                  SELECT 1 FROM T_FLIGHTCANCEL b
                  WHERE b.FLIGHTDATE = TO_CHAR(v_source.FLIGHTDATE, 'DD-Mon-YY')
                    AND b.CALLSIGN = v_source.FLIGHTNBR
                    AND b.FROM_AIRP = v_source.FROM_AIRP
                    AND b.TO_AIRP = v_source.TO_AIRP
              );
            IF v_target_count <> 1 THEN
                RAISE_APPLICATION_ERROR(-20075,
                    'Canceled target identity changed or source now in T_FLIGHTCANCEL; ID=' || v_source.ID);
            END IF;

            IF NVL(v_source.MOVEFINISH, 0) <> 1 THEN
                v_step := 'SET CANCELED MOVEFINISH ID=' || v_source.ID;
                UPDATE T_DAY_FLIGHTS_GOINGON g
                   SET g.MOVEFINISH = 1
                 WHERE g.ID = v_source.ID
                   AND g.FLIGHT_ID = v_source.FLIGHT_ID
                   AND g.FLIGHTDATE = v_source.FLIGHTDATE
                   AND g.FLIGHTNBR = v_source.FLIGHTNBR
                   AND g.FROM_AIRP = v_source.FROM_AIRP
                   AND g.TO_AIRP = v_source.TO_AIRP
                   AND NVL(UPPER(TRIM(g.LETTER_TYPE)), '#') = 'CNL'
                   AND EXISTS
                   (
                       SELECT 1 FROM T_CANCELED_FLIGHTS c
                       WHERE c.ROWID = v_target_rowid
                         AND c.FLIGHT_ID = g.FLIGHT_ID
                         AND c.FLIGHTDATE >= v_target_date
                         AND c.FLIGHTDATE <  v_target_date + 1
                         AND UPPER(TRIM(c.FLIGHTNBR)) = UPPER(TRIM(g.FLIGHTNBR))
                         AND UPPER(TRIM(c.FROM_AIRP)) = UPPER(TRIM(g.FROM_AIRP))
                         AND UPPER(TRIM(c.TO_AIRP)) = UPPER(TRIM(g.TO_AIRP))
                   )
                   AND NOT EXISTS
                   (
                       SELECT 1 FROM T_FLIGHTCANCEL b
                       WHERE b.FLIGHTDATE = TO_CHAR(g.FLIGHTDATE, 'DD-Mon-YY')
                         AND b.CALLSIGN = g.FLIGHTNBR
                         AND b.FROM_AIRP = g.FROM_AIRP
                         AND b.TO_AIRP = g.TO_AIRP
                   );
                IF SQL%ROWCOUNT <> 1 THEN
                    RAISE_APPLICATION_ERROR(-20076, 'Canceled source not marked; ID=' || v_source.ID);
                END IF;
                v_marked_count := v_marked_count + 1;
            END IF;
        END LOOP;

        -- T_LOG hien co NAME/SQLCODE/ERR, khong co cot ngay rieng.
        v_step := 'WRITE CANCELED SUCCESS LOG';
        INSERT INTO T_LOG (NAME, SQLCODE, ERR)
        VALUES
        (
            'CANCELED FLIGHTS NEW', '0',
            'FLIGHTDATE=' || TO_CHAR(v_target_date, 'DD-MM-YYYY')
            || '; SELECTED=' || v_selected_count
            || '; INSERTED=' || v_inserted_count
            || '; MARKED=' || v_marked_count
            || '; TIME=' || TO_CHAR(SYSDATE, 'DD-MM-YYYY HH24:MI:SS')
        );
        RETURN 0;
    EXCEPTION
        WHEN OTHERS THEN
            v_error_text := SUBSTR(SQLERRM || CHR(10)
                || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE, 1, 4000);
            IF c_source%ISOPEN THEN CLOSE c_source; END IF;
            ROLLBACK TO REMOVE_CANCELED_NEW_BEGIN;
            ERR := SUBSTR('INSERT CANCELED FLIGHTS NEW; STEP=' || v_step
                || ': ' || v_error_text || CHR(10), 1, 2000);
            RETURN 30;
    END;
END REMOVE_CANCELED_FLIGHTS_NEW;
