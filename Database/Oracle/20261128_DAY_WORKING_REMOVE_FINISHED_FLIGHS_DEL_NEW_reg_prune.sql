-- Thay TOAN BO function cung ten trong PACKAGE BODY ATFM.DAY_WORKING.
-- Ban 2026-11-28: chi nhan nguon co TRIM(REGISTRATION) IS NOT NULL.
-- Cap nhat 2026-11-29: INSERT/sync can CRAFT_TYPE IS NOT NULL; khong doi prune.
-- Ke thua ban 2026-11-27: nguon 0 chi INSERT neu chua co dich; nguon 1 KHONG INSERT lai.
-- Nguon 1 chi duoc chon khi khop du khoa voi dich ISACCEPTED=0.
-- Chi UPDATE dich ISACCEPTED=0 va thuc su doi du lieu; accepted=1/NULL khong ghi de.
-- Giu nguyen khoa FLIGHT_ID + ngay bay + CALLSIGN + FROM + TO; khong dong bo doi khoa.
-- Khong reset MOVEFINISH; chi danh dau 0->1 sau khi xac nhan dung dich.
-- DELETE chi dich ISACCEPTED=0: mat nguon du khoa / nguon thieu REG / nguon CNL.
-- Moi dong DELETE ghi T_ACTIONHISTORY; co the preview bang script cung ngay.
-- Khong prune ngay <= moc cleanup 62 ngay (nguon co the da bi don dinh ky).
-- Cung FLIGHT_ID nhung doi khoa nguon: bao loi/rollback, khong doan ghep chuyen.
-- Khong tu tao lai dich bi mat cho nguon MOVEFINISH=1; khong reset co nguon.
-- Trung khoa lien quan: tra 10 + ERR, rollback toan bo phan INSERT/UPDATE/danh dau.
-- Giu khoa dich SHARE ROW EXCLUSIVE NOWAIT va khoa nguon FOR UPDATE NOWAIT.
-- Ham KHONG COMMIT; make_finished_flights_news4day quyet dinh COMMIT/ROLLBACK.
-- GIU NGUYEN cleanup GOINGON qua 62 ngay va cac ma tra ve 0/10/2.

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

    v_selected         PLS_INTEGER := 0;
    v_inserted         PLS_INTEGER := 0;
    v_updated          PLS_INTEGER := 0;
    v_marked           PLS_INTEGER := 0;
    v_removed_missing  PLS_INTEGER := 0;
    v_removed_reg      PLS_INTEGER := 0;
    v_removed_cnl      PLS_INTEGER := 0;
    v_same_id_count    PLS_INTEGER;
    v_prune_skipped    PLS_INTEGER := 0;
    v_action_user      VARCHAR2(100);
    v_audit_note       VARCHAR2(4000);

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
          AND
          (
              g.MOVEFINISH = 0
              OR
              (
                  g.MOVEFINISH = 1
                  AND EXISTS
                  (
                      SELECT 1 FROM T_FINISHED_FLIGHTS pending
                      WHERE pending.ISACCEPTED = 0
                        AND pending.FLIGHT_ID = g.FLIGHT_ID
                        AND pending.FLIGHTDATE >= v_target_date
                        AND pending.FLIGHTDATE <  v_target_date + 1
                        AND UPPER(TRIM(pending.FLIGHTNBR)) = UPPER(TRIM(g.FLIGHTNBR))
                        AND UPPER(TRIM(pending.FROM_AIRP)) = UPPER(TRIM(g.FROM_AIRP))
                        AND UPPER(TRIM(pending.TO_AIRP)) = UPPER(TRIM(g.TO_AIRP))
                  )
              )
          )
          AND g.FLIGHT_ID IS NOT NULL
          AND TRIM(g.REGISTRATION) IS NOT NULL
          AND g.CRAFT_TYPE IS NOT NULL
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

    -- Xet moi nguon trong ngay, KHONG loc MOVEFINISH/ISMESSAGEBIND/gio bay.
    -- Chi xoa neu KHONG CON bat ky nguon du khoa co REG va khong CNL.
    CURSOR c_prune IS
        WITH source_status AS
        (
            SELECT g.FLIGHT_ID,
                   UPPER(TRIM(g.FLIGHTNBR)) AS CALLSIGN_KEY,
                   UPPER(TRIM(g.FROM_AIRP)) AS FROM_KEY,
                   UPPER(TRIM(g.TO_AIRP)) AS TO_KEY,
                   COUNT(*) AS SOURCE_COUNT,
                   COUNT(CASE WHEN TRIM(g.REGISTRATION) IS NOT NULL THEN 1 END) AS REG_COUNT,
                   COUNT(CASE
                       WHEN TRIM(g.REGISTRATION) IS NOT NULL
                        AND NVL(UPPER(TRIM(g.LETTER_TYPE)), '#') <> 'CNL'
                        AND UPPER(NVL(g.REMARK, '#')) NOT LIKE '%CNL%'
                       THEN 1 END) AS USABLE_COUNT
            FROM T_DAY_FLIGHTS_GOINGON g
            WHERE g.FLIGHTDATE >= v_target_date
              AND g.FLIGHTDATE <  v_target_date + 1
            GROUP BY g.FLIGHT_ID, UPPER(TRIM(g.FLIGHTNBR)),
                     UPPER(TRIM(g.FROM_AIRP)), UPPER(TRIM(g.TO_AIRP))
        )
        SELECT f.ROWID AS target_rowid, f.FLIGHT_ID, f.FLIGHTDATE,
               f.FLIGHTNBR, f.FROM_AIRP, f.TO_AIRP, f.REGISTRATION,
               NVL(s.SOURCE_COUNT, 0) AS SOURCE_COUNT,
               CASE
                   WHEN NVL(s.SOURCE_COUNT, 0) = 0 THEN 'MISSING_SOURCE'
                   WHEN s.REG_COUNT = 0 THEN 'EMPTY_REG'
                   ELSE 'SOURCE_CNL'
               END AS PRUNE_REASON
        FROM T_FINISHED_FLIGHTS f
        LEFT JOIN source_status s
          ON s.FLIGHT_ID = f.FLIGHT_ID
         AND s.CALLSIGN_KEY = UPPER(TRIM(f.FLIGHTNBR))
         AND s.FROM_KEY = UPPER(TRIM(f.FROM_AIRP))
         AND s.TO_KEY = UPPER(TRIM(f.TO_AIRP))
        WHERE f.ISACCEPTED = 0
          AND f.FLIGHT_ID IS NOT NULL
          AND f.FLIGHTDATE >= v_target_date
          AND f.FLIGHTDATE <  v_target_date + 1
          AND NVL(s.USABLE_COUNT, 0) = 0
        ORDER BY f.FLIGHT_ID, f.ROWID;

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
        v_selected := v_sources.COUNT;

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

        -- Nguon qua han luu tru co the da bi cleanup; khong suy ra "mat nguon".
        IF v_target_date <= v_retention_cutoff THEN
            v_prune_skipped := 1;
        ELSE
            v_step := 'PRUNE UNACCEPTED FINISHED';
            v_action_user := SUBSTR(COALESCE(
                TRIM(SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER')),
                SYS_CONTEXT('USERENV', 'SESSION_USER'), 'SYSTEM'), 1, 100);
            FOR obsolete IN c_prune LOOP
                -- Khoa cac dong cung FLIGHT_ID trong ngay, ke ca nguon REG rong/CNL.
                -- NOWAIT: nguon dang sua thi rollback, khong xoa theo anh chup cu.
                v_same_id_count := 0;
                FOR source_lock IN
                (
                    SELECT g.ID
                    FROM T_DAY_FLIGHTS_GOINGON g
                    WHERE g.FLIGHT_ID = obsolete.FLIGHT_ID
                      AND g.FLIGHTDATE >= v_target_date
                      AND g.FLIGHTDATE <  v_target_date + 1
                    ORDER BY g.ID
                    FOR UPDATE OF g.MOVEFINISH NOWAIT
                ) LOOP
                    v_same_id_count := v_same_id_count + 1;
                END LOOP;

                IF obsolete.SOURCE_COUNT = 0 AND v_same_id_count > 0 THEN
                    RAISE_APPLICATION_ERROR(-20070,
                        'Source key changed/ambiguous; FLIGHT_ID=' || obsolete.FLIGHT_ID
                        || '; CALLSIGN=' || obsolete.FLIGHTNBR
                        || '; ROUTE=' || obsolete.FROM_AIRP || '-' || obsolete.TO_AIRP
                        || '. Reconcile source ID before pruning.');
                END IF;

                DELETE FROM T_FINISHED_FLIGHTS f
                WHERE f.ROWID = obsolete.target_rowid
                  AND f.ISACCEPTED = 0
                  AND f.FLIGHT_ID = obsolete.FLIGHT_ID
                  AND f.FLIGHTDATE >= v_target_date
                  AND f.FLIGHTDATE <  v_target_date + 1
                  AND NOT EXISTS
                  (
                      SELECT 1 FROM T_DAY_FLIGHTS_GOINGON g
                      WHERE g.FLIGHT_ID = f.FLIGHT_ID
                        AND g.FLIGHTDATE >= v_target_date
                        AND g.FLIGHTDATE <  v_target_date + 1
                        AND UPPER(TRIM(g.FLIGHTNBR)) = UPPER(TRIM(f.FLIGHTNBR))
                        AND UPPER(TRIM(g.FROM_AIRP)) = UPPER(TRIM(f.FROM_AIRP))
                        AND UPPER(TRIM(g.TO_AIRP)) = UPPER(TRIM(f.TO_AIRP))
                        AND TRIM(g.REGISTRATION) IS NOT NULL
                        AND NVL(UPPER(TRIM(g.LETTER_TYPE)), '#') <> 'CNL'
                        AND UPPER(NVL(g.REMARK, '#')) NOT LIKE '%CNL%'
                  );
                IF SQL%ROWCOUNT = 1 THEN
                    IF obsolete.PRUNE_REASON = 'MISSING_SOURCE' THEN
                        v_removed_missing := v_removed_missing + 1;
                    ELSIF obsolete.PRUNE_REASON = 'EMPTY_REG' THEN
                        v_removed_reg := v_removed_reg + 1;
                    ELSE
                        v_removed_cnl := v_removed_cnl + 1;
                    END IF;
                    v_audit_note := 'FLIGHTDATE=' || TO_CHAR(v_target_date, 'DD-MM-YYYY')
                        || '; ROWID=' || ROWIDTOCHAR(obsolete.target_rowid)
                        || '; FLIGHT_ID=' || obsolete.FLIGHT_ID
                        || '; CALLSIGN=' || SUBSTR(obsolete.FLIGHTNBR, 1, 100)
                        || '; FROM=' || SUBSTR(obsolete.FROM_AIRP, 1, 100)
                        || '; TO=' || SUBSTR(obsolete.TO_AIRP, 1, 100)
                        || '; OLD_REG=' || SUBSTR(obsolete.REGISTRATION, 1, 100)
                        || '; ISACCEPTED=0; REASON=' || obsolete.PRUNE_REASON;
                    -- Grid lich su bind HTML; escape du lieu tu do truoc khi ghi.
                    v_audit_note := REPLACE(REPLACE(v_audit_note, '&', '&amp;'), '<', '&lt;');
                    INSERT INTO T_ACTIONHISTORY
                        (USERID, FULLNAME, HOSTIP, DATEMODIFY,
                         ACTIONSCODE, NEWS_ID, NOTES, MENU_ID)
                    VALUES
                        (0, v_action_user, '', SYS_EXTRACT_UTC(SYSTIMESTAMP),
                         'FINISHED_PENDING_PRUNE', obsolete.FLIGHT_ID, v_audit_note, 0);
                END IF;
            END LOOP;
        END IF;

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
                -- Da chuyen thi khong tao lai dich, ke ca dich bi xoa/doi khoa.
                IF v_source.MOVEFINISH <> 0 THEN
                    RAISE_APPLICATION_ERROR(-20067,
                        'No matching pending target; source ID=' || v_source.ID);
                END IF;
                INSERT INTO T_FINISHED_FLIGHTS
                (
                    FLIGHT_ID, FLIGHT_PK, PERM_ID, PERMNBR, OPER_ID,
                    PERMTYPE, FLIGHT_TYPE, PURPOSE, CRAFT_ID, MTOW,
                    VALIDHOURS, DATE_OLD, FLIGHTDATE, FLIGHTNBR,
                    REGISTRATION, FROM_AIRP, TO_AIRP, ETD, ETA,
                    ATD, ATA, VIA, FPL_VIA, CRAFT_TYPE, REMARK,
                    REAL_CRAFT_TYPE, ISMESSAGEBIND, ISACCEPTED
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
                    v_source.CRAFT_TYPE, v_source.REMARK, v_source.CRAFT_TYPE, 1, 0
                )
                RETURNING ROWID INTO v_target_rowid;
                IF SQL%ROWCOUNT <> 1 THEN
                    RAISE_APPLICATION_ERROR(-20064, 'Unexpected INSERT count; ID=' || v_source.ID);
                END IF;
                v_inserted := v_inserted + 1;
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

            -- Giu nguyen 5 truong khoa va ISACCEPTED. Khong UPDATE khi khong co thay doi.
            -- Ban chua duyet duoc dong bo du lieu nguon; ban accepted khong bi cham toi.
            v_step := 'SYNC UNACCEPTED TARGET ID=' || v_source.ID;
            UPDATE T_FINISHED_FLIGHTS f
               SET f.FLIGHT_PK = v_source.FLIGHT_PK,
                   f.PERM_ID = v_source.PERM_ID,
                   f.PERMNBR = v_source.PERMNBR,
                   f.OPER_ID = v_source.OPER_ID,
                   f.PERMTYPE = v_source.PERMTYPE,
                   f.FLIGHT_TYPE = v_source.FLIGHT_TYPE,
                   f.PURPOSE = v_source.PURPOSE,
                   f.CRAFT_ID = v_source.CRAFT_ID,
                   f.MTOW = v_source.MTOW,
                   f.VALIDHOURS = v_source.VALIDHOURS,
                   f.DATE_OLD = v_source.DATE_OLD,
                   f.REGISTRATION = v_source.REGISTRATION,
                   f.ETD = DAY_WORKING.ADD_DAY_TO_TIME(v_source.FLIGHTDATE, v_source.ETD),
                   f.ETA = DAY_WORKING.ADD_DAY_TO_TIME(v_source.FLIGHTDATE, v_source.ETA),
                   f.ATD = v_source.ATD,
                   f.ATA = v_source.ATA,
                   f.VIA = v_source.ROUTE_TT,
                   f.FPL_VIA = v_source.ROUTE_TT,
                   f.CRAFT_TYPE = v_source.CRAFT_TYPE,
                   f.REMARK = v_source.REMARK,
                   f.REAL_CRAFT_TYPE = v_source.CRAFT_TYPE,
                   f.ISMESSAGEBIND = 1
             WHERE f.ROWID = v_target_rowid
               AND f.ISACCEPTED = 0
               AND f.FLIGHT_ID = v_source.FLIGHT_ID
               AND f.FLIGHTDATE >= v_target_date
               AND f.FLIGHTDATE <  v_target_date + 1
               AND UPPER(TRIM(f.FLIGHTNBR)) = UPPER(TRIM(v_source.FLIGHTNBR))
               AND UPPER(TRIM(f.FROM_AIRP)) = UPPER(TRIM(v_source.FROM_AIRP))
               AND UPPER(TRIM(f.TO_AIRP)) = UPPER(TRIM(v_source.TO_AIRP))
               AND
               (
                   DECODE(f.FLIGHT_PK, v_source.FLIGHT_PK, 0, 1) = 1
                   OR DECODE(f.PERM_ID, v_source.PERM_ID, 0, 1) = 1
                   OR DECODE(f.PERMNBR, v_source.PERMNBR, 0, 1) = 1
                   OR DECODE(f.OPER_ID, v_source.OPER_ID, 0, 1) = 1
                   OR DECODE(f.PERMTYPE, v_source.PERMTYPE, 0, 1) = 1
                   OR DECODE(f.FLIGHT_TYPE, v_source.FLIGHT_TYPE, 0, 1) = 1
                   OR DECODE(f.PURPOSE, v_source.PURPOSE, 0, 1) = 1
                   OR DECODE(f.CRAFT_ID, v_source.CRAFT_ID, 0, 1) = 1
                   OR DECODE(f.MTOW, v_source.MTOW, 0, 1) = 1
                   OR DECODE(f.VALIDHOURS, v_source.VALIDHOURS, 0, 1) = 1
                   OR DECODE(f.DATE_OLD, v_source.DATE_OLD, 0, 1) = 1
                   OR DECODE(f.REGISTRATION, v_source.REGISTRATION, 0, 1) = 1
                   OR DECODE(f.ETD, DAY_WORKING.ADD_DAY_TO_TIME(v_source.FLIGHTDATE, v_source.ETD), 0, 1) = 1
                   OR DECODE(f.ETA, DAY_WORKING.ADD_DAY_TO_TIME(v_source.FLIGHTDATE, v_source.ETA), 0, 1) = 1
                   OR DECODE(f.ATD, v_source.ATD, 0, 1) = 1
                   OR DECODE(f.ATA, v_source.ATA, 0, 1) = 1
                   OR DECODE(f.VIA, v_source.ROUTE_TT, 0, 1) = 1
                   OR DECODE(f.FPL_VIA, v_source.ROUTE_TT, 0, 1) = 1
                   OR DECODE(f.CRAFT_TYPE, v_source.CRAFT_TYPE, 0, 1) = 1
                   OR DECODE(f.REMARK, v_source.REMARK, 0, 1) = 1
                   OR DECODE(f.REAL_CRAFT_TYPE, v_source.CRAFT_TYPE, 0, 1) = 1
                   OR DECODE(f.ISMESSAGEBIND, 1, 0, 1) = 1
               );
            v_updated := v_updated + SQL%ROWCOUNT;
            -- 0 dong la binh thuong neu da accepted hoac du lieu khong doi.
            IF SQL%ROWCOUNT > 1 THEN
                RAISE_APPLICATION_ERROR(-20068, 'Unexpected sync count; ID=' || v_source.ID);
            END IF;

            -- Trigger khong duoc doi khoa dich trong luc dong bo.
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
                RAISE_APPLICATION_ERROR(-20069, 'Target identity changed after sync; ID=' || v_source.ID);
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
                v_marked := v_marked + 1;
            END IF;
        END LOOP;
        v_step := 'LOG FINISHED SUMMARY';
        INSERT INTO T_LOG (NAME, SQLCODE, ERR)
        VALUES
        (
            'FINISHED FLIGHTS NEW', 0,
            'FLIGHTDATE=' || TO_CHAR(v_target_date, 'DD-MM-YYYY')
            || '; SELECTED=' || v_selected
            || '; INSERTED=' || v_inserted || '; UPDATED=' || v_updated
            || '; MARKED=' || v_marked
            || '; REMOVED_MISSING=' || v_removed_missing
            || '; REMOVED_NO_REG=' || v_removed_reg
            || '; REMOVED_CNL=' || v_removed_cnl
            || '; PRUNE_SKIPPED_OLD=' || v_prune_skipped
            || '; TIME=' || TO_CHAR(SYSDATE, 'DD-MM-YYYY HH24:MI:SS')
        );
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
