-- Thay the procedure nay trong PACKAGE BODY ATFM.A_TEST_SEARCH.
-- Khong chay rieng nhu mot standalone CREATE PROCEDURE.
-- Giu nguyen declaration trong package specification.
-- P_ID la FLIGHT_ID (giu nguyen giao dien goi hien tai).
-- P_OUT: 1 = thanh cong; -1 = ID khong hop le/khong tim thay/co loi.
-- CNL vao T_CANCELED_FLIGHTS; cac trang thai khac vao T_FINISHED_FLIGHTS.
-- Khong xoa/sua cac ban ghi da chuyen nham sang bang khac tu truoc.
-- Cho phep nhieu dong cung FLIGHT_ID neu noi dung chuyen bay giong nhau.
-- Khong tu chon MAX/ROWNUM khi cac dong cung FLIGHT_ID khac noi dung.

PROCEDURE MOVEFINISH_GOINGON
(
    P_ID   NUMBER,
    P_USER VARCHAR2,
    P_OUT  OUT NUMBER
)
IS
    V_LETTER_TYPE T_DAY_FLIGHTS_GOINGON.LETTER_TYPE%TYPE;
    V_SOURCE_COUNT NUMBER := 0;
    V_CNL_COUNT    NUMBER := 0;
    V_VARIANTS     NUMBER;
    PCOUNT        NUMBER;
    V_ERROR_CODE  NUMBER;
    V_ERROR_TEXT  VARCHAR2(200 CHAR);
