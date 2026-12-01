-- Export điện văn kế hoạch bay quân sự theo định dạng KHB QS.
-- Run as schema ATFM in DBeaver: Execute SQL Script (Alt+X).
-- The procedure replaces only unsent QS MESSAGE records in the selected date range.

CREATE OR REPLACE PACKAGE QS_MESSAGE_PKG AS
    TYPE T_CURSOR IS REF CURSOR;

    PROCEDURE GET_QS_MESSAGES
    (
        p_Date       IN VARCHAR2,
        p_Out_Cursor OUT T_CURSOR
    );

    PROCEDURE GET_QS_MESSAGE_DETAIL
    (
        p_Date       IN VARCHAR2,
        p_Id         IN VARCHAR2,
        p_Out_Cursor OUT T_CURSOR
    );

    PROCEDURE MARK_QS_MESSAGE_SENT
    (
        p_Id         IN VARCHAR2,
        p_Date       IN VARCHAR2,
        p_ReturnCode OUT NUMBER
    );

    PROCEDURE EXPORT_QS_PLAN_MESSAGE
    (
        p_StartDate  IN VARCHAR2,
        p_FinishDate IN VARCHAR2,
        p_FlightIds  IN VARCHAR2,
        p_User       IN VARCHAR2 DEFAULT NULL,
        p_ReturnCode OUT NUMBER
    );
END QS_MESSAGE_PKG;
/

