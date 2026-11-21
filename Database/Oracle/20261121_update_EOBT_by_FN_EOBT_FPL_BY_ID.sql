-- Chay trong schema ATFM, sau khi da deploy FN_EOBT_FPL_BY_ID ban tra DDHHMM.
-- Mac dinh chi XEM TRUOC. Doi V_APPLY_UPDATE := TRUE de UPDATE.
-- Giu nguyen bo loc ngay/LD/CNL/T_FLIGHTCANCEL do nguoi dung cung cap.
-- Gan truc tiep DDHHMM vao EOBT; KHONG sua EOBTDATE hay cac cot khac.
-- Tat Auto-commit trong cong cu SQL truoc khi UPDATE.
-- Khong tu COMMIT; kiem tra ket qua roi tu chon COMMIT hoac ROLLBACK.
SET SERVEROUTPUT ON;

DECLARE
    V_FLIGHT_DAY   CONSTANT DATE := DATE '2026-11-20';
    V_APPLY_UPDATE BOOLEAN := FALSE;

    TYPE T_FLIGHT_ROW IS RECORD
    (
        ID          T_DAY_FLIGHTS_GOINGON.ID%TYPE,
        FLIGHT_ID   T_DAY_FLIGHTS_GOINGON.FLIGHT_ID%TYPE,
        FLIGHTDATE  T_DAY_FLIGHTS_GOINGON.FLIGHTDATE%TYPE,
        FLIGHTNBR   T_DAY_FLIGHTS_GOINGON.FLIGHTNBR%TYPE,
        FROM_AIRP   T_DAY_FLIGHTS_GOINGON.FROM_AIRP%TYPE,
        TO_AIRP     T_DAY_FLIGHTS_GOINGON.TO_AIRP%TYPE,
        OLD_EOBT    T_DAY_FLIGHTS_GOINGON.EOBT%TYPE,
        NEW_EOBT    VARCHAR2(6)
    );
    TYPE T_FLIGHT_ROWS IS TABLE OF T_FLIGHT_ROW;
    V_ROWS           T_FLIGHT_ROWS;
    V_CANDIDATE_COUNT PLS_INTEGER := 0;
    V_INVALID_COUNT   PLS_INTEGER := 0;
    V_SAME_COUNT      PLS_INTEGER := 0;
    V_UPDATED_COUNT   PLS_INTEGER := 0;
    V_CONFLICT_COUNT  PLS_INTEGER := 0;
