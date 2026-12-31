-- Errors of several databases can be waiting when the bgworker wakes up, even
-- if there are more databases than pg_dbms_errlog.max_workers.
SELECT current_database() AS maindb \gset
CREATE DATABASE errlog_db1;
CREATE DATABASE errlog_db2;
CREATE DATABASE errlog_db3;
CREATE DATABASE errlog_db4;

-- queue one error in each database, without waiting for the bgworker
\connect errlog_db1
CREATE EXTENSION pg_dbms_errlog;
CREATE TABLE t4 (a bigint PRIMARY KEY);
CALL dbms_errlog.create_error_log('t4');
SET pg_dbms_errlog.synchronous = off;
SET pg_dbms_errlog.frequency TO '1h';
SET pg_dbms_errlog.enabled TO true;
BEGIN;
SAVEPOINT aze;
INSERT INTO t4 VALUES ('db 1');
ROLLBACK TO aze;
COMMIT;
\connect errlog_db2
CREATE EXTENSION pg_dbms_errlog;
CREATE TABLE t4 (a bigint PRIMARY KEY);
CALL dbms_errlog.create_error_log('t4');
SET pg_dbms_errlog.synchronous = off;
SET pg_dbms_errlog.frequency TO '1h';
SET pg_dbms_errlog.enabled TO true;
BEGIN;
SAVEPOINT aze;
INSERT INTO t4 VALUES ('db 2');
ROLLBACK TO aze;
COMMIT;
\connect errlog_db3
CREATE EXTENSION pg_dbms_errlog;
CREATE TABLE t4 (a bigint PRIMARY KEY);
CALL dbms_errlog.create_error_log('t4');
SET pg_dbms_errlog.synchronous = off;
SET pg_dbms_errlog.frequency TO '1h';
SET pg_dbms_errlog.enabled TO true;
BEGIN;
SAVEPOINT aze;
INSERT INTO t4 VALUES ('db 3');
ROLLBACK TO aze;
COMMIT;
\connect errlog_db4
CREATE EXTENSION pg_dbms_errlog;
CREATE TABLE t4 (a bigint PRIMARY KEY);
CALL dbms_errlog.create_error_log('t4');
SET pg_dbms_errlog.synchronous = off;
SET pg_dbms_errlog.frequency TO '1h';
SET pg_dbms_errlog.enabled TO true;
BEGIN;
SAVEPOINT aze;
INSERT INTO t4 VALUES ('db 4');
ROLLBACK TO aze;
COMMIT;

-- process the whole queue
SELECT dbms_errlog.publish_queue(true);

-- each database must have its own error
\connect errlog_db4
SELECT "pg_err_query$" FROM "ERR$_t4";
\connect errlog_db3
SELECT "pg_err_query$" FROM "ERR$_t4";
\connect errlog_db2
SELECT "pg_err_query$" FROM "ERR$_t4";
\connect errlog_db1
SELECT "pg_err_query$" FROM "ERR$_t4";

\connect :maindb
DROP DATABASE errlog_db1;
DROP DATABASE errlog_db2;
DROP DATABASE errlog_db3;
DROP DATABASE errlog_db4;
