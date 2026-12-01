-- BODY rieng: thay DUY NHAT GET_FINISHED_FLIGHTS trong BODY ATFM.FINISHED_STATUS_PKG.
-- Giu nguyen SPEC/chu ky tham so, cac procedure khac va helper PARSE_DATE dang co.
-- Khong chay file nay nhu CREATE PROCEDURE/CREATE PACKAGE BODY doc lap.
-- Co so: GET_FINISHED_FLIGHTS trong 20260728_T_FINISHED_FLIGHTS_isaccepted.sql.
-- Neu may chu co filter tuy chinh khac, doi chieu/merge truoc khi thay the.
-- Them 2 cot cuoi: DELETE_ROW_ID, DELETE_ROW_VERSION; TYPE T_CURSOR o SPEC khong doi.
-- SHA256 typed-column + ROWID khop DeleteFinishedAcceptedByRowid voi schema 32 cot da kiem tra.
-- Schema/order/type khac manifest: version=NULL, khong fallback xoa bang FLIGHT_ID.
-- Snapshot cho P_ISACCEPTED IN (0,1), PAGESIZE<100000; Export van version=NULL.
-- Khong DML, COMMIT hay thay du lieu.
    PROCEDURE GET_FINISHED_FLIGHTS
    (
        PERMNBR         IN VARCHAR2 DEFAULT NULL,
        REGISTRATION    IN VARCHAR2 DEFAULT NULL,
        FROM_AIRP       IN VARCHAR2 DEFAULT NULL,
        TO_AIRP         IN VARCHAR2 DEFAULT NULL,
        PURPOSE         IN VARCHAR2 DEFAULT NULL,
        VALIDHOURS      IN NUMBER DEFAULT NULL,
        OPER_ID         IN VARCHAR2 DEFAULT NULL,
        PERMTYPE        IN VARCHAR2 DEFAULT NULL,
        FLIGHT_TYPE     IN VARCHAR2 DEFAULT NULL,
        CRAFT_TYPE      IN VARCHAR2 DEFAULT NULL,
        CRAFT_ID        IN NUMBER DEFAULT NULL,
        REAL_CRAFT_TYPE IN VARCHAR2 DEFAULT NULL,
        FLIGHTNBR       IN VARCHAR2 DEFAULT NULL,
        VIA             IN VARCHAR2 DEFAULT NULL,
        FPL_VIA         IN VARCHAR2 DEFAULT NULL,
        REMARK          IN VARCHAR2 DEFAULT NULL,
        ETA             IN VARCHAR2 DEFAULT NULL,
        ETD             IN VARCHAR2 DEFAULT NULL,
        ATA             IN VARCHAR2 DEFAULT NULL,
        ATD             IN VARCHAR2 DEFAULT NULL,
        STARTDATE       IN VARCHAR2,
        FINISHDATE      IN VARCHAR2,
        KHUNGGIO1       IN VARCHAR2 DEFAULT '0000',
        KHUNGGIO2       IN VARCHAR2 DEFAULT '2359',
        WHECONDITION    IN VARCHAR2 DEFAULT NULL,
        CAT_HA          IN NUMBER DEFAULT 0,
        TYPEOPER        IN NUMBER DEFAULT 0,
        TYPEFLIGHT      IN NUMBER DEFAULT 0,
        FIR             IN VARCHAR2 DEFAULT '0',
        SANBAYDI        IN VARCHAR2 DEFAULT NULL,
        SANBAYDEN       IN VARCHAR2 DEFAULT NULL,
        P_ISACCEPTED    IN NUMBER DEFAULT 0,
        PAGESIZE        IN NUMBER DEFAULT 100,
        PAGEINDEX       IN NUMBER DEFAULT 0,
        OUT_CURSOR      OUT T_CURSOR
    )
    IS
        v_start_date  DATE;
        v_finish_date DATE;
        v_filter_date DATE;
        v_permnbr         VARCHAR2(4000);
        v_registration    VARCHAR2(4000);
        v_from_airp       VARCHAR2(4000);
        v_to_airp         VARCHAR2(4000);
        v_purpose         VARCHAR2(4000);
        v_oper_id         VARCHAR2(4000);
        v_oper_id_list    VARCHAR2(4000);
        v_from_airp_list  VARCHAR2(4000);
        v_to_airp_list    VARCHAR2(4000);
        v_via_list        VARCHAR2(4000);
        v_purpose_list    VARCHAR2(4000);
        v_permtype        VARCHAR2(4000);
        v_flight_type     VARCHAR2(4000);
        v_craft_type      VARCHAR2(4000);
        v_real_craft_type VARCHAR2(4000);
        v_flight_nbr      VARCHAR2(4000);
        v_via             VARCHAR2(4000);
        v_fpl_via         VARCHAR2(4000);
        v_remark          VARCHAR2(4000);
        v_eta             VARCHAR2(4000);
        v_etd             VARCHAR2(4000);
        v_ata             VARCHAR2(4000);
        v_atd             VARCHAR2(4000);
        v_khunggio1       VARCHAR2(4000);
        v_khunggio2       VARCHAR2(4000);
        v_fir             VARCHAR2(4000);
        v_sanbaydi        VARCHAR2(4000);
        v_sanbayden       VARCHAR2(4000);
        v_validhours      NUMBER;
        v_craft_id        NUMBER;
        v_cat_ha          NUMBER;
        v_typeoper        NUMBER;
        v_typeflight      NUMBER;
        v_isaccepted      NUMBER;
        v_pagesize_input  NUMBER;
        v_pageindex_input NUMBER;
        v_first_row   PLS_INTEGER;
        v_last_row    PLS_INTEGER;
        v_page_size   PLS_INTEGER;
        v_page_index  PLS_INTEGER;
        -- BEGIN delete snapshot schema guard (read-only).
        v_delete_token_ready NUMBER := 0;
        v_delete_schema VARCHAR2(4000);
        c_delete_schema CONSTANT VARCHAR2(4000) := 'FLIGHT_ID:NUMBER|FLIGHT_PK:NUMBER|PERM_ID:NUMBER|PERMNBR:VARCHAR2|OPER_ID:VARCHAR2|PERMTYPE:VARCHAR2|FLIGHT_TYPE:VARCHAR2|PURPOSE:VARCHAR2|CRAFT_ID:NUMBER|MTOW:NUMBER|VALIDHOURS:NUMBER|DATE_OLD:DATE|FLIGHTDATE:DATE|FLIGHTNBR:VARCHAR2|REGISTRATION:VARCHAR2|FROM_AIRP:VARCHAR2|TO_AIRP:VARCHAR2|ETD:VARCHAR2|ETA:VARCHAR2|ATD:VARCHAR2|ATA:VARCHAR2|VIA:VARCHAR2|LASTUSER:VARCHAR2|LASTMODIFY:DATE|CRAFT_TYPE:VARCHAR2|REMARK:VARCHAR2|FPL_VIA:VARCHAR2|STT:NUMBER|REAL_CRAFT_TYPE:VARCHAR2|CHECKED_ROUTE:NUMBER|ISMESSAGEBIND:NUMBER|ISACCEPTED:NUMBER';
        -- END delete snapshot schema guard.
    BEGIN
        v_start_date := PARSE_DATE(STARTDATE);
        v_finish_date := PARSE_DATE(FINISHDATE);

        IF v_finish_date < v_start_date THEN
            RAISE_APPLICATION_ERROR(
                -20002,
                'FINISHDATE must be greater than or equal to STARTDATE'
            );
        END IF;

        IF TRIM(WHECONDITION) IS NOT NULL THEN
            v_filter_date := PARSE_DATE(WHECONDITION);
        END IF;

        -- Tat ca tham so loc dung bien v_ de tranh trung ten cot trong SQL.
        v_permnbr := NULLIF(UPPER(TRIM(PERMNBR)), '');
        v_registration := NULLIF(UPPER(TRIM(REGISTRATION)), '');
        v_from_airp := NULLIF(UPPER(TRIM(FROM_AIRP)), '');
        v_to_airp := NULLIF(UPPER(TRIM(TO_AIRP)), '');
        v_purpose := NULLIF(UPPER(TRIM(PURPOSE)), '');
        v_oper_id := NULLIF(UPPER(TRIM(OPER_ID)), '');
        -- OPER_ID = |HVN|VJC| thi tim exact-match bat ky OPER trong danh sach.
        IF SUBSTR(v_oper_id, 1, 1) = '|' THEN
            v_oper_id_list := TRIM(BOTH '|' FROM v_oper_id);
        END IF;
        v_from_airp_list := NULL;
        IF SUBSTR(v_from_airp, 1, 1) = '|' THEN
            v_from_airp_list := TRIM(BOTH '|' FROM v_from_airp);
            v_from_airp := NULL;
        END IF;
        v_to_airp_list := NULL;
        IF SUBSTR(v_to_airp, 1, 1) = '|' THEN
            v_to_airp_list := TRIM(BOTH '|' FROM v_to_airp);
            v_to_airp := NULL;
        END IF;
        v_purpose_list := NULL;
        IF SUBSTR(v_purpose, 1, 1) = '|' THEN
            v_purpose_list := TRIM(BOTH '|' FROM v_purpose);
            v_purpose := NULL;
        END IF;
        v_permtype := NULLIF(UPPER(TRIM(PERMTYPE)), '');
        v_flight_type := NULLIF(UPPER(TRIM(FLIGHT_TYPE)), '');
        v_craft_type := NULLIF(UPPER(TRIM(CRAFT_TYPE)), '');
        v_real_craft_type := NULLIF(UPPER(TRIM(REAL_CRAFT_TYPE)), '');
        v_flight_nbr := NULLIF(UPPER(TRIM(FLIGHTNBR)), '');
        v_via := NULLIF(UPPER(TRIM(VIA)), '');
        v_via_list := NULL;
        IF SUBSTR(v_via, 1, 1) = '|' THEN
            v_via_list := TRIM(BOTH '|' FROM v_via);
            v_via := NULL;
        END IF;
        v_fpl_via := NULLIF(UPPER(TRIM(FPL_VIA)), '');
        v_remark := NULLIF(UPPER(TRIM(REMARK)), '');
        v_eta := NULLIF(UPPER(TRIM(ETA)), '');
        v_etd := NULLIF(UPPER(TRIM(ETD)), '');
        v_ata := NULLIF(UPPER(TRIM(ATA)), '');
        v_atd := NULLIF(UPPER(TRIM(ATD)), '');
        v_khunggio1 := NVL(TRIM(KHUNGGIO1), '0000');
        v_khunggio2 := NVL(TRIM(KHUNGGIO2), '2359');
        v_fir := NVL(TRIM(FIR), '0');
        v_sanbaydi := NULLIF(UPPER(TRIM(SANBAYDI)), '');
        v_sanbayden := NULLIF(UPPER(TRIM(SANBAYDEN)), '');
        v_validhours := VALIDHOURS;
        v_craft_id := CRAFT_ID;
        v_cat_ha := NVL(CAT_HA, 0);
        v_typeoper := NVL(TYPEOPER, 0);
        v_typeflight := NVL(TYPEFLIGHT, 0);
        v_isaccepted := NVL(P_ISACCEPTED, 0);
        v_pagesize_input := PAGESIZE;
        v_pageindex_input := PAGEINDEX;

        v_page_size := GREATEST(NVL(v_pagesize_input, 100), 1);
        v_page_index := GREATEST(NVL(v_pageindex_input, 0), 0);
        v_first_row := (v_page_size * v_page_index) + 1;
        v_last_row := v_page_size * (v_page_index + 1);

        -- BEGIN delete snapshot preflight.
        -- Hash pending/accepted pages, never the existing 100000-row Export request.
        IF NVL(P_ISACCEPTED,0) IN (0,1) AND NVL(PAGESIZE,100)<100000 THEN
            BEGIN
                SELECT LISTAGG(COLUMN_NAME || ':' || DATA_TYPE,'|') WITHIN GROUP (ORDER BY COLUMN_ID)
                INTO v_delete_schema
                FROM USER_TAB_COLUMNS
                WHERE TABLE_NAME='T_FINISHED_FLIGHTS' AND COLUMN_ID IS NOT NULL;
                IF v_delete_schema=c_delete_schema THEN v_delete_token_ready := 1; END IF;
            EXCEPTION WHEN OTHERS THEN
                -- Schema mismatch/metadata error: listing still works, destructive actions stay disabled.
                v_delete_token_ready := 0;
            END;
        END IF;
        -- END delete snapshot preflight.

        OPEN OUT_CURSOR FOR
            SELECT page_data.*,
                   /* FAA_DELETE_TOKEN_BEGIN */
                   CASE WHEN v_delete_token_ready=1 THEN
                       RAWTOHEX(STANDARD_HASH(
                           page_data.DELETE_ROW_ID
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."FLIGHT_ID",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."FLIGHT_PK",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."PERM_ID",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."PERMNBR",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."OPER_ID",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."PERMTYPE",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."FLIGHT_TYPE",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."PURPOSE",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."CRAFT_ID",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."MTOW",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."VALIDHOURS",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."DATE_OLD",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."FLIGHTDATE",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."FLIGHTNBR",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."REGISTRATION",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."FROM_AIRP",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."TO_AIRP",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."ETD",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."ETA",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."ATD",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."ATA",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."VIA",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."LASTUSER",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."LASTMODIFY",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."CRAFT_TYPE",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."REMARK",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."FPL_VIA",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."STT",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."REAL_CRAFT_TYPE",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."CHECKED_ROUTE",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."ISMESSAGEBIND",'SHA256')),'~')
                           ||'|'||NVL(RAWTOHEX(STANDARD_HASH(page_data."ISACCEPTED",'SHA256')),'~')
                       ,'SHA256'))
                   ELSE CAST(NULL AS VARCHAR2(64)) END
                   /* FAA_DELETE_TOKEN_END */ AS DELETE_ROW_VERSION
              FROM
              (
                  SELECT
                      COUNT(*) OVER () AS SUMRECORD,
                      ROW_NUMBER() OVER
                      (
                          ORDER BY
                              t.FLIGHTNBR,
                              t.FROM_AIRP,
                              t.TO_AIRP,
                              t.FLIGHT_ID,
                              t.ROWID
                      ) AS RNUM,
                      t.*,
                      ROWIDTOCHAR(t.ROWID) AS DELETE_ROW_ID
                    FROM T_FINISHED_FLIGHTS t
                   WHERE t.ISACCEPTED = v_isaccepted
                     AND t.FLIGHTDATE >= v_start_date
                     AND t.FLIGHTDATE < v_finish_date + 1
                     AND
                     (
                         v_filter_date IS NULL
                         OR
                         (
                             t.FLIGHTDATE >= v_filter_date
                             AND t.FLIGHTDATE < v_filter_date + 1
                         )
                     )
                     AND
                     (
                         v_permtype IS NULL
                         OR UPPER(t.PERMTYPE) = v_permtype
                     )
                     AND
                     (
                         v_purpose IS NULL
                         OR UPPER(t.PURPOSE) = v_purpose
                     )
                     AND
                     (
                         v_permnbr IS NULL
                         OR UPPER(t.PERMNBR) LIKE
                            '%' || v_permnbr || '%'
                     )
                     AND
                     (
                         v_registration IS NULL
                         OR UPPER(t.REGISTRATION) LIKE
                            '%' || v_registration || '%'
                     )
                     AND
                     (
                         v_remark IS NULL
                         OR UPPER(t.REMARK) LIKE
                            '%' || v_remark || '%'
                     )
                     AND
                     (
                         v_craft_id IS NULL
                         OR v_craft_id = 0
                         OR t.CRAFT_ID = v_craft_id
                     )
                     AND
                     (
                         v_craft_type IS NULL
                         OR UPPER(t.CRAFT_TYPE) = v_craft_type
                     )
                     AND
                     (
                         v_real_craft_type IS NULL
                         OR UPPER(t.REAL_CRAFT_TYPE) LIKE
                            '%' || v_real_craft_type || '%'
                     )
                     AND
                     (
                         v_flight_type IS NULL
                         OR UPPER(t.FLIGHT_TYPE) LIKE
                            '%' || v_flight_type || '%'
                     )
                     AND
                     (
                         v_from_airp IS NULL
                         OR UPPER(t.FROM_AIRP) LIKE
                            '%' || v_from_airp || '%'
                     )
                     AND
                     (
                         v_to_airp IS NULL
                         OR UPPER(t.TO_AIRP) LIKE
                            '%' || v_to_airp || '%'
                     )
                     AND
                     (
                         v_via IS NULL
                         OR UPPER(t.VIA) LIKE
                            '%' || v_via || '%'
                     )
                     AND
                     (
                         v_fpl_via IS NULL
                         OR UPPER(t.FPL_VIA) LIKE
                            '%' || v_fpl_via || '%'
                     )
                     AND
                     (
                         v_oper_id IS NULL
                         OR
                         (
                             v_oper_id_list IS NOT NULL
                             AND INSTR(
                                 '|' || v_oper_id_list || '|',
                                 '|' || UPPER(TRIM(t.OPER_ID)) || '|'
                             ) > 0
                         )
                         OR
                         (
                             v_oper_id_list IS NULL
                             AND UPPER(t.OPER_ID) LIKE
                                 '%' || v_oper_id || '%'
                         )
                     )
                     AND
                     (
                         v_from_airp_list IS NULL
                         OR INSTR(
                             '|' || v_from_airp_list || '|',
                             '|' || UPPER(TRIM(t.FROM_AIRP)) || '|'
                         ) > 0
                     )
                     AND
                     (
                         v_to_airp_list IS NULL
                         OR INSTR(
                             '|' || v_to_airp_list || '|',
                             '|' || UPPER(TRIM(t.TO_AIRP)) || '|'
                         ) > 0
                     )
                     AND
                     (
                         v_purpose_list IS NULL
                         OR INSTR(
                             '|' || v_purpose_list || '|',
                             '|' || UPPER(TRIM(t.PURPOSE)) || '|'
                         ) > 0
                     )
                     AND
                     (
                         v_via_list IS NULL
                         OR EXISTS
                         (
                             SELECT 1
                               FROM
                               (
                                   SELECT REGEXP_SUBSTR(
                                              v_via_list, '[^|]+', 1, LEVEL
                                          ) AS VIA_TOKEN
                                     FROM DUAL
                                  CONNECT BY LEVEL <= REGEXP_COUNT(v_via_list, '\|') + 1
                               ) via_tokens
                              WHERE via_tokens.VIA_TOKEN IS NOT NULL
                                AND UPPER(t.VIA) LIKE '%' || via_tokens.VIA_TOKEN || '%'
                         )
                     )
                     AND
                     (
                         v_validhours IS NULL
                         OR v_validhours = 0
                         OR t.VALIDHOURS = v_validhours
                     )
                     AND
                     (
                         v_flight_nbr IS NULL
                         OR UPPER(TRIM(t.FLIGHTNBR)) LIKE
                            '%' || v_flight_nbr || '%'
                     )
                     AND
                     (
                         v_etd IS NULL
                         OR UPPER(t.ETD) LIKE
                            '%' || v_etd || '%'
                     )
                     AND
                     (
                         v_eta IS NULL
                         OR UPPER(t.ETA) LIKE
                            '%' || v_eta || '%'
                     )
                     AND
                     (
                         v_atd IS NULL
                         OR UPPER(t.ATD) LIKE
                            '%' || v_atd || '%'
                     )
                     AND
                     (
                         v_ata IS NULL
                         OR UPPER(t.ATA) LIKE
                            '%' || v_ata || '%'
                     )
                     AND
                     (
                         v_typeoper = 0
                         OR EXISTS
                         (
                             SELECT 1
                               FROM M_OPER op
                              WHERE op.OPER_ICAO = t.OPER_ID
                                AND
                                (
                                    (v_typeoper = 1 AND op.IS_DOMESTIC = 1)
                                    OR
                                    (v_typeoper = 2 AND op.IS_DOMESTIC = 0)
                                )
                         )
                     )
                     AND
                     (
                         v_typeflight = 0
                         OR
                         (
                             v_typeflight = 1
                             AND t.FROM_AIRP LIKE 'VV%'
                             AND t.TO_AIRP LIKE 'VV%'
                         )
                         OR
                         (
                             v_typeflight = 2
                             AND
                             (
                                 t.FROM_AIRP NOT LIKE 'VV%'
                                 OR t.TO_AIRP NOT LIKE 'VV%'
                             )
                         )
                     )
                     AND
                     (
                         v_fir = '0'
                         OR
                         (
                             v_fir = '1'
                             AND
                             (
                                 (
                                     t.FROM_AIRP IN
                                     (
                                         'VVNB', 'VVDH', 'VVTX', 'VVCB',
                                         'VVVD', 'VVVH', 'VVDB'
                                     )
                                     AND t.ATD IS NOT NULL
                                 )
                                 OR
                                 (
                                     t.TO_AIRP IN
                                     (
                                         'VVNB', 'VVDH', 'VVTX', 'VVCB',
                                         'VVVD', 'VVVH', 'VVDB'
                                     )
                                     AND t.ATA IS NOT NULL
                                 )
                             )
                         )
                         OR
                         (
                             v_fir = '2'
                             AND
                             (
                                 (
                                     t.FROM_AIRP IN
                                     (
                                         'VVTS', 'VVCR', 'VVDN', 'VVPB',
                                         'VVCL', 'VVPC', 'VVRG', 'VVDL',
                                         'VVTH', 'VVCS', 'VVBM', 'VVCT',
                                         'VVCM', 'VVPQ', 'VVPK'
                                     )
                                     AND t.ATD IS NOT NULL
                                 )
                                 OR
                                 (
                                     t.TO_AIRP IN
                                     (
                                         'VVTS', 'VVCR', 'VVDN', 'VVPB',
                                         'VVCL', 'VVPC', 'VVRG', 'VVDL',
                                         'VVTH', 'VVCS', 'VVBM', 'VVCT',
                                         'VVCM', 'VVPQ', 'VVPK'
                                     )
                                     AND t.ATA IS NOT NULL
                                 )
                             )
                         )
                     )
                     AND
                     (
                         (
                             v_sanbaydi IS NULL
                             AND v_sanbayden IS NULL
                         )
                         OR
                         (
                             v_sanbaydi IS NOT NULL
                             AND UPPER(t.FROM_AIRP) LIKE
                                 '%' || v_sanbaydi || '%'
                         )
                         OR
                         (
                             v_sanbayden IS NOT NULL
                             AND UPPER(t.TO_AIRP) LIKE
                                 '%' || v_sanbayden || '%'
                         )
                     )
                     AND
                     (
                         v_cat_ha = 0
                         OR
                         (
                             v_cat_ha = 1
                             AND SUBSTR(TRIM(t.ETD), 1, 4)
                                 BETWEEN v_khunggio1 AND v_khunggio2
                         )
                         OR
                         (
                             v_cat_ha = 2
                             AND SUBSTR(TRIM(t.ETA), 1, 4)
                                 BETWEEN v_khunggio1 AND v_khunggio2
                         )
                         OR
                         (
                             v_cat_ha = 3
                             AND SUBSTR(TRIM(t.ATD), 1, 4)
                                 BETWEEN v_khunggio1 AND v_khunggio2
                         )
                         OR
                         (
                             v_cat_ha = 4
                             AND SUBSTR(TRIM(t.ATA), 1, 4)
                                 BETWEEN v_khunggio1 AND v_khunggio2
                         )
                     )
              ) page_data
             WHERE page_data.RNUM BETWEEN v_first_row AND v_last_row
             ORDER BY page_data.RNUM;
    END GET_FINISHED_FLIGHTS;