BEGIN
    SAVEPOINT EOBT_FPL_UPDATE_BEGIN;

    -- Lay het ket qua function TRUOC khi UPDATE, moi ID chi tinh mot lan.
    -- Khong goi function doc cung bang trong menh de UPDATE SET.
    SELECT G.ID, G.FLIGHT_ID, G.FLIGHTDATE, G.FLIGHTNBR,
           G.FROM_AIRP, G.TO_AIRP, G.EOBT,
           ATFM.FN_EOBT_FPL_BY_ID(G.ID)
      BULK COLLECT INTO V_ROWS
      FROM T_DAY_FLIGHTS_GOINGON G
     WHERE G.FLIGHTDATE >= V_FLIGHT_DAY
       AND G.FLIGHTDATE <  V_FLIGHT_DAY + 1
       AND G.PERMTYPE = 'LD'
       AND NVL(UPPER(TRIM(G.LETTER_TYPE)), '#') <> 'CNL'
       AND UPPER(NVL(G.REMARK, '#')) NOT LIKE '%CNL%'
       AND NOT EXISTS
       (
           SELECT 1
           FROM T_FLIGHTCANCEL B
           WHERE B.FLIGHTDATE = TO_CHAR(G.FLIGHTDATE, 'DD-Mon-YY')
             AND B.CALLSIGN = G.FLIGHTNBR
             AND B.FROM_AIRP = G.FROM_AIRP
             AND B.TO_AIRP = G.TO_AIRP
       )
     ORDER BY G.ID;

    FOR I IN 1 .. V_ROWS.COUNT LOOP
        IF V_ROWS(I).NEW_EOBT IS NULL
           OR NOT REGEXP_LIKE(V_ROWS(I).NEW_EOBT,
               '^(0[1-9]|[12][0-9]|3[01])([01][0-9]|2[0-3])[0-5][0-9]$')
           OR SUBSTR(V_ROWS(I).NEW_EOBT, 1, 2) <> TO_CHAR(V_ROWS(I).FLIGHTDATE, 'DD')
        THEN
            -- Bao ve khi function tra NULL/HHMM/sai dinh dang: giu nguyen EOBT cu.
            V_INVALID_COUNT := V_INVALID_COUNT + 1;
        ELSIF V_ROWS(I).OLD_EOBT = V_ROWS(I).NEW_EOBT THEN
            V_SAME_COUNT := V_SAME_COUNT + 1;
        ELSE
            V_CANDIDATE_COUNT := V_CANDIDATE_COUNT + 1;
            DBMS_OUTPUT.PUT_LINE('ID=' || V_ROWS(I).ID
                || '; FLIGHT_ID=' || V_ROWS(I).FLIGHT_ID
                || '; ' || V_ROWS(I).FLIGHTNBR
                || ' ' || V_ROWS(I).FROM_AIRP || '-' || V_ROWS(I).TO_AIRP
                || '; EOBT: ' || NVL(V_ROWS(I).OLD_EOBT, '(NULL)')
                || ' -> ' || V_ROWS(I).NEW_EOBT);

            IF V_APPLY_UPDATE THEN
                UPDATE T_DAY_FLIGHTS_GOINGON G
                   SET G.EOBT = V_ROWS(I).NEW_EOBT
                 WHERE G.ID = V_ROWS(I).ID
                   -- Khong ghi nham neu dong dich vua doi thong tin chuyen bay.
                   AND (G.FLIGHT_ID = V_ROWS(I).FLIGHT_ID
                        OR (G.FLIGHT_ID IS NULL AND V_ROWS(I).FLIGHT_ID IS NULL))
                   AND G.FLIGHTDATE = V_ROWS(I).FLIGHTDATE
                   AND G.FLIGHTNBR = V_ROWS(I).FLIGHTNBR
                   AND G.FROM_AIRP = V_ROWS(I).FROM_AIRP
                   AND G.TO_AIRP = V_ROWS(I).TO_AIRP
                   -- Khong ghi de EOBT vua duoc phien khac cap nhat.
                   AND (G.EOBT = V_ROWS(I).OLD_EOBT
                        OR (G.EOBT IS NULL AND V_ROWS(I).OLD_EOBT IS NULL))
                   -- Kiem tra lai nguyen bo loc ngay truoc luc ghi.
                   AND G.FLIGHTDATE >= V_FLIGHT_DAY
                   AND G.FLIGHTDATE <  V_FLIGHT_DAY + 1
                   AND G.PERMTYPE = 'LD'
                   AND NVL(UPPER(TRIM(G.LETTER_TYPE)), '#') <> 'CNL'
                   AND UPPER(NVL(G.REMARK, '#')) NOT LIKE '%CNL%'
                   AND NOT EXISTS
                   (
                       SELECT 1
                       FROM T_FLIGHTCANCEL B
                       WHERE B.FLIGHTDATE = TO_CHAR(G.FLIGHTDATE, 'DD-Mon-YY')
                         AND B.CALLSIGN = G.FLIGHTNBR
                         AND B.FROM_AIRP = G.FROM_AIRP
                         AND B.TO_AIRP = G.TO_AIRP
                   );
                IF SQL%ROWCOUNT = 1 THEN
                    V_UPDATED_COUNT := V_UPDATED_COUNT + 1;
                ELSE
                    V_CONFLICT_COUNT := V_CONFLICT_COUNT + 1;
                    DBMS_OUTPUT.PUT_LINE('BO QUA ID=' || V_ROWS(I).ID
                        || ': dong da thay doi/khong con thoa bo loc.');
                END IF;
            END IF;
        END IF;
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('Ngay bay=' || TO_CHAR(V_FLIGHT_DAY, 'DD-MM-YYYY')
        || '; Tong sau loc=' || V_ROWS.COUNT
        || '; EOBT khong hop le/NULL=' || V_INVALID_COUNT
        || '; EOBT da dung=' || V_SAME_COUNT
        || '; Can doi=' || V_CANDIDATE_COUNT);
    IF V_APPLY_UPDATE THEN
        DBMS_OUTPUT.PUT_LINE('Da UPDATE=' || V_UPDATED_COUNT
            || '; Bo qua do thay doi dong=' || V_CONFLICT_COUNT
            || '. CHUA COMMIT; kiem tra truoc khi COMMIT hoac ROLLBACK.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('CHI XEM TRUOC, chua UPDATE. Doi V_APPLY_UPDATE := TRUE de cap nhat.');
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO EOBT_FPL_UPDATE_BEGIN;
        RAISE;
END;
/

-- Sau khi chay che do UPDATE, xem lai ket qua trong CUNG phien ket noi:
SELECT G.ID, G.FLIGHT_ID, G.FLIGHTDATE, G.FLIGHTNBR,
       G.FROM_AIRP, G.TO_AIRP, G.EOBT
FROM T_DAY_FLIGHTS_GOINGON G
WHERE G.FLIGHTDATE >= DATE '2026-11-20'
  AND G.FLIGHTDATE <  DATE '2026-11-21'
  AND G.PERMTYPE = 'LD'
  AND NVL(UPPER(TRIM(G.LETTER_TYPE)), '#') <> 'CNL'
  AND UPPER(NVL(G.REMARK, '#')) NOT LIKE '%CNL%'
  AND NOT EXISTS
  (
      SELECT 1 FROM T_FLIGHTCANCEL B
      WHERE B.FLIGHTDATE = TO_CHAR(G.FLIGHTDATE, 'DD-Mon-YY')
        AND B.CALLSIGN = G.FLIGHTNBR
        AND B.FROM_AIRP = G.FROM_AIRP
        AND B.TO_AIRP = G.TO_AIRP
  )
ORDER BY G.ID;

-- Chi chay MOT trong hai lenh duoi sau khi kiem tra:
-- COMMIT;
-- ROLLBACK;
