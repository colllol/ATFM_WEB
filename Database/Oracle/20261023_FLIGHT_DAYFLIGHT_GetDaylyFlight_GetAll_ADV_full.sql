-- Complete procedure block for FLIGHT_DAYFLIGHT package body.
-- Replace the existing GetDaylyFlight_GetAll_ADV procedure block with this block,
-- then compile the FLIGHT_DAYFLIGHT package body.
-- P_ETD supports a substring (for example 0800) or a time range HHMI HHMI
-- (for example 0800 0900, inclusive). A range that crosses midnight is supported.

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
