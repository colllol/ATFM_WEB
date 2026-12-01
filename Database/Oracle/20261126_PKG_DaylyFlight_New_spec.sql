-- Package rieng cua DaylyFlight.aspx; khong sua/compile A_TEST_SEARCH.
-- P_ID = T_DAY_FLIGHTS_GOINGON.ID, KHONG phai FLIGHT_ID.
CREATE OR REPLACE PACKAGE ATFM.PKG_DaylyFlight_New
AUTHID DEFINER
AS
    PROCEDURE MOVEDATE_GOINGON_ByID
    (
        P_ID NUMBER,
        P_USER VARCHAR2,
        P_OUT OUT NUMBER
    );
END PKG_DaylyFlight_New;
/
