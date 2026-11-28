-- READ ONLY. Bind :P_DATE, vi du '27-11-2026'. KHONG chay DELETE trong file nay.
-- Cung tieu chi c_prune cua function 20261128; xem ACTION_REVIEW truoc khi trien khai.
WITH source_status AS
        (
            SELECT g.FLIGHT_ID,
                   UPPER(TRIM(g.FLIGHTNBR)) AS CALLSIGN_KEY,
                   UPPER(TRIM(g.FROM_AIRP)) AS FROM_KEY,
                   UPPER(TRIM(g.TO_AIRP)) AS TO_KEY,
                   COUNT(*) AS SOURCE_COUNT,
                   COUNT(CASE WHEN TRIM(g.REGISTRATION) IS NOT NULL THEN 1 END) AS REG_COUNT,
                   COUNT(CASE
                       WHEN TRIM(g.REGISTRATION) IS NOT NULL
                        AND NVL(UPPER(TRIM(g.LETTER_TYPE)), '#') <> 'CNL'
                        AND UPPER(NVL(g.REMARK, '#')) NOT LIKE '%CNL%'
                       THEN 1 END) AS USABLE_COUNT
            FROM T_DAY_FLIGHTS_GOINGON g
            WHERE g.FLIGHTDATE >= TO_DATE(TRIM(:P_DATE), 'FXDD-MM-YYYY')
              AND g.FLIGHTDATE <  TO_DATE(TRIM(:P_DATE), 'FXDD-MM-YYYY') + 1
            GROUP BY g.FLIGHT_ID, UPPER(TRIM(g.FLIGHTNBR)),
                     UPPER(TRIM(g.FROM_AIRP)), UPPER(TRIM(g.TO_AIRP))
        ),
candidates AS
(
        SELECT f.ROWID AS target_rowid, f.FLIGHT_ID, f.FLIGHTDATE,
               f.FLIGHTNBR, f.FROM_AIRP, f.TO_AIRP, f.REGISTRATION,
               NVL(s.SOURCE_COUNT, 0) AS SOURCE_COUNT,
               CASE
                   WHEN NVL(s.SOURCE_COUNT, 0) = 0 THEN 'MISSING_SOURCE'
                   WHEN s.REG_COUNT = 0 THEN 'EMPTY_REG'
                   ELSE 'SOURCE_CNL'
               END AS PRUNE_REASON
        FROM T_FINISHED_FLIGHTS f
        LEFT JOIN source_status s
          ON s.FLIGHT_ID = f.FLIGHT_ID
         AND s.CALLSIGN_KEY = UPPER(TRIM(f.FLIGHTNBR))
         AND s.FROM_KEY = UPPER(TRIM(f.FROM_AIRP))
         AND s.TO_KEY = UPPER(TRIM(f.TO_AIRP))
        WHERE f.ISACCEPTED = 0
          AND f.FLIGHT_ID IS NOT NULL
          AND f.FLIGHTDATE >= TO_DATE(TRIM(:P_DATE), 'FXDD-MM-YYYY')
          AND f.FLIGHTDATE <  TO_DATE(TRIM(:P_DATE), 'FXDD-MM-YYYY') + 1
          AND NVL(s.USABLE_COUNT, 0) = 0
)
SELECT c.*,
       CASE
           WHEN TO_DATE(TRIM(:P_DATE), 'FXDD-MM-YYYY') <=
                TRUNC(CAST(SYS_EXTRACT_UTC(SYSTIMESTAMP) AS DATE)) - 62
           THEN 'SKIP_OLD_SOURCE_RETENTION'
           WHEN c.SOURCE_COUNT = 0 AND EXISTS
           (
               SELECT 1 FROM T_DAY_FLIGHTS_GOINGON g
               WHERE g.FLIGHT_ID = c.FLIGHT_ID
                 AND g.FLIGHTDATE >= TO_DATE(TRIM(:P_DATE), 'FXDD-MM-YYYY')
                 AND g.FLIGHTDATE <  TO_DATE(TRIM(:P_DATE), 'FXDD-MM-YYYY') + 1
           )
           THEN 'BLOCK_KEY_CHANGED_RECONCILE_FIRST'
           ELSE 'DELETE_PENDING_ONLY'
       END AS ACTION_REVIEW
FROM candidates c
ORDER BY c.FLIGHT_ID, c.target_rowid;
