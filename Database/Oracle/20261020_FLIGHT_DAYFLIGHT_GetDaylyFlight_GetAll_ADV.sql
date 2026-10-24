-- Them procedure tim kiem nang cao, khong thay doi GetDaylyFlight_GetAll cu.
-- Chay bang SQLcl/SQL*Plus/DBeaver Execute Script tren schema so huu package.
-- Script lay package spec/body hien tai, chen khai bao va implementation moi,
-- sau do compile va kiem tra package. Neu co loi, package spec/body duoc phuc hoi.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF

DECLARE
    c_package_name CONSTANT VARCHAR2(30) := 'FLIGHT_DAYFLIGHT';
    c_end_marker   CONSTANT VARCHAR2(80) := 'END FLIGHT_DAYFLIGHT;';
    v_spec_old     CLOB;
    v_body_old     CLOB;
    v_spec_new     CLOB;
    v_body_new     CLOB;
    v_spec_add     CLOB;
    v_body_add     CLOB;
    v_invalid      PLS_INTEGER;
    v_errors       PLS_INTEGER;

    PROCEDURE append_clob(p_dest IN OUT NOCOPY CLOB, p_value IN CLOB) IS
    BEGIN
        IF p_value IS NOT NULL THEN
            DBMS_LOB.APPEND(p_dest, p_value);
        END IF;
    END;

    FUNCTION insert_before_end(p_source CLOB, p_add CLOB) RETURN CLOB IS
        v_pos    PLS_INTEGER := 0;
        v_result CLOB;

        FUNCTION last_match(p_pattern VARCHAR2) RETURN PLS_INTEGER IS
            v_search PLS_INTEGER := 1;
            v_found  PLS_INTEGER;
            v_last   PLS_INTEGER := 0;
        BEGIN
            LOOP
                v_found := DBMS_LOB.INSTR(p_source, p_pattern, v_search);
                EXIT WHEN v_found = 0;
                v_last := v_found;
                v_search := v_found + LENGTH(p_pattern);
            END LOOP;
            RETURN v_last;
        END;
    BEGIN
        v_pos := GREATEST(
            last_match(c_end_marker),
            last_match('END;'),
            last_match('end;'),
            last_match('End;')
        );
        IF v_pos = 0 THEN
            RAISE_APPLICATION_ERROR(-20941,
                'Khong tim thay cau ket thuc package (END;) trong package DDL.');
        END IF;

        DBMS_LOB.CREATETEMPORARY(v_result, TRUE);
        IF v_pos > 1 THEN
            DBMS_LOB.COPY(v_result, p_source, v_pos - 1, 1, 1);
        END IF;
        append_clob(v_result, p_add);
        DBMS_LOB.COPY(v_result, p_source,
            DBMS_LOB.GETLENGTH(p_source) - v_pos + 1,
            DBMS_LOB.GETLENGTH(v_result) + 1, v_pos);
        RETURN v_result;
    END;

    PROCEDURE execute_ddl(p_ddl CLOB) IS
        v_cursor INTEGER;
    BEGIN
        v_cursor := DBMS_SQL.OPEN_CURSOR;
        BEGIN
            DBMS_SQL.PARSE(v_cursor, p_ddl, DBMS_SQL.NATIVE);
            DBMS_SQL.CLOSE_CURSOR(v_cursor);
        EXCEPTION
            WHEN OTHERS THEN
                IF DBMS_SQL.IS_OPEN(v_cursor) THEN
                    DBMS_SQL.CLOSE_CURSOR(v_cursor);
                END IF;
                RAISE;
        END;
    END;

    PROCEDURE get_package_source(p_type VARCHAR2, p_ddl OUT CLOB) IS
        v_lines PLS_INTEGER := 0;
    BEGIN
        DBMS_LOB.CREATETEMPORARY(p_ddl, TRUE);
        DBMS_LOB.APPEND(p_ddl, TO_CLOB('CREATE OR REPLACE ' || CHR(10)));
        FOR r IN (
            SELECT TEXT
              FROM USER_SOURCE
             WHERE NAME = c_package_name
               AND TYPE = p_type
             ORDER BY LINE
        ) LOOP
            DBMS_LOB.APPEND(p_ddl, TO_CLOB(r.TEXT));
            v_lines := v_lines + 1;
        END LOOP;
        IF v_lines = 0 THEN
            RAISE_APPLICATION_ERROR(-20945,
                'Khong doc duoc source ' || p_type || ' cua ' || c_package_name);
        END IF;
    END;
