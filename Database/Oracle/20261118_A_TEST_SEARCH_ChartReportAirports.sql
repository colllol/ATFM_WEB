-- Them declaration va body vao ATFM.A_TEST_SEARCH hien co.
-- Khong chay rieng hai doan PROCEDURE, khong ghi de toan bo package.
-- Sao luu spec/body truoc khi sua; neu da co ChartReportAirports thi thay ban cu.
-- 1. PACKAGE SPEC:
/*
PROCEDURE ChartReportAirports
(
    P_AIRPORT IN VARCHAR2 DEFAULT NULL,
    P_OUT_CURSOR OUT T_CURSOR
);
*/

-- 2. PACKAGE BODY:
/*
PROCEDURE ChartReportAirports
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
        WITH SOURCE_ROWS AS
        (
            SELECT UPPER(TRIM(G.FROM_AIRP)) AS FROM_AIRP,
                   UPPER(TRIM(G.TO_AIRP)) AS TO_AIRP,
                   TRIM(G.ATD) AS ATD, TRIM(G.ATA) AS ATA
            FROM T_DAY_FLIGHTS_GOINGON G
            WHERE G.FLIGHTDATE >= V_DAY AND G.FLIGHTDATE < V_DAY + 1
              AND NOT EXISTS (
                  SELECT 1 FROM T_FLIGHTCANCEL B
                  WHERE B.FLIGHTDATE = TO_CHAR(G.FLIGHTDATE, 'DD-Mon-YY')
                    AND B.CALLSIGN = G.FLIGHTNBR
                    AND B.FROM_AIRP = G.FROM_AIRP
                    AND B.TO_AIRP = G.TO_AIRP
              )
              AND UPPER(TRIM(G.PERMTYPE)) = 'LD'
              AND NVL(UPPER(TRIM(G.LETTER_TYPE)), '-') <> 'CNL'
        ), MOVEMENTS AS
        (
            SELECT FROM_AIRP AS CODE, 1 AS DEPARTURES, 0 AS ARRIVALS
            FROM SOURCE_ROWS
            WHERE FROM_AIRP LIKE 'VV%' AND ATD IS NOT NULL
            UNION ALL
            SELECT TO_AIRP AS CODE, 0 AS DEPARTURES, 1 AS ARRIVALS
            FROM SOURCE_ROWS
            WHERE TO_AIRP LIKE 'VV%' AND ATA IS NOT NULL
        )
        SELECT CODE, SUM(DEPARTURES) AS DEPARTURES, SUM(ARRIVALS) AS ARRIVALS,
               SUM(DEPARTURES + ARRIVALS) AS TOTAL
        FROM MOVEMENTS
        WHERE V_AIRPORT IS NULL OR CODE = V_AIRPORT
        GROUP BY CODE
        ORDER BY TOTAL DESC, CODE;
END ChartReportAirports;
*/

-- Chi dem luot thuc te: ATD -> cat canh, ATA -> ha canh; CNL uu tien loai bo.
-- Loai cac dong khop T_FLIGHTCANCEL theo ngay/callsign/FROM/TO nhu ChartReport.
-- Chuyen noi dia dang bay chi co 1 luot cat, khong tu cong luot ha.
-- Chuyen co ca ATD/ATA co the dong gop 2 luot, khong phai 2 chuyen bay.
-- Ngay loc la FLIGHTDATE theo ngay hien tai cua Oracle, cung pham vi ke hoach
-- voi ChartReport. Khong phan loai lai FINISHED/DELAY/CANCEL cua package cu.
-- Bieu do san bay giu LD; bo loc LD/O/F o dau trang van danh cho KPI/vong tron.
-- API PUT ExcuteTable?packageName=A_TEST_SEARCH&storeName=ChartReportAirports
-- JSON {"P_AIRPORT":"ALL"}; ListValue rong la hop le neu chua co luot thuc te.
-- Khong sua du lieu. Compile ca SPEC va BODY, kiem tra USER_ERRORS:
SELECT NAME, TYPE, LINE, POSITION, TEXT FROM USER_ERRORS
WHERE NAME = 'A_TEST_SEARCH' ORDER BY TYPE, SEQUENCE;
