--
-- The error logging table may be dropped before the background worker gets
-- to an asynchronously queued error.  The worker used to resolve a NULL
-- relation name and crash the whole instance in quote_identifier(); it must
-- now skip the vanished table and keep running.
--
CREATE TABLE t_drop (a int PRIMARY KEY);
CALL dbms_errlog.create_error_log('t_drop');
SET pg_dbms_errlog.enabled TO true;
SET pg_dbms_errlog.synchronous TO off;
BEGIN;
SAVEPOINT s;
-- invalid input, error is logged (not reported to the client) and queued
INSERT INTO t_drop VALUES ('x');
ROLLBACK TO s;
COMMIT;
-- drop the error log table before the worker processes the queued error
DROP TABLE "ERR$_t_drop";
-- worker must skip the missing table instead of crashing
SELECT dbms_errlog.publish_queue(true);
SELECT 1 AS alive;
SET pg_dbms_errlog.enabled TO false;
SET pg_dbms_errlog.synchronous TO transaction;
DROP TABLE t_drop;
