-- Them 2 doan SPEC/BODY sau vao ATFM.A_TEST_SEARCH hien co, khong CREATE
-- OR REPLACE ca package va khong chay rieng cac doan PROCEDURE nay.
-- Sao luu package truoc khi sua; chua tu dong trien khai len Oracle.
-- Neu da co ChartReport phien ban cu: thay THE CA declaration va body cu
-- bang hai doan duoi day, khong them overload cu song song (API doc ALL_ARGUMENTS).
-- 1. Declaration trong PACKAGE SPEC, truoc END A_TEST_SEARCH:
/*
PROCEDURE ChartReport
(
    P_AIRPORT IN VARCHAR2 DEFAULT NULL,
    P_PERMTYPE IN VARCHAR2 DEFAULT 'LD',
    P_OUT_CURSOR OUT T_CURSOR
);
*/

-- 2. Implementation trong PACKAGE BODY, truoc END A_TEST_SEARCH:
/*
PROCEDURE ChartReport
(
    P_AIRPORT IN VARCHAR2 DEFAULT NULL,
    P_PERMTYPE IN VARCHAR2 DEFAULT 'LD',
    P_OUT_CURSOR OUT T_CURSOR
)
IS
    V_DAY DATE := TRUNC(SYSDATE);
    V_AIRPORT VARCHAR2(100) := UPPER(TRIM(P_AIRPORT));
    V_PERMTYPE VARCHAR2(10) := NVL(UPPER(TRIM(P_PERMTYPE)), 'LD');
BEGIN
    IF V_PERMTYPE NOT IN ('LD', 'O/F') THEN
        RAISE_APPLICATION_ERROR(-20063, 'P_PERMTYPE chi duoc la LD hoac O/F');
    END IF;
    IF V_AIRPORT = 'ALL' THEN V_AIRPORT := NULL; END IF;
    OPEN P_OUT_CURSOR FOR
        WITH FLIGHT_STATES AS
        (
            SELECT CASE
                WHEN UPPER(TRIM(G.LETTER_TYPE)) = 'CNL' THEN 'CANCELLED'
                WHEN
                    (UPPER(TRIM(G.FROM_AIRP)) LIKE 'VV%'
                     AND UPPER(TRIM(G.TO_AIRP)) LIKE 'VV%'
                     AND TRIM(G.ATD) IS NOT NULL AND TRIM(G.ATA) IS NOT NULL)
                    OR
                    (UPPER(TRIM(G.FROM_AIRP)) LIKE 'VV%'
                     AND UPPER(TRIM(G.TO_AIRP)) NOT LIKE 'VV%'
                     AND TRIM(G.ATD) IS NOT NULL)
                    OR
                    (UPPER(TRIM(G.FROM_AIRP)) NOT LIKE 'VV%'
                     AND UPPER(TRIM(G.TO_AIRP)) LIKE 'VV%'
                     AND TRIM(G.ATA) IS NOT NULL)
                THEN 'COMPLETED'
                ELSE 'INCOMPLETE'
            END AS FLIGHT_STATE
            FROM T_DAY_FLIGHTS_GOINGON G
            WHERE G.FLIGHTDATE >= V_DAY AND G.FLIGHTDATE < V_DAY + 1
              AND NOT EXISTS (
                  SELECT 1 FROM T_FLIGHTCANCEL B
                  WHERE B.FLIGHTDATE = TO_CHAR(G.FLIGHTDATE, 'DD-Mon-YY')
                    AND B.CALLSIGN = G.FLIGHTNBR
                    AND B.FROM_AIRP = G.FROM_AIRP
                    AND B.TO_AIRP = G.TO_AIRP
              )
              AND UPPER(TRIM(G.PERMTYPE)) = V_PERMTYPE
              AND (V_AIRPORT IS NULL OR UPPER(TRIM(G.FROM_AIRP)) = V_AIRPORT
                                    OR UPPER(TRIM(G.TO_AIRP)) = V_AIRPORT)
        )
        SELECT TO_CHAR(V_DAY, 'YYYY-MM-DD') AS REPORT_DAY,
               V_PERMTYPE AS PERMTYPE,
               COUNT(*) AS TOTAL_FLIGHTS,
               NVL(SUM(CASE WHEN FLIGHT_STATE = 'COMPLETED'
                   THEN 1 ELSE 0 END), 0) AS COMPLETED_FLIGHTS,
               NVL(SUM(CASE WHEN FLIGHT_STATE = 'INCOMPLETE'
                   THEN 1 ELSE 0 END), 0) AS INCOMPLETE_FLIGHTS,
               NVL(SUM(CASE WHEN FLIGHT_STATE = 'CANCELLED'
                   THEN 1 ELSE 0 END), 0) AS CANCELLED_FLIGHTS
        FROM FLIGHT_STATES;
END ChartReport;
*/

-- Ngay hien tai theo dong ho Oracle (SYSDATE); khong nhan khoang ngay tu client.
-- Loai cac dong khop T_FLIGHTCANCEL theo ngay/callsign/FROM/TO truoc khi dem.
-- Tong dem cac dong con lai trong ngay theo PERMTYPE LD/O/F, khong loc OPER/MOVEFINISH.
-- Moi dong thuoc dung mot nhom: CNL uu tien, COMPLETED, con lai INCOMPLETE.
-- TOTAL_FLIGHTS = COMPLETED_FLIGHTS + INCOMPLETE_FLIGHTS + CANCELLED_FLIGHTS.
-- Khong bat buoc co FPL neu da du ATD/ATA. Thieu san bay hoac O/F thuan
-- qua canh (ca FROM/TO khong VV%) chua co quy tac xac nhan ket thuc -> INCOMPLETE.
-- Chi SELECT, khong thay doi du lieu. API PUT ExcuteTable:
-- packageName=A_TEST_SEARCH&storeName=ChartReport, JSON {"P_AIRPORT":"ALL","P_PERMTYPE":"LD"}.
-- Sau khi them SPEC/BODY, compile va kiem tra khong con loi:
SELECT NAME, TYPE, LINE, POSITION, TEXT
FROM USER_ERRORS WHERE NAME = 'A_TEST_SEARCH'
ORDER BY TYPE, SEQUENCE;
