
-- ============================================================================
-- Full deployment script: ATFM.PERM_PKG specification + package body
-- Date: 2026-10-28
--
-- Change in PAcceptedPermSC:
--   1. Render schedule as before.
--   2. Set T_PERMMASTER_SC.ISACCEPT = 1 in the same transaction.
--   3. Return 1 only after both operations succeed.
--
-- Run with Oracle user ATFM by "Execute SQL Script" (not one statement).
-- This file intentionally contains no SQL*Plus SET commands, so it can be
-- executed directly in DBeaver.
-- ============================================================================

DECLARE
    l_user_count   PLS_INTEGER;
    l_column_count PLS_INTEGER;
BEGIN
    SELECT COUNT(*)
      INTO l_user_count
      FROM USER_USERS
     WHERE USERNAME = 'ATFM';

    IF l_user_count <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20951,
            'Hay ket noi dung schema ATFM truoc khi chay script'
        );
    END IF;

    SELECT COUNT(*)
      INTO l_column_count
      FROM USER_TAB_COLUMNS
     WHERE TABLE_NAME = 'T_PERMMASTER_SC'
       AND COLUMN_NAME = 'ISACCEPT';

    IF l_column_count = 0 THEN
        EXECUTE IMMEDIATE
            'ALTER TABLE ATFM.T_PERMMASTER_SC '
            || 'ADD (ISACCEPT NUMBER(1) DEFAULT 0 NOT NULL)';
    ELSIF l_column_count <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20952,
            'Cot ATFM.T_PERMMASTER_SC.ISACCEPT khong hop le'
        );
    END IF;
END;
/

-- PAcceptedPermNO ghi them mot dong ACCEPTED khong gan voi chi tiet chuyen bay.
-- Cap nhat cau truc lich su truoc khi bien dich package de script nay co the
-- trien khai doc lap, khong phu thuoc viec da chay script migration rieng.
DECLARE
    l_table_count      PLS_INTEGER;
    l_constraint_count PLS_INTEGER;
BEGIN
    SELECT COUNT(*)
      INTO l_table_count
      FROM USER_TABLES
     WHERE TABLE_NAME = 'T_PERMDETAIL_NO_ACTION_HISTORY';

    IF l_table_count <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20953,
            'Chua co bang T_PERMDETAIL_NO_ACTION_HISTORY'
        );
    END IF;

    EXECUTE IMMEDIATE
        'ALTER TABLE ATFM.T_PERMDETAIL_NO_ACTION_HISTORY ' ||
        'MODIFY (PERM_DETAIL_ID NULL)';

    SELECT COUNT(*)
      INTO l_constraint_count
      FROM USER_CONSTRAINTS
     WHERE TABLE_NAME = 'T_PERMDETAIL_NO_ACTION_HISTORY'
       AND CONSTRAINT_NAME = 'CK_T_PERMDETAIL_NO_ACTION_TYP';

    IF l_constraint_count > 0 THEN
        EXECUTE IMMEDIATE
            'ALTER TABLE ATFM.T_PERMDETAIL_NO_ACTION_HISTORY ' ||
            'DROP CONSTRAINT CK_T_PERMDETAIL_NO_ACTION_TYP';
    END IF;

    EXECUTE IMMEDIATE
        'ALTER TABLE ATFM.T_PERMDETAIL_NO_ACTION_HISTORY ' ||
        'ADD CONSTRAINT CK_T_PERMDETAIL_NO_ACTION_TYP ' ||
        'CHECK (ACTION_TYPE IN (''INSERT'', ''UPDATE'', ''DELETE'', ''ACCEPTED''))';
END;
/

-- PAcceptedPermSC cung ghi mot dong ACCEPTED khong gan voi chi tiet chuyen bay.
DECLARE
    l_table_count      PLS_INTEGER;
    l_constraint_count PLS_INTEGER;
BEGIN
    SELECT COUNT(*)
      INTO l_table_count
      FROM USER_TABLES
     WHERE TABLE_NAME = 'T_PERMDETAIL_SC_ACTION_HISTORY';

    IF l_table_count <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20954,
            'Chua co bang T_PERMDETAIL_SC_ACTION_HISTORY'
        );
    END IF;

    EXECUTE IMMEDIATE
        'ALTER TABLE ATFM.T_PERMDETAIL_SC_ACTION_HISTORY ' ||
        'MODIFY (PERM_DETAIL_ID NULL)';

    SELECT COUNT(*)
      INTO l_constraint_count
      FROM USER_CONSTRAINTS
     WHERE TABLE_NAME = 'T_PERMDETAIL_SC_ACTION_HISTORY'
       AND CONSTRAINT_NAME = 'CK_T_PERMDETAIL_SC_ACTION_TYP';

    IF l_constraint_count > 0 THEN
        EXECUTE IMMEDIATE
            'ALTER TABLE ATFM.T_PERMDETAIL_SC_ACTION_HISTORY ' ||
            'DROP CONSTRAINT CK_T_PERMDETAIL_SC_ACTION_TYP';
    END IF;

    EXECUTE IMMEDIATE
        'ALTER TABLE ATFM.T_PERMDETAIL_SC_ACTION_HISTORY ' ||
        'ADD CONSTRAINT CK_T_PERMDETAIL_SC_ACTION_TYP ' ||
        'CHECK (ACTION_TYPE IN (''INSERT'', ''UPDATE'', ''DELETE'', ''ACCEPTED''))';
END;
/

