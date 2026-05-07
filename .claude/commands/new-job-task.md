---
description: Scaffold a new Celery task in apps/worker/tasks/ with retry config and a unit test.
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(uv run:*), Bash(pytest:*)
argument-hint: <task_name>
---

Create a new Celery task named `$ARGUMENTS` at
`apps/worker/src/octosync_worker/tasks/$ARGUMENTS.py`.

Reference the existing `run_octo_job.py` for shape. Required elements:

1. **Type annotations on every parameter and return.**
2. **Idempotency**: the task must accept a `run_id: UUID` (or equivalent
   business key) and refuse to repeat work if that run is already in a
   terminal state.
3. **Retry config**: `bind=True`, `max_retries=3`,
   `autoretry_for=(IntegrationTransientError,)`,
   `retry_backoff=True`, `retry_backoff_max=300`, `retry_jitter=True`.
   Do NOT auto-retry on `IntegrationAuthError` or
   `IntegrationNotFoundError`.
4. **Cleanup**: any acquired Octo profile or external lock must be
   released in a `finally` block.
5. **Structured logging**: `log = get_logger(__name__)`. Bind `task_id`
   and `run_id` to context once at the start.
6. **DB writes**: use a fresh async session per task invocation. Wrap in
   `try/except`; on transient failure, mark the run as `failed` with
   the error message before re-raising for retry.

Then create a test at `apps/worker/tests/test_$ARGUMENTS.py`:

- Fake DB session via `unittest.mock.AsyncMock` (do not stand up
  Postgres for unit tests; that's for integration tests).
- Verify happy path updates run status correctly.
- Verify a transient error triggers retry semantics (assert the task
  re-raises the typed error).
- Verify an auth error does NOT retry (assert it bubbles, not retried).
- Verify cleanup runs even on exception.

Register the task in `apps/worker/src/octosync_worker/tasks/__init__.py`.

After writing, run `uv run pytest apps/worker/tests/test_$ARGUMENTS.py -xvs`.
Report failures with file:line.
