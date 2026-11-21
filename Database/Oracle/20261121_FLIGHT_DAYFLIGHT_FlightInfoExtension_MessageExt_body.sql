-- Thay procedure nay trong PACKAGE BODY ATFM.FLIGHT_DAYFLIGHT.
-- Giu nguyen declaration, API va 10 cot tra ve; khong can build DLL.
-- P_ID la T_DAY_FLIGHTS_GOINGON.ID cua dong dang xem.
-- Chi doc du lieu, khong cap nhat FLIGHT_ID_CUS hoac kich hoat trigger DML.
-- Khong loc ISSELECT: History Message can ca cac dien van cu.
-- Dien van thieu FLIGHT_ID chi fallback khi khop truc tiep ID, hoac khong
-- co chuyen khac FLIGHT_ID/khong ro FLIGHT_ID cung ngay/callsign/chang.
-- Khong tu mo rong sang ngay lien truoc/sau cho cac truong hop C/SO.
-- Day la doan body, khong phai script CREATE PACKAGE hoan chinh.

PROCEDURE FlightInfoExtension_MessageExt
(
    P_ID         NUMBER,
    P_OUT_CURSOR OUT T_CURSOR
)
IS
BEGIN
    OPEN P_OUT_CURSOR FOR
        SELECT DISTINCT
            R.LETTERNBR_PK,
            R.FLIGHTNBR,
            R.NBR,
            R.LETTER_TYPE,
            R.REGISTRATION,
            R.FROM_AIRP,
            R.TO_AIRP,
            R.VIA,
            R.TEXT,
            '' AS FROM_PL
        FROM T_REALPLAN_LETTER R
        WHERE EXISTS
        (
            SELECT 1
            FROM T_DAY_FLIGHTS_GOINGON G
            WHERE G.ID = P_ID
              AND R.FLIGHTDATE >= TRUNC(G.FLIGHTDATE)
              AND R.FLIGHTDATE <  TRUNC(G.FLIGHTDATE) + 1
              AND UPPER(TRIM(R.FLIGHTNBR)) = UPPER(TRIM(G.FLIGHTNBR))
              AND UPPER(TRIM(R.FROM_AIRP)) = UPPER(TRIM(G.FROM_AIRP))
              AND UPPER(TRIM(R.TO_AIRP)) = UPPER(TRIM(G.TO_AIRP))
              AND
              (
                  (
                      R.FLIGHT_ID > 0
                      AND R.FLIGHT_ID = G.FLIGHT_ID
                  )
                  OR
                  (
                      NVL(R.FLIGHT_ID, 0) = 0
                      AND
                      (
                          R.FLIGHT_ID_CUS = G.ID
                          OR NOT EXISTS
                          (
                              SELECT 1
                              FROM T_DAY_FLIGHTS_GOINGON G2
                              WHERE G2.ID <> G.ID
                                AND G2.FLIGHTDATE >= TRUNC(G.FLIGHTDATE)
                                AND G2.FLIGHTDATE <  TRUNC(G.FLIGHTDATE) + 1
                                AND UPPER(TRIM(G2.FLIGHTNBR)) = UPPER(TRIM(G.FLIGHTNBR))
                                AND UPPER(TRIM(G2.FROM_AIRP)) = UPPER(TRIM(G.FROM_AIRP))
                                AND UPPER(TRIM(G2.TO_AIRP)) = UPPER(TRIM(G.TO_AIRP))
                                AND
                                (
                                    NVL(G2.FLIGHT_ID, 0) = 0
                                    OR NVL(G.FLIGHT_ID, 0) = 0
                                    OR G2.FLIGHT_ID <> G.FLIGHT_ID
                                )
                          )
                      )
                  )
              )
        )
        ORDER BY R.LETTERNBR_PK DESC;
END FlightInfoExtension_MessageExt;