BEGIN
    P_OUT := -1;

    IF P_ID IS NULL OR P_ID <= 0 THEN
        RETURN;
    END IF;

    SAVEPOINT MOVEFINISH_GOINGON_BEGIN;

    -- FLIGHT_ID khong phai khoa chinh ID: co the co nhieu dong nguon.
    -- Cursor khoa tat ca dong, khong dung scalar SELECT INTO gay ORA-01422.
    FOR R IN
    (
        SELECT G.ID, UPPER(TRIM(G.LETTER_TYPE)) AS LETTER_TYPE
        FROM T_DAY_FLIGHTS_GOINGON G
        WHERE G.FLIGHT_ID = P_ID
        ORDER BY G.ID
        FOR UPDATE
    )
    LOOP
        V_SOURCE_COUNT := V_SOURCE_COUNT + 1;
        IF R.LETTER_TYPE = 'CNL' THEN
            V_CNL_COUNT := V_CNL_COUNT + 1;
        END IF;
    END LOOP;

    IF V_SOURCE_COUNT = 0 THEN
        RETURN;
    END IF;

    IF V_CNL_COUNT > 0 AND V_CNL_COUNT < V_SOURCE_COUNT THEN
        RAISE_APPLICATION_ERROR(-20041,
            'FLIGHT_ID=' || P_ID || ' co dong CNL va dong khong CNL. '
            || 'Can xac dinh dung ID dong chuyen bay.');
    END IF;

    -- Chi gom ban sao: bo qua ID/metadata, nhung khong bo qua noi dung bay.
    SELECT COUNT(*)
      INTO V_VARIANTS
      FROM
      (
          SELECT DISTINCT
              G.FLIGHT_ID, G.FLIGHT_PK, G.PERM_ID, G.PERMNBR, G.OPER_ID,
              G.PERMTYPE, G.FLIGHT_TYPE, G.PURPOSE, G.CRAFT_ID, G.MTOW,
              G.VALIDHOURS, G.DATE_OLD, G.FLIGHTDATE, G.FLIGHTNBR,
              G.REGISTRATION, G.FROM_AIRP, G.TO_AIRP, G.ETD, G.ETA,
              G.ATD, G.ATA, G.VIA, G.ROUTE_TT, G.CRAFT_TYPE,
              G.REMARK, G.ISMESSAGEBIND
          FROM T_DAY_FLIGHTS_GOINGON G
          WHERE G.FLIGHT_ID = P_ID
      );

    IF V_VARIANTS <> 1 THEN
        RAISE_APPLICATION_ERROR(-20042,
            'FLIGHT_ID=' || P_ID || ' co nhieu noi dung chuyen bay. '
            || 'Can xac dinh dung ID, ngay bay va chang bay.');
    END IF;

    IF V_CNL_COUNT = V_SOURCE_COUNT THEN
        V_LETTER_TYPE := 'CNL';
    ELSE
        V_LETTER_TYPE := NULL;
    END IF;

    IF V_LETTER_TYPE = 'CNL' THEN
        SELECT COUNT(*)
          INTO PCOUNT
          FROM T_CANCELED_FLIGHTS
         WHERE FLIGHT_ID = P_ID;

        IF PCOUNT = 0 THEN
            -- Cung mapping voi luong REMOVE_CANCELED_FLIGHTS hien co.
            INSERT INTO T_CANCELED_FLIGHTS
            (
                FLIGHT_ID, FLIGHT_PK, PERM_ID, PERMNBR, OPER_ID,
                PERMTYPE, FLIGHT_TYPE, PURPOSE, CRAFT_ID, MTOW,
                VALIDHOURS, DATE_OLD, FLIGHTDATE, FLIGHTNBR,
                REGISTRATION, FROM_AIRP, TO_AIRP, ETD, ETA,
                ATD, ATA, VIA, CRAFT_TYPE, REMARK, STT
            )
            SELECT DISTINCT
                G.FLIGHT_ID, G.FLIGHT_PK, G.PERM_ID, G.PERMNBR, G.OPER_ID,
                G.PERMTYPE, G.FLIGHT_TYPE, G.PURPOSE, G.CRAFT_ID, G.MTOW,
                G.VALIDHOURS, G.DATE_OLD, G.FLIGHTDATE, G.FLIGHTNBR,
                G.REGISTRATION, G.FROM_AIRP, G.TO_AIRP, G.ETD, G.ETA,
                G.ATD, G.ATA, G.VIA, G.CRAFT_TYPE, G.REMARK, 1
            FROM T_DAY_FLIGHTS_GOINGON G
            WHERE G.FLIGHT_ID = P_ID;

            IF SQL%ROWCOUNT <> 1 THEN
                RAISE_APPLICATION_ERROR(-20043,
                    'Khong ghi duoc dung 1 dong T_CANCELED_FLIGHTS.');
            END IF;
        END IF;
    ELSE
        SELECT COUNT(*)
          INTO PCOUNT
          FROM T_FINISHED_FLIGHTS
         WHERE FLIGHT_ID = P_ID;

        IF PCOUNT = 0 THEN
            -- Giu nguyen mapping cua nhanh chuyen hoan thanh ban dau.
            INSERT INTO T_FINISHED_FLIGHTS
            (
                FLIGHT_ID, FLIGHT_PK, PERM_ID, PERMNBR, OPER_ID,
                PERMTYPE, FLIGHT_TYPE, PURPOSE, CRAFT_ID, MTOW,
                VALIDHOURS, DATE_OLD, FLIGHTDATE, FLIGHTNBR,
                REGISTRATION, FROM_AIRP, TO_AIRP, ETD, ETA,
                ATD, ATA, VIA, FPL_VIA, CRAFT_TYPE, REMARK,
                REAL_CRAFT_TYPE, ISMESSAGEBIND
            )
            SELECT DISTINCT
                G.FLIGHT_ID, G.FLIGHT_PK, G.PERM_ID, G.PERMNBR, G.OPER_ID,
                G.PERMTYPE, G.FLIGHT_TYPE, G.PURPOSE, G.CRAFT_ID, G.MTOW,
                G.VALIDHOURS, G.DATE_OLD, G.FLIGHTDATE, G.FLIGHTNBR,
                G.REGISTRATION, G.FROM_AIRP, G.TO_AIRP,
                ATFM.DAY_WORKING.ADD_DAY_TO_TIME(G.FLIGHTDATE, G.ETD),
                ATFM.DAY_WORKING.ADD_DAY_TO_TIME(G.FLIGHTDATE, G.ETA),
                G.ATD, G.ATA,
                ATFM.DAY_WORKING.ROUTE_NAME(G.FROM_AIRP, G.TO_AIRP),
                G.ROUTE_TT, G.CRAFT_TYPE, G.REMARK,
                C.MA, G.ISMESSAGEBIND
            FROM T_DAY_FLIGHTS_GOINGON G
            LEFT JOIN M_CRAFT_TYPE C ON G.CRAFT_ID = C.CRAFT_ID
            WHERE G.FLIGHT_ID = P_ID;

            IF SQL%ROWCOUNT <> 1 THEN
                RAISE_APPLICATION_ERROR(-20044,
                    'Khong ghi duoc dung 1 dong T_FINISHED_FLIGHTS.');
            END IF;
        END IF;
    END IF;

    -- Chi danh dau da chuyen sau khi bang dich da co ban ghi.
    UPDATE T_DAY_FLIGHTS_GOINGON
       SET MOVEFINISH = 1,
           LASTUSER = P_USER
     WHERE FLIGHT_ID = P_ID;

    COMMIT;
    P_OUT := 1;
EXCEPTION
    WHEN OTHERS THEN
        V_ERROR_CODE := SQLCODE;
        V_ERROR_TEXT := SUBSTR('FLIGHT_ID=' || P_ID || '; ' || SQLERRM, 1, 200);
        ROLLBACK TO MOVEFINISH_GOINGON_BEGIN;
        P_OUT := -1;

        -- Loi ghi log khong duoc lam mat ket qua -1 tra ve API.
        BEGIN
            PROCESS_PKG.ADD_ERROR_LOG(
                'A_TEST_SEARCH.MOVEFINISH_GOINGON',
                V_ERROR_CODE,
                V_ERROR_TEXT
            );
        EXCEPTION
            WHEN OTHERS THEN NULL;
        END;
END MOVEFINISH_GOINGON;
