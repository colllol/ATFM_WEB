-- Thay TOAN BO function cung ten trong BODY ATFM.DAY_WORKING; SPEC khong doi.
-- 2026-11-29: doi soat pending theo du khoa, khong bao loi vi trung FLIGHT_ID.
-- Phuc hoi moved1 can pending dau luot: cung FID/ngay HOAC cung chang tu nhien duy nhat.
-- Khong co protected (ISACCEPTED=1/NULL/khac0) cung FID nguon o bat ky ngay nao.
-- Chang cu lech khoa duoc GIU den khi xac nhan ban thay the DUNG CHIEU BAY.
-- Khong reset MOVEFINISH; khong tao lai nguon da1 khong co bang chung pending.
-- Nguon trung DU KHOA chi dung chung dich khi toan bo payload giong het.
-- Nguon cung khoa nhung khac payload / nhieu dich protected: giu nguyen FID, ghi WARNING.
-- Khong DELETE/UPDATE ban ISACCEPTED=1/NULL/khac0. DELETE pending luon theo ROWID.
-- Khong COMMIT; caller quyet dinh. Giu REG/craft/gio/loai CNL/cancel va cleanup62ngay.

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
    v_recovered        PLS_INTEGER := 0;
    v_deferred_count   PLS_INTEGER := 0;
    v_removed_relinked PLS_INTEGER := 0;
    v_unresolved_pending PLS_INTEGER := 0;
    v_replace_index    PLS_INTEGER;
    v_natural_key      VARCHAR2(1000);
    v_removed_dup      PLS_INTEGER := 0;
    v_source_equal_dup PLS_INTEGER := 0;
    v_skipped_sources  PLS_INTEGER := 0;
    v_warnings         PLS_INTEGER := 0;
    v_fid_key          VARCHAR2(1000);
    v_action_user      VARCHAR2(100);
    v_audit_note       VARCHAR2(4000);

    v_recover_ids      SYS.ODCINUMBERLIST := SYS.ODCINUMBERLIST();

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
                  AND
                  (
                      EXISTS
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
                      OR g.FLIGHT_ID IN
                      (
                          SELECT COLUMN_VALUE FROM TABLE(v_recover_ids)
                      )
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
    v_source_indexes  t_count_map;
    v_skip_fids       t_count_map;
    v_recover_fids    t_count_map;
    v_protected_counts t_count_map;
    v_natural_indexes t_count_map;
    v_natural_ambiguous t_count_map;
    v_route_indexes t_count_map;
    v_route_ambiguous t_count_map;
    TYPE t_prunes IS TABLE OF c_prune%ROWTYPE;
    v_deferred t_prunes := t_prunes();
    v_old c_prune%ROWTYPE;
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

    FUNCTION fid_key(p_id NUMBER) RETURN VARCHAR2 IS
    BEGIN
        RETURN TO_CHAR(p_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,''');
    END fid_key;

    FUNCTION same_value(p_left VARCHAR2, p_right VARCHAR2) RETURN BOOLEAN IS
    BEGIN
        IF p_left IS NULL AND p_right IS NULL THEN RETURN TRUE; END IF;
        IF p_left IS NULL OR p_right IS NULL THEN RETURN FALSE; END IF;
        RETURN p_left = p_right;
    END same_value;

    FUNCTION same_value(p_left NUMBER, p_right NUMBER) RETURN BOOLEAN IS
    BEGIN
        IF p_left IS NULL AND p_right IS NULL THEN RETURN TRUE; END IF;
        IF p_left IS NULL OR p_right IS NULL THEN RETURN FALSE; END IF;
        RETURN p_left = p_right;
    END same_value;

    FUNCTION same_value(p_left DATE, p_right DATE) RETURN BOOLEAN IS
    BEGIN
        IF p_left IS NULL AND p_right IS NULL THEN RETURN TRUE; END IF;
        IF p_left IS NULL OR p_right IS NULL THEN RETURN FALSE; END IF;
        RETURN p_left = p_right;
    END same_value;

    FUNCTION same_payload(p_left c_source%ROWTYPE, p_right c_source%ROWTYPE)
        RETURN BOOLEAN IS
    BEGIN
        RETURN
            same_value(p_left.FLIGHT_ID, p_right.FLIGHT_ID)
            AND
            same_value(p_left.FLIGHT_PK, p_right.FLIGHT_PK)
            AND
            same_value(p_left.PERM_ID, p_right.PERM_ID)
            AND
            same_value(p_left.PERMNBR, p_right.PERMNBR)
            AND
            same_value(p_left.OPER_ID, p_right.OPER_ID)
            AND
            same_value(p_left.PERMTYPE, p_right.PERMTYPE)
            AND
            same_value(p_left.FLIGHT_TYPE, p_right.FLIGHT_TYPE)
            AND
            same_value(p_left.PURPOSE, p_right.PURPOSE)
            AND
            same_value(p_left.CRAFT_ID, p_right.CRAFT_ID)
            AND
            same_value(p_left.MTOW, p_right.MTOW)
            AND
            same_value(p_left.VALIDHOURS, p_right.VALIDHOURS)
            AND
            same_value(p_left.DATE_OLD, p_right.DATE_OLD)
            AND
            same_value(p_left.FLIGHTDATE, p_right.FLIGHTDATE)
            AND
            same_value(p_left.FLIGHTNBR, p_right.FLIGHTNBR)
            AND
            same_value(p_left.REGISTRATION, p_right.REGISTRATION)
            AND
            same_value(p_left.FROM_AIRP, p_right.FROM_AIRP)
            AND
            same_value(p_left.TO_AIRP, p_right.TO_AIRP)
            AND
            same_value(p_left.ATD, p_right.ATD)
            AND
            same_value(p_left.ATA, p_right.ATA)
            AND
            same_value(p_left.ROUTE_TT, p_right.ROUTE_TT)
            AND
            same_value(p_left.CRAFT_TYPE, p_right.CRAFT_TYPE)
            AND
            same_value(p_left.REMARK, p_right.REMARK)
            AND
            same_value(p_left.ETD, p_right.ETD)
            AND
            same_value(p_left.ETA, p_right.ETA);
    END same_payload;


    FUNCTION replacement_index(p_old c_prune%ROWTYPE) RETURN PLS_INTEGER IS
        l_key VARCHAR2(1000);
        l_index PLS_INTEGER;
    BEGIN
        l_key := flight_key(0, p_old.FLIGHTDATE, p_old.FLIGHTNBR, p_old.FROM_AIRP, p_old.TO_AIRP);
        IF v_natural_indexes.EXISTS(l_key) THEN
            IF v_natural_ambiguous.EXISTS(l_key) THEN RETURN 0; END IF;
            l_index := v_natural_indexes(l_key);
        ELSIF v_recover_fids.EXISTS(fid_key(p_old.FLIGHT_ID)) THEN
            -- Chi sua CALLSIGN trong pending khi van cung FID/ngay/CHIEU BAY va nguon duy nhat.
            l_key := flight_key(p_old.FLIGHT_ID, p_old.FLIGHTDATE, '#', p_old.FROM_AIRP, p_old.TO_AIRP);
            IF NOT v_route_indexes.EXISTS(l_key) OR v_route_ambiguous.EXISTS(l_key) THEN RETURN 0; END IF;
            l_index := v_route_indexes(l_key);
        ELSE
            RETURN 0;
        END IF;
        IF v_skip_fids.EXISTS(fid_key(v_sources(l_index).FLIGHT_ID)) THEN RETURN 0; END IF;
        RETURN l_index;
    END replacement_index;

    PROCEDURE warn(p_code VARCHAR2, p_key VARCHAR2, p_detail VARCHAR2) IS
        l_note VARCHAR2(3000);
    BEGIN
        v_warnings := v_warnings + 1;
        l_note := 'FLIGHTDATE=' || TO_CHAR(v_target_date, 'DD-MM-YYYY')
            || '; CODE=' || p_code || '; KEY=' || SUBSTR(p_key, 1, 1000)
            || '; ' || SUBSTR(p_detail, 1, 1000)
            || '; TIME=' || TO_CHAR(SYSDATE, 'DD-MM-YYYY HH24:MI:SS');
        INSERT INTO T_LOG (NAME, SQLCODE, ERR)
        VALUES ('FINISHED SYNC WARNING', '0', l_note);
    END warn;

    PROCEDURE audit_delete(p_rowid ROWID, p_fid NUMBER, p_date DATE,
        p_call VARCHAR2, p_from VARCHAR2, p_to VARCHAR2, p_reg VARCHAR2, p_reason VARCHAR2) IS
    BEGIN
        v_audit_note := 'FLIGHTDATE=' || TO_CHAR(p_date, 'DD-MM-YYYY')
            || '; ROWID=' || ROWIDTOCHAR(p_rowid) || '; FLIGHT_ID=' || p_fid
            || '; CALLSIGN=' || SUBSTR(p_call, 1, 100)
            || '; FROM=' || SUBSTR(p_from, 1, 100) || '; TO=' || SUBSTR(p_to, 1, 100)
            || '; OLD_REG=' || SUBSTR(p_reg, 1, 100) || '; ISACCEPTED=0; REASON=' || p_reason;
        v_audit_note := REPLACE(REPLACE(v_audit_note, '&', '&amp;'), '<', '&lt;');
        INSERT INTO T_ACTIONHISTORY
            (USERID, FULLNAME, HOSTIP, DATEMODIFY, ACTIONSCODE, NEWS_ID, NOTES, MENU_ID)
        VALUES (0, v_action_user, '', SYS_EXTRACT_UTC(SYSTIMESTAMP),
            'FINISHED_PENDING_PRUNE', p_fid, v_audit_note, 0);
    END audit_delete;

    PROCEDURE load_targets IS
    BEGIN
        v_target_counts.DELETE;
        v_target_rowids.DELETE;
        v_protected_counts.DELETE;
        FOR f IN
        (
            SELECT f.ROWID AS target_rowid, f.FLIGHT_ID, f.FLIGHTDATE,
                   f.FLIGHTNBR, f.FROM_AIRP, f.TO_AIRP, f.ISACCEPTED
            FROM T_FINISHED_FLIGHTS f
            WHERE f.FLIGHTDATE >= v_target_date
              AND f.FLIGHTDATE < v_target_date + 1
        ) LOOP
            v_key := flight_key(f.FLIGHT_ID, f.FLIGHTDATE, f.FLIGHTNBR, f.FROM_AIRP, f.TO_AIRP);
            IF v_target_counts.EXISTS(v_key) THEN
                v_target_counts(v_key) := v_target_counts(v_key) + 1;
            ELSE
                v_target_counts(v_key) := 1;
                v_protected_counts(v_key) := 0;
                v_target_rowids(v_key) := f.target_rowid;
            END IF;
            IF f.ISACCEPTED IS NULL OR f.ISACCEPTED <> 0 THEN
                v_protected_counts(v_key) := v_protected_counts(v_key) + 1;
                v_target_rowids(v_key) := f.target_rowid;
            END IF;
        END LOOP;
    END load_targets;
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


        v_action_user := SUBSTR(COALESCE(TRIM(SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER')),
            SYS_CONTEXT('USERENV', 'SESSION_USER'), 'SYSTEM'), 1, 100);
        -- Anh chup pending dau giao dich la bang chung duy nhat de phuc hoi nguon da1.
        FOR pending_group IN
        (
            SELECT DISTINCT pending.FLIGHT_ID
            FROM T_FINISHED_FLIGHTS pending
            WHERE pending.ISACCEPTED = 0 AND pending.FLIGHT_ID IS NOT NULL
              AND pending.FLIGHTDATE >= v_target_date
              AND pending.FLIGHTDATE < v_target_date + 1
              AND NOT EXISTS
              (
                  SELECT 1 FROM T_FINISHED_FLIGHTS protected
                  WHERE protected.FLIGHT_ID = pending.FLIGHT_ID
                    AND (protected.ISACCEPTED IS NULL OR protected.ISACCEPTED <> 0)
              )
            UNION
            -- Pending dung chang nhung FLIGHT_ID cu bi gan sang chang khac:
            -- chi lien ket nguon khi khoa tu nhien ngay/callsign/FROM/TO co duy nhat mot FID.
            SELECT DISTINCT g.FLIGHT_ID
            FROM T_DAY_FLIGHTS_GOINGON g
            JOIN T_FINISHED_FLIGHTS pending
              ON pending.ISACCEPTED = 0
             AND pending.FLIGHTDATE >= v_target_date
             AND pending.FLIGHTDATE < v_target_date + 1
             AND UPPER(TRIM(pending.FLIGHTNBR)) = UPPER(TRIM(g.FLIGHTNBR))
             AND UPPER(TRIM(pending.FROM_AIRP)) = UPPER(TRIM(g.FROM_AIRP))
             AND UPPER(TRIM(pending.TO_AIRP)) = UPPER(TRIM(g.TO_AIRP))
            WHERE g.FLIGHTDATE >= v_target_date AND g.FLIGHTDATE < v_target_date + 1
              AND g.FLIGHT_ID IS NOT NULL
              AND NOT EXISTS
              (
                  SELECT 1 FROM T_FINISHED_FLIGHTS protected
                  WHERE protected.FLIGHT_ID = g.FLIGHT_ID
                    AND (protected.ISACCEPTED IS NULL OR protected.ISACCEPTED <> 0)
              )
              AND NOT EXISTS
              (
                  SELECT 1 FROM T_DAY_FLIGHTS_GOINGON other_source
                  WHERE other_source.FLIGHTDATE >= v_target_date
                    AND other_source.FLIGHTDATE < v_target_date + 1
                    AND UPPER(TRIM(other_source.FLIGHTNBR)) = UPPER(TRIM(g.FLIGHTNBR))
                    AND UPPER(TRIM(other_source.FROM_AIRP)) = UPPER(TRIM(g.FROM_AIRP))
                    AND UPPER(TRIM(other_source.TO_AIRP)) = UPPER(TRIM(g.TO_AIRP))
                    AND (other_source.FLIGHT_ID IS NULL OR other_source.FLIGHT_ID <> g.FLIGHT_ID)
              )
        ) LOOP
            v_recover_fids(fid_key(pending_group.FLIGHT_ID)) := 1;
            v_recover_ids.EXTEND;
            v_recover_ids(v_recover_ids.LAST) := pending_group.FLIGHT_ID;
        END LOOP;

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
            v_natural_key := flight_key(0, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            IF NOT v_natural_indexes.EXISTS(v_natural_key) THEN
                v_natural_indexes(v_natural_key) := i;
            ELSIF flight_key(v_sources(v_natural_indexes(v_natural_key)).FLIGHT_ID,
                    v_source.FLIGHTDATE, v_source.FLIGHTNBR, v_source.FROM_AIRP,
                    v_source.TO_AIRP) <> v_key THEN
                v_natural_ambiguous(v_natural_key) := 1;
            END IF;
            v_natural_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                '#', v_source.FROM_AIRP, v_source.TO_AIRP);
            IF NOT v_route_indexes.EXISTS(v_natural_key) THEN
                v_route_indexes(v_natural_key) := i;
            ELSIF flight_key(v_sources(v_route_indexes(v_natural_key)).FLIGHT_ID,
                    v_sources(v_route_indexes(v_natural_key)).FLIGHTDATE,
                    v_sources(v_route_indexes(v_natural_key)).FLIGHTNBR,
                    v_sources(v_route_indexes(v_natural_key)).FROM_AIRP,
                    v_sources(v_route_indexes(v_natural_key)).TO_AIRP) <> v_key THEN
                v_route_ambiguous(v_natural_key) := 1;
            END IF;
            v_fid_key := fid_key(v_source.FLIGHT_ID);
            IF v_source_indexes.EXISTS(v_key) THEN
                IF same_payload(v_sources(v_source_indexes(v_key)), v_source) THEN
                    v_source_equal_dup := v_source_equal_dup + 1;
                ELSE
                    v_skip_fids(v_fid_key) := 1;
                    warn('SOURCE_PAYLOAD_CONFLICT', v_key,
                        'SOURCE_ID=' || v_source_ids(v_key) || ',' || v_source.ID
                        || '; unchanged FLIGHT_ID group; no arbitrary row chosen');
                END IF;
            ELSE
                v_source_ids(v_key) := v_source.ID;
                v_source_indexes(v_key) := i;
            END IF;
        END LOOP;


        -- Trung dich: chi don pending; protected khong bao gio bi DELETE/UPDATE.
        load_targets;
        -- Phat hien HET nhom protected mo ho truoc bat ky DELETE nao.
        FOR i IN 1 .. v_sources.COUNT LOOP
            v_source := v_sources(i);
            v_fid_key := fid_key(v_source.FLIGHT_ID);
            IF v_skip_fids.EXISTS(v_fid_key) THEN CONTINUE; END IF;
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            IF v_target_counts.EXISTS(v_key) AND v_target_counts(v_key) > 1 THEN
                IF v_protected_counts(v_key) > 1
                   OR (v_protected_counts(v_key) = 0 AND NOT v_recover_fids.EXISTS(v_fid_key)) THEN
                    v_skip_fids(v_fid_key) := 1;
                    warn('PROTECTED_TARGET_CONFLICT', v_key,
                        'TARGET_COUNT=' || v_target_counts(v_key)
                        || '; PROTECTED_COUNT=' || v_protected_counts(v_key)
                        || '; unchanged FLIGHT_ID group');
                END IF;
            END IF;
        END LOOP;

        FOR i IN 1 .. v_sources.COUNT LOOP
            v_source := v_sources(i);
            v_fid_key := fid_key(v_source.FLIGHT_ID);
            IF v_skip_fids.EXISTS(v_fid_key) THEN CONTINUE; END IF;
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            IF v_target_counts.EXISTS(v_key) AND v_target_counts(v_key) > 1 THEN
                IF v_protected_counts(v_key) > 1
                   OR (v_protected_counts(v_key) = 0 AND NOT v_recover_fids.EXISTS(v_fid_key)) THEN
                    v_skip_fids(v_fid_key) := 1;
                    warn('PROTECTED_TARGET_CONFLICT', v_key,
                        'TARGET_COUNT=' || v_target_counts(v_key)
                        || '; PROTECTED_COUNT=' || v_protected_counts(v_key)
                        || '; unchanged FLIGHT_ID group');
                    CONTINUE;
                END IF;
                FOR duplicate_row IN
                (
                    SELECT f.ROWID AS target_rowid, f.FLIGHT_ID, f.FLIGHTDATE,
                           f.FLIGHTNBR, f.FROM_AIRP, f.TO_AIRP, f.REGISTRATION
                    FROM T_FINISHED_FLIGHTS f
                    WHERE f.ISACCEPTED = 0 AND f.FLIGHT_ID = v_source.FLIGHT_ID
                      AND f.FLIGHTDATE >= v_target_date
                      AND f.FLIGHTDATE < v_target_date + 1
                      AND UPPER(TRIM(f.FLIGHTNBR)) = UPPER(TRIM(v_source.FLIGHTNBR))
                      AND UPPER(TRIM(f.FROM_AIRP)) = UPPER(TRIM(v_source.FROM_AIRP))
                      AND UPPER(TRIM(f.TO_AIRP)) = UPPER(TRIM(v_source.TO_AIRP))
                ) LOOP
                    DELETE FROM T_FINISHED_FLIGHTS f
                    WHERE f.ROWID = duplicate_row.target_rowid AND f.ISACCEPTED = 0;
                    IF SQL%ROWCOUNT = 1 THEN
                        v_removed_dup := v_removed_dup + 1;
                        audit_delete(duplicate_row.target_rowid, duplicate_row.FLIGHT_ID,
                            duplicate_row.FLIGHTDATE, duplicate_row.FLIGHTNBR,
                            duplicate_row.FROM_AIRP, duplicate_row.TO_AIRP,
                            duplicate_row.REGISTRATION, 'DUPLICATE_PENDING');
                    END IF;
                END LOOP;
                IF v_protected_counts(v_key) = 1 THEN
                    v_target_counts(v_key) := 1;
                ELSE
                    v_target_counts.DELETE(v_key);
                    v_target_rowids.DELETE(v_key);
                END IF;
            END IF;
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
                IF v_skip_fids.EXISTS(fid_key(obsolete.FLIGHT_ID)) THEN CONTINUE; END IF;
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

                v_replace_index := replacement_index(obsolete);
                IF obsolete.SOURCE_COUNT = 0 AND (v_same_id_count > 0 OR v_replace_index > 0) THEN
                    -- Khong xoa chang dang co truoc khi chang thay the dung chieu duoc xac nhan.
                    v_deferred.EXTEND;
                    v_deferred(v_deferred.LAST) := obsolete;
                    v_deferred_count := v_deferred_count + 1;
                    CONTINUE;
                END IF;

                -- Co nguon cung FLIGHT_ID o khoa khac KHONG phai loi.
                -- NOT EXISTS du khoa duoi day moi quyet dinh don pending.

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
                    audit_delete(obsolete.target_rowid, obsolete.FLIGHT_ID,
                        obsolete.FLIGHTDATE, obsolete.FLIGHTNBR, obsolete.FROM_AIRP,
                        obsolete.TO_AIRP, obsolete.REGISTRATION, obsolete.PRUNE_REASON);
                END IF;
            END LOOP;
        END IF;

        v_step := 'READ FINISHED TARGET';
        load_targets;


        FOR i IN 1 .. v_sources.COUNT LOOP
            v_source := v_sources(i);
            v_fid_key := fid_key(v_source.FLIGHT_ID);
            IF v_skip_fids.EXISTS(v_fid_key) THEN
                v_skipped_sources := v_skipped_sources + 1;
                CONTINUE;
            END IF;
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            v_step := 'INSERT TARGET ID=' || v_source.ID;
            IF NOT v_target_counts.EXISTS(v_key) THEN
                -- Chi phuc hoi moved1 khi co bang chung pending o DAU giao dich.
                IF v_source.MOVEFINISH <> 0 AND NOT v_recover_fids.EXISTS(v_fid_key) THEN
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
                IF v_source.MOVEFINISH = 1 THEN v_recovered := v_recovered + 1; END IF;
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

        -- Chi xoa pending cu sau khi da xac nhan ban thay the DUNG CHIEU BAY.
        FOR j IN 1 .. v_deferred.COUNT LOOP
            v_old := v_deferred(j);
            v_replace_index := replacement_index(v_old);
            IF v_replace_index = 0 THEN
                v_unresolved_pending := v_unresolved_pending + 1;
                warn('OLD_PENDING_KEPT', flight_key(v_old.FLIGHT_ID, v_old.FLIGHTDATE,
                    v_old.FLIGHTNBR, v_old.FROM_AIRP, v_old.TO_AIRP),
                    'ROWID=' || ROWIDTOCHAR(v_old.target_rowid) || '; no unique same-direction replacement');
                CONTINUE;
            END IF;
            v_source := v_sources(v_replace_index);
            v_key := flight_key(v_source.FLIGHT_ID, v_source.FLIGHTDATE,
                v_source.FLIGHTNBR, v_source.FROM_AIRP, v_source.TO_AIRP);
            IF NOT v_target_counts.EXISTS(v_key) OR v_target_counts(v_key) <> 1 THEN
                v_unresolved_pending := v_unresolved_pending + 1;
                warn('OLD_PENDING_KEPT', v_key, 'Replacement target missing or ambiguous');
                CONTINUE;
            END IF;
            v_target_rowid := v_target_rowids(v_key);
            SELECT COUNT(*) INTO v_target_count
            FROM T_FINISHED_FLIGHTS f
            WHERE f.ROWID = v_target_rowid AND f.FLIGHT_ID = v_source.FLIGHT_ID
              AND f.FLIGHTDATE >= v_target_date AND f.FLIGHTDATE < v_target_date + 1
              AND UPPER(TRIM(f.FLIGHTNBR)) = UPPER(TRIM(v_source.FLIGHTNBR))
              AND UPPER(TRIM(f.FROM_AIRP)) = UPPER(TRIM(v_source.FROM_AIRP))
              AND UPPER(TRIM(f.TO_AIRP)) = UPPER(TRIM(v_source.TO_AIRP));
            IF v_target_count <> 1 THEN
                RAISE_APPLICATION_ERROR(-20072, 'Replacement identity changed; SOURCE_ID=' || v_source.ID);
            END IF;
            DELETE FROM T_FINISHED_FLIGHTS f
            WHERE f.ROWID = v_old.target_rowid AND f.ISACCEPTED = 0
              AND NOT EXISTS
              (
                  SELECT 1 FROM T_DAY_FLIGHTS_GOINGON g
                  WHERE g.FLIGHT_ID = f.FLIGHT_ID
                    AND g.FLIGHTDATE >= v_target_date AND g.FLIGHTDATE < v_target_date + 1
                    AND UPPER(TRIM(g.FLIGHTNBR)) = UPPER(TRIM(f.FLIGHTNBR))
                    AND UPPER(TRIM(g.FROM_AIRP)) = UPPER(TRIM(f.FROM_AIRP))
                    AND UPPER(TRIM(g.TO_AIRP)) = UPPER(TRIM(f.TO_AIRP))
                    AND TRIM(g.REGISTRATION) IS NOT NULL
                    AND NVL(UPPER(TRIM(g.LETTER_TYPE)), '#') <> 'CNL'
                    AND UPPER(NVL(g.REMARK, '#')) NOT LIKE '%CNL%'
              );
            IF SQL%ROWCOUNT = 1 THEN
                v_removed_relinked := v_removed_relinked + 1;
                audit_delete(v_old.target_rowid, v_old.FLIGHT_ID, v_old.FLIGHTDATE,
                    v_old.FLIGHTNBR, v_old.FROM_AIRP, v_old.TO_AIRP, v_old.REGISTRATION,
                    'RELINKED_TO_FLIGHT_ID=' || v_source.FLIGHT_ID || '; SOURCE_ID=' || v_source.ID);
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
            || '; RECOVERED=' || v_recovered || '; REMOVED_DUP=' || v_removed_dup
            || '; SOURCE_EQUAL_DUP=' || v_source_equal_dup
            || '; SKIPPED_SOURCES=' || v_skipped_sources || '; WARNINGS=' || v_warnings
            || '; DEFERRED_PENDING=' || v_deferred_count
            || '; REMOVED_RELINK=' || v_removed_relinked
            || '; UNRESOLVED_PENDING=' || v_unresolved_pending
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
