/*-------------------------------------------------------------------------
 *
 * pg_dbms_errlog.h:
 * 	pg_dbms_errlog is a PostgreSQL extension that logs each failing DML
 * 	query. It emulates the DBMS_ERRLOG Oracle module.
 *
 * This program is open source, licensed under the PostgreSQL license.
 * For license terms, see the LICENSE file.
 *
 * Copyright (C) 2021: MigOps Inc
 *
 *-------------------------------------------------------------------------
 */

#ifndef _PEL_H
#define _PEL_H

#include "postgres.h"

#include "storage/lwlock.h"
#include "utils/dsa.h"

#define PEL_NAMESPACE_NAME "dbms_errlog"

/*
 * The backend "proc number" was called pgprocno and lived in PGPROC until
 * PostgreSQL 17, where it moved to MyProc->vxid.procNumber and the invalid
 * sentinel was renamed.  Hide the difference behind these helpers.
 */
#if PG_VERSION_NUM < 170000
#define PEL_MYPROCNO()		(MyProc->pgprocno)
#define PEL_INVALID_PROCNO	INVALID_PGPROCNO
#else
#define PEL_MYPROCNO()		((MyProc->vxid).procNumber)
#define PEL_INVALID_PROCNO	INVALID_PROC_NUMBER
#endif

#define PEL_POS_PREV(pos)	( ((pos) == 0) ? pel->max_errs : (pos) - 1)
#define PEL_POS_NEXT(pos)	( ((pos) + 1 >= pel->max_errs) ? 0 : (pos) + 1)

#define PEL_DEBUG		(pel_debug ? WARNING : DEBUG1)

/* Global shared state */
typedef struct pelSharedState {
	int			bgw_saved_cur; /* upper limit for dynbgworker, only written in
								  the main bgworker.*/
	pg_atomic_uint32	bgw_procno;
	int			max_errs;
	LWLock	   *lock; /* protects the following fields only */
	int			LWTRANCHE_PEL;
	dsa_handle	pel_dsa_handle;
	dsa_pointer	pqueue; /* pointer to pelGlobalQueue */
	int			cur_err;
	int			bgw_err;
} pelSharedState;

/* Links to shared memory state */
extern pelSharedState *pel;
extern dsa_area *pel_area;

/* GUC variables */
extern bool pel_debug;
extern int pel_frequency;
extern int pel_max_workers;
extern int pel_worker_lock_timeout;
extern int pel_reject_limit;

#endif
