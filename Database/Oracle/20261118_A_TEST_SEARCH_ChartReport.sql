-- Them 2 doan SPEC/BODY sau vao ATFM.A_TEST_SEARCH hien co, khong CREATE
-- OR REPLACE ca package va khong chay rieng cac doan PROCEDURE nay.
-- Sao luu package truoc khi sua; chua tu dong trien khai len Oracle.
-- 1. Declaration trong PACKAGE SPEC, truoc END A_TEST_SEARCH:
/*
PROCEDURE ChartReport
(
    P_AIRPORT IN VARCHAR2 DEFAULT NULL,
    P_OUT_CURSOR OUT T_CURSOR
);
*/

-- 2. Implementation trong PACKAGE BODY, truoc END A_TEST_SEARCH:
/*
PROCEDURE ChartReport
(
    P_AIRPORT IN VARCHAR2 DEFAULT NULL,
    P_OUT_CURSOR OUT T_CURSOR
)
IS
    V_DAY DATE := TRUNC(SYSDATE);
    V_AIRPORT VARCHAR2(100) := UPPER(TRIM(P_AIRPORT));
BEGIN
    IF V_AIRPORT = 'ALL' THEN V_AIRPORT := NULL; END IF;
    OPEN P_OUT_CURSOR FOR
        SELECT TO_CHAR(V_DAY, 'YYYY-MM-DD') AS REPORT_DAY,
               COUNT(*) AS TOTAL_FLIGHTS,
               NVL(SUM(CASE
                   WHEN NVL(UPPER(TRIM(G.LETTER_TYPE)), '-') <> 'CNL'
                    AND TRIM(G.ATD) IS NOT NULL AND TRIM(G.ATA) IS NULL
                   THEN 1 ELSE 0 END), 0) AS IN_PROGRESS_FLIGHTS,
               NVL(SUM(CASE
                   WHEN NVL(UPPER(TRIM(G.LETTER_TYPE)), '-') <> 'CNL'
                    AND TRIM(G.ATD) IS NULL AND TRIM(G.ATA) IS NULL
                   THEN 1 ELSE 0 END), 0) AS UPCOMING_FLIGHTS,
               NVL(SUM(CASE WHEN UPPER(TRIM(G.LETTER_TYPE)) = 'CNL'
                   THEN 1 ELSE 0 END), 0) AS CANCELLED_FLIGHTS
        FROM T_DAY_FLIGHTS_GOINGON G
        WHERE G.FLIGHTDATE >= V_DAY AND G.FLIGHTDATE < V_DAY + 1
          AND (V_AIRPORT IS NULL OR UPPER(TRIM(G.FROM_AIRP)) = V_AIRPORT
                                OR UPPER(TRIM(G.TO_AIRP)) = V_AIRPORT);
END ChartReport;
*/

-- Ngay hien tai theo dong ho Oracle (SYSDATE); khong nhan khoang ngay tu client.
-- Tong dem tat ca dong trong ngay, khong loc OPER/PERMTYPE/MOVEFINISH.
-- CNL luon chi thuoc HUY, khong cong vao DANG/CHUA DIEN RA.
-- Dong da co ATA van nam trong TONG, khong thuoc 3 nhom con o tren;
-- vi vay tong 3 nhom con co the nho hon TONG (khong gan nham vao chuyen chua bay).
-- Chi SELECT, khong thay doi du lieu. API PUT ExcuteTable:
-- packageName=A_TEST_SEARCH&storeName=ChartReport, JSON {"P_AIRPORT":"ALL"}.
-- Sau khi them SPEC/BODY, compile va kiem tra khong con loi:
SELECT NAME, TYPE, LINE, POSITION, TEXT
FROM USER_ERRORS WHERE NAME = 'A_TEST_SEARCH'
ORDER BY TYPE, SEQUENCE;
