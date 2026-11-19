-- BODY ONLY: replace these two procedures inside the existing
-- PACKAGE BODY ATFM.MESSAGE_PKG, then compile the whole package body.
-- Do not execute these procedure fragments as standalone SQL statements.
-- The package declaration/signatures remain unchanged.
-- P_ORIGIN searches ORIGIN; all other conditions/pagination remain unchanged.

PROCEDURE GetInboxBySearch(
    p_start    NUMBER,
    p_end      NUMBER,
    p_fromDate DATE,
    p_toDate   DATE,
    p_nbr      VARCHAR2,
    p_origin   VARCHAR2,
    p_content  VARCHAR2,
    p_out      OUT t_cursor
) IS
BEGIN
    OPEN p_out FOR
        WITH base AS (
            SELECT r.nbr,
                   'DVKL' AS type,
                   r.id,
                   r.letternbr_pk,
                   ROW_NUMBER() OVER (ORDER BY r.letternbr_pk DESC) AS rn,
                   COUNT(*) OVER () AS total_records
            FROM t_receive_log r
            WHERE r.letternbr_pk >= p_fromDate
              AND r.letternbr_pk < p_toDate + 1
              AND (
                    p_nbr IS NULL
                    OR TRIM(p_nbr) IS NULL
                    OR UPPER(TRIM(r.nbr)) = UPPER(TRIM(p_nbr))
                  )
              AND (
                    p_origin IS NULL
                    OR TRIM(p_origin) IS NULL
                    OR UPPER(r.ORIGIN) LIKE '%' || UPPER(TRIM(p_origin)) || '%'
                  )
              AND (
                    p_content IS NULL
                    OR TRIM(p_content) IS NULL
                    OR UPPER(r.content) LIKE '%' || UPPER(TRIM(p_content)) || '%'
                  )
        )
        SELECT nbr, type, id, letternbr_pk, total_records
        FROM base
        WHERE rn BETWEEN p_start AND p_end
        ORDER BY rn;
END GetInboxBySearch;

PROCEDURE GetInboxBySearchLogFile(
    p_start    NUMBER,
    p_end      NUMBER,
    p_fromDate DATE,
    p_toDate   DATE,
    p_nbr      VARCHAR2,
    p_origin   VARCHAR2,
    p_content  VARCHAR2,
    p_out      OUT t_cursor
) IS
    v_total_records NUMBER;
BEGIN
    -- Chi dem tong o trang dau; cac trang sau dung tong da luu tren giao dien.
    IF NVL(p_start, 1) <= 1 THEN
        SELECT COUNT(*)
        INTO v_total_records
        FROM T_Receive_Logfile r
        WHERE r.letternbr_pk >= p_fromDate
          AND r.letternbr_pk < p_toDate + 1
          AND (
                TRIM(p_nbr) IS NULL
                OR UPPER(TRIM(r.nbr)) = UPPER(TRIM(p_nbr))
              )
          AND (
                TRIM(p_origin) IS NULL
                OR UPPER(r.ORIGIN) LIKE '%' || UPPER(TRIM(p_origin)) || '%'
              )
          AND (
                TRIM(p_content) IS NULL
                OR UPPER(r.content) LIKE '%' || UPPER(TRIM(p_content)) || '%'
              );
    ELSE
        v_total_records := NULL;
    END IF;

    OPEN p_out FOR
        SELECT nbr, type, id, letternbr_pk,
               v_total_records AS total_records
        FROM (
            SELECT ordered_rows.*, ROWNUM AS rn
            FROM (
                SELECT r.nbr,
                       'DVKL' AS type,
                       r.id,
                       r.letternbr_pk
                FROM T_Receive_Logfile r
                WHERE r.letternbr_pk >= p_fromDate
                  AND r.letternbr_pk < p_toDate + 1
                  AND (
                        TRIM(p_nbr) IS NULL
                        OR UPPER(TRIM(r.nbr)) = UPPER(TRIM(p_nbr))
                      )
                  AND (
                        TRIM(p_origin) IS NULL
                        OR UPPER(r.ORIGIN) LIKE '%' || UPPER(TRIM(p_origin)) || '%'
                      )
                  AND (
                        TRIM(p_content) IS NULL
                        OR UPPER(r.content) LIKE '%' || UPPER(TRIM(p_content)) || '%'
                      )
                ORDER BY r.letternbr_pk DESC
            ) ordered_rows
            WHERE ROWNUM <= p_end
        )
        WHERE rn >= p_start
        ORDER BY rn;
END GetInboxBySearchLogFile;
