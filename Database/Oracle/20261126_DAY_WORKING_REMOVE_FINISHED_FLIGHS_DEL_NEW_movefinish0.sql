-- Thay TOAN BO function cung ten trong PACKAGE BODY ATFM.DAY_WORKING.
-- Khong chay file nay nhu mot CREATE FUNCTION doc lap; khong thay package spec/DLL.
-- Chi doc nguon MOVEFINISH=0; MOVEFINISH=1 la da chuyen, KHONG tu doi chieu/insert lai.
-- ISACCEPTED khong phai dieu kien chon nguon; khong ghi de du lieu dich da duyet/sua.
-- NULL/2/cac gia tri khac 0 cung duoc bo qua; khong tu reset MOVEFINISH.
-- Khong DELETE/UPDATE bang dich; giu nguyen ban ghi da accepted/nguoi dung da sua.
-- Trung khoa nguon/dich lien quan: tra 10 + ERR, rollback toan bo phan chuyen.
-- Khoa dich SHARE ROW EXCLUSIVE NOWAIT vi chua co unique key bao ve INSERT dong thoi.
-- Chi khoa cac dong nguon du dieu kien; bang ban/nguon ban se bao loi de thu lai.
-- Khoa duoc giu den khi caller COMMIT/ROLLBACK. Ham KHONG tu COMMIT.
-- GIU NGUYEN viec xoa GOINGON qua 62 ngay, ke ca dong chua MOVEFINISH, theo yeu cau.
-- Ma tra ve giu nhu cu: 0=thanh cong; 10=loi chuyen/input; 2=loi don du lieu cu.

