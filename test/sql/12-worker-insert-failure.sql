--
-- If the worker's INSERT into the error log table fails (here a CHECK
-- constraint), the worker used to error out with BGW_NEVER_RESTART, never
-- mark the queue entry processed, and leave a backend waiting synchronously
-- for it hung forever.  The INSERT now runs in an internal subtransaction:
-- the failure is logged server-side and the backend is released.
--
CREATE TABLE t_wfail (a int PRIMARY KEY);
CALL dbms_errlog.create_error_log('t_wfail');
ALTER TABLE "ERR$_t_wfail" ADD CHECK ("pg_err_query$" NOT LIKE '%boom%');
SET pg_dbms_errlog.enabled TO true;
SET pg_dbms_errlog.synchronous TO transaction;
BEGIN;
SAVEPOINT s;
INSERT INTO t_wfail VALUES ('boom');
ROLLBACK TO s;
-- COMMIT must return (not hang) even though the worker's INSERT is rejected
COMMIT;
-- the failing error was dropped, so the table stays empty, session alive
SELECT count(*) FROM "ERR$_t_wfail";
SELECT 1 AS alive;
SET pg_dbms_errlog.enabled TO false;
DROP TABLE "ERR$_t_wfail";
DROP TABLE t_wfail;
