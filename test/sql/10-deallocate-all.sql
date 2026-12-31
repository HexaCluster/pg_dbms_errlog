--
-- "DEALLOCATE ALL" carries a NULL statement name.  The ProcessUtility hook
-- used to pass it straight to removeCachedPrepared(), which strncpy()'d from
-- a NULL pointer and crashed the backend -- triggerable by any user, in any
-- database, even with the feature disabled.  It must now be a no-op crash-wise.
--
SET pg_dbms_errlog.enabled TO false;
PREPARE pel_q1 AS SELECT 1;
PREPARE pel_q2 AS SELECT 2;
-- must not crash the backend
DEALLOCATE ALL;
SELECT 1 AS alive;

-- A PREPARE is cached at parse time, so a *failing* PREPARE must not poison
-- the cache: reusing the same name afterwards must succeed, not raise
-- "already exist in cache".
PREPARE pel_q3 AS SELECT nocol FROM pg_class;
PREPARE pel_q3 AS SELECT 3;
EXECUTE pel_q3;
DEALLOCATE ALL;
SELECT 1 AS alive;