BEGIN
    -- USER_SOURCE tach rieng PACKAGE va PACKAGE BODY. GET_DDL trong mot so
    -- moi truong tra DDL gom ca hai, khong an toan de chen procedure vao spec.
    get_package_source('PACKAGE', v_spec_old);
    get_package_source('PACKAGE BODY', v_body_old);

    IF DBMS_LOB.INSTR(UPPER(v_spec_old), 'GETDAYLYFLIGHT_GETALL_ADV') > 0
       OR DBMS_LOB.INSTR(UPPER(v_body_old), 'GETDAYLYFLIGHT_GETALL_ADV') > 0 THEN
        RAISE_APPLICATION_ERROR(-20942,
            'GetDaylyFlight_GetAll_ADV da ton tai; dung script de tranh chen trung.');
    END IF;

    v_spec_add := TO_CLOB(CHR(10) ||
        '    PROCEDURE GetDaylyFlight_GetAll_ADV(' || CHR(10) ||
        '        P_STARTDATE IN DATE, P_FINISHDATE IN DATE,' || CHR(10) ||
        '        P_PERMNBR IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_LETTER_TYPE IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_REGISTRATION IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_FLIGHTNBR IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_FROM_AIRP IN VARCHAR2 DEFAULT NULL, P_TO_AIRP IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_ETD IN VARCHAR2 DEFAULT NULL, P_ETA IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_ATD IN VARCHAR2 DEFAULT NULL, P_ATA IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_ROUTE IN VARCHAR2 DEFAULT NULL, P_ROUTE_TT IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_CRAFT_T IN VARCHAR2 DEFAULT NULL, P_CRAFT_P IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_PURPOSE IN VARCHAR2 DEFAULT NULL, P_REMARK IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_PERMTYPE IN VARCHAR2 DEFAULT NULL, P_FLIGHT_TYPE IN VARCHAR2 DEFAULT NULL,' || CHR(10) ||
        '        P_STT IN NUMBER DEFAULT NULL, P_ROWSTART IN NUMBER DEFAULT 1,' || CHR(10) ||
        '        P_ROWFINISH IN NUMBER DEFAULT 50, P_OUT_CURSOR OUT T_CURSOR);' || CHR(10));

    v_body_add := TO_CLOB(CHR(10) || q'~
    PROCEDURE GetDaylyFlight_GetAll_ADV(
        P_STARTDATE IN DATE, P_FINISHDATE IN DATE,
        P_PERMNBR IN VARCHAR2,
        P_LETTER_TYPE IN VARCHAR2,
        P_REGISTRATION IN VARCHAR2,
        P_FLIGHTNBR IN VARCHAR2,
        P_FROM_AIRP IN VARCHAR2, P_TO_AIRP IN VARCHAR2,
        P_ETD IN VARCHAR2, P_ETA IN VARCHAR2,
        P_ATD IN VARCHAR2, P_ATA IN VARCHAR2,
        P_ROUTE IN VARCHAR2, P_ROUTE_TT IN VARCHAR2,
        P_CRAFT_T IN VARCHAR2, P_CRAFT_P IN VARCHAR2,
        P_PURPOSE IN VARCHAR2, P_REMARK IN VARCHAR2,
        P_PERMTYPE IN VARCHAR2, P_FLIGHT_TYPE IN VARCHAR2,
        P_STT IN NUMBER, P_ROWSTART IN NUMBER,
        P_ROWFINISH IN NUMBER, P_OUT_CURSOR OUT T_CURSOR) IS
    BEGIN
        IF P_STARTDATE IS NULL OR P_FINISHDATE IS NULL
           OR TRUNC(P_STARTDATE) > TRUNC(P_FINISHDATE) THEN
            RAISE_APPLICATION_ERROR(-20943, 'Ngay bat dau/ket thuc khong hop le.');
        END IF;

        OPEN P_OUT_CURSOR FOR
            SELECT *
              FROM (
                    SELECT q.*,
                           ROW_NUMBER() OVER (ORDER BY q.DATEUPDATE DESC NULLS LAST,
                                                        q.FLIGHT_ID DESC) AS RNUM
                      FROM (
                            SELECT a.*,
                                   c.MA AS CRAFT_T,
                                   (SELECT tf.VIA
                                      FROM T_DAY_FLIGHTS tf
                                     WHERE tf.FLIGHT_ID = a.FLIGHT_ID) AS VIAGOC,
                                   COUNT(*) OVER () AS SUMRECORD
                              FROM T_DAY_FLIGHTS_GOINGON a
                              LEFT JOIN M_CRAFT_TYPE c ON c.CRAFT_ID = a.CRAFT_ID
                             WHERE a.FLIGHTDATE >= TRUNC(P_STARTDATE)
                               AND a.FLIGHTDATE < TRUNC(P_FINISHDATE) + 1
                               AND (TRIM(P_PERMNBR) IS NULL OR UPPER(a.PERMNBR) LIKE '%' || UPPER(TRIM(P_PERMNBR)) || '%')
                               AND (TRIM(P_LETTER_TYPE) IS NULL OR UPPER(a.LETTER_TYPE) LIKE '%' || UPPER(TRIM(P_LETTER_TYPE)) || '%')
                               AND (TRIM(P_REGISTRATION) IS NULL OR UPPER(a.REGISTRATION) LIKE '%' || UPPER(TRIM(P_REGISTRATION)) || '%')
                               AND (TRIM(P_FLIGHTNBR) IS NULL OR UPPER(a.FLIGHTNBR) LIKE '%' || UPPER(TRIM(P_FLIGHTNBR)) || '%')
                               AND (TRIM(P_FROM_AIRP) IS NULL OR UPPER(TRIM(a.FROM_AIRP)) LIKE '%' || UPPER(TRIM(P_FROM_AIRP)) || '%')
                               AND (TRIM(P_TO_AIRP) IS NULL OR UPPER(TRIM(a.TO_AIRP)) LIKE '%' || UPPER(TRIM(P_TO_AIRP)) || '%')
                               AND (TRIM(P_ETD) IS NULL
                                    OR (REGEXP_LIKE(TRIM(P_ETD), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND ((SUBSTR(TRIM(P_ETD), 1, 4) <= SUBSTR(TRIM(P_ETD), -4)
                                              AND TRIM(a.ETD) BETWEEN SUBSTR(TRIM(P_ETD), 1, 4) AND SUBSTR(TRIM(P_ETD), -4))
                                             OR (SUBSTR(TRIM(P_ETD), 1, 4) > SUBSTR(TRIM(P_ETD), -4)
                                                 AND (TRIM(a.ETD) >= SUBSTR(TRIM(P_ETD), 1, 4)
                                                      OR TRIM(a.ETD) <= SUBSTR(TRIM(P_ETD), -4)))))
                                    OR (NOT REGEXP_LIKE(TRIM(P_ETD), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND UPPER(a.ETD) LIKE '%' || UPPER(TRIM(P_ETD)) || '%'))
                               AND (TRIM(P_ETA) IS NULL
                                    OR (REGEXP_LIKE(TRIM(P_ETA), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND ((SUBSTR(TRIM(P_ETA), 1, 4) <= SUBSTR(TRIM(P_ETA), -4)
                                              AND TRIM(a.ETA) BETWEEN SUBSTR(TRIM(P_ETA), 1, 4) AND SUBSTR(TRIM(P_ETA), -4))
                                             OR (SUBSTR(TRIM(P_ETA), 1, 4) > SUBSTR(TRIM(P_ETA), -4)
                                                 AND (TRIM(a.ETA) >= SUBSTR(TRIM(P_ETA), 1, 4)
                                                      OR TRIM(a.ETA) <= SUBSTR(TRIM(P_ETA), -4)))))
                                    OR (NOT REGEXP_LIKE(TRIM(P_ETA), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND UPPER(a.ETA) LIKE '%' || UPPER(TRIM(P_ETA)) || '%'))
                               AND (TRIM(P_ATD) IS NULL
                                    OR (REGEXP_LIKE(TRIM(P_ATD), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND ((SUBSTR(TRIM(P_ATD), 1, 4) <= SUBSTR(TRIM(P_ATD), -4)
                                              AND TRIM(a.ATD) BETWEEN SUBSTR(TRIM(P_ATD), 1, 4) AND SUBSTR(TRIM(P_ATD), -4))
                                             OR (SUBSTR(TRIM(P_ATD), 1, 4) > SUBSTR(TRIM(P_ATD), -4)
                                                 AND (TRIM(a.ATD) >= SUBSTR(TRIM(P_ATD), 1, 4)
                                                      OR TRIM(a.ATD) <= SUBSTR(TRIM(P_ATD), -4)))))
                                    OR (NOT REGEXP_LIKE(TRIM(P_ATD), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND UPPER(a.ATD) LIKE '%' || UPPER(TRIM(P_ATD)) || '%'))
                               AND (TRIM(P_ATA) IS NULL
                                    OR (REGEXP_LIKE(TRIM(P_ATA), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND ((SUBSTR(TRIM(P_ATA), 1, 4) <= SUBSTR(TRIM(P_ATA), -4)
                                              AND TRIM(a.ATA) BETWEEN SUBSTR(TRIM(P_ATA), 1, 4) AND SUBSTR(TRIM(P_ATA), -4))
                                             OR (SUBSTR(TRIM(P_ATA), 1, 4) > SUBSTR(TRIM(P_ATA), -4)
                                                 AND (TRIM(a.ATA) >= SUBSTR(TRIM(P_ATA), 1, 4)
                                                      OR TRIM(a.ATA) <= SUBSTR(TRIM(P_ATA), -4)))))
                                    OR (NOT REGEXP_LIKE(TRIM(P_ATA), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND UPPER(a.ATA) LIKE '%' || UPPER(TRIM(P_ATA)) || '%'))
                               AND (TRIM(P_ROUTE) IS NULL OR UPPER(a.ROUTE) LIKE '%' || UPPER(TRIM(P_ROUTE)) || '%')
                               AND (TRIM(P_ROUTE_TT) IS NULL OR UPPER(a.ROUTE_TT) LIKE '%' || UPPER(TRIM(P_ROUTE_TT)) || '%')
                               AND (TRIM(P_CRAFT_T) IS NULL OR UPPER(c.MA) LIKE '%' || UPPER(TRIM(P_CRAFT_T)) || '%')
                               AND (TRIM(P_CRAFT_P) IS NULL OR UPPER(a.CRAFT_TYPE) LIKE '%' || UPPER(TRIM(P_CRAFT_P)) || '%')
                               AND (TRIM(P_PURPOSE) IS NULL OR UPPER(a.PURPOSE) LIKE '%' || UPPER(TRIM(P_PURPOSE)) || '%')
                               AND (TRIM(P_REMARK) IS NULL OR UPPER(a.REMARK) LIKE '%' || UPPER(TRIM(P_REMARK)) || '%')
                               AND (TRIM(P_PERMTYPE) IS NULL OR UPPER(a.PERMTYPE) = UPPER(TRIM(P_PERMTYPE)))
                               AND (P_STT IS NULL OR P_STT NOT IN (0, 1) OR a.MOVEFINISH = P_STT)
                               AND (UPPER(TRIM(P_FLIGHT_TYPE)) IS NULL
                                    OR UPPER(TRIM(P_FLIGHT_TYPE)) NOT IN ('QN', 'QT')
                                    OR (UPPER(TRIM(P_FLIGHT_TYPE)) = 'QN'
                                        AND UPPER(a.OPER_ID) IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ','VAG','VNC','VNB','VNA'))
                                    OR (UPPER(TRIM(P_FLIGHT_TYPE)) = 'QT'
                                        AND UPPER(a.OPER_ID) NOT IN ('BAV','HVN','VJC','PIC','VFC','HAI','SPQ','VAG','VNC','VNB','VNA')))
                           ) q
                   ) page_rows
             WHERE page_rows.RNUM BETWEEN NVL(P_ROWSTART, 1) AND NVL(P_ROWFINISH, 50)
             ORDER BY page_rows.RNUM;
    END GetDaylyFlight_GetAll_ADV;
~' || CHR(10));

    v_spec_new := insert_before_end(v_spec_old, v_spec_add);
    v_body_new := insert_before_end(v_body_old, v_body_add);

    BEGIN
        execute_ddl(v_spec_new);
        execute_ddl(v_body_new);

        SELECT COUNT(*) INTO v_invalid
          FROM USER_OBJECTS
         WHERE OBJECT_NAME = c_package_name
           AND OBJECT_TYPE IN ('PACKAGE', 'PACKAGE BODY')
           AND STATUS <> 'VALID';
        SELECT COUNT(*) INTO v_errors
          FROM USER_ERRORS
         WHERE NAME = c_package_name;

        IF v_invalid > 0 OR v_errors > 0 THEN
            RAISE_APPLICATION_ERROR(-20944,
                'Compile package loi; invalid=' || v_invalid || ', errors=' || v_errors);
        END IF;
        DBMS_OUTPUT.PUT_LINE('OK: FLIGHT_DAYFLIGHT.GetDaylyFlight_GetAll_ADV da duoc them va compile VALID.');
    EXCEPTION
        WHEN OTHERS THEN
            BEGIN
                execute_ddl(v_spec_old);
                execute_ddl(v_body_old);
            EXCEPTION
                WHEN OTHERS THEN
                    DBMS_OUTPUT.PUT_LINE('CANH BAO: khong the tu phuc hoi package cu: ' || SQLERRM);
            END;
            RAISE;
    END;
END;
/

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
  FROM USER_OBJECTS
 WHERE OBJECT_NAME = 'FLIGHT_DAYFLIGHT'
 ORDER BY OBJECT_TYPE;

SELECT NAME, TYPE, LINE, POSITION, TEXT
  FROM USER_ERRORS
 WHERE NAME = 'FLIGHT_DAYFLIGHT'
 ORDER BY SEQUENCE;

SELECT OBJECT_NAME, PROCEDURE_NAME, OBJECT_TYPE
  FROM USER_PROCEDURES
 WHERE OBJECT_NAME = 'FLIGHT_DAYFLIGHT'
   AND PROCEDURE_NAME = 'GETDAYLYFLIGHT_GETALL_ADV';
