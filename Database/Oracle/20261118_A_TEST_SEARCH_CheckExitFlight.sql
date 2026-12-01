-- A_TEST_SEARCH.CheckExitFlight: kiem tra trung chuyen trong T_FLIGHTCANCEL.
-- Day la 2 doan de them vao package ATFM.A_TEST_SEARCH hien co, KHONG phai
-- lenh CREATE OR REPLACE ca package. Sao luu spec/body truoc khi cap nhat.
-- 1) Them declaration duoi day vao PACKAGE SPEC (truoc END A_TEST_SEARCH;):
/*
PROCEDURE CheckExitFlight
(
    P_CALLSIGN   IN VARCHAR2,
    P_FLIGHTDATE IN VARCHAR2,
    P_FROM_AIRP  IN VARCHAR2,
    P_TO_AIRP    IN VARCHAR2,
    P_OUT_CURSOR OUT T_CURSOR
);
*/

-- 2) Them implementation duoi day vao PACKAGE BODY (truoc END A_TEST_SEARCH;):
/*
PROCEDURE CheckExitFlight
(
    P_CALLSIGN   IN VARCHAR2,
    P_FLIGHTDATE IN VARCHAR2,
    P_FROM_AIRP  IN VARCHAR2,
    P_TO_AIRP    IN VARCHAR2,
    P_OUT_CURSOR OUT T_CURSOR
)
IS
    V_FLIGHTDATE DATE;
BEGIN
    IF TRIM(P_CALLSIGN) IS NULL OR TRIM(P_FROM_AIRP) IS NULL
       OR TRIM(P_TO_AIRP) IS NULL OR TRIM(P_FLIGHTDATE) IS NULL THEN
        RAISE_APPLICATION_ERROR(-20061, 'CALLSIGN, FLIGHTDATE, FROM_AIRP, TO_AIRP khong duoc de trong');
    END IF;

    -- JavaScript gui YYYY-MM-DD; khong phu thuoc NLS_DATE_FORMAT cua session.
    BEGIN
        V_FLIGHTDATE := TO_DATE(TRIM(P_FLIGHTDATE), 'FXYYYY-MM-DD');
    EXCEPTION
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20062, 'FLIGHTDATE phai la ngay hop le theo YYYY-MM-DD');
    END;

    OPEN P_OUT_CURSOR FOR
        SELECT CASE WHEN EXISTS
        (
            SELECT 1
            FROM T_FLIGHTCANCEL C
            WHERE UPPER(TRIM(C.CALLSIGN)) = UPPER(TRIM(P_CALLSIGN))
              -- FLIGHTDATE hien la VARCHAR2 (vi du 18-Nov-26).
              -- Ho tro DD-MON-YY, DD-MON-YYYY, DD/MM/YYYY, YYYY-MM-DD.
              -- Chuan hoa / thanh -, bo so 0 dau ngay/thang; khong TO_DATE du lieu cu
              -- de chuoi rong/sai dinh dang khong lam hong ca lan kiem tra.
              AND REGEXP_REPLACE(REPLACE(UPPER(TRIM(C.FLIGHTDATE)), '/', '-'),
                                 '(^|-)0([0-9])', '\1\2') IN
                  (TO_CHAR(V_FLIGHTDATE, 'FMDD-MON-RR', 'NLS_DATE_LANGUAGE=English'),
                   TO_CHAR(V_FLIGHTDATE, 'FMDD-MON-YYYY', 'NLS_DATE_LANGUAGE=English'),
                   TO_CHAR(V_FLIGHTDATE, 'FMDD-MM-YYYY'),
                   TO_CHAR(V_FLIGHTDATE, 'FMYYYY-MM-DD'))
              AND UPPER(TRIM(C.FROM_AIRP)) = UPPER(TRIM(P_FROM_AIRP))
              AND UPPER(TRIM(C.TO_AIRP)) = UPPER(TRIM(P_TO_AIRP))
        ) THEN 1 ELSE 0 END AS IS_EXISTS
        FROM DUAL;
END CheckExitFlight;
*/

-- 3) Compile SPEC va BODY, kiem tra khong con loi truoc khi copy DaylyFlight.aspx.
-- API: PUT api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=CheckExitFlight
-- JSON: {"P_CALLSIGN":"HVN7203","P_FLIGHTDATE":"2026-11-18","P_FROM_AIRP":"VVNB","P_TO_AIRP":"VVTS"}
-- ListValue tra 1 dong {"IS_EXISTS":1} neu da co; {"IS_EXISTS":0} neu chua co.
-- Chi SELECT; khong INSERT/UPDATE/DELETE/COMMIT hay sua du lieu chuyen bay.
SELECT NAME, TYPE, LINE, POSITION, TEXT
FROM USER_ERRORS
WHERE NAME = 'A_TEST_SEARCH'
ORDER BY TYPE, SEQUENCE;
