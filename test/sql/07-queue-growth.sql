-- The array of queued errors is allocated for 50 errors, then doubled each
-- time it is full. Queue enough errors in a single transaction to grow it
-- twice, and check that none of them is lost or damaged.
CREATE TABLE t3 (a bigint PRIMARY KEY);
CALL dbms_errlog.create_error_log('t3');

SET pg_dbms_errlog.synchronous = transaction;
SET pg_dbms_errlog.query_tag TO 'growth';
SET pg_dbms_errlog.reject_limit TO -1;
SET pg_dbms_errlog.enabled TO true;

-- do not display the 120 failing statements
\set ECHO none
BEGIN;
SELECT unnest(ARRAY['SAVEPOINT aze',
                    format('INSERT INTO t3 VALUES (''row %s'')', i),
                    'ROLLBACK TO aze'])
  FROM generate_series(1, 120) i
\gexec
\set ECHO all
SELECT 120 AS exp, dbms_errlog.queue_size();
COMMIT;

-- each error must be logged once, with its own message and query
SELECT 120 AS exp, count(*)
  FROM generate_series(1, 120) i
  JOIN "ERR$_t3" e
    ON e."pg_err_query$" = format('INSERT INTO t3 VALUES (''row %s'')', i)
   AND e."pg_err_mesg$" LIKE format('%%"row %s"%%', i)
   AND e."pg_err_tag$" = 'growth';
SELECT 120 AS exp, count(*) FROM "ERR$_t3";

DROP TABLE "ERR$_t3";
DROP TABLE t3;