FUNCTION REMOVE_FINISHED_FLIGHS_DEL_NEW
(
    DATE_FLY DATE,
    ERR      OUT VARCHAR2
) RETURN NUMBER
IS
    v_target_date      DATE;
    v_retention_cutoff DATE :=
        TRUNC(CAST(SYS_EXTRACT_UTC(SYSTIMESTAMP) AS DATE)) - 62;
    v_error1           NUMBER := 0;
    v_error2           NUMBER := 0;
    v_step             VARCHAR2(100);
    v_error_text       VARCHAR2(4000);
    v_key              VARCHAR2(1000);
    v_target_rowid     ROWID;
    v_target_count     PLS_INTEGER;

    CURSOR c_source IS
        SELECT g.ID, g.FLIGHT_ID, g.FLIGHT_PK, g.PERM_ID, g.PERMNBR, g.OPER_ID,
               g.PERMTYPE, g.FLIGHT_TYPE, g.PURPOSE, g.CRAFT_ID, g.MTOW,
               g.VALIDHOURS, g.DATE_OLD, g.FLIGHTDATE, g.FLIGHTNBR,
               g.REGISTRATION, g.FROM_AIRP, g.TO_AIRP, g.ETD, g.ETA,
               g.ATD, g.ATA, g.ROUTE_TT, g.CRAFT_TYPE, g.REMARK, g.MOVEFINISH
        FROM T_DAY_FLIGHTS_GOINGON g
        WHERE g.FLIGHTDATE >= v_target_date
          AND g.FLIGHTDATE <  v_target_date + 1
          AND g.ISMESSAGEBIND IN (0, 1, 2)
          AND g.MOVEFINISH = 0
          AND g.FLIGHT_ID IS NOT NULL
          AND NVL(UPPER(TRIM(g.LETTER_TYPE)), '#') <> 'CNL'
          AND UPPER(NVL(g.REMARK, '#')) NOT LIKE '%CNL%'
          AND
          (
              (NVL(UPPER(TRIM(g.FROM_AIRP)), '#') LIKE 'VV%'
               AND NVL(UPPER(TRIM(g.TO_AIRP)), '#') LIKE 'VV%'
               AND TRIM(g.ATD) IS NOT NULL AND TRIM(g.ATA) IS NOT NULL)
              OR
              (NVL(UPPER(TRIM(g.PERMTYPE)), '#') = 'LD'
               AND NVL(UPPER(TRIM(g.FROM_AIRP)), '#') LIKE 'VV%'
               AND TRIM(g.TO_AIRP) IS NOT NULL
               AND UPPER(TRIM(g.TO_AIRP)) NOT LIKE 'VV%'
               AND TRIM(g.ATD) IS NOT NULL)
              OR
              (NVL(UPPER(TRIM(g.PERMTYPE)), '#') = 'LD'
               AND TRIM(g.FROM_AIRP) IS NOT NULL
               AND UPPER(TRIM(g.FROM_AIRP)) NOT LIKE 'VV%'
               AND NVL(UPPER(TRIM(g.TO_AIRP)), '#') LIKE 'VV%'
               AND TRIM(g.ATA) IS NOT NULL)
          )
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
    v_sources         t_sources;
    v_source          c_source%ROWTYPE;
    v_source_ids      t_id_map;
    v_target_counts   t_count_map;
    v_target_rowids   t_rowid_map;

    -- Do dai tung thanh phan nam trong khoa de tranh ghep chuoi trung nhau.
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
        RETURN 10;
    END IF;

    v_target_date := TRUNC(DATE_FLY);
    SAVEPOINT FINISHED_NEW_MAIN_BEGIN;
    BEGIN
        v_step := 'LOCK FINISHED TARGET';
        LOCK TABLE T_FINISHED_FLIGHTS IN SHARE ROW EXCLUSIVE MODE NOWAIT;

        v_step := 'LOCK AND READ SOURCE';
        OPEN c_source;
        FETCH c_source BULK COLLECT INTO v_sources;
        CLOSE c_source;

        -- Kiem tra HET nguon truoc khi INSERT, khong lay MIN/MAX/ROWNUM tuy y.
        FOR i IN 1 .. v_sources.COUNT LOOP
            v_source := v_sources(i);
            IF v_source.ID IS NULL OR TRIM(v_source.FLIGHTNBR) IS NULL THEN
                RAISE_APPLICATION_ERROR(-20061,
                    'Missing source ID/CALLSIGN; ID=' || v_source.ID
                    || '; FLIGHT_ID=' || v_source.FLIGHT_ID);
            END IF;
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            IF v_source_ids.EXISTS(v_key) THEN
                RAISE_APPLICATION_ERROR(-20062,
                    'Duplicate eligible source; ID=' || v_source_ids(v_key)
                    || ',' || v_source.ID || '; KEY=' || v_key);
            END IF;
            v_source_ids(v_key) := v_source.ID;
        END LOOP;

        -- Doc bang dich MOT lan theo ngay, tranh COUNT/full scan moi chuyen.
        -- Khong loc ISACCEPTED: ban chua accepted van la ban da duoc luu.
        v_step := 'READ FINISHED TARGET';
        FOR f IN
        (
            SELECT f.ROWID AS target_rowid, f.FLIGHT_ID, f.FLIGHTDATE,
                   f.FLIGHTNBR, f.FROM_AIRP, f.TO_AIRP
            FROM T_FINISHED_FLIGHTS f
            WHERE f.FLIGHTDATE >= v_target_date
              AND f.FLIGHTDATE <  v_target_date + 1
        ) LOOP
            v_key := flight_key(f.FLIGHT_ID, f.FLIGHTDATE,
                f.FLIGHTNBR, f.FROM_AIRP, f.TO_AIRP);
            IF v_target_counts.EXISTS(v_key) THEN
                v_target_counts(v_key) := v_target_counts(v_key) + 1;
            ELSE
                v_target_counts(v_key) := 1;
                v_target_rowids(v_key) := f.target_rowid;
            END IF;
        END LOOP;

        -- Dich trung lien quan cung phai duoc xu ly truoc khi thay doi du lieu.
        FOR i IN 1 .. v_sources.COUNT LOOP
            v_source := v_sources(i);
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            IF v_target_counts.EXISTS(v_key) AND v_target_counts(v_key) > 1 THEN
                RAISE_APPLICATION_ERROR(-20063,
                    'Duplicate finished target; ID=' || v_source.ID
                    || '; COUNT=' || v_target_counts(v_key) || '; KEY=' || v_key);
            END IF;
        END LOOP;

        FOR i IN 1 .. v_sources.COUNT LOOP
            v_source := v_sources(i);
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            v_step := 'INSERT TARGET ID=' || v_source.ID;
            IF NOT v_target_counts.EXISTS(v_key) THEN
                INSERT INTO T_FINISHED_FLIGHTS
                (
                    FLIGHT_ID, FLIGHT_PK, PERM_ID, PERMNBR, OPER_ID,
                    PERMTYPE, FLIGHT_TYPE, PURPOSE, CRAFT_ID, MTOW,
                    VALIDHOURS, DATE_OLD, FLIGHTDATE, FLIGHTNBR,
                    REGISTRATION, FROM_AIRP, TO_AIRP, ETD, ETA,
                    ATD, ATA, VIA, FPL_VIA, CRAFT_TYPE, REMARK,
                    REAL_CRAFT_TYPE, ISMESSAGEBIND
                )
                VALUES
                (
                    v_source.FLIGHT_ID, v_source.FLIGHT_PK, v_source.PERM_ID,
                    v_source.PERMNBR, v_source.OPER_ID, v_source.PERMTYPE,
                    v_source.FLIGHT_TYPE, v_source.PURPOSE, v_source.CRAFT_ID,
                    v_source.MTOW, v_source.VALIDHOURS, v_source.DATE_OLD,
                    v_source.FLIGHTDATE, v_source.FLIGHTNBR, v_source.REGISTRATION,
                    v_source.FROM_AIRP, v_source.TO_AIRP,
                    DAY_WORKING.ADD_DAY_TO_TIME(v_source.FLIGHTDATE, v_source.ETD),
                    DAY_WORKING.ADD_DAY_TO_TIME(v_source.FLIGHTDATE, v_source.ETA),
                    v_source.ATD, v_source.ATA, v_source.ROUTE_TT, v_source.ROUTE_TT,
                    v_source.CRAFT_TYPE, v_source.REMARK, v_source.CRAFT_TYPE, 1
                )
                RETURNING ROWID INTO v_target_rowid;
                IF SQL%ROWCOUNT <> 1 THEN
                    RAISE_APPLICATION_ERROR(-20064, 'Unexpected INSERT count; ID=' || v_source.ID);
                END IF;
                v_target_counts(v_key) := 1;
                v_target_rowids(v_key) := v_target_rowid;
            END IF;

            -- Xac nhan dung dong dich theo ROWID + du bo khoa truoc khi danh dau nguon.
            v_step := 'VERIFY TARGET ID=' || v_source.ID;
            v_target_rowid := v_target_rowids(v_key);
            SELECT COUNT(*) INTO v_target_count
            FROM T_FINISHED_FLIGHTS f
            WHERE f.ROWID = v_target_rowid
              AND f.FLIGHT_ID = v_source.FLIGHT_ID
              AND f.FLIGHTDATE >= v_target_date
              AND f.FLIGHTDATE <  v_target_date + 1
              AND UPPER(TRIM(f.FLIGHTNBR)) = UPPER(TRIM(v_source.FLIGHTNBR))
              AND UPPER(TRIM(f.FROM_AIRP)) = UPPER(TRIM(v_source.FROM_AIRP))
              AND UPPER(TRIM(f.TO_AIRP)) = UPPER(TRIM(v_source.TO_AIRP));
            IF v_target_count <> 1 THEN
                RAISE_APPLICATION_ERROR(-20065, 'Target identity changed; ID=' || v_source.ID);
            END IF;

            IF v_source.MOVEFINISH = 0 THEN
                v_step := 'SET MOVEFINISH ID=' || v_source.ID;
                UPDATE T_DAY_FLIGHTS_GOINGON g
                   SET g.MOVEFINISH = 1
                 WHERE g.ID = v_source.ID
                   AND g.MOVEFINISH = 0
                   AND g.FLIGHT_ID = v_source.FLIGHT_ID
                   AND g.FLIGHTDATE = v_source.FLIGHTDATE
                   AND g.FLIGHTNBR = v_source.FLIGHTNBR
                   AND g.FROM_AIRP = v_source.FROM_AIRP
                   AND g.TO_AIRP = v_source.TO_AIRP
                   AND EXISTS
                   (
                       SELECT 1 FROM T_FINISHED_FLIGHTS f
                       WHERE f.ROWID = v_target_rowid
                         AND f.FLIGHT_ID = g.FLIGHT_ID
                         AND f.FLIGHTDATE >= v_target_date
                         AND f.FLIGHTDATE <  v_target_date + 1
                         AND UPPER(TRIM(f.FLIGHTNBR)) = UPPER(TRIM(g.FLIGHTNBR))
                         AND UPPER(TRIM(f.FROM_AIRP)) = UPPER(TRIM(g.FROM_AIRP))
                         AND UPPER(TRIM(f.TO_AIRP)) = UPPER(TRIM(g.TO_AIRP))
                   )
                   -- Neu bang huy vua co them dong sau luc doc nguon thi rollback luot chuyen.
                   AND NOT EXISTS
                   (
                       SELECT 1 FROM T_FLIGHTCANCEL b
                       WHERE b.FLIGHTDATE = TO_CHAR(g.FLIGHTDATE, 'DD-Mon-YY')
                         AND b.CALLSIGN = g.FLIGHTNBR
                         AND b.FROM_AIRP = g.FROM_AIRP
                         AND b.TO_AIRP = g.TO_AIRP
                   );
                IF SQL%ROWCOUNT <> 1 THEN
                    RAISE_APPLICATION_ERROR(-20066, 'Source not marked; ID=' || v_source.ID);
                END IF;
            END IF;
        END LOOP;
    EXCEPTION
        WHEN OTHERS THEN
            v_error_text := SUBSTR(SQLERRM || CHR(10)
                || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE, 1, 4000);
            IF c_source%ISOPEN THEN CLOSE c_source; END IF;
            ROLLBACK TO FINISHED_NEW_MAIN_BEGIN;
            ERR := SUBSTR('INSERT FINISHED FLIGHTS NEW; STEP=' || v_step
                || ': ' || v_error_text || CHR(10), 1, 2000);
            v_error1 := 1;
    END;

    -- GIU NGUYEN cleanup 62 ngay trong ham, khong tach job/khong them dieu kien MOVEFINISH.
    IF v_error1 = 0 THEN
        SAVEPOINT FINISHED_NEW_CLEANUP_BEGIN;
        BEGIN
            DELETE FROM T_DAY_FLIGHTS_GOINGON g
             WHERE g.FLIGHTDATE <= v_retention_cutoff;
        EXCEPTION
            WHEN OTHERS THEN
                ROLLBACK TO FINISHED_NEW_CLEANUP_BEGIN;
                ERR := NVL(ERR, '') ||
                       'REMOVE OLD GOINGON DATA NEW: ' || SQLERRM || CHR(10);
                v_error2 := 2;
        END;
    END IF;

    RETURN v_error1 * 10 + v_error2;
END REMOVE_FINISHED_FLIGHS_DEL_NEW;
