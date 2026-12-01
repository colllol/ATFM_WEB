-- Them declaration nay vao PACKAGE ATFM.A_TEST_SEARCH (specification).
-- Giu nguyen cac declaration khac va procedure MOVEFINISH_GOINGON cu.
-- P_ID la khoa chinh T_DAY_FLIGHTS_GOINGON.ID, KHONG PHAI FLIGHT_ID.
-- Day la doan declaration, khong phai script CREATE PACKAGE day du.
PROCEDURE MOVEFINISH_GOINGON_BY_ID
(
    P_ID   NUMBER,
    P_USER VARCHAR2,
    P_OUT  OUT NUMBER
);
