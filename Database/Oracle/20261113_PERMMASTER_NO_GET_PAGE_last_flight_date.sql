-- Thay the PROCEDURE PERMMASTER_NO_GET_PAGE trong PACKAGE BODY ATFM.PERM_PKG.
-- Khong chay rieng doan PROCEDURE nay nhu mot cau lenh SQL doc lap.
-- Nguon ngay bay cuoi: DAYSFLIGHT (VARCHAR2, ngay/thang/nam) theo PERM_ID.
-- Bo qua toan bo gia tri DAYSFLIGHT dai hon 10 ky tu; khong tach nhieu ngay.
-- Chi chuyen chuoi ngay don co dang D/M/YYYY hoac DD/MM/YYYY thanh DATE roi lay MAX.
-- Do dai tinh tren chuoi goc, truoc TRIM. Khong dung MAX_DATE.
-- Chi doi gia tri LASTMODIFY trong cursor; khong UPDATE T_PERMMASTER_NO.
-- Neu khong co ngay don phu hop, LASTMODIFY tra ve NULL, khong dung ngay sua cu.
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
                            (
                                SELECT MAX
                                (
                                    CASE
                                        WHEN LENGTH(d.DAYSFLIGHT) <= 10
                                         AND REGEXP_LIKE(TRIM(d.DAYSFLIGHT), ''^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$'')
                                        THEN TO_DATE(TRIM(d.DAYSFLIGHT), ''DD/MM/YYYY'')
                                    END
                                )
                                  FROM T_PERMDETAIL_NO d
                                 WHERE d.PERM_ID = a.PERM_ID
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
-- SELECT d.PERM_ID,
--        MAX(CASE
--                WHEN LENGTH(d.DAYSFLIGHT) <= 10
--                 AND REGEXP_LIKE(TRIM(d.DAYSFLIGHT), '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$')
--                THEN TO_DATE(TRIM(d.DAYSFLIGHT), 'DD/MM/YYYY')
--            END) AS LASTMODIFY
--   FROM ATFM.T_PERMDETAIL_NO d
--  WHERE d.PERM_ID = :PERM_ID
--  GROUP BY d.PERM_ID;
