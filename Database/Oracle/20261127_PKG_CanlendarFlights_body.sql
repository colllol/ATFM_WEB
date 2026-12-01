-- Return: 1 inserted, 2 already exists, 0 source missing, -2 invalid input/date,
-- -3 rolled back, -4 source busy, -5 ambiguous source FLIGHT_ID.
CREATE OR REPLACE PACKAGE BODY ATFM.PKG_CanlendarFlights
AS
    PROCEDURE moveGoingOn
    (
        P_FLIGHT_ID IN NUMBER,
        P_OUT OUT NUMBER
    )
    IS
        L_ROWID ROWID;
        L_SOURCE T_DAY_FLIGHTS%ROWTYPE;
        L_COUNT NUMBER;
        L_ERROR_CODE NUMBER;
        L_ERROR_TEXT VARCHAR2(200 CHAR);
    BEGIN
        P_OUT := -2;
        IF P_FLIGHT_ID IS NULL OR P_FLIGHT_ID <= 0
           OR P_FLIGHT_ID <> TRUNC(P_FLIGHT_ID) THEN
            RETURN;
        END IF;

        SAVEPOINT CALENDAR_GOINGON_BEGIN;
        BEGIN
            -- The source lock serializes requests through this procedure.
            -- No ROWNUM/FETCH FIRST: duplicated source IDs must not pick a row arbitrarily.
            SELECT S.ROWID INTO L_ROWID
            FROM T_DAY_FLIGHTS S
            WHERE S.FLIGHT_ID = P_FLIGHT_ID
            FOR UPDATE NOWAIT;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                ROLLBACK TO CALENDAR_GOINGON_BEGIN;
                P_OUT := 0;
                RETURN;
            WHEN TOO_MANY_ROWS THEN
                ROLLBACK TO CALENDAR_GOINGON_BEGIN;
                P_OUT := -5;
                RETURN;
        END;

        SELECT S.* INTO L_SOURCE
        FROM T_DAY_FLIGHTS S
        WHERE S.ROWID = L_ROWID;

        IF L_SOURCE.FLIGHTDATE IS NULL THEN
            ROLLBACK TO CALENDAR_GOINGON_BEGIN;
            RETURN;
        END IF;

        -- Do not create a second copy after GoingOn times, CallSign or route have changed.
        -- A C/S row for a DIFFERENT day is not the same destination flight.
        SELECT COUNT(*) INTO L_COUNT
        FROM T_DAY_FLIGHTS_GOINGON G
        WHERE G.FLIGHT_ID = P_FLIGHT_ID
          AND G.FLIGHTDATE >= TRUNC(L_SOURCE.FLIGHTDATE)
          AND G.FLIGHTDATE < TRUNC(L_SOURCE.FLIGHTDATE) + 1;
        IF L_COUNT > 0 THEN
            ROLLBACK TO CALENDAR_GOINGON_BEGIN;
            P_OUT := 2;
            RETURN;
        END IF;

        -- Exactly the requested 42-column mapping; ID comes from the existing trigger.
        -- Omitted columns (e.g. MOVEFINISH/ISMESSAGEBIND) use their database defaults.
        INSERT INTO T_DAY_FLIGHTS_GOINGON
        (
            FLIGHT_ID, FLIGHT_PK, PERM_ID, PERMNBR, PERMTYPE, FLIGHT_TYPE,
            PURPOSE, CRAFT_ID, MTOW, VALIDHOURS, DATE_OLD, FLIGHTDATE,
            FLIGHTNBR, REGISTRATION, FROM_AIRP, TO_AIRP, ETD, ETA,
            ATD, ATA, VIA, STATUS, LETTERNBR_PK, NBR, LASTUSER, OPER_ID,
            CRAFT_TYPE, PLAN_STATUS, REMARK, STT, CODE, DOF, HASPERM,
            CHANGEVALUE, STATUSFLIGHT, HASTIMEVALID, CHECKCHANGE, ISFIR,
            ROUTE, ROUTE_TT, ISSCHEDULE, ISACCESS
        )
        SELECT
            OROW.FLIGHT_ID, OROW.FLIGHT_PK, OROW.PERM_ID, OROW.PERMNBR, OROW.PERMTYPE, OROW.FLIGHT_TYPE,
            OROW.PURPOSE, OROW.CRAFT_ID, OROW.MTOW, OROW.VALIDHOURS, OROW.DATE_OLD, OROW.FLIGHTDATE,
            OROW.FLIGHTNBR, OROW.REGISTRATION, OROW.FROM_AIRP, OROW.TO_AIRP, OROW.ETD, OROW.ETA,
            OROW.ATD, OROW.ATA, OROW.VIA, OROW.STATUS, OROW.LETTERNBR_PK, OROW.NBR, OROW.LASTUSER, OROW.OPER_ID,
            OROW.CRAFT_TYPE, OROW.PLAN_STATUS, OROW.REMARK, OROW.STT, OROW.CODE, OROW.DOF, OROW.HASPERM,
            OROW.CHANGEVALUE, OROW.STATUSFLIGHT, OROW.HASTIMEVALID, OROW.CHECKCHANGE, OROW.ISFIR,
            OROW.ROUTE, OROW.ROUTE_TT, OROW.ISSCHEDULE, OROW.ISACCESS
        FROM T_DAY_FLIGHTS OROW
        WHERE OROW.ROWID = L_ROWID;

        IF SQL%ROWCOUNT <> 1 THEN
            RAISE_APPLICATION_ERROR(-20071, 'Expected exactly one calendar source row.');
        END IF;
        COMMIT;
        P_OUT := 1;
    EXCEPTION
        WHEN OTHERS THEN
            L_ERROR_CODE := SQLCODE;
            L_ERROR_TEXT := SUBSTR('FLIGHT_ID=' || P_FLIGHT_ID || '; ' || SQLERRM, 1, 200);
            ROLLBACK TO CALENDAR_GOINGON_BEGIN;
            IF L_ERROR_CODE = -54 THEN P_OUT := -4; ELSE P_OUT := -3; END IF;
            BEGIN
                PROCESS_PKG.ADD_ERROR_LOG('PKG_CanlendarFlights.moveGoingOn', L_ERROR_CODE, L_ERROR_TEXT);
            EXCEPTION WHEN OTHERS THEN NULL;
            END;
    END moveGoingOn;
END PKG_CanlendarFlights;
/
