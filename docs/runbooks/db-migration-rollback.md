# Runbook: DB migration rollback

- Date: 2026-05-07
- Last incident: TODO

## Symptom

You deployed a release, the new code reads/writes columns that don't
exist in the DB, and the API is throwing 500s. OR: a migration
applied successfully but the new code is broken and you want to revert
the schema with the code.

## Important: we generally do NOT downgrade

`alembic downgrade` is denied at the permission layer for a reason.
Downgrades are dangerous:
- They drop columns; any data written since the upgrade is lost.
- They don't reverse data backfills.
- They almost always need manual cleanup anyway.

**Default response: roll forward, not back.** Write a new migration
that reintroduces the columns / shape the running code expects, OR
roll back the application code so it works against the new schema.

## Quick triage

1. What migration ran?
   ```
   psql $DATABASE_URL -tAc "SELECT version_num FROM alembic_version"
   ```
2. What does the running app expect?
   - Check the deployed image tag. Find its commit SHA.
   - At that SHA, what migration did it expect?
     `git show <SHA>:packages/db/src/octosync_db/alembic/versions/`
3. Is the schema ahead of, behind, or in sync with the code?

## Scenarios

### Scenario A: Code rolled back; schema is ahead

Most common. New code worked, was rolled back due to an unrelated bug.
Schema has new columns; old code doesn't know about them.

**Action:** Usually fine. If old code uses `select *` or strict
schema validation that rejects unknown columns, you may need to
either:
- Forward-fix the old code to ignore extra columns (preferred); or
- Write a new migration that drops the new columns (only if the data
  in those columns isn't needed).

Do NOT `alembic downgrade`. Write a new migration if you must remove
columns.

### Scenario B: Migration partially applied (Postgres DDL crash)

Postgres DDL is mostly transactional, but enum changes and CONCURRENTLY
indexes are not. If the migration script crashed mid-way, you may
have a half-applied state.

**Action:**
1. Identify what got applied and what didn't (compare information_schema
   to the migration's expected end state).
2. Hand-write SQL to bring the DB to a known good state matching some
   alembic revision.
3. UPDATE `alembic_version` to that revision.
4. Resume normal migration flow.

This is a last-resort manual recovery, not a runbook step. Page
platform.

### Scenario C: Bad data from migration backfill

The migration ran cleanly, but the backfill SQL was wrong and now
production data is corrupted.

**Action:**
1. **Stop writes** if possible — put the API in maintenance mode.
2. Restore from RDS point-in-time recovery to a side instance:
   ```
   aws rds restore-db-instance-to-point-in-time \
     --source-db-instance-identifier octosync-prod \
     --target-db-instance-identifier octosync-recovery \
     --restore-time <ISO timestamp before the bad migration>
   ```
3. Compare the recovered data against current; write a fix-up SQL
   script to restore correctness.
4. Apply the fix-up under maintenance mode.
5. Resume normal traffic.

NEVER restore the recovery instance over prod — apply targeted SQL
fixes to prod from the recovered data.

## What you can do from a developer machine

- Read alembic state: `alembic current`
- Read alembic history: `alembic history`
- Generate a NEW migration to roll forward: `make db-revision NAME="..."`
- Apply migrations LOCALLY: `make db-migrate`

## What you cannot do from a developer machine

- Run alembic against prod (denied; goes through deploy pipeline).
- `alembic downgrade` anywhere (denied at the Claude permission layer
  AND at common sense).
- Direct prod psql writes (denied; use the pipeline or change
  management process).

## Long-term mitigations

- Migration review checklist enforced by `/db-migration` slash
  command — it explicitly calls out backfills and column renames.
- Pre-deploy step that runs the migration against a copy of prod
  data and runs the application's smoke tests against it.
- Migrations that destroy data require an ADR.

## Escalation

- Slack: `#octosync-oncall` for non-urgent
- PagerDuty: octosync-platform schedule for active prod issue
- DBA on-call: TODO
