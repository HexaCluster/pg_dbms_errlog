-- The shared memory of a published error must be released once the error is
-- logged. Publish more errors than the number of dynamic shared memory
-- segments that the server can have, which is also more than the size of the
-- queue. The last errors are published without waiting for the bgworker, so
-- that it has to process a batch that goes over the end of the queue.
CREATE TABLE t3 (a bigint PRIMARY KEY);
CALL dbms_errlog.create_error_log('t3');

SET pg_dbms_errlog.frequency TO '1h';
SET pg_dbms_errlog.reject_limit TO -1;
SET pg_dbms_errlog.enabled TO true;

-- do not display the failing statements
\set ECHO none
SET pg_dbms_errlog.synchronous = query;
SELECT unnest(ARRAY['BEGIN',
                    format('INSERT INTO t3 VALUES (''row %s'')', i),
                    'ROLLBACK'])
  FROM generate_series(1, 950) i
\gexec
SET pg_dbms_errlog.synchronous = off;
SELECT unnest(ARRAY['BEGIN',
                    'SAVEPOINT aze',
                    format('INSERT INTO t3 VALUES (''row %s'')', i),
                    'ROLLBACK TO aze',
                    'COMMIT'])
  FROM generate_series(951, 1050) i
\gexec
\set ECHO all
SELECT dbms_errlog.publish_queue(true);

-- each error must be logged once
SELECT 1050 AS exp, count(*), count(DISTINCT "pg_err_query$") FROM "ERR$_t3";

RESET pg_dbms_errlog.frequency;
DROP TABLE "ERR$_t3";
DROP TABLE t3;
