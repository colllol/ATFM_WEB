-- Chay 20261119_T_FINISHED_FLIGHT_HISTORY.sql truoc.
-- Sao luu SPEC/BODY A_TEST_SEARCH, ghep hai doan duoi day vao package hien co.
-- KHONG CREATE OR REPLACE ca package chi voi thu tuc nay.
-- Neu thu tuc da ton tai, thay dung declaration/body cu, khong tao overload.

-- 1) Them vao PACKAGE SPEC, truoc END A_TEST_SEARCH:
/*
PROCEDURE ListHistoryFinishedFlight
(
    P_FLIGHT_ID IN NUMBER,
    P_OUT_CURSOR OUT T_CURSOR
);
*/

-- 2) Them vao PACKAGE BODY, truoc END A_TEST_SEARCH:
/*
PROCEDURE ListHistoryFinishedFlight
(
    P_FLIGHT_ID IN NUMBER,
    P_OUT_CURSOR OUT T_CURSOR
)
IS
BEGIN
    IF P_FLIGHT_ID IS NULL OR P_FLIGHT_ID <= 0 OR P_FLIGHT_ID <> TRUNC(P_FLIGHT_ID) THEN
        RAISE_APPLICATION_ERROR(-20081, 'FLIGHT_ID phai la so nguyen duong');
    END IF;
    OPEN P_OUT_CURSOR FOR
        SELECT TO_CHAR(H.HISTORY_ID, 'TM9') AS HISTORY_ID,
               TO_CHAR(H.FLIGHT_ID, 'TM9') AS FLIGHT_ID,
               TO_CHAR(H.OLD_FLIGHT_ID, 'TM9') AS OLD_FLIGHT_ID,
               H.FLIGHT_PK,
               H.PERM_ID,
               H.ACTION_TYPE,
               H.CALLSIGN,
               TO_CHAR(H.FLIGHTDATE, 'DD-MM-YYYY') AS FLIGHTDATE,
               H.ACTION_USER,
               H.DB_USER,
               TO_CHAR(H.ACTION_DATE, 'DD-MM-YYYY HH24:MI:SS TZH:TZM') AS ACTION_DATE,
               H.CHANGE_DETAIL
        FROM T_FINISHED_FLIGHT_HISTORY H
        WHERE H.FLIGHT_ID = P_FLIGHT_ID OR H.OLD_FLIGHT_ID = P_FLIGHT_ID
        ORDER BY H.ACTION_DATE DESC, H.HISTORY_ID DESC;
END ListHistoryFinishedFlight;
*/

-- API PUT api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ListHistoryFinishedFlight
-- JSON {"P_FLIGHT_ID":"1226109"}; ListValue la mang cac lan thay doi.
-- CHANGE_DETAIL la CLOB DAY DU, khong DBMS_LOB.SUBSTR/cat 4000 ky tu.
-- ID tra chuoi de JavaScript khong mat do chinh xac voi ID lon.
-- Key la T_FINISHED_FLIGHTS.FLIGHT_ID, KHONG phai FLIGHT_PK hay ID cua GOINGON.
-- Khong join lai bang nguon, lich su van truy van duoc neu chuyen da bi xoa.
SELECT NAME, TYPE, LINE, POSITION, TEXT FROM USER_ERRORS
WHERE NAME = 'A_TEST_SEARCH' ORDER BY TYPE, SEQUENCE;
