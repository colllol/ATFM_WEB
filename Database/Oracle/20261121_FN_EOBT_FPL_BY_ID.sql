-- Function doc lap: nhan T_DAY_FLIGHTS_GOINGON.ID, KHONG phai FLIGHT_ID.
-- Tra DDHHMM (vi du 201035/200005), NULL neu khong co FPL hop le/ket qua mo ho.
-- DD uu tien 2 so cuoi DOF/YYMMDD; chi khi khong co DOF/ moi lay R.FLIGHTDATE.
-- Khong UPDATE, khong sua FLIGHT_ID_CUS, khong can sua package/DLL hien co.
-- DDL CREATE FUNCTION co implicit COMMIT: chot transaction dang mo truoc khi deploy.

CREATE OR REPLACE FUNCTION ATFM.FN_EOBT_FPL_BY_ID
(
    P_ID IN NUMBER
) RETURN VARCHAR2
IS
    V_FLIGHT     T_DAY_FLIGHTS_GOINGON%ROWTYPE;
    V_LATEST_FPL DATE;
    V_EOBT       VARCHAR2(6);
    V_ONE_EOBT   VARCHAR2(6);

    FUNCTION EXTRACT_FPL_EOBT
    (
        P_TEXT VARCHAR2, P_CALLSIGN VARCHAR2,
        P_FROM_AIRP VARCHAR2, P_TO_AIRP VARCHAR2,
        P_DAY DATE, P_MESSAGE_DAY DATE
    ) RETURN VARCHAR2
    IS
        V_FPL       VARCHAR2(32767);
        V_START     PLS_INTEGER;
        V_CALL      VARCHAR2(100);
        V_DEP_FIELD VARCHAR2(4000);
        V_ARR_FIELD VARCHAR2(4000);
        V_DOF       VARCHAR2(6);
        V_DOF_COUNT PLS_INTEGER;
        V_DAY_TEXT  VARCHAR2(2);
        V_TIME      VARCHAR2(4);
    BEGIN
        IF REGEXP_COUNT(P_TEXT, '\([[:space:]]*FPL-', 1, 'i') <> 1
           OR P_TEXT IS NULL THEN RETURN NULL; END IF;
        V_START := REGEXP_INSTR(P_TEXT, '\([[:space:]]*FPL-', 1, 1, 0, 'i');
        V_FPL := SUBSTR(P_TEXT, V_START);
        V_CALL := UPPER(TRIM(REGEXP_SUBSTR(V_FPL, '[^-]+', 1, 2)));
        V_DEP_FIELD := REGEXP_SUBSTR(V_FPL, '[^-]+', 1, 6);
        V_ARR_FIELD := REGEXP_SUBSTR(V_FPL, '[^-]+', 1, 8);
        IF NVL(V_CALL, '#') <> UPPER(TRIM(P_CALLSIGN))
           OR NOT REGEXP_LIKE(NVL(V_ARR_FIELD, '#'),
               '^[[:space:]]*' || UPPER(TRIM(P_TO_AIRP))
               || '[0-9]{2}[0-5][0-9]([[:space:]]|[)]|$)', 'i')
        THEN RETURN NULL; END IF;

        V_DOF_COUNT := REGEXP_COUNT(V_FPL, '(^|[[:space:]-])DOF/', 1, 'i');
        IF V_DOF_COUNT = 0 THEN
            -- Chi thieu DOF moi duoc dung ngay cua dien van lam du phong.
            IF P_MESSAGE_DAY IS NULL OR TRUNC(P_MESSAGE_DAY) <> TRUNC(P_DAY) THEN
                RETURN NULL;
            END IF;
            V_DAY_TEXT := TO_CHAR(P_MESSAGE_DAY, 'DD');
        ELSIF V_DOF_COUNT = 1 THEN
            V_DOF := REGEXP_SUBSTR(V_FPL,
                '(^|[[:space:]-])DOF/([0-9]{6})([[:space:]]|[)]|$)',
                1, 1, 'i', 2);
            IF NVL(V_DOF, '#') <> TO_CHAR(P_DAY, 'YYMMDD') THEN
                RETURN NULL;
            END IF;
            V_DAY_TEXT := SUBSTR(V_DOF, 5, 2);
        ELSE
            RETURN NULL;
        END IF;

        -- Chi field 13 cung cap EOBT, khong lay EET o san bay den.
        V_TIME := REGEXP_SUBSTR(V_DEP_FIELD,
            '^[[:space:]]*' || UPPER(TRIM(P_FROM_AIRP))
            || '(([01][0-9]|2[0-3])[0-5][0-9])[[:space:]]*$',
            1, 1, 'i', 1);
        IF V_TIME IS NULL THEN RETURN NULL; END IF;
        RETURN V_DAY_TEXT || V_TIME;
    END EXTRACT_FPL_EOBT;
