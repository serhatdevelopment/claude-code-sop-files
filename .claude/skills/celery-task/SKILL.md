---
name: celery-task
description: Use when adding or modifying a Celery task in apps/worker/. Triggers on edits under apps/worker/src/octosync_worker/tasks/ or when the user asks to "add a worker task", "queue a job", "make this run async", or similar. Enforces idempotency via run_id, max retries with exponential backoff, narrow exception filters for retry, structured logging with task_id, and cleanup in finally blocks (especially for Octo profiles).
---

# Celery task conventions

When you write or modify a task in `apps/worker/src/octosync_worker/tasks/`:

## Required structure

```python
from __future__ import annotations

import asyncio
from typing import Any
from uuid import UUID

from celery import Task
import structlog

from octosync_core import get_logger
from octosync_db.enums import RunStatus
from octosync_integrations import (
    IntegrationAuthError,
    IntegrationNotFoundError,
    IntegrationTransientError,
)
from octosync_worker.celery_app import app
from octosync_worker.runtime import session_factory

log = get_logger(__name__)


@app.task(
    bind=True,
    name="octosync.run_octo_job",
    max_retries=3,
    autoretry_for=(IntegrationTransientError,),
    retry_backoff=True,
    retry_backoff_max=300,
    retry_jitter=True,
)
def run_octo_job(self: Task, run_id: str) -> None:
    """Synchronous Celery entrypoint that wraps an async impl."""
    asyncio.run(_run_octo_job_async(self, UUID(run_id)))


async def _run_octo_job_async(task: Task, run_id: UUID) -> None:
    structlog.contextvars.bind_contextvars(task_id=task.request.id, run_id=str(run_id))

    octo_session = None
    try:
        async with session_factory() as db:
            run = await _load_and_lock_run(db, run_id)
            if run.status in (RunStatus.SUCCEEDED, RunStatus.CANCELLED):
                log.info("skip_already_terminal", status=run.status)
                return  # idempotent: don't redo finished work

            await _mark_running(db, run)

        # ... do the work, attach Playwright via OctoClient.start_profile ...

        async with session_factory() as db:
            await _mark_succeeded(db, run_id)

    except IntegrationAuthError as e:
        # NOT retryable — credentials are wrong; retrying won't fix it
        log.error("auth_error", error=str(e))
        async with session_factory() as db:
            await _mark_failed(db, run_id, f"auth: {e}")
        raise
    except IntegrationNotFoundError as e:
        log.error("not_found", error=str(e))
        async with session_factory() as db:
            await _mark_failed(db, run_id, f"not_found: {e}")
        raise
    except IntegrationTransientError:
        # Will be retried by Celery autoretry_for
        log.warning("transient_error_will_retry")
        raise
    except Exception as e:
        # Defensive: any other unexpected error → mark failed and re-raise
        log.exception("unexpected_error")
        async with session_factory() as db:
            await _mark_failed(db, run_id, f"unexpected: {e}")
        raise
    finally:
        if octo_session is not None:
            try:
                await octo_session.close()  # release the Octo profile
            except Exception:
                log.exception("octo_cleanup_failed")
        structlog.contextvars.unbind_contextvars("task_id", "run_id")
```

## Required elements

1. **Idempotency via `run_id`.** The task takes a UUID identifying a
   specific run. On entry, check the run's status — if it's already
   `SUCCEEDED` or `CANCELLED`, return without doing work. This
   prevents duplicate work when Celery delivers a task twice (which
   does happen).

2. **Retry config explicit and minimal**:
   - `bind=True`, `max_retries=3`
   - `autoretry_for=(IntegrationTransientError,)` — be SPECIFIC.
     Never `autoretry_for=(Exception,)`.
   - `retry_backoff=True`, `retry_backoff_max=300`, `retry_jitter=True`
   - Do **not** retry on `IntegrationAuthError` or
     `IntegrationNotFoundError` — those are terminal.

3. **Structured logging with bound context.** Bind `task_id` and
   `run_id` once at the start with `structlog.contextvars.bind_contextvars(...)`
   so every log line carries them. Unbind in `finally`.

4. **Cleanup in `finally`.** Octo profiles must be released even on
   failure. Wrap `octo.stop_profile(...)` in a try/except so cleanup
   failure doesn't mask the original error.

5. **Async impl, sync entrypoint.** Celery doesn't natively understand
   async; the registered task is a sync function that calls
   `asyncio.run(_impl_async(...))`. Each task invocation gets its
   own event loop — that's fine.

6. **Fresh session per phase.** Don't hold a DB session across the
   long browser-automation phase. Open one to load the run, close it.
   Do the work. Open another to update status.

7. **Mark failed before re-raising.** If anything goes wrong, write
   `RunStatus.FAILED` and the error message to the DB before letting
   the exception bubble. Otherwise, on retry exhaustion, the run sits
   in `RUNNING` forever.

## Anti-patterns

- ❌ `autoretry_for=(Exception,)` — retries auth errors forever
- ❌ Catching exceptions just to log them — let typed errors bubble
- ❌ DB writes outside a session block — no transaction
- ❌ Octo profile started without `finally: stop_profile`
- ❌ Sleeping for backoff manually — use Celery's retry
- ❌ Storing Celery task results in the DB via the task-results backend
  AND in our own JobRun table — pick one (we use JobRun)
