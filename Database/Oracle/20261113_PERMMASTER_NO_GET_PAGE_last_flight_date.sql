-- Thay the PROCEDURE PERMMASTER_NO_GET_PAGE trong PACKAGE BODY ATFM.PERM_PKG.
-- Khong chay rieng doan PROCEDURE nay nhu mot cau lenh SQL doc lap.
-- Nguon ngay bay cuoi: DAYSFLIGHT (VARCHAR2, ngay/thang/nam) theo PERM_ID.
-- Chap nhan ngay don dang D/M/YYYY, DD/MM/YYYY, D-MON-YYYY hoac DD-MON-YYYY.
-- Ngay dang so toi da 10 ky tu; ngay co thang tieng Anh toi da 11 ky tu.
-- Vi du 28-NOV-2025 dai 11 ky tu van duoc chap nhan; chuoi nhieu ngay bi bo qua.
-- Do dai tinh tren chuoi goc, truoc TRIM. Khong dung MAX_DATE.
-- Chi doi gia tri LASTMODIFY trong cursor; khong UPDATE T_PERMMASTER_NO.
-- Neu khong co ngay don phu hop, LASTMODIFY tra ve a.PERMDATE, khong dung ngay sua cu.
-- Giu nguyen signature; khong can sua PACKAGE SPECIFICATION.

PROCEDURE PERMMASTER_NO_GET_PAGE
(
    P_PAGE_SIZE  IN  INT,
    P_PAGE_INDEX IN  INT,
    P_WHERE      IN  VARCHAR2,
    P_OUT_CURSOR OUT T_CURSOR
)
IS
    P_FIRST_INDEX INT;
    P_LAST_INDEX  INT;
BEGIN
    P_LAST_INDEX  := P_PAGE_SIZE * (P_PAGE_INDEX + 1);
    P_FIRST_INDEX := P_LAST_INDEX - P_PAGE_SIZE + 1;

    OPEN P_OUT_CURSOR FOR
        'SELECT *
           FROM
           (
               SELECT u.*, ROWNUM AS rnum
                 FROM
                 (
                     SELECT a.ID,
                            a.PERM_ID,
                            a.PERMNBR_ID,
                            a.AUTHOR_ID,
                            a.PERMTYPE,
                            a.PERMNBR,
                            a.PERMDATE,
                            a.OPER_ID,
                            a.REFERENCE,
                            a.VALIDHOURS,
                            a.STATUS,
                            a.LASTUSER,
                            NVL
                            (
                                (
                                    SELECT MAX
                                    (
                                        CASE
                                            WHEN LENGTH(d.DAYSFLIGHT) <= 10
                                             AND REGEXP_LIKE(TRIM(d.DAYSFLIGHT), ''^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$'')
                                            THEN TO_DATE(TRIM(d.DAYSFLIGHT), ''DD/MM/YYYY'')
                                            WHEN LENGTH(d.DAYSFLIGHT) <= 11
                                             AND REGEXP_LIKE(UPPER(TRIM(d.DAYSFLIGHT)), ''^[0-9]{1,2}-(JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)-[0-9]{4}$'')
                                            THEN TO_DATE(UPPER(TRIM(d.DAYSFLIGHT)), ''DD-MON-YYYY'', ''NLS_DATE_LANGUAGE=ENGLISH'')
                                        END
                                    )
                                      FROM T_PERMDETAIL_NO d
                                     WHERE d.PERM_ID = a.PERM_ID
                                ),
                                a.PERMDATE
                            ) AS LASTMODIFY,
                            a.LINKFILES,
                            a.VERSION,
                            SUBSTR(a.PERMCONTENT1, 0, 50) AS PERMCONTENT,
                            a.ADDRESS1 AS BILLINGADDRESS,
                            a.FLIGHTTYPE,
                            b.AUTHOR_NAME,
                            c.OPER_NAME,
                            COUNT(*) OVER () AS Record_Sum
                       FROM T_PERMMASTER_NO a
                       INNER JOIN M_FPAUTHOR b ON a.AUTHOR_ID = b.AUTHOR_CODE
                       LEFT JOIN M_OPER c ON a.OPER_ID = c.OPER_ICAO
                      WHERE ' || P_WHERE || '
                      ORDER BY a.PERM_ID DESC
                 ) u
                WHERE ROWNUM <= ' || P_LAST_INDEX || '
           )
          WHERE rnum >= ' || P_FIRST_INDEX;
END PERMMASTER_NO_GET_PAGE;

-- Kiem tra gia tri ngay bay cuoi cua mot phep truoc khi trien khai:
-- SELECT a.PERM_ID,
--        NVL((SELECT MAX(CASE
--                   WHEN LENGTH(d.DAYSFLIGHT) <= 10
--                    AND REGEXP_LIKE(TRIM(d.DAYSFLIGHT), '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$')
--                   THEN TO_DATE(TRIM(d.DAYSFLIGHT), 'DD/MM/YYYY')
--                   WHEN LENGTH(d.DAYSFLIGHT) <= 11
--                    AND REGEXP_LIKE(UPPER(TRIM(d.DAYSFLIGHT)), '^[0-9]{1,2}-(JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)-[0-9]{4}$')
--                   THEN TO_DATE(UPPER(TRIM(d.DAYSFLIGHT)), 'DD-MON-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH')
--               END)
--               FROM ATFM.T_PERMDETAIL_NO d
--               WHERE d.PERM_ID = a.PERM_ID), a.PERMDATE) AS LASTMODIFY
--   FROM ATFM.T_PERMMASTER_NO a
--  WHERE a.PERM_ID = :PERM_ID;