BEGIN
    IF P_ID IS NULL OR P_ID <= 0 THEN RETURN NULL; END IF;

    SELECT G.* INTO V_FLIGHT
    FROM T_DAY_FLIGHTS_GOINGON G
    WHERE G.ID = P_ID;

    IF V_FLIGHT.FLIGHTDATE IS NULL OR TRIM(V_FLIGHT.FLIGHTNBR) IS NULL
       OR NOT REGEXP_LIKE(NVL(UPPER(TRIM(V_FLIGHT.FROM_AIRP)), '#'), '^[A-Z]{4}$')
       OR NOT REGEXP_LIKE(NVL(UPPER(TRIM(V_FLIGHT.TO_AIRP)), '#'), '^[A-Z]{4}$')
    THEN RETURN NULL; END IF;

    -- Cung cach doi chieu voi FlightInfoExtension_MessageExt.
    -- Khong loc ISSELECT=1 vi FPL co the da duoc thay boi DEP/ARR.
    -- FLIGHTNBR dien van ICAO luu dang viet hoa; tra truc tiep de dung index.
    FOR R IN
    (
        SELECT DISTINCT R.LETTERNBR_PK, R.TEXT, R.FLIGHTDATE
        FROM T_REALPLAN_LETTER R
        WHERE UPPER(TRIM(R.LETTER_TYPE)) = 'FPL'
          AND R.FLIGHTNBR = UPPER(TRIM(V_FLIGHT.FLIGHTNBR))
          AND EXISTS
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
                    (R.FLIGHT_ID > 0 AND R.FLIGHT_ID = G.FLIGHT_ID)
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
        ORDER BY R.LETTERNBR_PK DESC
    )
    LOOP
        IF V_LATEST_FPL IS NULL THEN
            V_LATEST_FPL := R.LETTERNBR_PK;
        ELSIF R.LETTERNBR_PK <> V_LATEST_FPL THEN
            EXIT;
        END IF;

        V_ONE_EOBT := EXTRACT_FPL_EOBT(R.TEXT, V_FLIGHT.FLIGHTNBR,
                         V_FLIGHT.FROM_AIRP, V_FLIGHT.TO_AIRP,
                         V_FLIGHT.FLIGHTDATE, R.FLIGHTDATE);
        -- Khong fallback sang FPL cu neu FPL moi nhat hong/khac DOF.
        IF V_ONE_EOBT IS NULL THEN RETURN NULL; END IF;
        IF V_EOBT IS NOT NULL AND V_EOBT <> V_ONE_EOBT THEN
            RETURN NULL;
        END IF;
        V_EOBT := V_ONE_EOBT;
    END LOOP;

    RETURN V_EOBT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN RETURN NULL;
END FN_EOBT_FPL_BY_ID;
/

-- Xem loi bien dich (neu co):
SELECT LINE, POSITION, TEXT
FROM USER_ERRORS
WHERE NAME = 'FN_EOBT_FPL_BY_ID' AND TYPE = 'FUNCTION'
ORDER BY SEQUENCE;

-- Thu HVN10: ham nhan G.ID, KHONG truyen 18528965 (FLIGHT_ID) vao P_ID.
SELECT G.ID, G.FLIGHT_ID, G.FLIGHTDATE, G.FLIGHTNBR,
       G.FROM_AIRP, G.TO_AIRP, G.EOBT AS EOBT_HIEN_TAI,
       ATFM.FN_EOBT_FPL_BY_ID(G.ID) AS EOBT_TU_FPL
FROM T_DAY_FLIGHTS_GOINGON G
WHERE G.FLIGHT_ID = 18528965
  AND G.FLIGHTDATE >= DATE '2026-11-20'
  AND G.FLIGHTDATE <  DATE '2026-11-21'
  AND G.FLIGHTNBR = 'HVN10'
  AND G.FROM_AIRP = 'LFPG'
  AND G.TO_AIRP = 'VVTS';