CREATE OR REPLACE EDITIONABLE PACKAGE "ATFM"."PERM_PKG" AS
    TYPE T_CURSOR IS REF CURSOR;
   ---------------------------------------PERMDETAIL_NO -------------------------------------------------
  PROCEDURE PERMDETAIL_NO_RestoreRecord(P_ID number,
                                        P_Version int,
                                        P_IdUser varchar2,
                                        P_Out out number);
  PROCEDURE PERMDETAIL_NO_GET_COUNT( P_WHERE VARCHAR2,
								     P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMDETAIL_NO_GET_PAGE(P_PAGE_SIZE IN int,
							       P_PAGE_INDEX IN INT,
							       P_WHERE VARCHAR2,
							       P_OUT_CURSOR OUT T_CURSOR);
  procedure PermDetail_No_GetBySearch(p_PERM_ID        VARCHAR2,
								 p_CRAFT_ID        VARCHAR2,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 --p_LASTMODIFY date,
								 --p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 --p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND varchar2,
                                 p_PageSize int,
                                 p_PageIndex int,
                                 p_rStart number,
                                 p_rFinish number,
							     P_RETURN_CODE OUT T_CURSOR);
procedure PermDetail_No_GetBySearch_New(p_PERM_ID        VARCHAR2,
								 p_CRAFT_ID        VARCHAR2,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 --p_LASTMODIFY date,
								 --p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 --p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND varchar2,
                                 p_PageSize int,
                                 p_PageIndex int,
                                 p_rStart number,
                                 p_rFinish number,
							     P_RETURN_CODE OUT T_CURSOR);

  PROCEDURE PERMDETAIL_NO_GET_PAGE_EXPORT(P_WHERE VARCHAR2,
									      P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMDETAIL_NO_GET_ID(p_ID          NUMBER,
							     P_OUT_CURSOR  OUT T_CURSOR);
  PROCEDURE PERMDETAIL_NO_GET_ALL(
							      P_OUT_CURSOR  OUT T_CURSOR);
       -----------------------------------------------------------------
  PROCEDURE PERMDETAIL_NO_INSERT(
								 p_PERM_ID        NUMBER,
								 p_CRAFT_ID        NUMBER,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND varchar2,
							     P_RETURN_CODE OUT NUMBER);
       -----------------------------------------------------------------
  PROCEDURE PERMDETAIL_NO_DELETE(p_ID NUMBER,
							     P_RETURN_CODE OUT NUMBER);
       -----------------------------------------------------------------
  PROCEDURE PERMDETAIL_NO_UPDATE(p_ID NUMBER,
						         p_FLIGHT_PK        NUMBER,
								 p_PERM_ID        NUMBER,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW        NUMBER,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND VARCHAR2,
							     P_RETURN_CODE OUT NUMBER);

PROCEDURE PERMDETAIL_NO_UPDATE_GEN_BACK(p_ID NUMBER,
						         p_FLIGHT_PK        NUMBER,
								 p_PERM_ID        NUMBER,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW        NUMBER,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND VARCHAR2,
							     P_RETURN_CODE OUT NUMBER);
  ---------------------------------------PERMDETAIL_SC -------------------------------------------------
  PROCEDURE PERMDETAIL_SC_RestoreRecord(P_ID number,
                                        P_Version int,
                                        P_IdUser varchar2,
                                        P_Out out number);
  PROCEDURE PERMDETAIL_SC_GET_COUNT( P_WHERE VARCHAR2,
								     P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMDETAIL_SC_GET_PAGE(P_PAGE_SIZE IN int,
							       P_PAGE_INDEX IN INT,
							       P_WHERE VARCHAR2,
							       P_OUT_CURSOR OUT T_CURSOR);
    procedure PermDetail_SC_GetBySerach(
                                 p_PERM_ID VARCHAR2,							
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        VARCHAR2,
								 p_MTOW VARCHAR2,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,								
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
                                 p_PageSize int,
                                 p_PageIndex int,
                                 p_rStart number,
                                 p_rFinish number,
                                 P_RETURN_CODE OUT T_CURSOR);


procedure PermDetail_SC_GetBySerach_New(
                                 p_PERM_ID VARCHAR2,							
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        VARCHAR2,
								 p_MTOW VARCHAR2,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,								
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
                                 p_PageSize int,
                                 p_PageIndex int,
                                 p_rStart number,
                                 p_rFinish number,
                                 P_RETURN_CODE OUT T_CURSOR);

  PROCEDURE PERMDETAIL_SC_GET_PAGE_EXPORT(P_WHERE VARCHAR2,
									      P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMDETAIL_SC_GET_ID(p_ID          NUMBER,
							     P_OUT_CURSOR  OUT T_CURSOR);
  PROCEDURE PERMDETAIL_SC_GET_ALL(
							      P_OUT_CURSOR  OUT T_CURSOR);
       -----------------------------------------------------------------
  PROCEDURE PERMDETAIL_SC_INSERT(
                                 p_PERM_ID number,							
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW NUMBER,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,								
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
							     P_RETURN_CODE OUT NUMBER);
       -----------------------------------------------------------------
  PROCEDURE PERMDETAIL_SC_DELETE(p_ID NUMBER,
							     P_RETURN_CODE OUT NUMBER);
       -----------------------------------------------------------------
  PROCEDURE PERMDETAIL_SC_UPDATE(p_ID NUMBER,
						         p_FLIGHT_PK        NUMBER,
								 p_PERM_ID        NUMBER,
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW NUMBER,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
							     P_RETURN_CODE OUT NUMBER);



PROCEDURE PERMDETAIL_SC_UPDATE_GEN_BACK(p_ID NUMBER,
						         p_FLIGHT_PK        NUMBER,
								 p_PERM_ID        NUMBER,
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW NUMBER,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
							     P_RETURN_CODE OUT NUMBER);
  ---------------------------------------PERMMASTER_NO -------------------------------------------------
  PROCEDURE PERMMASTER_NO_RestoreRecord(P_ID number,
                                        P_Version int,
                                        P_IdUser varchar2,
                                        P_Out out number);
  PROCEDURE PERMMASTER_NO_GET_COUNT( P_WHERE VARCHAR2,
								     P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMMASTER_NO_GET_PAGE(P_PAGE_SIZE IN int,
							       P_PAGE_INDEX IN INT,
							       P_WHERE VARCHAR2,
							       P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMMASTER_NO_GET_PAGE_EXPORT(P_WHERE VARCHAR2,
									      P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMMASTER_NO_GET_ID(p_ID          NUMBER,
							     P_OUT_CURSOR  OUT T_CURSOR);
  PROCEDURE PERMMASTER_NO_GET_ALL(
							      P_OUT_CURSOR  OUT T_CURSOR);
       -----------------------------------------------------------------
  PROCEDURE PERMMASTER_NO_INSERT(p_ID   NUMBER,
                                 p_PERM_ID        NUMBER,
								 p_PERMNBR_ID       VARCHAR2,
								 p_AUTHOR_ID      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
                                 p_FLIGHTTYPE VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
							     p_PERMDATE DATE,
								 p_OPER_ID VARCHAR2,
								 p_REFERENCE VARCHAR2,
								 p_VALIDHOURS NUMBER,
								 p_STATUS VARCHAR2,
								 p_LASTUSER VARCHAR2,
								 p_LASTMODIFY DATE,
                                 p_BILLINGADDRESS varchar2,
                                 p_PERMCONTENT varchar2,
							     P_RETURN_CODE OUT NUMBER);
       -----------------------------------------------------------------
  PROCEDURE PERMMASTER_NO_DELETE(p_ID NUMBER,
							     P_RETURN_CODE OUT NUMBER);
       -----------------------------------------------------------------
  PROCEDURE PERMMASTER_NO_UPDATE(p_ID NUMBER,
						         p_PERM_ID        NUMBER,
								 p_PERMNBR_ID       VARCHAR2,
								 p_AUTHOR_ID      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
                                 p_FLIGHTTYPE VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
							     p_PERMDATE DATE,
								 p_OPER_ID VARCHAR2,
								 p_REFERENCE VARCHAR2,
								 p_VALIDHOURS NUMBER,
								 p_STATUS VARCHAR2,
								 p_LASTUSER VARCHAR2,
								 p_LASTMODIFY DATE,
                                 p_BILLINGADDRESS varchar2,
                                 p_PERMCONTENT clob,
							     P_RETURN_CODE OUT NUMBER);
  ---------------------------------------PERMMASTER_SC -------------------------------------------------
  PROCEDURE PERMMASTER_SC_RestoreRecord(P_ID number,
                                        P_Version int,
                                        P_IdUser varchar2,
                                        P_Out out number);
  PROCEDURE PERMMASTER_SC_GET_COUNT( P_WHERE VARCHAR2,
								     P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMMASTER_SC_GET_PAGE(P_PAGE_SIZE IN int,
							       P_PAGE_INDEX IN INT,
							       P_WHERE VARCHAR2,
							       P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMMASTER_SC_GET_PAGE_EXPORT(P_WHERE VARCHAR2,
									      P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMMASTER_SC_GET_ID(p_ID          NUMBER,
							     P_OUT_CURSOR  OUT T_CURSOR);
  PROCEDURE PERMMASTER_SC_GET_ALL(
							      P_OUT_CURSOR  OUT T_CURSOR);
       -----------------------------------------------------------------
  PROCEDURE PERMMASTER_SC_INSERT(
								 p_PERMNBR_ID       VARCHAR2,
								 p_AUTHOR_ID      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
                                 p_FLIGHTTYPE VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
								 p_SEASON VARCHAR2,
							     p_PERMDATE DATE,
								 p_OPER_ID VARCHAR2,
								 p_REFERENCE VARCHAR2,
								 p_VALIDHOURS NUMBER,
								 p_BEGINDATE DATE,
								 p_ENDDATE DATE,
								 p_LASTUSER VARCHAR2,
								 p_STATUS         VARCHAR2,
                                 p_PermContent varchar2,
                                 p_BillingAddress varchar2,
							     P_RETURN_CODE OUT NUMBER);
       -----------------------------------------------------------------
  PROCEDURE PERMMASTER_SC_DELETE(p_ID NUMBER,
							     P_RETURN_CODE OUT NUMBER);
       -----------------------------------------------------------------
  PROCEDURE PERMMASTER_SC_UPDATE(p_ID NUMBER,
						         p_PERM_ID        NUMBER,
								 p_PERMNBR_ID       VARCHAR2,
								 p_AUTHOR_ID      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
                                 p_FLIGHTTYPE VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
								 p_SEASON VARCHAR2,
							     p_PERMDATE DATE,
								 p_OPER_ID VARCHAR2,
								 p_REFERENCE VARCHAR2,
								 p_VALIDHOURS NUMBER,
								 p_BEGINDATE DATE,
								 p_ENDDATE DATE,								
								 p_LASTMODIFY DATE,
								 p_LASTUSER VARCHAR2,
								 p_STATUS         VARCHAR2,
                                 p_PermContent clob,
                                 p_BillingAddress varchar2,
							     P_RETURN_CODE OUT NUMBER);

   ---------------------------------------PERMDETAIL_NO_BK -------------------------------------------------
  PROCEDURE PERMDETAIL_NO_BK_GET_ID(p_ID          NUMBER,
							        P_OUT_CURSOR  OUT T_CURSOR);
   ---------------------------------------PERMDETAIL_SC_BK -------------------------------------------------
  PROCEDURE PERMDETAIL_SC_BK_GET_ID(p_ID          NUMBER,
							        P_OUT_CURSOR  OUT T_CURSOR);
   ---------------------------------------PERMMASTER_NO_BK -------------------------------------------------
  PROCEDURE PERMMASTER_NO_BK_GET_ID(p_ID          NUMBER,
							        P_OUT_CURSOR  OUT T_CURSOR);
   ---------------------------------------PERMMASTER_SC_BK -------------------------------------------------
  PROCEDURE PERMMASTER_SC_BK_GET_ID(p_ID          NUMBER,
							        P_OUT_CURSOR  OUT T_CURSOR);
   ---------------------------------------GetPageBk---------------------------------------------
  PROCEDURE PERMMASTER_SC_BK_GET_PAGE( P_PAGE_SIZE IN int,
                                   P_PAGE_INDEX IN INT,
                                   P_WHERE VARCHAR2,
                                   P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMMASTER_NO_BK_GET_PAGE( P_PAGE_SIZE IN int,
                                       P_PAGE_INDEX IN INT,
                                       P_WHERE VARCHAR2,
                                       P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMDETAIL_SC_BK_GET_PAGE( P_PAGE_SIZE IN int,
                                       P_PAGE_INDEX IN INT,
                                       P_WHERE VARCHAR2,
                                       P_OUT_CURSOR OUT T_CURSOR);
  PROCEDURE PERMDETAIL_NO_BK_GET_PAGE( P_PAGE_SIZE IN int,
                                       P_PAGE_INDEX IN INT,
                                       P_WHERE VARCHAR2,
                                       P_OUT_CURSOR OUT T_CURSOR);
    Procedure fileUploadPermission(p_permId number, p_pathFile varchar2,
                    p_permType varchar2, p_userCreate varchar2,
                    p_urlPath varchar2, p_fileName varchar2, p_out out number);
    Procedure deleteFileUpload(p_id number, p_out out number);
    Procedure fileUpload_Select(p_permId number, p_permType varchar2, P_OUT_CURSOR OUT T_CURSOR);

    Procedure SearchExtentsion_Ext(
								 p_AUTHOR      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
								 p_SEASON VARCHAR2,
							     p_PERMDATE varchar2,
								 p_OPER VARCHAR2,
								 p_REFERENCE VARCHAR2,
                                 p_PURPOSE       varchar2,
								 p_CRAFT        varchar2,								
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
                                 P_FROM_AIRP varchar2,
                                 P_TO_AIRP varchar2,
                                 P_VIA varchar2,
                                 P_FLIGHT_TYPE varchar2,
                                 P_REMARK varchar2,
                                 P_ETD varchar2,
                                 P_ETA varchar2,
                                 P_SDATE date,
                                 P_FDATE date,
                                 P_PAGESIZE number,
                                 P_PAGEINDEX number,
                                 P_CONTENT varchar2,
                                 P_OUT_CURSOR OUT T_CURSOR);
    Procedure SearchExtentsion_Bravo(
								 								
							      p_FLIGHTNBR VARCHAR2,p_FROMDATE VARCHAR2,p_TODATE VARCHAR2,
							
                                 P_OUT_CURSOR OUT T_CURSOR);

    Procedure SearchExtentsion(
								 p_AUTHOR      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
								 p_SEASON VARCHAR2,
							     p_PERMDATE varchar2,
								 p_OPER VARCHAR2,
								 p_REFERENCE VARCHAR2,
                                 p_PURPOSE       varchar2,
								 p_CRAFT        varchar2,								
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
                                 P_FROM_AIRP varchar2,
                                 P_TO_AIRP varchar2,
                                 P_VIA varchar2,
                                 P_FLIGHT_TYPE varchar2,
                                 P_REMARK varchar2,
                                 P_ETD varchar2,
                                 P_ETA varchar2,
                                 P_SDATE date,
                                 P_FDATE date,
                                 P_PAGESIZE number,
                                 P_PAGEINDEX number,

                                 P_OUT_CURSOR OUT T_CURSOR);

    Procedure validFlightNbr(p_author varchar2,p_flight_type varchar2, p_flightnbr varchar2,P_PERMTYPE varchar2, p_out out T_CURSOR);
PROCEDURE PAcceptedPermSC
(
    P_ID          IN NUMBER,
    P_USER        IN VARCHAR2 DEFAULT NULL,
    P_RETURN_CODE OUT NUMBER
);

PROCEDURE PAcceptedPermNO
(
    P_ID          IN NUMBER,
    P_USER        IN VARCHAR2 DEFAULT NULL,
    P_RETURN_CODE OUT NUMBER
);

END PERM_PKG;
/
CREATE OR REPLACE EDITIONABLE PACKAGE BODY "ATFM"."PERM_PKG" AS
 -------------------------------------PERMDETAIL_NO---------------------------------------------
               -------------PERMDETAIL_NO_GET_COUNT -------------
    PROCEDURE PERMDETAIL_NO_RestoreRecord(P_ID number,
                                          P_Version int,
                                          P_IdUser varchar2,
                                          P_Out out number)is
            oRow PERMDETAIL_NO_BK%ROWTYPE;
            newID number;
            nCount number;
            nExists number;
        BEGIN
            select * into oRow from PERMDETAIL_NO_BK where ID = P_ID and NOVESION = P_Version;
            select count(*) into nCount from PERMDETAIL_NO_BK where ID = P_ID;
            select count(*) into nExists from T_PERMDETAIL_NO where Id= P_ID;
            if nExists = 0 then
                INSERT INTO T_PERMDETAIL_NO
                                        (FLIGHT_PK,
                                         PERM_ID ,
                                         CRAFT_ID,
                                         MTOW,
                                         DAYSFLIGHT,
                                         FLIGHTNBR,
                                         REGISTRATION,
                                         FROM_AIRP,
                                         TO_AIRP,
                                         ETD,
                                         ETA,
                                         VIA,
                                         STATUS,
                                         LASTUSER,
                                         PURPOSE_ID,
                                         MAX_DATE,
                                         REMARK
                                         )
                                      VALUES
                                        (
                                         oRow.FLIGHT_PK,
                                         oRow.PERM_ID ,
                                         oRow.CRAFT_ID,
                                         oRow.MTOW,
                                         oRow.DAYSFLIGHT,	
                                         oRow.FLIGHTNBR,
                                         oRow.REGISTRATION,
                                         oRow.FROM_AIRP,
                                         oRow.TO_AIRP,
                                         oRow.ETD,
                                         oRow.ETA,
                                         oRow.VIA,
                                         oRow.STATUS,
                                         oRow.LASTUSER,
                                         oRow.PURPOSE_ID,
                                         oRow.MAX_DATE,
                                         oRow.REMARK
                                         ) RETURNING ID into newID;
                update PERMDETAIL_NO_BK set action = 'RESTORE', NOVESION = (nCount+1) where ID = newID;
                update PERMDETAIL_NO_BK set ID = newID where  ID =P_ID;
                P_Out:= 1;
            else
                update T_PERMDETAIL_NO set
                            FLIGHT_PK = oRow.FLIGHT_PK,
                             PERM_ID  = oRow.PERM_ID,
                             CRAFT_ID = oRow.CRAFT_ID,
                             MTOW = oRow.MTOW,
                             DAYSFLIGHT = oRow.DAYSFLIGHT,
                             FLIGHTNBR = oRow.FLIGHTNBR,
                             REGISTRATION = oRow.REGISTRATION,
                             FROM_AIRP = oRow.FROM_AIRP,
                             TO_AIRP = oRow.TO_AIRP,
                             ETD = oRow.ETD,
                             ETA = oRow.ETA,
                             VIA = oRow.VIA,
                             STATUS = oRow.STATUS,
                             LASTUSER = P_IdUser,
                             PURPOSE_ID = oRow.PURPOSE_ID,
                             MAX_DATE = oRow.MAX_DATE,
                             REMARK = oRow.REMARK
                            where Id = P_ID;
                    P_Out:= 1;
            end if;
    EXCEPTION
        WHEN OTHERS THEN
            P_Out   := -1;
            ROLLBACK;
    END PERMDETAIL_NO_RestoreRecord;
                              ---------------------
 PROCEDURE PERMDETAIL_NO_GET_COUNT(P_WHERE VARCHAR2,
                                     P_OUT_CURSOR OUT T_CURSOR) IS
    BEGIN
    OPEN P_OUT_CURSOR FOR 'SELECT COUNT(DISTINCT ID) FROM T_PERMDETAIL_NO WHERE' || P_WHERE;
    END PERMDETAIL_NO_GET_COUNT;
               -------------PERMDETAIL_NO_GET_PAGE -------------
 PROCEDURE PERMDETAIL_NO_GET_PAGE(  P_PAGE_SIZE IN int,
							        P_PAGE_INDEX IN INT,
							        P_WHERE VARCHAR2,
							        P_OUT_CURSOR OUT T_CURSOR) IS
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
    BEGIN
            P_LAST_INDEX := P_PAGE_SIZE * (P_PAGE_INDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGE_SIZE +1;
            Open P_OUT_CURSOR for ' SELECT * FROM (
                select u.*
                       ,rownum as rnum from (
                            select a.*
                                   ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = a.PURPOSE_ID) as PURPOSE_NAME
                                   ,(select distinct MA from M_CRAFT_TYPE c where a.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME
                                   ,(select distinct AE_CODE from M_AERO d where a.FROM_AIRP = d.AE_ID ) as FROM_NAME
                                   ,(select distinct AE_CODE from M_AERO d where A.TO_AIRP = d.AE_ID) as TO_NAME
                                   ,(select distinct PERMNBR_ID from T_PERMMASTER_NO e where a.PERM_ID = e.PERM_ID) as PERMNBR_ID
                                   ,count(*) over() as Record_Sum from T_PERMDETAIL_NO a
                                          where ' || P_WHERE ||') u where rownum <=' || P_LAST_INDEX ||' )
                                        WHERE rnum >=' || P_FIRST_INDEX || ' order by u.id asc';
    END PERMDETAIL_NO_GET_PAGE;
    procedure PermDetail_No_GetBySearch(p_PERM_ID        VARCHAR2,
								 p_CRAFT_ID        VARCHAR2,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 --p_LASTMODIFY date,
								 --p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 --p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND varchar2,
                                 p_PageSize int,
                                 p_PageIndex int,
                                 p_rStart number,
                                 p_rFinish number,
							     P_RETURN_CODE OUT T_CURSOR) is
        P_FIRST_INDEX int;
        P_LAST_INDEX int;
        nCount int;
    BEGIN
	
		--  INSERT INTO t_log values('T_PERMDETAIL_NO2026','T_PERMDETAIL_NO2026',p_PERM_ID);
		
        select  count(*) into nCount from T_PERMDETAIL_NO
        where
                        PERM_ID = p_PERM_ID
                        and (p_CRAFT_ID is null or p_CRAFT_ID='0' or p_CRAFT_ID='' or upper(CRAFT_ID) like '%'||upper(p_CRAFT_ID)||'%')
                        and (p_DAYSFLIGHT is null or p_DAYSFLIGHT='0' or p_DAYSFLIGHT='' or upper(DAYSFLIGHT) like '%'||upper(p_DAYSFLIGHT)||'%')
                        and (p_FLIGHTNBR is null or p_FLIGHTNBR='0' or p_FLIGHTNBR='' or upper(FLIGHTNBR) like '%'||upper(p_FLIGHTNBR)||'%')
                        and (p_REGISTRATION is null or p_REGISTRATION='0' or p_REGISTRATION='' or upper(REGISTRATION) like '%'||upper(p_REGISTRATION)||'%')
                        and (p_FROM_AIRP is null or p_FROM_AIRP='0' or p_FROM_AIRP='' or upper(FROM_AIRP) like '%'||upper(p_FROM_AIRP)||'%')
                        and (p_TO_AIRP is null or p_TO_AIRP='0' or p_TO_AIRP='' or upper(TO_AIRP) like '%'||upper(p_TO_AIRP)||'%')
                        and (p_ETD is null or p_ETD='0' or p_ETD='' or upper(ETD) like '%'||upper(p_ETD)||'%')
                        and (p_ETA is null or p_ETA='0' or p_ETA='' or upper(ETA) like '%'||upper(p_ETA)||'%')
                        and (p_VIA is null or p_VIA='0' or p_VIA='' or upper(VIA) like '%'||upper(p_VIA)||'%')
                        and (p_PURPOSE_ID is null or p_PURPOSE_ID='0' or p_PURPOSE_ID='' or upper(PURPOSE_ID) like '%'||upper(p_PURPOSE_ID)||'%')
                        and (p_REMARK is null or p_REMARK='' or upper(REMARK) like '%'||upper(p_REMARK)||'%')
                        and (p_REMARK_SEND is null or p_REMARK_SEND='' or upper(REMARK_SEND) like '%'||upper(p_REMARK_SEND)||'%')
                        ;

        P_LAST_INDEX := p_PageSize * (p_PageIndex +1);
        P_FIRST_INDEX := P_LAST_INDEX - p_PageSize +1;
        open P_RETURN_CODE for
            select
                T_PERMDETAIL_NO.*
                ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = T_PERMDETAIL_NO.PURPOSE_ID) as PURPOSENAME
               ,(select distinct MA from M_CRAFT_TYPE c where T_PERMDETAIL_NO.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME
               ,(select distinct TAITRONG from M_CRAFT_TYPE c where T_PERMDETAIL_NO.CRAFT_ID = c.CRAFT_ID) as TAITRONG
               ,(select distinct AE_CODE from M_AERO d where T_PERMDETAIL_NO.FROM_AIRP = d.AE_CODE ) as FROM_NAME
               ,(select distinct AE_CODE from M_AERO d where T_PERMDETAIL_NO.TO_AIRP = d.AE_CODE) as TO_NAME
               /*,(select count(FLIGHTNBR) from T_SCHEDULE_DAYFLIGHTS Where PERM_ID=T_PERMDETAIL_NO.PERM_ID  and FLIGHTNBR=T_PERMDETAIL_NO.FLIGHTNBR and
                upper(FROM_AIRP) like '%'||upper(T_PERMDETAIL_NO.FROM_AIRP)||'%' and upper(TO_AIRP) like '%'||upper(T_PERMDETAIL_NO.TO_AIRP)||'%'
                AND  FLIGHTDATE = TO_DATE(T_PERMDETAIL_NO.DAYSFLIGHT,'DD-MM-YYYY')
                and (T_PERMDETAIL_NO.ETD is null or T_PERMDETAIL_NO.ETD='0' or T_PERMDETAIL_NO.ETD='' or upper(ETD) like '%'||upper(T_PERMDETAIL_NO.ETD)||'%')
                and (T_PERMDETAIL_NO.ETA is null or T_PERMDETAIL_NO.ETA='0' or T_PERMDETAIL_NO.ETA='' or upper(ETA) like '%'||upper(T_PERMDETAIL_NO.ETA)||'%')
                ) as PURPOSE_NAME*/
                , 0 as PURPOSE_NAME
               ,count(*) over() as Record_Sum
               ,nCount as Record_Sum
                from T_PERMDETAIL_NO
                    where
                        PERM_ID = p_PERM_ID
                        and (p_CRAFT_ID is null or p_CRAFT_ID='0' or p_CRAFT_ID='' or upper(CRAFT_ID) like '%'||upper(p_CRAFT_ID)||'%')
                        and (p_DAYSFLIGHT is null or p_DAYSFLIGHT='0' or p_DAYSFLIGHT='' or upper(DAYSFLIGHT) like '%'||upper(p_DAYSFLIGHT)||'%')
                        and (p_FLIGHTNBR is null or p_FLIGHTNBR='0' or p_FLIGHTNBR='' or upper(FLIGHTNBR) like '%'||upper(p_FLIGHTNBR)||'%')
                        and (p_REGISTRATION is null or p_REGISTRATION='0' or p_REGISTRATION='' or upper(REGISTRATION) like '%'||upper(p_REGISTRATION)||'%')
                        and (p_FROM_AIRP is null or p_FROM_AIRP='0' or p_FROM_AIRP='' or upper(FROM_AIRP) like '%'||upper(p_FROM_AIRP)||'%')
                        and (p_TO_AIRP is null or p_TO_AIRP='0' or p_TO_AIRP='' or upper(TO_AIRP) like '%'||upper(p_TO_AIRP)||'%')
                        and (p_ETD is null or p_ETD='0' or p_ETD='' or upper(ETD) like '%'||upper(p_ETD)||'%')
                        and (p_ETA is null or p_ETA='0' or p_ETA='' or upper(ETA) like '%'||upper(p_ETA)||'%')
                        and (p_VIA is null or p_VIA='0' or p_VIA='' or upper(VIA) like '%'||upper(p_VIA)||'%')
                        and (p_PURPOSE_ID is null or p_PURPOSE_ID='0' or p_PURPOSE_ID='' or upper(PURPOSE_ID) like '%'||upper(p_PURPOSE_ID)||'%')
                        and (p_REMARK is null or p_REMARK='' or upper(REMARK) like '%'||upper(p_REMARK)||'%')
                        and (p_REMARK_SEND is null or p_REMARK_SEND='' or upper(REMARK_SEND) like '%'||upper(p_REMARK_SEND)||'%')
                        --and rownum between P_FIRST_INDEX and P_LAST_INDEX
                        and rownum between p_rStart and p_rFinish
                         order by id asc
                        ;
    end PermDetail_No_GetBySearch;

    procedure PermDetail_No_GetBySearch_New(p_PERM_ID        VARCHAR2,
								 p_CRAFT_ID        VARCHAR2,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 --p_LASTMODIFY date,
								 --p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 --p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND varchar2,
                                 p_PageSize int,
                                 p_PageIndex int,
                                 p_rStart number,
                                 p_rFinish number,
							     P_RETURN_CODE OUT T_CURSOR) is
        P_FIRST_INDEX int;
        P_LAST_INDEX int;
        nCount int;
    begin
        select  count(*) into nCount from T_PERMDETAIL_NO
        where
                        PERM_ID = p_PERM_ID
                        and (p_CRAFT_ID is null or p_CRAFT_ID='0' or p_CRAFT_ID='' or upper(CRAFT_ID) like '%'||upper(p_CRAFT_ID)||'%')
                        and (p_DAYSFLIGHT is null or p_DAYSFLIGHT='0' or p_DAYSFLIGHT='' or upper(DAYSFLIGHT) like '%'||upper(p_DAYSFLIGHT)||'%')
                        and (p_FLIGHTNBR is null or p_FLIGHTNBR='0' or p_FLIGHTNBR='' or upper(FLIGHTNBR) like '%'||upper(p_FLIGHTNBR)||'%')
                        and (p_REGISTRATION is null or p_REGISTRATION='0' or p_REGISTRATION='' or upper(REGISTRATION) like '%'||upper(p_REGISTRATION)||'%')
                        and (p_FROM_AIRP is null or p_FROM_AIRP='0' or p_FROM_AIRP='' or upper(FROM_AIRP) like '%'||upper(p_FROM_AIRP)||'%')
                        and (p_TO_AIRP is null or p_TO_AIRP='0' or p_TO_AIRP='' or upper(TO_AIRP) like '%'||upper(p_TO_AIRP)||'%')
                        and (p_ETD is null or p_ETD='0' or p_ETD='' or upper(ETD) like '%'||upper(p_ETD)||'%')
                        and (p_ETA is null or p_ETA='0' or p_ETA='' or upper(ETA) like '%'||upper(p_ETA)||'%')
                        and (p_VIA is null or p_VIA='0' or p_VIA='' or upper(VIA) like '%'||upper(p_VIA)||'%')
                        and (p_PURPOSE_ID is null or p_PURPOSE_ID='0' or p_PURPOSE_ID='' or upper(PURPOSE_ID) like '%'||upper(p_PURPOSE_ID)||'%')
                        and (p_REMARK is null or p_REMARK='' or upper(REMARK) like '%'||upper(p_REMARK)||'%')
                        and (p_REMARK_SEND is null or p_REMARK_SEND='' or upper(REMARK_SEND) like '%'||upper(p_REMARK_SEND)||'%')
                        ;
    	
        INSERT INTO t_log values('T_PERMDETAIL_NO2026',nCount,p_PERM_ID)	;COMMIT;

        P_LAST_INDEX := p_PageSize * (p_PageIndex +1);
        P_FIRST_INDEX := P_LAST_INDEX - p_PageSize +1;
        open P_RETURN_CODE for
            select
                T_PERMDETAIL_NO.*
                ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = T_PERMDETAIL_NO.PURPOSE_ID) as PURPOSENAME
               ,(select distinct MA from M_CRAFT_TYPE c where T_PERMDETAIL_NO.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME
               ,(select distinct TAITRONG from M_CRAFT_TYPE c where T_PERMDETAIL_NO.CRAFT_ID = c.CRAFT_ID) as TAITRONG
               ,(select distinct AE_CODE from M_AERO d where T_PERMDETAIL_NO.FROM_AIRP = d.AE_CODE ) as FROM_NAME
               ,(select distinct AE_CODE from M_AERO d where T_PERMDETAIL_NO.TO_AIRP = d.AE_CODE) as TO_NAME
               ,(select count(FLIGHTNBR) from T_SCHEDULE_DAYFLIGHTS Where PERM_ID=T_PERMDETAIL_NO.PERM_ID  and FLIGHTNBR=T_PERMDETAIL_NO.FLIGHTNBR and
                upper(FROM_AIRP) like '%'||upper(T_PERMDETAIL_NO.FROM_AIRP)||'%' and upper(TO_AIRP) like '%'||upper(T_PERMDETAIL_NO.TO_AIRP)||'%'
                AND  FLIGHTDATE = TO_DATE(T_PERMDETAIL_NO.DAYSFLIGHT,'DD-MM-YYYY')
                and (T_PERMDETAIL_NO.ETD is null or T_PERMDETAIL_NO.ETD='0' or T_PERMDETAIL_NO.ETD='' or upper(ETD) like '%'||upper(T_PERMDETAIL_NO.ETD)||'%')
                and (T_PERMDETAIL_NO.ETA is null or T_PERMDETAIL_NO.ETA='0' or T_PERMDETAIL_NO.ETA='' or upper(ETA) like '%'||upper(T_PERMDETAIL_NO.ETA)||'%')
                ) as PURPOSE_NAME
                --, 0 as PURPOSE_NAME
               ,count(*) over() as Record_Sum
               ,nCount as Record_Sum
                from T_PERMDETAIL_NO
                    where
                        PERM_ID = p_PERM_ID
                        and (p_CRAFT_ID is null or p_CRAFT_ID='0' or p_CRAFT_ID='' or upper(CRAFT_ID) like '%'||upper(p_CRAFT_ID)||'%')
                        and (p_DAYSFLIGHT is null or p_DAYSFLIGHT='0' or p_DAYSFLIGHT='' or upper(DAYSFLIGHT) like '%'||upper(p_DAYSFLIGHT)||'%')
                        and (p_FLIGHTNBR is null or p_FLIGHTNBR='0' or p_FLIGHTNBR='' or upper(FLIGHTNBR) like '%'||upper(p_FLIGHTNBR)||'%')
                        and (p_REGISTRATION is null or p_REGISTRATION='0' or p_REGISTRATION='' or upper(REGISTRATION) like '%'||upper(p_REGISTRATION)||'%')
                        and (p_FROM_AIRP is null or p_FROM_AIRP='0' or p_FROM_AIRP='' or upper(FROM_AIRP) like '%'||upper(p_FROM_AIRP)||'%')
                        and (p_TO_AIRP is null or p_TO_AIRP='0' or p_TO_AIRP='' or upper(TO_AIRP) like '%'||upper(p_TO_AIRP)||'%')
                        and (p_ETD is null or p_ETD='0' or p_ETD='' or upper(ETD) like '%'||upper(p_ETD)||'%')
                        and (p_ETA is null or p_ETA='0' or p_ETA='' or upper(ETA) like '%'||upper(p_ETA)||'%')
                        and (p_VIA is null or p_VIA='0' or p_VIA='' or upper(VIA) like '%'||upper(p_VIA)||'%')
                        and (p_PURPOSE_ID is null or p_PURPOSE_ID='0' or p_PURPOSE_ID='' or upper(PURPOSE_ID) like '%'||upper(p_PURPOSE_ID)||'%')
                        and (p_REMARK is null or p_REMARK='' or upper(REMARK) like '%'||upper(p_REMARK)||'%')
                        and (p_REMARK_SEND is null or p_REMARK_SEND='' or upper(REMARK_SEND) like '%'||upper(p_REMARK_SEND)||'%')
                        --and rownum between P_FIRST_INDEX and P_LAST_INDEX
                        and rownum between p_rStart and p_rFinish
                        order by id asc
                        ;
        EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('PermDetail_No_GetBySearch_New',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
    end PermDetail_No_GetBySearch_New;
               -------------PERMDETAIL_NO_GET_PAGE_EXPORT -------------
  PROCEDURE PERMDETAIL_NO_GET_PAGE_EXPORT(  P_WHERE VARCHAR2,
									        P_OUT_CURSOR OUT T_CURSOR) IS
    BEGIN
        OPEN P_OUT_CURSOR FOR 'SELECT * FROM PERMDETAIL_NO WHERE' || P_WHERE;
    END PERMDETAIL_NO_GET_PAGE_EXPORT;
               -------------PERMDETAIL_NO_GET_ID -------------
  PROCEDURE PERMDETAIL_NO_GET_ID(p_ID          NUMBER,
								 P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT a.* ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = a.PURPOSE_ID) as PURPOSE_NAME,
                  (select distinct MA from M_CRAFT_TYPE c where a.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME,
                  (select distinct AE_NAME from M_AERO d where a.FROM_AIRP = d.AE_CODE ) as FROM_NAME,
                  (select distinct AE_NAME from M_AERO d where A.TO_AIRP = d.AE_CODE) as TO_NAME,
                  (select distinct PERMNBR_ID from T_PERMMASTER_NO e where a.PERM_ID = e.PERM_ID) as PERMNBR_ID from T_PERMDETAIL_NO a where a.ID = p_ID ORDER BY ID asc;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_NO_GET_ID',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
  END PERMDETAIL_NO_GET_ID;

               -------------PERMDETAIL_NO_GET_ALL -------------
  PROCEDURE PERMDETAIL_NO_GET_ALL(
									P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT a.* ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = a.PURPOSE_ID) as PURPOSE_NAME,
                  (select distinct MA from M_CRAFT_TYPE c where a.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME,
                  (select distinct AE_NAME from M_AERO d where a.FROM_AIRP = d.AE_CODE ) as FROM_NAME,
                  (select distinct AE_NAME from M_AERO d where A.TO_AIRP = d.AE_CODE) as TO_NAME,
                  (select distinct PERMNBR_ID from T_PERMMASTER_NO e where a.PERM_ID = e.PERM_ID) as PERMNBR_ID from T_PERMDETAIL_NO a  ORDER BY ID asc;
    EXCEPTION
        WHEN OTHERS THEN
            PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_NO_GET_ALL',
                                        SQLCODE,
                                           SUBSTR(SQLERRM, 1, 200));
  END PERMDETAIL_NO_GET_ALL;

               -------------PERMDETAIL_NO_INSERT -------------
               -------------PERMDETAIL_NO_INSERT -------------
  PROCEDURE PERMDETAIL_NO_INSERT(
								 p_PERM_ID        NUMBER,
								 p_CRAFT_ID        NUMBER,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND varchar2,
							     P_RETURN_CODE OUT NUMBER) IS
    V_ID    NUMBER;
     nFlightId number;
     nCheck number;
  BEGIN
        if nvl(p_PERM_ID,0)=0 then
            P_RETURN_CODE:=-1;
            return;
        end if;
        select count(0) into nCheck from T_PERMDETAIL_NO
            where PERM_ID = p_PERM_ID and upper(FLIGHTNBR) = trim(upper(p_FLIGHTNBR))
                and upper(ETD) = trim(upper(p_ETD)) and upper(ETA) = trim(upper(p_ETA))
                and upper(DAYSFLIGHT) = trim(upper(p_DAYSFLIGHT));
        if nCheck>0 then
            P_RETURN_CODE:=-1;
            return;
        end if;
      INSERT INTO T_PERMDETAIL_NO
        (
         PERM_ID ,
		 CRAFT_ID,
		 DAYSFLIGHT,
		 FLIGHTNBR,
		 REGISTRATION,
		 FROM_AIRP,
		 TO_AIRP,
		 ETD,
		 ETA,
         VIA,
		 LASTUSER,
		 PURPOSE_ID,
		 MAX_DATE,
		 REMARK,
         remark_send,MTOW
		 )
      VALUES
        (
         p_PERM_ID ,
		 p_CRAFT_ID,
         trim(upper(p_DAYSFLIGHT)),	
		 trim(upper(p_FLIGHTNBR)),
		 trim(upper(p_REGISTRATION)),
		 trim(upper(p_FROM_AIRP)),
		 trim(upper(p_TO_AIRP)),
		 trim(upper(p_ETD)),
		 trim(upper(p_ETA)),
         trim(upper(p_VIA)),
		 upper(p_LASTUSER),
		 upper(p_PURPOSE_ID),
		 p_MAX_DATE,
		 trim( upper(p_REMARK)),
         trim(upper(p_REMARK_SEND)),0
         ) RETURNING ID, FLIGHT_PK into P_RETURN_CODE, nFlightId;

      COMMIT;
      v_id:=ConvertPermNoToSchedule(nFlightId);
      --SELECT PERMDETAIL_NO_SEQ.CURRVAL INTO V_ID FROM DUAL;
      --P_RETURN_CODE := V_ID;
  EXCEPTION
    WHEN OTHERS THEN
     PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_NO_INSERT',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 400));
    P_RETURN_CODE:= -1;

  END PERMDETAIL_NO_INSERT;
               -------------PERMDETAIL_NO_UPDATE -------------
  PROCEDURE PERMDETAIL_NO_UPDATE(p_ID          NUMBER,
							     p_FLIGHT_PK        NUMBER,
								 p_PERM_ID        NUMBER,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW        NUMBER,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND VARCHAR2,
							     P_RETURN_CODE OUT NUMBER) IS
             nkq number;
             ax number;
             vFLIGHT_PK number;
             vx t_permdetail_no%rowtype;
             isExits number := 0;
    BEGIN
        ---QUYNX - 29032024 --
      /*  close
      select * into vx from t_permdetail_no where ID = p_ID;
        if vx.DAYSFLIGHT <> p_DAYSFLIGHT then ax := 1;
        end if;
     close*/
           -- Per-flight changes are audited by TRG_T_PERMDETAIL_NO_ACTION_HIS.
      UPDATE T_PERMDETAIL_NO e
         SET
             --e.PERM_ID      = p_PERM_ID,
			 e.CRAFT_ID = p_CRAFT_ID,
			 e.MTOW = p_MTOW,
			 e.DAYSFLIGHT = trim(upper(p_DAYSFLIGHT)),
			 e.FLIGHTNBR = trim(upper(p_FLIGHTNBR)),
			 e.REGISTRATION = p_REGISTRATION,
			 e.FROM_AIRP = trim(upper(p_FROM_AIRP)),
			 e.TO_AIRP = trim(upper(p_TO_AIRP)),
			 e.ETD = p_ETD,
			 e.ETA = p_ETA,
			 e.VIA = p_VIA,
			 e.STATUS = p_STATUS,
			 e.LASTMODIFY = sysdate,
			 e.LASTUSER = p_LASTUSER,
			 e.PURPOSE_ID = p_PURPOSE_ID,
			 e.MAX_DATE = p_MAX_DATE,
			 e.REMARK = trim(upper(p_REMARK))
             ,e.REMARK_SEND = trim(upper(p_REMARK_SEND))
       WHERE e.ID = P_ID returning FLIGHT_PK into vFLIGHT_PK;
      /*----close
      select  Count(*) into isExits from   T_SCHEDULE_DAYFLIGHTS e  WHERE e.Flight_Pk = vFLIGHT_PK
      and e.flight_type='NO'    and PERM_ID=p_PERM_ID and e.isrender=0;
            if (  isExits>0) then
            UPDATE T_SCHEDULE_DAYFLIGHTS e
            SET
            e.PURPOSE  = p_PURPOSE_ID ,
            e.CRAFT_ID = p_CRAFT_ID,
            e.FLIGHTNBR = trim(upper(p_FLIGHTNBR)),
            e.REGISTRATION = p_REGISTRATION,
            e.FROM_AIRP = trim(upper(p_FROM_AIRP)),
            e.TO_AIRP = trim(upper(p_TO_AIRP)),
            e.ETD = p_ETD,
            e.ETA = p_ETA,
            e.VIA = p_VIA,
            --e.MTOW = p_MTOW,
            e.REMARK = trim(upper(p_REMARK))
            --e.isrender=0
        --WHERE e.Flight_Pk = vFLIGHT_PK
       -- and e.flight_type='NO'
       -- ;	
                    WHERE e.Flight_Pk = vFLIGHT_PK and e.PERM_ID=p_PERM_ID and e.isrender=0;	
            COMMIT;	
            end if;
       --close*/
      -- if (isExits=0) then
        delete from t_schedule_dayflights e where  e.Flight_Pk = vFLIGHT_PK
        and e.flight_type='NO'
        and PERM_ID=p_PERM_ID and e.isrender=0;
        --quynx - 2903-2024
        delete from t_day_flights where flight_pk=vFLIGHT_PK and perm_id=p_PERM_ID  and flight_type='NO'
         and isaccess=0
        ;
        --select * from t_day_flights where flight_pk=1173228 and perm_id=205906  and flight_type='NO'

      --delete from t_schedule_dayflights d where isrender = 0 and d.flight_pk = vFlightPK and flight_type = 'SC';
        nKq := ConvertPermNoToSchedule(vFLIGHT_PK);
     -- end if;


      /*--close

      if ax = 1 then
      --insert into t_log values ('QUYNX11',ax,vFLIGHT_PK);commit;
      --delete from t_schedule_dayflights where FLIGHT_PK = vFLIGHT_PK;
          delete from t_schedule_dayflights e where  e.Flight_Pk = vFLIGHT_PK
          and e.flight_type='NO'
          and PERM_ID=p_PERM_ID and e.isrender=0;

          nkq := ConvertPermNoToSchedule(vFLIGHT_PK);
      end if;
      close*/

      P_RETURN_CODE := P_ID;
      COMMIT;
    EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_NO_UPDATE',
                               SQLCODE || TO_CHAR(sysdate, 'FMMON DDth, YYYY'),
                               SUBSTR(SQLERRM, 1, 200));
      P_RETURN_CODE := -1;
  END PERMDETAIL_NO_UPDATE;

  PROCEDURE PERMDETAIL_NO_UPDATE_GEN_BACK(p_ID          NUMBER,
							     p_FLIGHT_PK        NUMBER,
								 p_PERM_ID        NUMBER,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW        NUMBER,
							     p_DAYSFLIGHT       VARCHAR2 ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_PURPOSE_ID VARCHAR2,
								 p_MAX_DATE date,
								 p_REMARK VARCHAR2,
                                 p_REMARK_SEND VARCHAR2,
							     P_RETURN_CODE OUT NUMBER) IS
             nkq number;
             ax number;
             vFLIGHT_PK number;
             vx t_permdetail_no%rowtype;
    BEGIN

       --select * into vx from t_permdetail_no where ID = p_ID;
       --if vx.DAYSFLIGHT <> p_DAYSFLIGHT then ax := 1;
       -- end if;
      UPDATE T_PERMDETAIL_NO e
         SET
             --e.PERM_ID      = p_PERM_ID,
			 e.CRAFT_ID = p_CRAFT_ID,
			 e.MTOW = p_MTOW,
			 e.DAYSFLIGHT = p_DAYSFLIGHT,
			 e.FLIGHTNBR = p_FLIGHTNBR,
			 e.REGISTRATION = p_REGISTRATION,
			 e.FROM_AIRP = p_FROM_AIRP,
			 e.TO_AIRP = p_TO_AIRP,
			 e.ETD = p_ETD,
			 e.ETA = p_ETA,
			 e.VIA = p_VIA,
			 e.STATUS = p_STATUS,
			 e.LASTMODIFY = sysdate,
			 e.LASTUSER = p_LASTUSER,
			 e.PURPOSE_ID = p_PURPOSE_ID,
			 e.MAX_DATE = p_MAX_DATE,
			 e.REMARK = p_REMARK
             ,e.REMARK_SEND = p_REMARK_SEND
       WHERE e.ID = P_ID returning FLIGHT_PK into vFLIGHT_PK;
      COMMIT;
      UPDATE T_SCHEDULE_DAYFLIGHTS e
        SET
            e.PURPOSE  = p_PURPOSE_ID ,
            e.CRAFT_ID = p_CRAFT_ID,
            e.FLIGHTNBR = p_FLIGHTNBR,
            e.REGISTRATION = p_REGISTRATION,
            e.FROM_AIRP = p_FROM_AIRP,
            e.TO_AIRP = p_TO_AIRP,
            e.ETD = p_ETD,
            e.ETA = p_ETA,
            e.VIA = p_VIA,
            --e.MTOW = p_MTOW,
            e.REMARK = p_REMARK
        WHERE e.Flight_Pk = vFLIGHT_PK;	
    COMMIT;	
      --if ax = 1 then
      delete from t_schedule_dayflights where FLIGHT_PK = vFLIGHT_PK;
      nkq := ConvertPermNoToSchedule(vFLIGHT_PK);
      --end if;
      P_RETURN_CODE := P_ID;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_NO_UPDATE_GEN_BACK',
                               SQLCODE,
                               SUBSTR(SQLERRM, 1, 200));
    P_RETURN_CODE:=-1;
  END PERMDETAIL_NO_UPDATE_GEN_BACK;
               -------------PERMDETAIL_NO_DELETE -------------
  PROCEDURE PERMDETAIL_NO_DELETE(P_ID NUMBER,
                                 P_RETURN_CODE OUT NUMBER) IS
  BEGIN
    DELETE FROM T_PERMDETAIL_NO WHERE ID = P_ID;
    COMMIT;
    P_RETURN_CODE := p_ID;
  EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_NO_DELETE',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
  END PERMDETAIL_NO_DELETE;
 -------------------------------------PERMDETAIL_SC---------------------------------------------
               -------------PERMDETAIL_SC_GET_COUNT -------------
    PROCEDURE PERMDETAIL_SC_RestoreRecord(P_ID number,
                                          P_Version int,
                                          P_IdUser varchar2,
                                          P_Out out number)is
            oRow PERMDETAIL_SC_BK%ROWTYPE;
            newID number;
            nCount number;
            nExists number;
        BEGIN
            select * into oRow from PERMDETAIL_SC_BK where ID = P_ID and NOVESION = P_Version;
            select count(*) into nCount from PERMDETAIL_SC_BK where ID = P_ID;
            select count(*) into nExists from T_PERMDETAIL_SC where id = P_ID;
            if nExists = 0 then
                INSERT INTO T_PERMDETAIL_SC
                                        (FLIGHT_PK,
                                         PERM_ID ,
                                         PURPOSE_ID,
                                         CRAFT_ID,
                                         MTOW,
                                         FLIGHTNBR,
                                         REGISTRATION,
                                         DAY1,
                                         DAY2,
                                         DAY3,
                                         DAY4,
                                         DAY5,
                                         DAY6,
                                         DAY7,
                                         FROM_AIRP,
                                         TO_AIRP,
                                         ETD,
                                         ETA,
                                         VIA,
                                         STATUS,
                                         LASTUSER,
                                         BEGINDATE,
                                         ENDDATE,
                                         REMARK
                                         )
                                      VALUES
                                        (
                                         oRow.FLIGHT_PK,
                                         oRow.PERM_ID ,
                                         oRow.PURPOSE_ID,
                                         oRow.CRAFT_ID,
                                         oRow.MTOW,
                                         oRow.FLIGHTNBR,
                                         oRow.REGISTRATION,
                                         oRow.DAY1,
                                         oRow.DAY2,
                                         oRow.DAY3,
                                         oRow.DAY4,
                                         oRow.DAY5,
                                         oRow.DAY6,
                                         oRow.DAY7,
                                         oRow.FROM_AIRP,
                                         oRow.TO_AIRP,
                                         oRow.ETD,
                                         oRow.ETA,
                                         oRow.VIA,
                                         oRow.STATUS,
                                         oRow.LASTUSER,
                                         oRow.BEGINDATE,
                                         oRow.ENDDATE,
                                         oRow.REMARK
                                         ) RETURNING ID into newID;
                update PERMDETAIL_SC_BK set action = 'RESTORE', NOVESION = (nCount+1) where ID = newID;
                update PERMDETAIL_SC_BK set ID = newID where  ID =P_ID;
                P_Out:= 1;
            else
                update T_PERMDETAIL_SC set
                    FLIGHT_PK = oRow.FLIGHT_PK,
                     PERM_ID = oRow.PERM_ID,
                     PURPOSE_ID = oRow.PURPOSE_ID,
                     CRAFT_ID = oRow.CRAFT_ID,
                     MTOW = oRow.MTOW,
                     FLIGHTNBR = oRow.FLIGHTNBR,
                     REGISTRATION = oRow.REGISTRATION,
                     DAY1 = oRow.DAY1,
                     DAY2 = oRow.DAY2,
                     DAY3 = oRow.DAY3,
                     DAY4 = oRow.DAY4,
                     DAY5 = oRow.DAY5,
                     DAY6 = oRow.DAY6,
                     DAY7 = oRow.DAY7,
                     FROM_AIRP = oRow.FROM_AIRP,
                     TO_AIRP = oRow.TO_AIRP,
                     ETD = oRow.ETD,
                     ETA = oRow.ETA,
                     VIA = oRow.VIA,
                     STATUS = oRow.STATUS,
                     LASTUSER = P_IdUser,
                     BEGINDATE = oRow.BEGINDATE,
                     ENDDATE = oRow.ENDDATE,
                     REMARK = oRow.REMARK
                    where id= P_ID;
                P_Out:= 1;
            end if;
        EXCEPTION
            WHEN OTHERS THEN
            P_Out   := -1;
            ROLLBACK;
        END PERMDETAIL_SC_RestoreRecord;
 PROCEDURE PERMDETAIL_SC_GET_COUNT(P_WHERE VARCHAR2,
                                     P_OUT_CURSOR OUT T_CURSOR) IS
    BEGIN
    OPEN P_OUT_CURSOR FOR 'SELECT COUNT(DISTINCT ID) FROM T_PERMDETAIL_SC WHERE' || P_WHERE;
    END PERMDETAIL_SC_GET_COUNT;
               -------------PERMDETAIL_SC_GET_PAGE -------------
 PROCEDURE PERMDETAIL_SC_GET_PAGE(  P_PAGE_SIZE IN int,
							        P_PAGE_INDEX IN INT,
							        P_WHERE VARCHAR2,
							        P_OUT_CURSOR OUT T_CURSOR) IS
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
    BEGIN
            P_LAST_INDEX := P_PAGE_SIZE * (P_PAGE_INDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGE_SIZE +1;
            Open P_OUT_CURSOR for ' SELECT * FROM (
                select u.*
                       ,rownum as rnum from (
                            select a.*
                                   ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = a.PURPOSE_ID) as PURPOSE_NAME
                                   ,(select distinct MA from M_CRAFT_TYPE c where a.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME
                                   ,(select distinct AE_CODE from M_AERO d where a.FROM_AIRP = d.AE_ID ) as FROM_NAME
                                   ,(select distinct AE_CODE from M_AERO d where A.TO_AIRP = d.AE_ID) as TO_NAME
                                   ,(select distinct PERMNBR_ID from T_PERMMASTER_SC e where a.PERM_ID = e.PERM_ID) as PERMNBR_ID
                                   ,count(*) over() as Record_Sum from T_PERMDETAIL_SC a
                                          where ' || P_WHERE ||') u where rownum <=' || P_LAST_INDEX ||')
                                        WHERE rnum >=' || P_FIRST_INDEX;
    END PERMDETAIL_SC_GET_PAGE;
    procedure PermDetail_SC_GetBySerach(
                                 p_PERM_ID VARCHAR2,							
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        VARCHAR2,
								 p_MTOW VARCHAR2,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,								
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
                                 p_PageSize int,
                                 p_PageIndex int,
                                 p_rStart number,
                                 p_rFinish number,
                                 P_RETURN_CODE OUT T_CURSOR) is
        P_FIRST_INDEX int;
        P_LAST_INDEX int;
    begin
        P_LAST_INDEX := p_PageSize * (p_PageIndex +1);
        P_FIRST_INDEX := P_LAST_INDEX - p_PageSize +1;
        open P_RETURN_CODE for
                select * from (
                select
                    ID,FLIGHT_PK,PERM_ID,PURPOSE_ID ,CRAFT_ID ,MTOW ,
                FLIGHTNBR ,REGISTRATION ,DAY1 ,DAY2  ,DAY3  ,DAY4 ,DAY5 ,DAY6,DAY7,FROM_AIRP  ,
                TO_AIRP,ETA ,ETD ,VIA
               --, STATUS
                ,LASTMODIFY ,LASTUSER,BEGINDATE,ENDDATE, REMARK,REMARK_SEND
                    ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = T_PERMDETAIL_SC.PURPOSE_ID) as PURPOSE_NAME1
                    ,(select distinct MA from M_CRAFT_TYPE c where T_PERMDETAIL_SC.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME
                    ,(select distinct TAITRONG from M_CRAFT_TYPE c where T_PERMDETAIL_SC.CRAFT_ID = c.CRAFT_ID) as TAITRONG
                    ,(select distinct AE_CODE from M_AERO d where T_PERMDETAIL_SC.FROM_AIRP = d.AE_CODE ) as FROM_NAME
                    ,(select distinct AE_CODE from M_AERO d where T_PERMDETAIL_SC.TO_AIRP = d.AE_CODE) as TO_NAME
                    ,(select distinct PERMNBR_ID from T_PERMMASTER_SC e where T_PERMDETAIL_SC.PERM_ID = e.PERM_ID) as PERMNBR_ID
                    /* ,(select count(FLIGHTNBR) from T_SCHEDULE_DAYFLIGHTS Where PERM_ID=T_PERMDETAIL_SC.PERM_ID  and FLIGHTNBR=T_PERMDETAIL_SC.FLIGHTNBR and
                upper(FROM_AIRP) like '%'||upper(T_PERMDETAIL_SC.FROM_AIRP)||'%' and upper(TO_AIRP) like '%'||upper(T_PERMDETAIL_SC.TO_AIRP)||'%'
                and (T_PERMDETAIL_SC.ETD is null or T_PERMDETAIL_SC.ETD='0' or T_PERMDETAIL_SC.ETD='' or upper(ETD) like '%'||upper(T_PERMDETAIL_SC.ETD)||'%')
                and (T_PERMDETAIL_SC.ETA is null or T_PERMDETAIL_SC.ETA='0' or T_PERMDETAIL_SC.ETA='' or upper(ETA) like '%'||upper(T_PERMDETAIL_SC.ETA)||'%')
                ) as PURPOSE_NAME*/
                ,0 as PURPOSE_NAME
                    ,count(*) over() as Record_Sum
                    ,rownum as rnum
                    ,(case when ENDDATE > sysdate then 0 else 1 end) as HETHAN
                    ,Status
                    /*
                    ,upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1) as B1
                    ,upper(to_char(ENDDATE,'D', 'nls_date_language=english')-1) as E1
                    ,case
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='1') then  Day1
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='2') then  Day2
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='3') then  Day3
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='4') then  Day4
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='5') then  Day5
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='6') then  Day6
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='0') then  '0'
                     end as S1
                    ,CHECKDATENEW_STATUS_PERM_SC(BEGINDATE,ENDDATE,upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1),upper(to_char(ENDDATE,'D', 'nls_date_language=english')-1)
                    ,case
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='1') then  Day1
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='2') then  Day2
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='3') then  Day3
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='4') then  Day4
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='5') then  Day5
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='6') then  Day6
                        when (upper(to_char(BEGINDATE,'D', 'nls_date_language=english')-1)='0') then  '0'
                     end,Status
                    ) Status
                    */

                    from T_PERMDETAIL_SC
                        where
                            PERM_ID = p_PERM_ID
                            and (p_PURPOSE_ID is null or p_PURPOSE_ID='' or p_PURPOSE_ID='0' or upper(PURPOSE_ID) like '%'||upper(p_PURPOSE_ID)||'%')
                            and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=''or p_CRAFT_ID=0 or p_CRAFT_ID='0' or upper(CRAFT_ID) like '%'||upper(p_CRAFT_ID)||'%')
                            and (p_MTOW is null or p_MTOW='' or p_MTOW='0' or upper(MTOW) like '%'||upper(p_MTOW)||'%')
                            and (p_FLIGHTNBR is null or p_FLIGHTNBR='' or p_FLIGHTNBR='0' or upper(FLIGHTNBR) like '%'||upper(p_FLIGHTNBR)||'%')
                            and (p_REGISTRATION is null or p_REGISTRATION='' or p_REGISTRATION='0' or upper(REGISTRATION) like '%'||upper(p_REGISTRATION)||'%')
                            and (p_FROM_AIRP is null or p_FROM_AIRP='' or p_FROM_AIRP='0' or upper(FROM_AIRP) like '%'||upper(p_FROM_AIRP)||'%')
                            and (p_TO_AIRP is null or p_TO_AIRP='' or p_TO_AIRP='0' or upper(TO_AIRP) like '%'||upper(p_TO_AIRP)||'%')
                            and (p_ETD is null or p_ETD='' or p_ETD='0' or upper(ETD) like '%'||upper(p_ETD)||'%')
                            and (p_ETA is null or p_ETA='' or p_ETA='0' or upper(ETA) like '%'||upper(p_ETA)||'%')
                            and (p_VIA is null or p_VIA='' or p_VIA='0' or upper(VIA) like '%'||upper(p_VIA)||'%')
                            and (p_REMARK is null or p_REMARK='' or p_REMARK='0' or upper(REMARK) like '%'||upper(p_REMARK)||'%')
                            and (p_BEGINDATE is null or p_BEGINDATE='' or BEGINDATE = p_BEGINDATE)
                            and (p_ENDDATE is null or p_ENDDATE='' or ENDDATE = p_ENDDATE)
                            --and rownum between P_FIRST_INDEX and P_LAST_INDEX
                            order by id asc
                )
                 where rnum between p_rStart and p_rFinish
                     order by rnum
                        ;
    end PermDetail_SC_GetBySerach;

    procedure PermDetail_SC_GetBySerach_New(
                                 p_PERM_ID VARCHAR2,							
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        VARCHAR2,
								 p_MTOW VARCHAR2,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,								
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
                                 p_PageSize int,
                                 p_PageIndex int,
                                 p_rStart number,
                                 p_rFinish number,
                                 P_RETURN_CODE OUT T_CURSOR) is
        P_FIRST_INDEX int;
        P_LAST_INDEX int;
    begin
        P_LAST_INDEX := p_PageSize * (p_PageIndex +1);
        P_FIRST_INDEX := P_LAST_INDEX - p_PageSize +1;
        open P_RETURN_CODE for
                select * from (
                select
                    T_PERMDETAIL_SC.*
                    ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = T_PERMDETAIL_SC.PURPOSE_ID) as PURPOSE_NAME1
                    ,(select distinct MA from M_CRAFT_TYPE c where T_PERMDETAIL_SC.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME
                    ,(select distinct TAITRONG from M_CRAFT_TYPE c where T_PERMDETAIL_SC.CRAFT_ID = c.CRAFT_ID) as TAITRONG
                    ,(select distinct AE_CODE from M_AERO d where T_PERMDETAIL_SC.FROM_AIRP = d.AE_CODE ) as FROM_NAME
                    ,(select distinct AE_CODE from M_AERO d where T_PERMDETAIL_SC.TO_AIRP = d.AE_CODE) as TO_NAME
                    ,(select distinct PERMNBR_ID from T_PERMMASTER_SC e where T_PERMDETAIL_SC.PERM_ID = e.PERM_ID) as PERMNBR_ID
                    ,(select count(FLIGHTNBR) from T_SCHEDULE_DAYFLIGHTS Where PERM_ID=T_PERMDETAIL_SC.PERM_ID  and FLIGHTNBR=T_PERMDETAIL_SC.FLIGHTNBR and
                upper(FROM_AIRP) like '%'||upper(T_PERMDETAIL_SC.FROM_AIRP)||'%' and upper(TO_AIRP) like '%'||upper(T_PERMDETAIL_SC.TO_AIRP)||'%'
                and (T_PERMDETAIL_SC.ETD is null or T_PERMDETAIL_SC.ETD='0' or T_PERMDETAIL_SC.ETD='' or upper(ETD) like '%'||upper(T_PERMDETAIL_SC.ETD)||'%')
                and (T_PERMDETAIL_SC.ETA is null or T_PERMDETAIL_SC.ETA='0' or T_PERMDETAIL_SC.ETA='' or upper(ETA) like '%'||upper(T_PERMDETAIL_SC.ETA)||'%')
                ) as PURPOSE_NAME
                --,0 as PURPOSE_NAME
                    ,count(*) over() as Record_Sum
                    ,rownum as rnum
                    ,(case when ENDDATE > sysdate then 0 else 1 end) as HETHAN
                    from T_PERMDETAIL_SC
                        where
                            PERM_ID = p_PERM_ID
                            and (p_PURPOSE_ID is null or p_PURPOSE_ID='' or p_PURPOSE_ID='0' or upper(PURPOSE_ID) like '%'||upper(p_PURPOSE_ID)||'%')
                            and (p_CRAFT_ID is null or p_CRAFT_ID='' or p_CRAFT_ID=''or p_CRAFT_ID=0 or p_CRAFT_ID='0' or upper(CRAFT_ID) like '%'||upper(p_CRAFT_ID)||'%')
                            and (p_MTOW is null or p_MTOW='' or p_MTOW='0' or upper(MTOW) like '%'||upper(p_MTOW)||'%')
                            and (p_FLIGHTNBR is null or p_FLIGHTNBR='' or p_FLIGHTNBR='0' or upper(FLIGHTNBR) like '%'||upper(p_FLIGHTNBR)||'%')
                            and (p_REGISTRATION is null or p_REGISTRATION='' or p_REGISTRATION='0' or upper(REGISTRATION) like '%'||upper(p_REGISTRATION)||'%')
                            and (p_FROM_AIRP is null or p_FROM_AIRP='' or p_FROM_AIRP='0' or upper(FROM_AIRP) like '%'||upper(p_FROM_AIRP)||'%')
                            and (p_TO_AIRP is null or p_TO_AIRP='' or p_TO_AIRP='0' or upper(TO_AIRP) like '%'||upper(p_TO_AIRP)||'%')
                            and (p_ETD is null or p_ETD='' or p_ETD='0' or upper(ETD) like '%'||upper(p_ETD)||'%')
                            and (p_ETA is null or p_ETA='' or p_ETA='0' or upper(ETA) like '%'||upper(p_ETA)||'%')
                            and (p_VIA is null or p_VIA='' or p_VIA='0' or upper(VIA) like '%'||upper(p_VIA)||'%')
                            and (p_REMARK is null or p_REMARK='' or p_REMARK='0' or upper(REMARK) like '%'||upper(p_REMARK)||'%')
                            and (p_BEGINDATE is null or p_BEGINDATE='' or BEGINDATE = p_BEGINDATE)
                            and (p_ENDDATE is null or p_ENDDATE='' or ENDDATE = p_ENDDATE)
                            --and rownum between P_FIRST_INDEX and P_LAST_INDEX
                            order by id asc
                )
                 where rnum between p_rStart and p_rFinish

                        ;
    end PermDetail_SC_GetBySerach_New;
               -------------PERMDETAIL_SC_GET_PAGE_EXPORT -------------
  PROCEDURE PERMDETAIL_SC_GET_PAGE_EXPORT(  P_WHERE VARCHAR2,
									        P_OUT_CURSOR OUT T_CURSOR) IS
    BEGIN
        --OPEN P_OUT_CURSOR FOR ' select * from T_PERMDETAIL_SC WHERE ' || P_WHERE;
        OPEN P_OUT_CURSOR FOR 'SELECT * FROM T_PERMDETAIL_SC WHERE '|| P_WHERE;
        --OPEN P_OUT_CURSOR FOR 'SELECT * FROM T_PERMDETAIL_SC WHERE '|| P_WHERE;
    END PERMDETAIL_SC_GET_PAGE_EXPORT;
               -------------PERMDETAIL_SC_GET_ID -------------
  PROCEDURE PERMDETAIL_SC_GET_ID(p_ID          NUMBER,
								 P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT a.* ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = a.PURPOSE_ID) as PURPOSE_NAME,
                  (select distinct MA from M_CRAFT_TYPE c where a.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME,
                  (select distinct AE_NAME from M_AERO d where a.FROM_AIRP = d.AE_CODE ) as FROM_NAME,
                  (select distinct AE_NAME from M_AERO d where A.TO_AIRP = d.AE_CODE) as TO_NAME,
                  (select distinct PERMNBR_ID from T_PERMMASTER_SC e where a.PERM_ID = e.PERM_ID) as PERMNBR_ID from T_PERMDETAIL_SC a where a.ID = p_ID ORDER BY ID asc;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_SC_GET_ID',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
  END PERMDETAIL_SC_GET_ID;

               -------------PERMDETAIL_SC_GET_ALL -------------
  PROCEDURE PERMDETAIL_SC_GET_ALL(
									P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT a.* ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = a.PURPOSE_ID) as PURPOSE_NAME,
                  (select distinct MA from M_CRAFT_TYPE c where a.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME,
                  (select distinct AE_NAME from M_AERO d where a.FROM_AIRP = d.AE_CODE ) as FROM_NAME,
                  (select distinct AE_NAME from M_AERO d where A.TO_AIRP = d.AE_CODE) as TO_NAME,
                  (select distinct PERMNBR_ID from T_PERMMASTER_SC e where a.PERM_ID = e.PERM_ID) as PERMNBR_ID from T_PERMDETAIL_SC a  ORDER BY ID asc;
    EXCEPTION
        WHEN OTHERS THEN
            PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_SC_GET_ALL',
                                        SQLCODE,
                                           SUBSTR(SQLERRM, 1, 200));
  END PERMDETAIL_SC_GET_ALL;

               -------------PERMDETAIL_SC_INSERT -------------
  PROCEDURE PERMDETAIL_SC_INSERT(
                                 p_PERM_ID number,							
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW NUMBER,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,								
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
							     P_RETURN_CODE OUT NUMBER) IS
    V_ID    NUMBER;
    nFlightId number;
    nCheck number;
  BEGIN
        if nvl(p_PERM_ID,0)=0 then
            P_RETURN_CODE:=-1;
            return;
        end if;
        select count(0) into nCheck from T_PERMDETAIL_Sc
            where PERM_ID = p_PERM_ID and upper(FLIGHTNBR) = trim(upper(p_FLIGHTNBR))
                and upper(ETD) = trim(upper(p_ETD)) and upper(ETA) = trim(upper(p_ETA))
                and BEGINDATE = p_BEGINDATE and ENDDATE = p_ENDDATE
                and day1 = p_day1 and DAY2 = p_DAY2 and day3=p_DAY3
                and day4 =p_DAY4 and day5 =p_DAY5 and day6 =p_DAY6 and day7 =p_DAY7

                ;
        if nCheck>0 then
            P_RETURN_CODE:=-1;
            return;
        end if;
      INSERT INTO T_PERMDETAIL_SC
        (
         PERM_ID,
		 PURPOSE_ID,
		 CRAFT_ID,
		 MTOW,
		 FLIGHTNBR,
		 REGISTRATION,
		 DAY1,
		 DAY2,
		 DAY3,
		 DAY4,
		 DAY5,
		 DAY6,
		 DAY7,
		 FROM_AIRP,
		 TO_AIRP,
		 ETD,
		 ETA,
		 VIA,
		 STATUS,

		 LASTUSER,
		 BEGINDATE,
		 ENDDATE,
		 REMARK
		 )
      VALUES
        (
         p_PERM_ID,
		 p_PURPOSE_ID,
		 p_CRAFT_ID,
		 p_MTOW,
		 trim(upper(p_FLIGHTNBR)),
		 trim(upper(p_REGISTRATION)),
         p_DAY1,
         p_DAY2,
         p_DAY3,
         p_DAY4,
         p_DAY5,
         p_DAY6,
         p_DAY7,
		 trim(upper(p_FROM_AIRP)),
		 trim(upper(p_TO_AIRP)),
		 trim(upper(p_ETD)),
		 trim(upper(p_ETA)),
         trim(upper(p_VIA)),
		 p_STATUS,

		 p_LASTUSER,
		 p_BEGINDATE,
		 p_ENDDATE,
		 trim(upper(p_REMARK))
         ) RETURNING ID, flight_PK into P_RETURN_CODE, nFlightId;
      COMMIT;
       V_ID:= ConvertPermScToSchedule(nFlightId);
      --SELECT PERMDETAIL_SC_SEQ.CURRVAL INTO V_ID FROM DUAL;
      P_RETURN_CODE := V_ID;
   EXCEPTION
    WHEN OTHERS THEN
     PROCESS_PKG.ADD_ERROR_LOG('PKG.PERMDETAIL_SC_INSERT',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
    P_RETURN_CODE:=-1;

  END PERMDETAIL_SC_INSERT;
               -------------PERMDETAIL_SC_UPDATE -------------
  PROCEDURE PERMDETAIL_SC_UPDATE(p_ID          NUMBER,
							     p_FLIGHT_PK        NUMBER,
								 p_PERM_ID        NUMBER,
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW NUMBER ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
							     P_RETURN_CODE OUT NUMBER) IS

             nKq number;
             vFlightPK number;
            vx   T_PERMDETAIL_SC%rowtype;
            ax number := 0;
            isExits number := 0;
            nCheck number;
    BEGIN
    /*
    select * into vx from T_PERMDETAIL_SC where id = p_ID;
        if vx.Begindate <> p_BEGINDATE
                        or vx.enddate <> p_ENDDATE
                        or replace(vx.DAY1||vx.DAY2||vx.DAY3||vx.DAY4||vx.DAY5||vx.DAY6||vx.DAY7,'0','.') <> replace(p_DAY1||p_DAY2||p_DAY3||p_DAY4||p_DAY5||p_DAY6||p_DAY7,'0','.')
                        or vx.VIA <> p_VIA
                        or vx.FROM_AIRP <> p_FROM_AIRP
                        or vx.TO_AIRP <> p_TO_AIRP
                        or vx.CRAFT_ID <> p_CRAFT_ID
                        or vx.PURPOSE_ID <> p_PURPOSE_ID
                or vx.REMARK <> p_REMARK
            or vx.ETD <> p_ETD
            or vx.ETA <> p_ETA
            or vx.FLIGHTNBR <> p_FLIGHTNBR
            then ax := 1;
        end if;
    */

     /*
      select count(0) into nCheck from T_PERMDETAIL_Sc
            where id = p_ID and upper(FLIGHTNBR) = trim(upper(p_FLIGHTNBR))
                and upper(ETD) = trim(upper(p_ETD)) and upper(ETA) = trim(upper(p_ETA))
                and BEGINDATE = p_BEGINDATE and ENDDATE = p_ENDDATE
                and day1 = p_day1 and DAY2 = p_DAY2 and day3=p_DAY3
                and day4 =p_DAY4 and day5 =p_DAY5 and day6 =p_DAY6 and day7 =p_DAY7
                and FROM_AIRP = p_FROM_AIRP and TO_AIRP = p_TO_AIRP
                and VIA = p_VIA and CRAFT_ID = p_CRAFT_ID
                and PURPOSE_ID = p_PURPOSE_ID
                and REMARK = p_REMARK
                ;
        if nCheck>0 then
            --insert into t_log values('UPDATE T_PERMDETAIL_SC_VIA2',sysdate,p_ID)  ;commit;
            P_RETURN_CODE:=-1;
            return;
        end if;*/
        --insert into t_log values('UPDATE T_PERMDETAIL_SC_VIA1',sysdate,p_ID)  ;commit;
            -- Per-flight changes are audited by TRG_T_PERMDETAIL_SC_ACTION_HIS.
      --insert into t_actionhistory (userid,fullname,hostip,datemodify,actioncode,news_id,notes,menu_id)
      --values(1,p_LASTUSER,nul,sysdate,'Update Perm' || p_FLIGHTNBR ,0,' ',0)  ;commit;


      UPDATE T_PERMDETAIL_SC e
         SET
             --e.PERM_ID      = p_PERM_ID,
			 e.PURPOSE_ID  = p_PURPOSE_ID ,
			 e.CRAFT_ID = p_CRAFT_ID,
			 e.MTOW = p_MTOW,
			 e.FLIGHTNBR = upper(p_FLIGHTNBR),
			 e.REGISTRATION = p_REGISTRATION,
			 e.DAY1 = p_DAY1,
			 e.DAY2 = p_DAY2,
			 e.DAY3 = p_DAY3,
			 e.DAY4 = p_DAY4,
			 e.DAY5 = p_DAY5,
			 e.DAY6 = p_DAY6,
			 e.DAY7 = p_DAY7,
			 e.FROM_AIRP = upper(p_FROM_AIRP),
			 e.TO_AIRP = upper(p_TO_AIRP),
			 e.ETD = p_ETD,
			 e.ETA = p_ETA,
			 e.VIA = upper(p_VIA),
			-- e.STATUS = p_STATUS,
			 e.LASTMODIFY = sysdate,
			 e.LASTUSER = p_LASTUSER,
			 e.BEGINDATE = p_BEGINDATE,
			 e.ENDDATE = p_ENDDATE,
			 e.REMARK = upper(p_REMARK)
       WHERE e.ID = P_ID returning Flight_PK into vFlightPK;
          /*QUYNX -032023*/
       /*
        select  Count(*) into isExits from   T_SCHEDULE_DAYFLIGHTS e  WHERE e.Flight_Pk = vFlightPK

        and PERM_ID=p_PERM_ID and e.isrender=0;
        if (isExits>0) then
            UPDATE T_SCHEDULE_DAYFLIGHTS e
            SET
                e.PURPOSE  = p_PURPOSE_ID ,
                e.CRAFT_ID = p_CRAFT_ID,
                e.FLIGHTNBR = upper(p_FLIGHTNBR),
                e.REGISTRATION = p_REGISTRATION,
                e.FROM_AIRP = upper(p_FROM_AIRP),
                e.TO_AIRP = upper(p_TO_AIRP),
                e.ETD = p_ETD,
                e.ETA = p_ETA,
                e.VIA = p_VIA,
                e.MTOW = p_MTOW,
                e.REMARK = trim(upper(p_REMARK))
                 --e.isrender=0
            WHERE e.Flight_Pk = vFlightPK and e.PERM_ID=p_PERM_ID and e.isrender=0;	
            COMMIT;	
       end if;
      */

      /*QUYNX -032023*/
      /*
      delete from t_schedule_dayflights e where
      e.Flight_Pk = vFlightPK and e.PERM_ID=p_PERM_ID and e.isrender=0;
      nKq := PermToSchedule_Update(vFlightPK);
        */
      --insert into t_log values('LOG032023','LOG032023',ax)  ;commit;

      --if ax = 1 then
          delete from t_schedule_dayflights d where isrender = 0 and d.flight_pk = vFlightPK
          and PERM_ID=p_PERM_ID;
          nKq :=ConvertPermScToSchedule(vFlightPK);
      --end if;




      P_RETURN_CODE := nKq;
      COMMIT;

    EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_SC_UPDATE1',
                               SQLCODE || '--' || TO_CHAR(sysdate, 'FMMON DDth, YYYY'),
                               SUBSTR(SQLERRM, 1, 200));
      P_RETURN_CODE := -1;
  END PERMDETAIL_SC_UPDATE;

  PROCEDURE PERMDETAIL_SC_UPDATE_GEN_BACK(p_ID          NUMBER,
							     p_FLIGHT_PK        NUMBER,
								 p_PERM_ID        NUMBER,
								 p_PURPOSE_ID       varchar2,
								 p_CRAFT_ID        NUMBER,
								 p_MTOW NUMBER ,
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
								 p_DAY1 VARCHAR2,
								 p_DAY2 VARCHAR2,
								 p_DAY3 VARCHAR2,
								 p_DAY4 VARCHAR2,
								 p_DAY5 VARCHAR2,
								 p_DAY6 VARCHAR2,
								 p_DAY7 VARCHAR2,
								 p_FROM_AIRP VARCHAR2,
								 p_TO_AIRP VARCHAR2,
								 p_ETD VARCHAR2,
								 p_ETA VARCHAR2,
								 p_VIA VARCHAR2,
								 p_STATUS VARCHAR2,
								 p_LASTMODIFY date,
								 p_LASTUSER VARCHAR2,
								 p_BEGINDATE date,
								 p_ENDDATE date,
								 p_REMARK VARCHAR2,
							     P_RETURN_CODE OUT NUMBER) IS

             nKq number;
             vFlightPK number;
            vx   T_PERMDETAIL_SC%rowtype;
            ax number := 0;
    BEGIN
    --select * into vx from T_PERMDETAIL_SC where id = p_ID;
     --   if vx.Begindate <> p_BEGINDATE
     --                   or vx.enddate <> p_ENDDATE
      --                  or replace(vx.DAY1||vx.DAY2||vx.DAY3||vx.DAY4||vx.DAY5||vx.DAY6||vx.DAY7,'0','.') <> replace(p_DAY1||p_DAY2||p_DAY3||p_DAY4||p_DAY5||p_DAY6||p_DAY7,'0','.')
     --       then ax := 1;
      --  end if;
      UPDATE T_PERMDETAIL_SC e

         SET
             --e.PERM_ID      = p_PERM_ID,
			 e.PURPOSE_ID  = p_PURPOSE_ID ,
			 e.CRAFT_ID = p_CRAFT_ID,
			 e.MTOW = p_MTOW,
			 e.FLIGHTNBR = p_FLIGHTNBR,
			 e.REGISTRATION = p_REGISTRATION,
			 e.DAY1 = p_DAY1,
			 e.DAY2 = p_DAY2,
			 e.DAY3 = p_DAY3,
			 e.DAY4 = p_DAY4,
			 e.DAY5 = p_DAY5,
			 e.DAY6 = p_DAY6,
			 e.DAY7 = p_DAY7,
			 e.FROM_AIRP = p_FROM_AIRP,
			 e.TO_AIRP = p_TO_AIRP,
			 e.ETD = p_ETD,
			 e.ETA = p_ETA,
			 e.VIA = p_VIA,
			-- e.STATUS = p_STATUS,
			 e.LASTMODIFY = sysdate,
			 e.LASTUSER = p_LASTUSER,
			 e.BEGINDATE = p_BEGINDATE,
			 e.ENDDATE = p_ENDDATE,
			 e.REMARK = p_REMARK
       WHERE e.ID = P_ID returning Flight_PK into vFlightPK;
       COMMIT;	
      UPDATE T_SCHEDULE_DAYFLIGHTS e
        SET
            e.PURPOSE  = p_PURPOSE_ID ,
            e.CRAFT_ID = p_CRAFT_ID,
            e.FLIGHTNBR = p_FLIGHTNBR,
            e.REGISTRATION = p_REGISTRATION,
            e.FROM_AIRP = p_FROM_AIRP,
            e.TO_AIRP = p_TO_AIRP,
            e.ETD = p_ETD,
            e.ETA = p_ETA,
            e.VIA = p_VIA,
            e.MTOW = p_MTOW,
            e.REMARK = p_REMARK
        WHERE e.Flight_Pk = vFlightPK;	
    COMMIT;	
      --P_RETURN_CODE := P_ID;
      if ax = 0 then
            delete from t_schedule_dayflights d where d.flight_pk = vFlightPK and flight_type = 'SC';
            nKq := PermToSchedule_Update(vFlightPK);
      end if;
      P_RETURN_CODE := nKq;

    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_SC_UPDATE',
                               SQLCODE,
                               SUBSTR(SQLERRM, 1, 200));
            P_RETURN_CODE:=-1;
  END PERMDETAIL_SC_UPDATE_GEN_BACK;
               -------------PERMDETAIL_SC_DELETE -------------
  PROCEDURE PERMDETAIL_SC_DELETE(P_ID NUMBER,
								   P_RETURN_CODE OUT NUMBER) IS
  BEGIN
    DELETE FROM T_PERMDETAIL_SC WHERE ID = P_ID;
    COMMIT;
    P_RETURN_CODE := 1;
  EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_SC_DELETE',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
  END PERMDETAIL_SC_DELETE;
 -------------------------------------PERMMASTER_NO---------------------------------------------
               -------------PERMMASTER_NO_GET_COUNT -------------
    PROCEDURE PERMMASTER_NO_RestoreRecord(P_ID number,
                                          P_Version int,
                                          P_IdUser varchar2,
                                          P_Out out number)is
            oRow PERMMASTER_NO_BK%ROWTYPE;
            newID number;
            nCount number;
            nExists number;
        BEGIN
            select * into oRow from PERMMASTER_NO_BK where ID = P_ID and NOVESION = P_Version;
            select count(*) into nCount from PERMMASTER_NO_BK where ID = P_ID;
            select count(*) into nExists from T_PERMMASTER_NO where id = P_ID;
            if nExists = 0 then
            INSERT INTO T_PERMMASTER_NO
                                    (PERM_ID,
                                     PERMNBR_ID ,
                                     AUTHOR_ID,
                                     PERMTYPE,
                                     PERMNBR,
                                     VERSION,
                                     PERMDATE,
                                     OPER_ID,
                                     REFERENCE,
                                     VALIDHOURS,
                                     STATUS,
                                     LASTUSER
                                     )
                                  VALUES
                                    (
                                     oRow.PERM_ID,
                                     oRow.PERMNBR_ID,
                                     oRow.AUTHOR_ID,
                                     oRow.PERMTYPE,
                                     oRow.PERMNBR,
                                     oRow.VERSION,
                                     oRow.PERMDATE,
                                     oRow.OPER_ID,
                                     oRow.REFERENCE,
                                     oRow.VALIDHOURS,
                                     oRow.STATUS,
                                     oRow.LASTUSER
                                     ) RETURNING ID into newID;
                update PERMMASTER_NO_BK set action = 'RESTORE', NOVESION = (nCount+1) where ID = newID;
                update PERMMASTER_NO_BK set ID = newID where  ID =P_ID;
                P_Out:= 1;
            else
                update T_PERMMASTER_NO set
                                     PERM_ID = oRow.PERM_ID,
                                     PERMNBR_ID = oRow.PERMNBR_ID,
                                     AUTHOR_ID =  oRow.AUTHOR_ID,
                                     PERMTYPE = oRow.PERMTYPE,
                                     PERMNBR = oRow.PERMNBR,
                                     VERSION = oRow.VERSION,
                                     PERMDATE = oRow.PERMDATE,
                                     OPER_ID = oRow.OPER_ID,
                                     REFERENCE = oRow.REFERENCE,
                                     VALIDHOURS = oRow.VALIDHOURS,
                                     STATUS = oRow.STATUS,
                                     LASTUSER = P_IdUser
                                where id = P_ID;
                P_Out:= 1;
            end if;
    EXCEPTION
        WHEN OTHERS THEN
            P_Out   := -1;
            ROLLBACK;
    END PERMMASTER_NO_RestoreRecord;
 PROCEDURE PERMMASTER_NO_GET_COUNT(P_WHERE VARCHAR2,
                                     P_OUT_CURSOR OUT T_CURSOR) IS
    BEGIN
    OPEN P_OUT_CURSOR FOR 'SELECT COUNT(DISTINCT ID) FROM T_PERMMASTER_NO WHERE' || P_WHERE;
    END PERMMASTER_NO_GET_COUNT;
               -------------PERMMASTER_NO_GET_PAGE -------------
 PROCEDURE PERMMASTER_NO_GET_PAGE(  P_PAGE_SIZE IN int,
							        P_PAGE_INDEX IN INT,
							        P_WHERE VARCHAR2,
							        P_OUT_CURSOR OUT T_CURSOR) IS
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
    BEGIN
            P_LAST_INDEX := P_PAGE_SIZE * (P_PAGE_INDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGE_SIZE +1;
            Open P_OUT_CURSOR for 'SELECT * FROM (  select

            u.*
                                                           ,rownum as rnum from
                                                       (select a.id, a.PERM_ID,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,a.PERMDATE,a.OPER_ID
                                                                ,a.REFERENCE,a.VALIDHOURS,a.STATUS ,a.LASTUSER ,a.LASTMODIFY,a.LINKFILES ,a.VERSION
                                                                ,SUBSTR(a.PERMCONTENT1,0,50) as PERMCONTENT,a.ADDRESS1 as BILLINGADDRESS,a.FLIGHTTYPE
                                                               ,b.AUTHOR_NAME

                                                               ,c.OPER_NAME

                                                               ,count(*) over() as Record_Sum from T_PERMMASTER_NO a
                                                             inner join M_FPAUTHOR b ON a.AUTHOR_ID = b.AUTHOR_CODE
                                                             left join M_OPER c ON a.OPER_ID = c.OPER_ICAO where ' || P_WHERE ||' order by a.perm_id desc) u
                                                                where rownum <=' || P_LAST_INDEX ||')
                                        WHERE rnum >=' || P_FIRST_INDEX    ;
    END PERMMASTER_NO_GET_PAGE;
               -------------PERMMASTER_NO_GET_PAGE_EXPORT -------------
  PROCEDURE PERMMASTER_NO_GET_PAGE_EXPORT(  P_WHERE VARCHAR2,
									        P_OUT_CURSOR OUT T_CURSOR) IS
    BEGIN
        OPEN P_OUT_CURSOR FOR 'SELECT * FROM T_PERMMASTER_NO WHERE ' || P_WHERE;
    END PERMMASTER_NO_GET_PAGE_EXPORT;
               -------------PERMMASTER_NO_GET_ID -------------
  PROCEDURE PERMMASTER_NO_GET_ID(p_ID          NUMBER,
								 P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT a.id, a.PERM_ID,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,a.PERMDATE,a.OPER_ID
                                                                ,a.REFERENCE,a.VALIDHOURS,a.STATUS ,a.LASTUSER ,a.LASTMODIFY,a.LINKFILES ,a.VERSION
                                                                ,REPLACE(a.PERMCONTENT1,'"','') as PERMCONTENT,a.ADDRESS1 as BILLINGADDRESS
                ,(select distinct AUTHOR_NAME from M_FPAUTHOR b where a.AUTHOR_ID = b.AUTHOR_CODE) as AUTHOR_NAME
                ,(select distinct OPER_NAME from M_OPER c where a.OPER_ID = c.OPER_ICAO) as OPER_NAME
             FROM T_PERMMASTER_NO a where a.perm_id = p_ID ORDER BY ID asc;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_NO_GET_ID',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
  END PERMMASTER_NO_GET_ID;

               -------------PERMMASTER_NO_GET_ALL -------------
  PROCEDURE PERMMASTER_NO_GET_ALL(
									P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT a.*
                ,(select distinct AUTHOR_NAME from M_FPAUTHOR b where a.AUTHOR_ID = b.AUTHOR_CODE) as AUTHOR_NAME
                ,(select distinct OPER_NAME from M_OPER c where a.OPER_ID = c.OPER_ICAO) as OPER_NAME
             FROM T_PERMMASTER_NO a  ORDER BY ID asc;
    EXCEPTION
        WHEN OTHERS THEN
            PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_NO_GET_ALL',
                                        SQLCODE,
                                           SUBSTR(SQLERRM, 1, 200));
  END PERMMASTER_NO_GET_ALL;

               -------------PERMMASTER_NO_INSERT -------------
  PROCEDURE PERMMASTER_NO_INSERT(p_ID   NUMBER,
                                 p_PERM_ID        NUMBER,
								 p_PERMNBR_ID       VARCHAR2,
								 p_AUTHOR_ID      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
                                 p_FLIGHTTYPE VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
							     p_PERMDATE DATE,
								 p_OPER_ID VARCHAR2,
								 p_REFERENCE VARCHAR2,
								 p_VALIDHOURS NUMBER,
								 p_STATUS VARCHAR2,
								 p_LASTUSER VARCHAR2,
								 p_LASTMODIFY DATE,
                                 p_BILLINGADDRESS varchar2,
                                 p_PERMCONTENT varchar2,
							     P_RETURN_CODE OUT NUMBER) IS
    V_ID    NUMBER;
    nCheck number;
  BEGIN
    select count(0) into nCheck from T_Permmaster_No
        where upper(PERMNBR_ID) = upper(p_PERMNBR_ID)
            and to_char(p_PERMDATE,'yyyy') = to_char(sysdate,'yyyy');
    if nCheck >0 then
        P_RETURN_CODE:=-1;
        return;
    end if;

      INSERT INTO T_PERMMASTER_NO
        (
         PERMNBR_ID ,
		 AUTHOR_ID,
		 PERMTYPE,
         FLIGHTTYPE,
		 PERMNBR,
		 VERSION,
		 PERMDATE,
		 OPER_ID,
		 REFERENCE,
		 VALIDHOURS,
		 STATUS,
		 LASTUSER,
         --BILLINGADDRESS,
         ADDRESS1,
         Permcontent1
		 )
      VALUES
        (
         upper(p_PERMNBR_ID),
		 upper(p_AUTHOR_ID),
		 upper(p_PERMTYPE),
         upper(p_FLIGHTTYPE),
		 upper(p_PERMNBR),
		 'A',
		 --p_PERMDATE,
         sysdate,
		 p_OPER_ID,
		 upper(p_REFERENCE),
		 upper(p_VALIDHOURS),
         --case p_PERMTYPE when 'LD' then 24 else 72 end,
		 p_STATUS,
		 upper(p_LASTUSER),
         upper(p_BILLINGADDRESS),
         upper(p_PERMCONTENT)
         )RETURNING Perm_id into P_RETURN_CODE;
      COMMIT;
      --SELECT PERMMASTER_NO_SEQ.CURRVAL INTO V_ID FROM DUAL;
      --P_RETURN_CODE := V_ID;
  EXCEPTION
    WHEN OTHERS THEN
     PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_NO_INSERT',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
    P_RETURN_CODE:= -1;
  END PERMMASTER_NO_INSERT;
               -------------PERMMASTER_NO_UPDATE -------------
  PROCEDURE PERMMASTER_NO_UPDATE(p_ID          NUMBER,
							     p_PERM_ID        NUMBER,
								 p_PERMNBR_ID       VARCHAR2,
								 p_AUTHOR_ID      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
                                 p_FLIGHTTYPE VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
							     p_PERMDATE DATE,
								 p_OPER_ID VARCHAR2,
								 p_REFERENCE VARCHAR2,
								 p_VALIDHOURS NUMBER,
								 p_STATUS VARCHAR2,
								 p_LASTUSER VARCHAR2,
								 p_LASTMODIFY DATE,
                                 p_BILLINGADDRESS varchar2,
                                 p_PERMCONTENT clob,
							     P_RETURN_CODE OUT NUMBER) IS
         nCount number;
    BEGIN

      INSERT INTO T_ACTIONHISTORY(
            --ID,
            USERID,
            FULLNAME,
            HOSTIP,
            DATEMODIFY,
            ACTIONSCODE,
            NEWS_ID,
            NOTES,
            MENU_ID)
        VALUES
            (
           -- V_ID,
            1,
            p_LASTUSER,
            null,
            sysdate,
            '[Update Perm]-' || P_ID,
            P_ID,
            P_ID,
            0);
            commit;

      UPDATE T_PERMMASTER_NO e
         SET
			 e.PERMNBR_ID  = upper(p_PERMNBR_ID) ,
			 e.AUTHOR_ID = upper(p_AUTHOR_ID),
			 e.PERMTYPE = upper(p_PERMTYPE),
             e.FLIGHTTYPE =upper(p_FLIGHTTYPE),
			 e.PERMNBR = upper(p_PERMNBR),
			 e.VERSION = upper(p_VERSION),			
			 e.PERMDATE = upper(p_PERMDATE),
			 e.OPER_ID = upper(p_OPER_ID),
			 e.REFERENCE = upper(p_REFERENCE),
			 e.VALIDHOURS = upper(p_VALIDHOURS),
			 e.STATUS = upper(p_STATUS),
			 e.LASTUSER = upper(p_LASTUSER),
             --e.BILLINGADDRESS = p_BILLINGADDRESS,
             e.ADDRESS1 = upper(p_BILLINGADDRESS),
             e.PERMCONTENT1 = upper(p_PERMCONTENT)
       WHERE e.perm_id = P_ID;
      COMMIT;
      select count(*) into nCount from T_SCHEDULE_DAYFLIGHTS where perm_id = P_ID;
      if nCount > 0 then
      UPDATE T_SCHEDULE_DAYFLIGHTS a
        SET
            a.VALIDHOURS  = p_VALIDHOURS ,
            a.PERMNBR = p_PERMNBR_ID,
            a.PERMTYPE = p_PERMTYPE,
            a.FLIGHT_TYPE = 'NO',-- p_FLIGHTTYPE,
            a.OPER_ID = p_OPER_ID
        WHERE a.perm_id = P_ID;
      end if;
      P_RETURN_CODE := P_ID;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_NO_UPDATE',
                               SQLCODE,
                               SUBSTR(SQLERRM, 1, 200));
    P_RETURN_CODE:= -1;
  END PERMMASTER_NO_UPDATE;
               -------------PERMMASTER_NO_DELETE -------------
  PROCEDURE PERMMASTER_NO_DELETE(P_ID NUMBER,
								   P_RETURN_CODE OUT NUMBER) IS
  BEGIN
    DELETE FROM T_PERMMASTER_NO WHERE perm_id = P_ID;
    DELETE FROM T_PERMDETAIL_NO WHERE perm_id = P_ID;

     delete from T_Schedule_Dayflights
                where perm_id=P_ID and  flight_type='NO'
                and (isrender=0)
                ;

    COMMIT;
    P_RETURN_CODE := 1;
  EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_NO_DELETE',
                                SQLCODE ||'--'|| TO_CHAR(P_ID),
                                SUBSTR(SQLERRM, 1, 200));
  END PERMMASTER_NO_DELETE;
 -------------------------------------PERMMASTER_SC---------------------------------------------
               -------------PERMMASTER_SC_GET_COUNT -------------
    PROCEDURE PERMMASTER_SC_RestoreRecord(P_ID number,
                                          P_Version int,
                                          P_IdUser varchar2,
                                          P_Out out number)is
        oRow PERMMASTER_SC_BK%ROWTYPE;
        newID number;
        nCount number;
        nExists number;
        begin
            select * into oRow from PERMMASTER_SC_BK where ID = P_ID and NOVESION = P_Version;
            select count(*) into nExists from  T_PERMMASTER_SC where oRow.Id = P_ID;
            select count(*) into nCount from PERMMASTER_SC_BK where ID = P_ID;
            if nExists = 0 then
            INSERT INTO T_PERMMASTER_SC
                                    (PERM_ID,
                                     PERMNBR_ID ,
                                     AUTHOR_ID,
                                     PERMTYPE,
                                     PERMNBR,
                                     VERSION,
                                     PERMDATE,
                                     OPER_ID,
                                     REFERENCE,
                                     VALIDHOURS,
                                     BEGINDATE,
                                     ENDDATE,
                                     LASTUSER,
                                     STATUS
                                     )
                                  VALUES
                                    (
                                     oRow.PERM_ID,
                                     oRow.PERMNBR_ID,
                                     oRow.AUTHOR_ID,
                                     oRow.PERMTYPE,
                                     oRow.PERMNBR,
                                     oRow.VERSION,
                                     oRow.PERMDATE,
                                     oRow.OPER_ID,
                                     oRow.REFERENCE,
                                     oRow.VALIDHOURS,
                                     oRow.BEGINDATE,
                                     oRow.ENDDATE,
                                     oRow.LASTUSER,
                                     oRow.STATUS
                                     ) RETURNING ID into newID;
                update PERMMASTER_SC_BK set action = 'RESTORE', NOVESION = (nCount+1) where ID = newID;
                update PERMMASTER_SC_BK set ID = newID where  ID =P_ID;
                P_Out:= 1;
            else
                update T_PERMMASTER_SC set PERM_ID = oRow.PERM_ID,PERMNBR_ID = oRow.PERMNBR_ID,
                                    AUTHOR_ID =  oRow.AUTHOR_ID,
                                     PERMTYPE = oRow.PERMTYPE,
                                     PERMNBR = oRow.PERMNBR,
                                     VERSION = oRow.VERSION,
                                     PERMDATE= oRow.PERMDATE,
                                     OPER_ID = oRow.OPER_ID,
                                     REFERENCE = oRow.REFERENCE,
                                     VALIDHOURS = oRow.VALIDHOURS,
                                     BEGINDATE = oRow.BEGINDATE,
                                     ENDDATE = oRow.ENDDATE,
                                     LASTUSER = P_IdUser,
                                     STATUS = oRow.STATUS
                            where Id = p_ID;
                P_Out:= 1;
            end if;
        EXCEPTION
            WHEN OTHERS THEN
            P_Out   := -1;
            ROLLBACK;

        end PERMMASTER_SC_RestoreRecord;
 PROCEDURE PERMMASTER_SC_GET_COUNT(P_WHERE VARCHAR2,
                                     P_OUT_CURSOR OUT T_CURSOR) IS
    BEGIN
    OPEN P_OUT_CURSOR FOR 'SELECT COUNT(DISTINCT ID) FROM T_PERMMASTER_SC WHERE' || P_WHERE;
    END PERMMASTER_SC_GET_COUNT;
               -------------PERMMASTER_SC_GET_PAGE -------------
 PROCEDURE PERMMASTER_SC_GET_PAGE(  P_PAGE_SIZE IN int,
							        P_PAGE_INDEX IN INT,
							        P_WHERE VARCHAR2,
							        P_OUT_CURSOR OUT T_CURSOR) IS
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
    BEGIN
            P_LAST_INDEX := P_PAGE_SIZE * (P_PAGE_INDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGE_SIZE +1;

            --insert into t_log values ('PERMMASTER_SC_GET_PAGE',P_WHERE,P_PAGE_INDEX);

            Open P_OUT_CURSOR for ' SELECT * FROM
                (  select (select nvl(max(enddate),to_date(''2000/01/01'',''yyyy/dd/mm''))
                from t_permdetail_sc where u.perm_id = t_permdetail_sc.perm_id) as enddate,
                    u.*
                   ,rownum as rnum from (select a.ID,a.PERM_ID,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,a.VERSION,a.SEASON,a.PERMDATE,a.OPER_ID,a.REFERENCE,
                                                a.VALIDHOURS,a.LASTMODIFY,a.LASTUSER,a.STATUS,a.PERMCONTENT_CUS as PERMCONTENT,a.BILLINGADDRESS,a.FLIGHTTYPE
                                               ,b.AUTHOR_NAME
                                               --,c.OPER_NAME
                                               ,(select c.OPER_NAME from M_OPER c  where a.OPER_ID = c.OPER_ICAO and rownum<1) OPER_NAME
                                               ,count(*) over() as Record_Sum from T_PERMMASTER_SC a
                                                 left join M_FPAUTHOR b ON a.AUTHOR_ID = b.AUTHOR_CODE
                                                 --left join M_OPER c ON a.OPER_ID = c.OPER_ICAO

                                                 where ' || P_WHERE ||' order by a.PERMDATE desc,a.PERMNBR desc) u
                                                                where rownum <=' || P_LAST_INDEX ||' )
                                        WHERE rnum >=' || P_FIRST_INDEX ;--|| ' ORDER BY PERMNBR desc';   order by u.PERMNBR_ID desc
    END PERMMASTER_SC_GET_PAGE;
    --where ' || P_WHERE ||' order by a.PERMDATE desc,a.PERMNBR asc) u
    --WHERE rnum >=' || P_FIRST_INDEX || ' ORDER BY PERMNBR desc,PERMDATE desc';
               -------------PERMMASTER_SC_GET_PAGE_EXPORT -------------
  PROCEDURE PERMMASTER_SC_GET_PAGE_EXPORT(  P_WHERE VARCHAR2,
									        P_OUT_CURSOR OUT T_CURSOR) IS
    BEGIN
        OPEN P_OUT_CURSOR FOR 'SELECT * FROM T_PERMMASTER_SC WHERE ' || P_WHERE;
    END PERMMASTER_SC_GET_PAGE_EXPORT;
               -------------PERMMASTER_SC_GET_ID -------------
  PROCEDURE PERMMASTER_SC_GET_ID(p_ID          NUMBER,
								 P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT a.ID,a.PERM_ID,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,a.VERSION,a.SEASON,a.PERMDATE,a.OPER_ID,a.REFERENCE,a.FLIGHTTYPE,
 a.VALIDHOURS,a.LASTMODIFY,a.LASTUSER,a.STATUS,a.ISACCEPT,
--QUYNX2411
replace(a.PermContent1,'"',' ') as PERMCONTENT,
replace(a.BILLINGADDRESS,'"',' ') as BILLINGADDRESS
--a.BILLINGADDRESS
                ,(select distinct AUTHOR_NAME from M_FPAUTHOR b where a.AUTHOR_ID = b.AUTHOR_CODE) as AUTHOR_NAME
                ,(select distinct OPER_NAME from M_OPER c where a.OPER_ID = c.OPER_ICAO and  rownum = 1) as OPER_NAME
             FROM T_PERMMASTER_SC a where a.PERM_ID = p_ID ORDER BY ID asc;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_SC_GET_ID',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
  END PERMMASTER_SC_GET_ID;

               -------------PERMMASTER_SC_GET_ALL -------------
  PROCEDURE PERMMASTER_SC_GET_ALL(
									P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT a.*
                ,(select distinct AUTHOR_NAME from M_FPAUTHOR b where a.AUTHOR_ID = b.AUTHOR_CODE) as AUTHOR_NAME
                ,(select distinct OPER_NAME from M_OPER c where a.OPER_ID = c.OPER_ICAO and rownum=1) as OPER_NAME
             FROM T_PERMMASTER_SC a  ORDER BY ID asc;
    EXCEPTION
        WHEN OTHERS THEN
            PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_SC_GET_ALL',
                                        SQLCODE,
                                           SUBSTR(SQLERRM, 1, 200));
  END PERMMASTER_SC_GET_ALL;

               -------------PERMMASTER_SC_INSERT -------------
  PROCEDURE PERMMASTER_SC_INSERT(
								 p_PERMNBR_ID       VARCHAR2,
								 p_AUTHOR_ID      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
                                 p_FLIGHTTYPE VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
								 p_SEASON VARCHAR2,
							     p_PERMDATE DATE,
								 p_OPER_ID VARCHAR2,
								 p_REFERENCE VARCHAR2,
								 p_VALIDHOURS NUMBER,
								 p_BEGINDATE DATE,
								 p_ENDDATE DATE,
								 p_LASTUSER VARCHAR2,
								 p_STATUS         VARCHAR2,
                                 p_PermContent varchar2,
                                 p_BillingAddress varchar2,
							     P_RETURN_CODE OUT NUMBER) IS
    V_ID    NUMBER;
    nCheck number;
  BEGIN
        select count(0) into nCheck from T_Permmaster_Sc
            where upper(PERMNBR_ID) = upper(p_PERMNBR_ID)
                and to_char(permdate,'yyyy') = to_char(sysdate,'yyyy');
        if nCheck >0 then
            P_RETURN_CODE:=-1;
            return;
        end if;
      INSERT INTO T_PERMMASTER_SC
        (
         PERMNBR_ID ,
		 AUTHOR_ID,
		 PERMTYPE,
         FLIGHTTYPE,
		 PERMNBR,
		 VERSION,
		 PERMDATE,
		 OPER_ID,
		 REFERENCE,
		 VALIDHOURS,
		 BEGINDATE,
		 ENDDATE,		
		 LASTUSER,
		 --STATUS,
         BillingAddress,
         PermContent_cus,
         SEASON
		 )
      VALUES
        (
         upper(p_PERMNBR_ID),
		 p_AUTHOR_ID,
		 upper(p_PERMTYPE),
         upper(p_FLIGHTTYPE),
		 upper(p_PERMNBR),
		 upper(p_VERSION),
		 p_PERMDATE,
		 p_OPER_ID,
		 upper(p_REFERENCE),
		 upper(p_VALIDHOURS),
		 p_BEGINDATE,
		 p_ENDDATE,		
		 upper(p_LASTUSER),
		 --p_STATUS,
         upper(p_BillingAddress),
         upper(p_PermContent),
         P_SEASON
         ) RETURNING PERM_ID into P_RETURN_CODE;
      COMMIT;
      --SELECT PERMMASTER_SC_SEQ.CURRVAL INTO V_ID FROM DUAL;
      --P_RETURN_CODE := V_ID;
  EXCEPTION
    WHEN OTHERS THEN
     PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_SC_INSERT',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
    P_RETURN_CODE:= -1;
  END PERMMASTER_SC_INSERT;
               -------------PERMMASTER_SC_UPDATE -------------
  PROCEDURE PERMMASTER_SC_UPDATE(p_ID          NUMBER,
							     p_PERM_ID        NUMBER,
								 p_PERMNBR_ID       VARCHAR2,
								 p_AUTHOR_ID      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
                                 p_FLIGHTTYPE VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
								 p_SEASON VARCHAR2,
							     p_PERMDATE DATE,
								 p_OPER_ID VARCHAR2,
								 p_REFERENCE VARCHAR2,
								 p_VALIDHOURS NUMBER,
								 p_BEGINDATE DATE,
								 p_ENDDATE DATE,								
								 p_LASTMODIFY DATE,
								 p_LASTUSER VARCHAR2,
								 p_STATUS         VARCHAR2,
                                 p_PermContent clob,
                                 p_BillingAddress varchar2,
							     P_RETURN_CODE OUT NUMBER) IS
       nCount number;
    BEGIN
      UPDATE T_PERMMASTER_SC e
         SET
			 e.PERMNBR_ID  = upper(p_PERMNBR_ID) ,
			 e.AUTHOR_ID = upper(p_AUTHOR_ID),
			 e.PERMTYPE = upper(p_PERMTYPE),
             e.FLIGHTTYPE =upper(p_FLIGHTTYPE),
			 e.PERMNBR = upper(p_PERMNBR),
			 e.VERSION = upper(p_VERSION),			
			 e.PERMDATE = upper(p_PERMDATE),
			 e.OPER_ID = upper(p_OPER_ID),
			 e.REFERENCE = upper(p_REFERENCE),
			 e.VALIDHOURS = upper(p_VALIDHOURS),
			 e.BEGINDATE = upper(p_BEGINDATE),
			 e.ENDDATE = upper(p_ENDDATE),
			 e.LASTUSER = upper(p_LASTUSER)
             ,e.LASTMODIFY = sysdate
             ,e.BillingAddress = upper(p_BillingAddress)
             --,e.PermContent = upper(p_PermContent)
            -- ,e.PermContent_cus = upper(p_PermContent)
            ,e.PermContent1 = upper(p_PermContent)
             ,e.SEASON = upper(p_SEASON)
			 --,e.STATUS = p_STATUS
       WHERE e.perm_id = P_ID;
      COMMIT;
      select count(*) into nCount from T_SCHEDULE_DAYFLIGHTS where perm_id = P_ID;
      if nCount > 0 then
      UPDATE T_SCHEDULE_DAYFLIGHTS a
        SET
            a.VALIDHOURS  = p_VALIDHOURS ,
            a.PERMNBR = p_PERMNBR_ID,
            a.PERMTYPE = p_PERMTYPE,
            a.FLIGHT_TYPE = 'SC',
            a.OPER_ID = p_OPER_ID
        WHERE a.perm_id = P_ID;
      end if;

      P_RETURN_CODE := P_ID;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_SC_UPDATE2',
                               SQLCODE,
                               SQLERRM);
     P_RETURN_CODE := -1;
  END PERMMASTER_SC_UPDATE;
               -------------PERMMASTER_SC_DELETE -------------
  PROCEDURE PERMMASTER_SC_DELETE(P_ID NUMBER,
								   P_RETURN_CODE OUT NUMBER) IS
  BEGIN
    DELETE FROM T_PERMMASTER_SC WHERE PERM_ID = P_ID;
    DELETE FROM T_PERMDETAIL_SC WHERE PERM_ID = P_ID;

    delete from T_Schedule_Dayflights
                where perm_id=P_ID and  flight_type='SC'
                and (isrender=0)
                ;

    COMMIT;
    P_RETURN_CODE := 1;
  EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_SC_DELETE',
                                SQLCODE,
                                SUBSTR(SQLERRM, 1, 200));
  END PERMMASTER_SC_DELETE;

 -------------------------------------PERMDETAIL_NO_BK---------------------------------------------
               -------------PERMDETAIL_NO_BK_GET_ID -------------
  PROCEDURE PERMDETAIL_NO_BK_GET_ID(p_ID          NUMBER,
								    P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT * FROM PERMDETAIL_NO_BK  where ID = p_ID ORDER BY ID asc;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_NO_BK_GET_ID',
                                    SQLCODE,
                                    SUBSTR(SQLERRM, 1, 200));
  END PERMDETAIL_NO_BK_GET_ID;
 -------------------------------------PERMDETAIL_SC_BK---------------------------------------------
               -------------PERMDETAIL_SC_BK_GET_ID -------------
  PROCEDURE PERMDETAIL_SC_BK_GET_ID(p_ID          NUMBER,
								    P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT * FROM PERMDETAIL_SC_BK  where ID = p_ID ORDER BY ID asc;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMDETAIL_SC_BK_GET_ID',
                                    SQLCODE,
                                    SUBSTR(SQLERRM, 1, 200));
  END PERMDETAIL_SC_BK_GET_ID;
 -------------------------------------PERMMASTER_NO_BK---------------------------------------------
               -------------PERMMASTER_NO_BK_GET_ID -------------
  PROCEDURE PERMMASTER_NO_BK_GET_ID(p_ID          NUMBER,
								    P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT * FROM PERMMASTER_NO_BK  where ID = p_ID ORDER BY ID asc;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_NO_BK_GET_ID',
                                    SQLCODE,
                                    SUBSTR(SQLERRM, 1, 200));
  END PERMMASTER_NO_BK_GET_ID;
 -------------------------------------PERMMASTER_SC_BK---------------------------------------------
               -------------PERMMASTER_SC_BK_GET_ID -------------
  PROCEDURE PERMMASTER_SC_BK_GET_ID(p_ID          NUMBER,
								    P_OUT_CURSOR  OUT T_CURSOR) IS
  BEGIN
      OPEN P_OUT_CURSOR FOR
      SELECT * FROM PERMMASTER_SC_BK  where ID = p_ID ORDER BY ID asc;
    EXCEPTION
    WHEN OTHERS THEN
      PROCESS_PKG.ADD_ERROR_LOG('DIC_PKG.PERMMASTER_SC_BK_GET_ID',
                                    SQLCODE,
                                    SUBSTR(SQLERRM, 1, 200));
  END PERMMASTER_SC_BK_GET_ID;
               -------------PERMMASTER_SC_GET_PAGE -------------
 PROCEDURE PERMMASTER_SC_BK_GET_PAGE(  P_PAGE_SIZE IN int,
							        P_PAGE_INDEX IN INT,
							        P_WHERE VARCHAR2,
							        P_OUT_CURSOR OUT T_CURSOR) IS
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
    BEGIN
            P_LAST_INDEX := P_PAGE_SIZE * (P_PAGE_INDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGE_SIZE +1;
            Open P_OUT_CURSOR for
            ' SELECT * FROM (  select u.*
                                   ,rownum as rnum from (select a.*
                                                               ,b.AUTHOR_NAME
                                                               ,c.OPER_NAME
                                                               ,count(*) over() as Record_Sum from PERMMASTER_SC_BK a
                                                 inner join M_FPAUTHOR b ON a.AUTHOR_ID = b.AUTHOR_CODE
                                                 inner join M_OPER c ON a.OPER_ID = c.OPER_ICAO where a.ACTION = ''DELETE'' AND ' || P_WHERE ||' ) u
                                        where  rownum <=' || P_LAST_INDEX ||')
                WHERE rnum >=' || P_FIRST_INDEX || ' ORDER BY ID DESC ';
    END PERMMASTER_SC_BK_GET_PAGE;
               -------------PERMMASTER_NO_BK_GET_PAGE -------------
 PROCEDURE PERMMASTER_NO_BK_GET_PAGE(  P_PAGE_SIZE IN int,
							        P_PAGE_INDEX IN INT,
							        P_WHERE VARCHAR2,
							        P_OUT_CURSOR OUT T_CURSOR) IS
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
    BEGIN
            P_LAST_INDEX := P_PAGE_SIZE * (P_PAGE_INDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGE_SIZE +1;

            Open P_OUT_CURSOR for
            'SELECT * FROM (  select u.*
                                   ,rownum as rnum from
                               (select a.*
                                       ,b.AUTHOR_NAME
                                       ,c.OPER_NAME
                                       ,count(*) over() as Record_Sum from PERMMASTER_NO_BK a
                                     inner join M_FPAUTHOR b ON a.AUTHOR_ID = b.AUTHOR_CODE
                                     inner join M_OPER c ON a.OPER_ID = c.OPER_ICAO where a.ACTION = ''DELETE'' AND ' || P_WHERE ||') u
                                        where rownum <=' || P_LAST_INDEX ||')
                WHERE rnum >=' || P_FIRST_INDEX;

    END PERMMASTER_NO_BK_GET_PAGE;
               -------------PERMDETAIL_SC_BK_GET_PAGE -------------
 PROCEDURE PERMDETAIL_SC_BK_GET_PAGE(  P_PAGE_SIZE IN int,
							        P_PAGE_INDEX IN INT,
							        P_WHERE VARCHAR2,
							        P_OUT_CURSOR OUT T_CURSOR) IS
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
    BEGIN
            P_LAST_INDEX := P_PAGE_SIZE * (P_PAGE_INDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGE_SIZE +1;
            Open P_OUT_CURSOR for ' SELECT * FROM (
                select u.*
                       ,rownum as rnum from (
                            select a.*
                                   ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = a.PURPOSE_ID) as PURPOSE_NAME
                                   ,(select distinct MA from M_CRAFT_TYPE c where a.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME
                                   ,(select distinct AE_NAME from M_AERO d where a.FROM_AIRP = d.AE_CODE ) as FROM_NAME
                                   ,(select distinct AE_NAME from M_AERO d where A.TO_AIRP = d.AE_CODE) as TO_NAME
                                   ,(select distinct PERMNBR_ID from T_PERMMASTER_SC e where a.PERM_ID = e.PERM_ID) as PERMNBR_ID
                                   ,count(*) over() as Record_Sum from PERMDETAIL_SC_BK a
                                         where ' || P_WHERE ||') u where ACTION = ''DELETE'' and rownum <=' || P_LAST_INDEX ||')
                WHERE rnum >=' || P_FIRST_INDEX;
    END PERMDETAIL_SC_BK_GET_PAGE;
               -------------PERMDETAIL_NO_BK_GET_PAGE -------------
 PROCEDURE PERMDETAIL_NO_BK_GET_PAGE(  P_PAGE_SIZE IN int,
							        P_PAGE_INDEX IN INT,
							        P_WHERE VARCHAR2,
							        P_OUT_CURSOR OUT T_CURSOR) IS
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
    BEGIN
            P_LAST_INDEX := P_PAGE_SIZE * (P_PAGE_INDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGE_SIZE +1;
            Open P_OUT_CURSOR for ' SELECT * FROM (
                select u.*
                       ,rownum as rnum from (
                            select a.*
                                   ,(select distinct PURPOSE_NAME from M_FLY_PURPOSE b where  b.PURPOSE_CODE = a.PURPOSE_ID) as PURPOSE_NAME
                                   ,(select distinct MA from M_CRAFT_TYPE c where a.CRAFT_ID = c.CRAFT_ID) as CRAFT_NAME
                                   ,(select distinct AE_NAME from M_AERO d where a.FROM_AIRP = d.AE_CODE ) as FROM_NAME
                                   ,(select distinct AE_NAME from M_AERO d where A.TO_AIRP = d.AE_CODE) as TO_NAME
                                   ,(select distinct PERMNBR_ID from T_PERMMASTER_NO e where a.PERM_ID = e.PERM_ID) as PERMNBR_ID
                                   ,count(*) over() as Record_Sum from PERMDETAIL_NO_BK a
                                          where ' || P_WHERE ||') u where ACTION = ''DELETE'' and rownum <=' || P_LAST_INDEX ||')
                                        WHERE rnum >=' || P_FIRST_INDEX;
    END PERMDETAIL_NO_BK_GET_PAGE;

    Procedure fileUploadPermission(p_permId number, p_pathFile varchar2, p_permType varchar2,
    p_userCreate varchar2, p_urlPath varchar2, p_fileName varchar2, p_out out number) is
        begin
            insert into T_Fileperm(perm_id, pathfile, permtype, usercreate, urlPath, fileName)
                values(p_permId, p_pathFile,p_permType,p_userCreate,p_urlPath, p_fileName);
            commit;
            p_out:=1;
            EXCEPTION
            WHEN OTHERS THEN
                 p_out:=-1;
        end fileUploadPermission;
    Procedure deleteFileUpload(p_id number, p_out out number)is
        begin
            delete from T_Fileperm where id=p_id;
            commit;
            p_out:=1;
            EXCEPTION
            WHEN OTHERS THEN
                 p_out:=-1;
        end deleteFileUpload;
    Procedure fileUpload_Select(p_permId number, p_permType varchar2, P_OUT_CURSOR OUT T_CURSOR)is
        begin
            open P_OUT_CURSOR for
            select * from T_Fileperm where perm_id = p_permId and permtype= p_permType order by TT desc;
        end fileUpload_Select;


       Procedure SearchExtentsion_Ext(
								 p_AUTHOR      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
								 p_SEASON VARCHAR2,
							     p_PERMDATE varchar2,
								 p_OPER VARCHAR2,
								 p_REFERENCE VARCHAR2,
                                 p_PURPOSE       varchar2,
								 p_CRAFT        varchar2,								
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
                                 P_FROM_AIRP varchar2,
                                 P_TO_AIRP varchar2,
                                 P_VIA varchar2,
                                 P_FLIGHT_TYPE varchar2,
                                 P_REMARK varchar2,
                                 P_ETD varchar2,
                                 P_ETA varchar2,
                                 P_SDATE date,
                                 P_FDATE date,
                                 P_PAGESIZE number,
                                 P_PAGEINDEX number,
                                  P_CONTENT varchar2,
                                 P_OUT_CURSOR OUT T_CURSOR) is
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
            re_sDate date; re_fDate date;
        begin
            P_LAST_INDEX := P_PAGESIZE * (P_PAGEINDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGESIZE +1;
            if P_SDATE is null then
                re_sDate:= to_date('2000-01-01', 'yyyy-mm-dd');
            else re_sDate:= P_SDATE;
            end if;
            if P_FDATE is null then
                re_fDate:= sysdate +1;
            else re_fDate:= P_FDATE+1;
            end if;
            open P_OUT_CURSOR for

            select t.*  from
                    (select a.*, rownum as rnum, count(*) over() as Record_Sum from(
                        select
                            a.perm_id,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,
                            a.VERSION,a.SEASON,
                            a.PERMDATE,
                            a.OPER_ID,a.REFERENCE,a.VALIDHOURS,b.FLIGHT_PK,b.PURPOSE_ID,
                            --a.PERMCONTENT_CUS as permcontent,
                            b.FLIGHTNBR,b.REGISTRATION,replace(b.DAY1||b.DAY2||b.DAY3||b.DAY4||b.DAY5||b.DAY6||b.DAY7,'0','.') as DAYLY,
                            b.FROM_AIRP,b.TO_AIRP,b.ETA,b.ETD,b.VIA,b.BEGINDATE,b.ENDDATE,b.REMARK,b.REMARK_SEND,
                            C.Ma as Craft,
                            'SC' as FType,
                            --to_char(b.BEGINDATE,'dd-mm-yyyy') || '->' || to_char(b.ENDDATE,'dd-mm-yyyy')  as VALIDDATE
                            VALIDHOURS as  VALIDDATE
                         from T_Permmaster_Sc a
                         left join T_Permdetail_Sc b on a.perm_id = b.perm_id
                         left join M_Craft_Type c on C.Craft_Id = b.craft_id
                                where
                                    (p_AUTHOR is null or p_AUTHOR ='' or upper(AUTHOR_ID) = p_AUTHOR)
                                    and (p_PERMTYPE is null or p_PERMTYPE ='' or upper(PERMTYPE) = upper(p_PERMTYPE))
                                    and
              (
                  p_PERMNBR is null
                  or trim(p_PERMNBR) is null
                  or upper(trim(PERMNBR)) like
                     '%' || upper(trim(p_PERMNBR)) || '%'
                  or
                  (
                      length(trim(PERMNBR)) <= 5
                      and length(trim(p_PERMNBR)) <= 5
                      and upper(lpad(trim(PERMNBR), 5, '0')) =
                          upper(lpad(trim(p_PERMNBR), 5, '0'))
                  )
              )
                                    and (p_SEASON is null or p_SEASON ='' or upper(SEASON) = upper(p_SEASON))
                                    and (p_OPER is null or p_OPER ='' or upper(OPER_ID) = upper(p_OPER))
                                    and (p_PURPOSE is null or p_PURPOSE ='' or upper(PURPOSE_ID) = upper(p_PURPOSE))
                                    and (p_CRAFT is null or p_CRAFT ='' or upper(Ma) = upper(p_CRAFT))
                                    and (p_FLIGHTNBR is null or p_FLIGHTNBR ='' or upper(FLIGHTNBR) like '%'|| upper(p_FLIGHTNBR)||'%' )
                                    and (p_REGISTRATION is null or p_REGISTRATION ='' or upper(REGISTRATION) like '%' || upper(p_REGISTRATION) || '%')
                                    and (P_FROM_AIRP is null or P_FROM_AIRP ='' or upper(FROM_AIRP) = upper(P_FROM_AIRP))
                                    and (P_TO_AIRP is null or P_TO_AIRP ='' or upper(TO_AIRP) = upper(P_TO_AIRP))
                                    and (P_VIA is null or P_VIA ='' or upper(VIA) = upper(P_VIA))
                                    and (P_REMARK is null or P_REMARK ='' or upper(remark) like '%' || upper(P_REMARK) || '%')
                                    and (P_ETD is null or P_ETD ='' or upper(ETD) = upper(P_ETD))
                                    and (P_ETA is null or P_ETA ='' or upper(ETA) = upper(P_ETA))
                                    --and to_date(PERMDATE,'dd-mm-yyyy') between to_date(re_sDate,'dd-mm-yyyy') and to_date(re_fDate,'dd-mm-yyyy')

                    union all
                    select
                            a.PERM_ID,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,a.VERSION,null as SEASON,
                            a.PERMDATE,a.OPER_ID,a.REFERENCE,a.VALIDHOURS,b.FLIGHT_PK,b.PURPOSE_ID,
							--a.permcontent1 as permcontent,
                            b.FLIGHTNBR,b.REGISTRATION,b.DAYSFLIGHT as DAYLY,
                            b.FROM_AIRP,b.TO_AIRP,b.ETA,b.ETD,b.VIA,a.PERMDATE as BEGINDATE,a.PERMDATE as ENDDATE,b.REMARK,b.REMARK_SEND,
                            c.ma as Craft,
                            'NO' as FTYPE,
                            --to_char(a.PERMDATE,'dd-mm-yyyy') || '->' || to_char(a.PERMDATE+(a.VALIDHOURS/24),'dd-mm-yyyy') as  VALIDDATE
                            VALIDHOURS as  VALIDDATE
                        from T_Permmaster_No a
                        inner join T_Permdetail_No b on a.perm_id = b.perm_id
                        left join M_Craft_Type c on C.Craft_Id = b.craft_id
                            where
                                    (p_AUTHOR is null or p_AUTHOR ='' or upper(AUTHOR_ID) = p_AUTHOR)
                                    and (p_PERMTYPE is null or p_PERMTYPE ='' or upper(PERMTYPE) = upper(p_PERMTYPE))
                                    and
              (
                  p_PERMNBR is null
                  or trim(p_PERMNBR) is null
                  or upper(trim(PERMNBR)) like
                     '%' || upper(trim(p_PERMNBR)) || '%'
                  or
                  (
                      length(trim(PERMNBR)) <= 5
                      and length(trim(p_PERMNBR)) <= 5
                      and upper(lpad(trim(PERMNBR), 5, '0')) =
                          upper(lpad(trim(p_PERMNBR), 5, '0'))
                  )
              )
                                    and (p_OPER is null or p_OPER ='' or upper(OPER_ID) = upper(p_OPER))
                                    and (p_PURPOSE is null or p_PURPOSE ='' or upper(PURPOSE_ID) = upper(p_PURPOSE))
                                    and (p_CRAFT is null or p_CRAFT ='' or upper(MA) = upper(p_CRAFT))
                                    and (p_FLIGHTNBR is null or p_FLIGHTNBR ='' or upper(FLIGHTNBR) like '%'|| upper(p_FLIGHTNBR)||'%' )
                                    and (p_REGISTRATION is null or p_REGISTRATION ='' or upper(REGISTRATION) like '%' || upper(p_REGISTRATION) || '%')
                                    and (P_FROM_AIRP is null or P_FROM_AIRP ='' or upper(FROM_AIRP) = upper(P_FROM_AIRP))
                                    and (P_TO_AIRP is null or P_TO_AIRP ='' or upper(TO_AIRP) = upper(P_TO_AIRP))
                                    and (P_VIA is null or P_VIA ='' or upper(VIA) like '%' || upper(P_VIA) || '%')
                                    and (P_REMARK is null or P_REMARK ='' or upper(remark) like '%' || upper(P_REMARK) || '%')
                                    and (P_ETD is null or P_ETD ='' or upper(ETD) = upper(P_ETD))
                                    and (P_ETA is null or P_ETA ='' or upper(ETA) = upper(P_ETA))
                                  --  and to_date(PERMDATE,'dd-mm-yyyy') between to_date(re_sDate,'dd-mm-yyyy') and to_date(re_fDate,'dd-mm-yyyy')

                    ) a    where P_FLIGHT_TYPE is null or P_FLIGHT_TYPE='' or upper(a.FTYPE) = upper(P_FLIGHT_TYPE)
                ) t
                where t.rnum between P_FIRST_INDEX and P_LAST_INDEX;
        end SearchExtentsion_Ext;
   Procedure SearchExtentsion(
								 p_AUTHOR      VARCHAR2,
								 p_PERMTYPE        VARCHAR2,
								 p_PERMNBR VARCHAR2,
							     p_VERSION VARCHAR2,
								 p_SEASON VARCHAR2,
							     p_PERMDATE varchar2,
								 p_OPER VARCHAR2,
								 p_REFERENCE VARCHAR2,
                                 p_PURPOSE       varchar2,
								 p_CRAFT        varchar2,								
							     p_FLIGHTNBR VARCHAR2,
							     p_REGISTRATION VARCHAR2,
                                 P_FROM_AIRP varchar2,
                                 P_TO_AIRP varchar2,
                                 P_VIA varchar2,
                                 P_FLIGHT_TYPE varchar2,
                                 P_REMARK varchar2,
                                 P_ETD varchar2,
                                 P_ETA varchar2,
                                 P_SDATE date,
                                 P_FDATE date,
                                 P_PAGESIZE number,
                                 P_PAGEINDEX number,
                                 P_OUT_CURSOR OUT T_CURSOR) is
            P_FIRST_INDEX int;
            P_LAST_INDEX int;
            re_sDate date; re_fDate date;
        begin



            P_LAST_INDEX := P_PAGESIZE * (P_PAGEINDEX +1);
            P_FIRST_INDEX := P_LAST_INDEX - P_PAGESIZE +1;
            if P_SDATE is null then
                re_sDate:= to_date(to_char(sysdate,'yyyy')||'-01-01', 'yyyy-mm-dd');
            else re_sDate:= P_SDATE;
            end if;
            if P_FDATE is null then
                re_fDate:= sysdate +1;
            else re_fDate:= P_FDATE+1;
            end if;
            open P_OUT_CURSOR for

            select t.*  from
                    (select a.*, rownum as rnum, count(*) over() as Record_Sum from(
                        select * from (
                        select
                            a.perm_id,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,
                            a.VERSION,a.SEASON,
                            a.PERMDATE,
                            a.OPER_ID,a.REFERENCE,a.VALIDHOURS,b.FLIGHT_PK,b.PURPOSE_ID,
							--a.PermContent_CUS as permcontent,
                            b.FLIGHTNBR,b.REGISTRATION,replace(b.DAY1||b.DAY2||b.DAY3||b.DAY4||b.DAY5||b.DAY6||b.DAY7,'0','.') as DAYLY,
                            b.FROM_AIRP,b.TO_AIRP,b.ETA,b.ETD,b.VIA,b.BEGINDATE,b.ENDDATE,b.REMARK,b.REMARK_SEND,b.LASTMODIFY,
                            C.Ma as Craft,
                            a.flighttype as FType,
                            to_char(b.BEGINDATE,'dd-mm-yyyy') || '->' || to_char(b.ENDDATE,'dd-mm-yyyy')  as VALIDDATEPER
                            ,a.VALIDHOURS as  VALIDDATE
                         from T_Permmaster_Sc a
                         left join T_Permdetail_Sc b on a.perm_id = b.perm_id
                         left join M_Craft_Type c on C.Craft_Id = b.craft_id
                                where
                                    (p_AUTHOR is null or p_AUTHOR ='' or upper(AUTHOR_ID) = p_AUTHOR)
                                    and (p_PERMTYPE is null or p_PERMTYPE ='' or upper(PERMTYPE) = upper(p_PERMTYPE))
                                    --and (p_PERMNBR is null or p_PERMNBR ='' or upper(PERMNBR) like '%'|| lpad(upper(p_PERMNBR),5,'0') ||'%')
                                    and (p_PERMNBR is null or p_PERMNBR ='' or upper(PERMNBR) like '%'|| upper(p_PERMNBR)||'%')
                                    and (p_SEASON is null or p_SEASON ='' or upper(SEASON) = upper(p_SEASON))
                                    and (p_OPER is null or p_OPER ='' or upper(OPER_ID) = upper(p_OPER))
                                    and (p_PURPOSE is null or p_PURPOSE ='' or upper(PURPOSE_ID) = upper(p_PURPOSE))
                                    and (p_CRAFT is null or p_CRAFT ='' or upper(Ma) = upper(p_CRAFT))
                                    and (p_FLIGHTNBR is null or p_FLIGHTNBR ='' or upper(FLIGHTNBR) like '%'|| upper(p_FLIGHTNBR)||'%' )
                                    and (p_REGISTRATION is null or p_REGISTRATION ='' or upper(REGISTRATION) like '%' || upper(p_REGISTRATION) || '%')

                                    and (P_FROM_AIRP is null or P_FROM_AIRP ='' or upper(FROM_AIRP) like '%'|| upper(P_FROM_AIRP)||'%')
                                    and (P_TO_AIRP is null or P_TO_AIRP ='' or upper(TO_AIRP) like '%'|| upper(P_TO_AIRP)||'%')

                                    and (P_VIA is null or P_VIA ='' or upper(VIA) = upper(P_VIA))
                                    and (P_REMARK is null or P_REMARK ='' or upper(remark) like '%' || upper(P_REMARK) || '%')
                                    and (P_ETD is null or P_ETD ='' or upper(ETD) = upper(P_ETD))
                                    and (P_ETA is null or P_ETA ='' or upper(ETA) = upper(P_ETA))
                                    --and to_date(PERMDATE,'dd-mm-yyyy') between to_date(re_sDate,'dd-mm-yyyy') and to_date(re_fDate,'dd-mm-yyyy')
                        order by PERMDATE desc
                    )
                    union all
                    select * from (
                    select
                            a.PERM_ID,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,a.VERSION,null as SEASON,
                            a.PERMDATE,a.OPER_ID,a.REFERENCE,a.VALIDHOURS,b.FLIGHT_PK,b.PURPOSE_ID,
							--a.permcontent1 as permcontent,
                            b.FLIGHTNBR,b.REGISTRATION,b.DAYSFLIGHT as DAYLY,
                            b.FROM_AIRP,b.TO_AIRP,b.ETA,b.ETD,b.VIA,a.PERMDATE as BEGINDATE,a.PERMDATE as ENDDATE,b.REMARK,b.REMARK_SEND,b.LASTMODIFY,
                            c.ma as Craft,
                            a.flighttype as FTYPE,
                           --to_char(a.PERMDATE,'dd-mm-yyyy') || '->' || to_char(a.PERMDATE+(a.VALIDHOURS/24),'dd-mm-yyyy') as  VALIDDATEPER
                           b.DAYSFLIGHT as  VALIDDATEPER
                           --to_char(a.PERMDATE,'dd-mm-yyyy') || '->' || to_char(b.DAYSFLIGHT,'dd-mm-yyyy') as  VALIDDATEPER
                        ,a.VALIDHOURS as  VALIDDATE
                        from T_Permmaster_No a
                        inner join T_Permdetail_No b on a.perm_id = b.perm_id
                        left join M_Craft_Type c on C.Craft_Id = b.craft_id
                            where
                                    (p_AUTHOR is null or p_AUTHOR ='' or upper(AUTHOR_ID) = p_AUTHOR)
                                    and (p_PERMTYPE is null or p_PERMTYPE ='' or upper(PERMTYPE) = upper(p_PERMTYPE))
                                    --and (p_PERMNBR is null or p_PERMNBR ='' or upper(PERMNBR) = lpad(upper(p_PERMNBR),5,'0'))
                                    and (p_PERMNBR is null or p_PERMNBR ='' or upper(PERMNBR) like '%'|| upper(p_PERMNBR)||'%')
                                    and (p_OPER is null or p_OPER ='' or upper(OPER_ID) = upper(p_OPER))
                                    and (p_PURPOSE is null or p_PURPOSE ='' or upper(PURPOSE_ID) = upper(p_PURPOSE))
                                    and (p_CRAFT is null or p_CRAFT ='' or upper(MA) = upper(p_CRAFT))
                                    and (p_FLIGHTNBR is null or p_FLIGHTNBR ='' or upper(FLIGHTNBR) like '%'|| upper(p_FLIGHTNBR)||'%' )
                                    and (p_REGISTRATION is null or p_REGISTRATION ='' or upper(REGISTRATION) like '%' || upper(p_REGISTRATION) || '%')

                                    and (P_FROM_AIRP is null or P_FROM_AIRP ='' or upper(FROM_AIRP) like '%'|| upper(P_FROM_AIRP)||'%')
                                    and (P_TO_AIRP is null or P_TO_AIRP ='' or upper(TO_AIRP) like '%'|| upper(P_TO_AIRP)||'%')

                                    and (P_VIA is null or P_VIA ='' or upper(VIA) like '%' || upper(P_VIA) || '%')
                                    and (P_REMARK is null or P_REMARK ='' or upper(remark) like '%' || upper(P_REMARK) || '%')
                                    and (P_ETD is null or P_ETD ='' or upper(ETD) = upper(P_ETD))
                                    and (P_ETA is null or P_ETA ='' or upper(ETA) = upper(P_ETA))
                                    --and to_date(PERMDATE,'dd-mm-yyyy') between to_date(re_sDate,'dd-mm-yyyy') and to_date(re_fDate,'dd-mm-yyyy')
                   order by PERMDATE desc
                    )

                    ) a

                    where P_FLIGHT_TYPE is null or P_FLIGHT_TYPE=''
                    or upper(a.FTYPE) = upper(P_FLIGHT_TYPE)
                    --ORDER BY a.PERMDATE DESC

                ) t
                where t.rnum between P_FIRST_INDEX and P_LAST_INDEX
               ORDER BY t.PERMDATE DESC   ;
        end SearchExtentsion;		

    Procedure SearchExtentsion_Bravo(
								 								
							     p_FLIGHTNBR VARCHAR2,p_FROMDATE VARCHAR2,p_TODATE VARCHAR2,
							
                                 P_OUT_CURSOR OUT T_CURSOR) is

            re_sDate date; re_fDate date;
        begin
            -- insert into t_log values ('logbarovo',p_FROMDATE,p_TODATE);
            -- commit;

            re_sDate:= to_date(to_char(sysdate,'yyyy')||'-01-01', 'yyyy-mm-dd');
             re_fDate:= sysdate +1;
            open P_OUT_CURSOR for

            select t.*  from
                    (select a.*, rownum as rnum, count(*) over() as Record_Sum from(
                        select * from (
                        select
                            a.perm_id,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,
                            a.VERSION,a.SEASON,
                            a.PERMDATE,
                            a.OPER_ID,a.REFERENCE,a.VALIDHOURS,b.FLIGHT_PK,b.PURPOSE_ID,
							--a.PermContent_CUS as permcontent,
                            b.FLIGHTNBR,b.REGISTRATION,replace(b.DAY1||b.DAY2||b.DAY3||b.DAY4||b.DAY5||b.DAY6||b.DAY7,'0','.') as DAYLY,
                            b.FROM_AIRP,b.TO_AIRP,b.ETA,b.ETD,b.VIA,b.BEGINDATE,b.ENDDATE,b.REMARK,b.REMARK_SEND,b.LASTMODIFY,
                            C.Ma as Craft,
                            a.flighttype as FType,
                            to_char(b.BEGINDATE,'dd-mm-yyyy') || '->' || to_char(b.ENDDATE,'dd-mm-yyyy')  as VALIDDATEPER
                            ,a.VALIDHOURS as  VALIDDATE
                            ,a.BILLINGADDRESS
                            ,nvl(to_char(dbms_lob.substr(a.permcontent1,3000,1)),'') msg_copy
                         from T_Permmaster_Sc a
                         left join T_Permdetail_Sc b on a.perm_id = b.perm_id
                         left join M_Craft_Type c on C.Craft_Id = b.craft_id
                                where

                                     (p_FLIGHTNBR is null or p_FLIGHTNBR ='' or upper(FLIGHTNBR) like '%'|| upper(p_FLIGHTNBR)||'%' )

                             and  (b.ENDDATE>=p_FROMDATE   and b.ENDDATE<=p_TODATE)
                            )
                        union
                        select * from (
                        select
                            a.perm_id,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,
                            a.VERSION,a.SEASON,
                            a.PERMDATE,
                            a.OPER_ID,a.REFERENCE,a.VALIDHOURS,b.FLIGHT_PK,b.PURPOSE_ID,
							--a.PermContent_CUS as permcontent,
                            b.FLIGHTNBR,b.REGISTRATION,replace(b.DAY1||b.DAY2||b.DAY3||b.DAY4||b.DAY5||b.DAY6||b.DAY7,'0','.') as DAYLY,
                            b.FROM_AIRP,b.TO_AIRP,b.ETA,b.ETD,b.VIA,b.BEGINDATE,b.ENDDATE,b.REMARK,b.REMARK_SEND,b.LASTMODIFY,
                            C.Ma as Craft,
                            a.flighttype as FType,
                            to_char(b.BEGINDATE,'dd-mm-yyyy') || '->' || to_char(b.ENDDATE,'dd-mm-yyyy')  as VALIDDATEPER
                            ,a.VALIDHOURS as  VALIDDATE
                            ,a.BILLINGADDRESS
                            ,nvl(to_char(dbms_lob.substr(a.permcontent1,3000,1)),'') msg_copy
                         from T_Permmaster_Sc a
                         left join T_Permdetail_Sc b on a.perm_id = b.perm_id
                         left join M_Craft_Type c on C.Craft_Id = b.craft_id
                                where

                                     (p_FLIGHTNBR is null or p_FLIGHTNBR ='' or upper(FLIGHTNBR) like '%'|| upper(p_FLIGHTNBR)||'%' )

                             and  (b.BEGINDATE>=p_FROMDATE   and b.BEGINDATE<=p_TODATE)
                            )
                        union

                        select * from (
                        select
                            a.perm_id,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,
                            a.VERSION,a.SEASON,
                            a.PERMDATE,
                            a.OPER_ID,a.REFERENCE,a.VALIDHOURS,b.FLIGHT_PK,b.PURPOSE_ID,
							--a.PermContent_CUS as permcontent,
                            b.FLIGHTNBR,b.REGISTRATION,replace(b.DAY1||b.DAY2||b.DAY3||b.DAY4||b.DAY5||b.DAY6||b.DAY7,'0','.') as DAYLY,
                            b.FROM_AIRP,b.TO_AIRP,b.ETA,b.ETD,b.VIA,b.BEGINDATE,b.ENDDATE,b.REMARK,b.REMARK_SEND,b.LASTMODIFY,
                            C.Ma as Craft,
                            a.flighttype as FType,
                            to_char(b.BEGINDATE,'dd-mm-yyyy') || '->' || to_char(b.ENDDATE,'dd-mm-yyyy')  as VALIDDATEPER
                            ,a.VALIDHOURS as  VALIDDATE
                            ,a.BILLINGADDRESS
                            ,nvl(to_char(dbms_lob.substr(a.permcontent1,3000,1)),'') msg_copy
                         from T_Permmaster_Sc a
                         left join T_Permdetail_Sc b on a.perm_id = b.perm_id
                         left join M_Craft_Type c on C.Craft_Id = b.craft_id
                                where

                                     (p_FLIGHTNBR is null or p_FLIGHTNBR ='' or upper(FLIGHTNBR) like '%'|| upper(p_FLIGHTNBR)||'%' )

                             --and  (b.BEGINDATE>=p_FROMDATE   and b.BEGINDATE<=p_TODATE)
                               and (p_FROMDATE between b.BEGINDATE and b.ENDDATE)
                            )
                          union

                        select * from (
                        select
                            a.perm_id,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,
                            a.VERSION,a.SEASON,
                            a.PERMDATE,
                            a.OPER_ID,a.REFERENCE,a.VALIDHOURS,b.FLIGHT_PK,b.PURPOSE_ID,
							--a.PermContent_CUS as permcontent,
                            b.FLIGHTNBR,b.REGISTRATION,replace(b.DAY1||b.DAY2||b.DAY3||b.DAY4||b.DAY5||b.DAY6||b.DAY7,'0','.') as DAYLY,
                            b.FROM_AIRP,b.TO_AIRP,b.ETA,b.ETD,b.VIA,b.BEGINDATE,b.ENDDATE,b.REMARK,b.REMARK_SEND,b.LASTMODIFY,
                            C.Ma as Craft,
                            a.flighttype as FType,
                            to_char(b.BEGINDATE,'dd-mm-yyyy') || '->' || to_char(b.ENDDATE,'dd-mm-yyyy')  as VALIDDATEPER
                            ,a.VALIDHOURS as  VALIDDATE
                            ,a.BILLINGADDRESS
                            ,nvl(to_char(dbms_lob.substr(a.permcontent1,3000,1)),'') msg_copy
                         from T_Permmaster_Sc a
                         left join T_Permdetail_Sc b on a.perm_id = b.perm_id
                         left join M_Craft_Type c on C.Craft_Id = b.craft_id
                                where

                                     (p_FLIGHTNBR is null or p_FLIGHTNBR ='' or upper(FLIGHTNBR) like '%'|| upper(p_FLIGHTNBR)||'%' )

                             --and  (b.BEGINDATE>=p_FROMDATE   and b.BEGINDATE<=p_TODATE)
                               and (p_TODATE between b.BEGINDATE and b.ENDDATE)
                            )
                    union all
                    select * from (
                    select
                            a.PERM_ID,a.PERMNBR_ID,a.AUTHOR_ID,a.PERMTYPE,a.PERMNBR,a.VERSION,null as SEASON,
                            a.PERMDATE,a.OPER_ID,a.REFERENCE,a.VALIDHOURS,b.FLIGHT_PK,b.PURPOSE_ID,
							--a.permcontent1 as permcontent,
                            b.FLIGHTNBR,b.REGISTRATION,SUBSTR(b.DAYSFLIGHT,0,11) as DAYLY,
                            b.FROM_AIRP,b.TO_AIRP,b.ETA,b.ETD,b.VIA,to_date(SUBSTR(b.DAYSFLIGHT,0,11),'dd-MM-yyyy') as BEGINDATE,
                            to_date(SUBSTR(b.DAYSFLIGHT,0,11),'dd-MM-yyyy') as ENDDATE,
                            b.REMARK,b.REMARK_SEND,b.LASTMODIFY,
                            c.ma as Craft,
                            a.flighttype as FTYPE,
                           --to_char(a.PERMDATE,'dd-mm-yyyy') || '->' || to_char(a.PERMDATE+(a.VALIDHOURS/24),'dd-mm-yyyy') as  VALIDDATEPER
                          -- b.DAYSFLIGHT as  VALIDDATEPER
                           SUBSTR(b.DAYSFLIGHT,0,11) as  VALIDDATEPER
                           --to_char(a.PERMDATE,'dd-mm-yyyy') || '->' || to_char(b.DAYSFLIGHT,'dd-mm-yyyy') as  VALIDDATEPER

                        ,a.VALIDHOURS as  VALIDDATE
                         ,nvl(to_char(dbms_lob.substr(a.address1,3000,1)),'') BILLINGADDRESS
                          ,nvl(to_char(dbms_lob.substr(a.permcontent1,3000,1)),'') msg_copy
                        from T_Permmaster_No a
                        inner join T_Permdetail_No b on a.perm_id = b.perm_id
                        left join M_Craft_Type c on C.Craft_Id = b.craft_id
                            where
                                   (p_FLIGHTNBR is null or p_FLIGHTNBR ='' or upper(FLIGHTNBR) like '%'|| upper(p_FLIGHTNBR)||'%' )
                              -- and a.PERMDATE<=p_FROMDATE  and a.PERMDATE>=p_TODATE
                                and to_date(SUBSTR(b.DAYSFLIGHT,0,11),'dd-MM-yyyy')>=p_FROMDATE
                              and to_date(SUBSTR(b.DAYSFLIGHT,0,11),'dd-MM-yyyy')<=p_TODATE
                   order by PERMDATE desc
                    )

                    ) a



                ) t

               ORDER BY t.PERMDATE DESC   ;
        end SearchExtentsion_Bravo;


    Procedure validFlightNbr(p_author varchar2,p_flight_type varchar2, p_flightnbr varchar2, P_PERMTYPE varchar2,p_out out T_CURSOR) is
        begin
            if p_flight_type='SC' then
                open p_out for
                    select permnbr_id, permnbr from t_permmaster_sc
                        where
        (
            upper(trim(permnbr)) = upper(trim(p_flightnbr))
            or
            (
                length(trim(permnbr)) <= 5
                and length(trim(p_flightnbr)) <= 5
                and upper(lpad(trim(permnbr), 5, '0')) =
                    upper(lpad(trim(p_flightnbr), 5, '0'))
            )
        )
                            and to_char(permdate,'yyyy') = to_char(sysdate,'yyyy')
                            and  PERMTYPE = P_PERMTYPE;
            else
                open p_out for
                    select permnbr_id, permnbr from t_permmaster_no
                        where
        (
            upper(trim(permnbr)) = upper(trim(p_flightnbr))
            or
            (
                length(trim(permnbr)) <= 5
                and length(trim(p_flightnbr)) <= 5
                and upper(lpad(trim(permnbr), 5, '0')) =
                    upper(lpad(trim(p_flightnbr), 5, '0'))
            )
        )
                            and to_char(permdate,'yyyy') = to_char(sysdate,'yyyy')
                            and  PERMTYPE = P_PERMTYPE;
            end if;
        end validFlightNbr;

    /* PACKAGE BODY implementation */
PROCEDURE PAcceptedPermSC
(
    P_ID          IN NUMBER,
    P_USER        IN VARCHAR2 DEFAULT NULL,
    P_RETURN_CODE OUT NUMBER
)
IS
    vFlightPK T_PERMDETAIL_SC.FLIGHT_PK%TYPE;
    nKq       NUMBER := -1;
    nCount    PLS_INTEGER := 0;
BEGIN
    P_RETURN_CODE := -1;

    IF P_ID IS NULL OR P_ID <= 0 THEN
        P_RETURN_CODE := -2;
        RETURN;
    END IF;

    FOR flight_rec IN
    (
        SELECT ID, FLIGHT_PK
        FROM T_PERMDETAIL_SC
        WHERE PERM_ID = P_ID
          AND FLIGHT_PK IS NOT NULL
        ORDER BY ID
    )
    LOOP
        vFlightPK := flight_rec.FLIGHT_PK;

        DELETE FROM T_SCHEDULE_DAYFLIGHTS d
        WHERE d.ISRENDER = 0
          AND d.FLIGHT_PK = vFlightPK
          AND d.PERM_ID = P_ID;

        nKq := ConvertPermScToSchedule(vFlightPK);

        IF NVL(nKq, -1) = -1 THEN
            RAISE_APPLICATION_ERROR
            (
                -20021,
                'ConvertPermScToSchedule failed for FLIGHT_PK=' ||
                TO_CHAR(vFlightPK)
            );
        END IF;

        nCount := nCount + 1;
    END LOOP;

    IF nCount = 0 THEN
        ROLLBACK;
        P_RETURN_CODE := -2;
        RETURN;
    END IF;

    -- 2026-10-28: mark the SC permission accepted only after rendering.
    UPDATE T_PERMMASTER_SC
       SET ISACCEPT = 1
     WHERE PERM_ID = P_ID;

    IF SQL%ROWCOUNT = 0 THEN
        ROLLBACK;
        P_RETURN_CODE := -4;
        RETURN;
    END IF;

    INSERT INTO T_PERMDETAIL_SC_ACTION_HISTORY
    (
        HISTORY_ID,
        PERM_DETAIL_ID,
        FLIGHT_PK,
        PERM_ID,
        ACTION_TYPE,
        FLIGHTNBR,
        ACTION_USER,
        ACTION_DATE,
        CHANGE_DETAIL
    )
    VALUES
    (
        SEQ_T_PERMDETAIL_SC_ACT_HIS.NEXTVAL,
        NULL,
        NULL,
        P_ID,
        'ACCEPTED',
        NULL,
        SUBSTR(NVL(NULLIF(TRIM(P_USER), ''), 'SYSTEM'), 1, 100),
        SYSTIMESTAMP,
        'Accepted'
    );

    COMMIT;
    P_RETURN_CODE := 1;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        PROCESS_PKG.ADD_ERROR_LOG
        (
            'PERM_PKG.PACCEPTEDPERMSC',
            SQLCODE,
            SUBSTR
            (
                SQLERRM || CHR(10) ||
                DBMS_UTILITY.FORMAT_ERROR_BACKTRACE,
                1,
                200
            )
        );
        P_RETURN_CODE := -1;
END PAcceptedPermSC;


PROCEDURE PAcceptedPermNO
(
    P_ID          IN NUMBER,
    P_USER        IN VARCHAR2 DEFAULT NULL,
    P_RETURN_CODE OUT NUMBER
)
IS
    vFlightPK T_PERMDETAIL_NO.FLIGHT_PK%TYPE;
    nKq       NUMBER := -1;
    nCount    PLS_INTEGER := 0;
BEGIN
    P_RETURN_CODE := -1;

    IF P_ID IS NULL OR P_ID <= 0 THEN
        P_RETURN_CODE := -2;
        RETURN;
    END IF;

    FOR flight_rec IN
    (
        SELECT ID, FLIGHT_PK
        FROM T_PERMDETAIL_NO
        WHERE PERM_ID = P_ID
          AND FLIGHT_PK IS NOT NULL
        ORDER BY ID
    )
    LOOP
        vFlightPK := flight_rec.FLIGHT_PK;

        DELETE FROM T_SCHEDULE_DAYFLIGHTS d
        WHERE d.ISRENDER = 0
          AND d.FLIGHT_PK = vFlightPK
          AND d.PERM_ID = P_ID;

        nKq := ConvertPermNoToSchedule(vFlightPK);

        IF NVL(nKq, -1) = -1 THEN
            RAISE_APPLICATION_ERROR
            (
                -20021,
                'ConvertPermNoToSchedule failed for FLIGHT_PK=' ||
                TO_CHAR(vFlightPK)
            );
        END IF;

        nCount := nCount + 1;
    END LOOP;

    IF nCount = 0 THEN
        ROLLBACK;
        P_RETURN_CODE := -2;
        RETURN;
    END IF;

    -- Mark the NO permission Accepted and write one master-level history row
    -- in the same transaction as schedule generation.
    UPDATE T_PERMMASTER_NO
       SET ISACCEPT = 1
     WHERE PERM_ID = P_ID;

    IF SQL%ROWCOUNT = 0 THEN
        ROLLBACK;
        P_RETURN_CODE := -4;
        RETURN;
    END IF;

    INSERT INTO T_PERMDETAIL_NO_ACTION_HISTORY
    (
        HISTORY_ID,
        PERM_DETAIL_ID,
        FLIGHT_PK,
        PERM_ID,
        ACTION_TYPE,
        FLIGHTNBR,
        ACTION_USER,
        ACTION_DATE,
        CHANGE_DETAIL
    )
    VALUES
    (
        SEQ_T_PERMDETAIL_NO_ACT_HIS.NEXTVAL,
        NULL,
        NULL,
        P_ID,
        'ACCEPTED',
        NULL,
        SUBSTR(NVL(NULLIF(TRIM(P_USER), ''), 'SYSTEM'), 1, 100),
        SYSTIMESTAMP,
        'Accepted'
    );

    COMMIT;
    P_RETURN_CODE := 1;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        PROCESS_PKG.ADD_ERROR_LOG
        (
            'PERM_PKG.PACCEPTEDPERMNO',
            SQLCODE,
            SUBSTR
            (
                SQLERRM || CHR(10) ||
                DBMS_UTILITY.FORMAT_ERROR_BACKTRACE,
                1,
                200
            )
        );
        P_RETURN_CODE := -1;
END PAcceptedPermNO;

END PERM_PKG;
/

-- Verification. Both objects must be VALID and USER_ERRORS must return no row.
SELECT OBJECT_TYPE, OBJECT_NAME, STATUS
  FROM USER_OBJECTS
 WHERE OBJECT_NAME = 'PERM_PKG'
   AND OBJECT_TYPE IN ('PACKAGE', 'PACKAGE BODY')
 ORDER BY OBJECT_TYPE;

SELECT TYPE, LINE, POSITION, TEXT
  FROM USER_ERRORS
 WHERE NAME = 'PERM_PKG'
 ORDER BY SEQUENCE;

SELECT COLUMN_NAME, DATA_TYPE, DATA_PRECISION, DATA_SCALE, NULLABLE, DATA_DEFAULT
  FROM USER_TAB_COLUMNS
 WHERE TABLE_NAME = 'T_PERMMASTER_SC'
   AND COLUMN_NAME = 'ISACCEPT';