CREATE OR REPLACE PACKAGE BODY QS_MESSAGE_PKG AS
    FUNCTION PARSE_DATE(p_value IN VARCHAR2) RETURN DATE IS
    BEGIN
        RETURN TO_DATE(TRIM(p_value), 'FXDD-MM-YYYY');
    EXCEPTION
        WHEN OTHERS THEN
            BEGIN
                RETURN TO_DATE(TRIM(p_value), 'FXDD/MM/YYYY');
            EXCEPTION
                WHEN OTHERS THEN
                    RETURN TO_DATE(TRIM(p_value), 'FXYYYY/MM/DD');
            END;
    END PARSE_DATE;

    PROCEDURE WRITE_ERROR(p_action IN VARCHAR2) IS
    BEGIN
        PROCESS_PKG.ADD_ERROR_LOG(
            p_action,
            SQLCODE,
            SUBSTR(
                SQLERRM || CHR(10) || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE,
                1,
                200
            )
        );
    EXCEPTION
        WHEN OTHERS THEN
            NULL;
    END WRITE_ERROR;

    FUNCTION CLEAN_SINGLE_LINE
    (
        p_value      IN VARCHAR2,
        p_max_length IN PLS_INTEGER
    ) RETURN VARCHAR2 IS
    BEGIN
        RETURN SUBSTR(
            REPLACE(REPLACE(NVL(TRIM(p_value), ''), CHR(13), ' '), CHR(10), ' '),
            1,
            p_max_length
        );
    END CLEAN_SINGLE_LINE;

    FUNCTION OPER_GROUP(p_oper IN VARCHAR2) RETURN VARCHAR2 IS
        v_oper VARCHAR2(50) := UPPER(TRIM(p_oper));
    BEGIN
        -- QSU is displayed under the conventional QS heading.
        IF v_oper IN ('QS', 'QSU') THEN
            RETURN 'QS';
        END IF;
        RETURN NVL(v_oper, 'KHAC');
    END OPER_GROUP;

    FUNCTION FORMAT_TO(p_to_airp IN VARCHAR2) RETURN VARCHAR2 IS
        v_to VARCHAR2(32767) := TRIM(REPLACE(NVL(p_to_airp, ''), CHR(13), ''));
    BEGIN
        IF v_to IS NULL THEN
            RETURN NULL;
        END IF;

        -- Multi-line coordinates are kept as entered; a normal single route
        -- is displayed as the indented continuation line below the flight.
        IF INSTR(v_to, CHR(10)) > 0 THEN
            RETURN CHR(10) || v_to;
        END IF;
        RETURN CHR(10) || '        ' || v_to;
    END FORMAT_TO;

    PROCEDURE GET_QS_MESSAGES
    (
        p_Date       IN VARCHAR2,
        p_Out_Cursor OUT T_CURSOR
    )
    IS
        v_flight_date DATE;
    BEGIN
        v_flight_date := PARSE_DATE(p_Date);
        OPEN p_Out_Cursor FOR
            SELECT ID,
                   PART_NO,
                   MESS_TYPE,
                   CASE STATUS WHEN 1 THEN 'Red' ELSE '#000' END AS STATUS
              FROM T_PLAN_MESSAGE
             WHERE TRUNC(FLIGHTDATE) = v_flight_date
               AND MESS_TYPE = 'QS MESSAGE'
             ORDER BY PART_NO, ID;
    END GET_QS_MESSAGES;

    PROCEDURE GET_QS_MESSAGE_DETAIL
    (
        p_Date       IN VARCHAR2,
        p_Id         IN VARCHAR2,
        p_Out_Cursor OUT T_CURSOR
    )
    IS
        v_flight_date DATE;
    BEGIN
        v_flight_date := PARSE_DATE(p_Date);
        OPEN p_Out_Cursor FOR
            SELECT CONTENT
              FROM T_PLAN_MESSAGE
             WHERE TRUNC(FLIGHTDATE) = v_flight_date
               AND ID = TO_NUMBER(TRIM(p_Id))
               AND MESS_TYPE = 'QS MESSAGE'
             ORDER BY ID;
    END GET_QS_MESSAGE_DETAIL;

    PROCEDURE MARK_QS_MESSAGE_SENT
    (
        p_Id         IN VARCHAR2,
        p_Date       IN VARCHAR2,
        p_ReturnCode OUT NUMBER
    )
    IS
        v_flight_date DATE;
        v_id          NUMBER;
    BEGIN
        p_ReturnCode := -1;
        v_flight_date := PARSE_DATE(p_Date);
        v_id := TO_NUMBER(TRIM(p_Id));

        -- The QS screen uses T_PLAN_MESSAGE.ID as the selected record key,
        -- not PART_NO.  Mark exactly that exported QS message as sent only
        -- after the AMHS outbox insert has succeeded.
        UPDATE T_PLAN_MESSAGE
           SET STATUS = 1
         WHERE ID = v_id
           AND TRUNC(FLIGHTDATE) = v_flight_date
           AND MESS_TYPE = 'QS MESSAGE';

        IF SQL%ROWCOUNT = 0 THEN
            ROLLBACK;
            p_ReturnCode := -2;
            RETURN;
        END IF;

        COMMIT;
        p_ReturnCode := v_id;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            WRITE_ERROR('MARK_QS_MESSAGE_SENT');
            p_ReturnCode := -1;
    END MARK_QS_MESSAGE_SENT;

    PROCEDURE EXPORT_QS_PLAN_MESSAGE
    (
        p_StartDate  IN VARCHAR2,
        p_FinishDate IN VARCHAR2,
        p_FlightIds  IN VARCHAR2,
        p_User       IN VARCHAR2 DEFAULT NULL,
        p_ReturnCode OUT NUMBER
    )
    IS
        TYPE t_text_parts IS TABLE OF VARCHAR2(32767) INDEX BY PLS_INTEGER;
        v_parts             t_text_parts;
        v_part_ids          t_text_parts;
        v_start_date        DATE;
        v_finish_date       DATE;
        v_content           VARCHAR2(32767);
        v_line              VARCHAR2(32767);
        v_part_count        PLS_INTEGER;
        v_flight_number     PLS_INTEGER;
        v_total_flights     PLS_INTEGER := 0;
        v_total_parts       PLS_INTEGER := 0;
        v_last_oper_group   VARCHAR2(50);
        v_oper_group        VARCHAR2(50);
        v_group_header      VARCHAR2(100);
        v_flight_ids        VARCHAR2(32767);
    BEGIN
        v_start_date := PARSE_DATE(p_StartDate);
        v_finish_date := PARSE_DATE(p_FinishDate);
        IF v_finish_date < v_start_date THEN
            RAISE_APPLICATION_ERROR(-20001, 'P_FINISHDATE must be >= P_STARTDATE');
        END IF;

        -- The caller must explicitly select the accepted flights to export.
        -- Validate the comma-separated IDs before using them in the query.
        v_flight_ids := REPLACE(TRIM(p_FlightIds), ' ', '');
        IF v_flight_ids IS NULL
           OR NOT REGEXP_LIKE(v_flight_ids, '^[0-9]+(,[0-9]+)*$') THEN
            RAISE_APPLICATION_ERROR(-20002, 'P_FLIGHTIDS must contain selected flight IDs');
        END IF;

        DELETE FROM T_PLAN_MESSAGE
         WHERE STATUS = 0
           AND MESS_TYPE = 'QS MESSAGE'
           AND FLIGHTDATE >= v_start_date
           AND FLIGHTDATE < v_finish_date + 1;

        FOR d IN
        (
            SELECT TRUNC(FLIGHTDATE) AS FLIGHT_DATE
              FROM T_FINISHFLIGHTS_MILITARY
             WHERE ISACCEPTED = 1
               AND FLIGHTDATE >= v_start_date
               AND FLIGHTDATE < v_finish_date + 1
               AND INSTR(',' || v_flight_ids || ',', ',' || TO_CHAR(FLIGHT_ID) || ',') > 0
             GROUP BY TRUNC(FLIGHTDATE)
             ORDER BY TRUNC(FLIGHTDATE)
        )
        LOOP
            v_parts.DELETE;
            v_part_ids.DELETE;
            v_part_count := 1;
            v_flight_number := 0;
            v_last_oper_group := NULL;
            v_parts(1) := 'THONG BAO KHB QUAN SU NGAY '
                || TO_CHAR(d.FLIGHT_DATE, 'DD/MM/YYYY') || CHR(10);
            v_part_ids(1) := NULL;

            FOR f IN
            (
                SELECT FLIGHT_ID, OPER, CALLSIGN, FROM_AIRP, TO_AIRP, VIA, ETD
                  FROM T_FINISHFLIGHTS_MILITARY
                 WHERE ISACCEPTED = 1
                   AND FLIGHTDATE >= d.FLIGHT_DATE
                   AND FLIGHTDATE < d.FLIGHT_DATE + 1
                   AND INSTR(',' || v_flight_ids || ',', ',' || TO_CHAR(FLIGHT_ID) || ',') > 0
                 ORDER BY CASE
                              WHEN UPPER(TRIM(OPER)) IN ('QS', 'QSU') THEN 'QS'
                              ELSE NVL(UPPER(TRIM(OPER)), 'KHAC')
                          END,
                          ETD,
                          CALLSIGN,
                          FLIGHT_ID
            )
            LOOP
                v_flight_number := v_flight_number + 1;
                v_oper_group := OPER_GROUP(f.OPER);
                v_group_header := CASE WHEN v_oper_group = 'QS'
                    THEN '== QS ==' || CHR(10)
                    ELSE '==' || v_oper_group || '==' || CHR(10)
                END;

                v_line := NULL;
                IF v_last_oper_group IS NULL OR v_last_oper_group <> v_oper_group THEN
                    -- Preserve the established heading convention: QS has spaces,
                    -- while other operator headings use the compact form (==VNH==).
                    v_line := v_group_header;
                    v_last_oper_group := v_oper_group;
                END IF;

                v_line := v_line
                    || LPAD(TO_CHAR(v_flight_number), 2, '0') || ' '
                    -- Keep the complete CALLSIGN.  Its length is variable, so
                    -- separate it from FROM by two spaces instead of padding
                    -- it to a fixed-width column (which also truncated it).
                    || CLEAN_SINGLE_LINE(f.CALLSIGN, 32767) || '  '
                    || RPAD(CLEAN_SINGLE_LINE(f.FROM_AIRP, 180), 34)
                    -- VIA is the flight level.  Preserve a level entered in
                    -- its complete form (for example H:3000); otherwise add
                    -- the conventional H: prefix to the numeric value.
                    || CASE
                           WHEN REGEXP_LIKE(CLEAN_SINGLE_LINE(f.VIA, 20), '^H:', 'i')
                               THEN RPAD(CLEAN_SINGLE_LINE(f.VIA, 20), 10)
                           ELSE 'H:' || RPAD(CLEAN_SINGLE_LINE(f.VIA, 20), 8)
                       END
                    || CLEAN_SINGLE_LINE(f.ETD, 10)
                    || NVL(FORMAT_TO(f.TO_AIRP), '')
                    || CHR(10);

                -- T_PLAN_MESSAGE.CONTENT supports up to 2,000 bytes.  Split
                -- oversized exports into parts without splitting a flight line.
                IF v_parts(v_part_count) IS NOT NULL
                   AND LENGTHB(v_parts(v_part_count)) + LENGTHB(v_line) > 1900
                THEN
                    -- The new part repeats its group heading. Do not add the
                    -- heading twice when the group changes on this flight.
                    IF SUBSTR(v_line, 1, LENGTH(v_group_header)) = v_group_header THEN
                        v_line := SUBSTR(v_line, LENGTH(v_group_header) + 1);
                    END IF;
                    v_part_count := v_part_count + 1;
                    v_parts(v_part_count) := 'THONG BAO KHB QUAN SU NGAY '
                        || TO_CHAR(d.FLIGHT_DATE, 'DD/MM/YYYY') || CHR(10)
                        || v_group_header;
                    v_part_ids(v_part_count) := NULL;
                END IF;

                v_parts(v_part_count) := v_parts(v_part_count) || v_line;
                v_part_ids(v_part_count) := CASE
                    WHEN v_part_ids(v_part_count) IS NULL THEN TO_CHAR(f.FLIGHT_ID)
                    ELSE v_part_ids(v_part_count) || ',' || TO_CHAR(f.FLIGHT_ID)
                END;
            END LOOP;

            IF v_flight_number > 0 THEN
                FOR i IN 1 .. v_part_count LOOP
                    v_content := RTRIM(v_parts(i), CHR(10));
                    INSERT INTO T_PLAN_MESSAGE
                    (
                        FLIGHTDATE, PART_NO, CONTENT, MESS_TYPE, STATUS, LISTFLIGHTID
                    ) VALUES (
                        d.FLIGHT_DATE, i, v_content, 'QS MESSAGE', 0, v_part_ids(i)
                    );
                    v_total_parts := v_total_parts + 1;
                END LOOP;
                v_total_flights := v_total_flights + v_flight_number;
            END IF;
        END LOOP;

        INSERT INTO T_ACTIONHISTORY
        (
            USERID, FULLNAME, HOSTIP, DATEMODIFY,
            ACTIONSCODE, NEWS_ID, NOTES, MENU_ID
        ) VALUES (
            0, NVL(p_User, ' '), ' ', SYSDATE,
            'EXPORT QS MESSAGE', 0,
            p_StartDate || ' - ' || p_FinishDate
                || '; FLIGHTS=' || TO_CHAR(v_total_flights)
                || '; PARTS=' || TO_CHAR(v_total_parts),
            0
        );

        p_ReturnCode := v_total_flights;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            WRITE_ERROR('EXPORT_QS_PLAN_MESSAGE');
            p_ReturnCode := -1;
    END EXPORT_QS_PLAN_MESSAGE;
END QS_MESSAGE_PKG;
/

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
  FROM USER_OBJECTS
 WHERE OBJECT_NAME = 'QS_MESSAGE_PKG'
 ORDER BY OBJECT_TYPE;

SELECT TYPE, LINE, POSITION, TEXT
  FROM USER_ERRORS
 WHERE NAME = 'QS_MESSAGE_PKG'
 ORDER BY TYPE, SEQUENCE;

SELECT ARGUMENT_NAME, POSITION, IN_OUT, DATA_TYPE, DEFAULTED
  FROM USER_ARGUMENTS
 WHERE PACKAGE_NAME = 'QS_MESSAGE_PKG'
   AND OBJECT_NAME = 'EXPORT_QS_PLAN_MESSAGE'
 ORDER BY OVERLOAD, SEQUENCE;
