---
description: Review the current branch's diff against main, categorized as blocker / concern / nit.
allowed-tools: Read, Glob, Grep, Bash(git diff:*), Bash(git log:*), Bash(git status), Bash(git branch:*)
---

Review every change on the current branch. Do NOT propose edits — only
report findings. The user will apply changes themselves.

## Steps

1. Confirm we're not on `main`/`master`. If we are, abort.
2. Find the merge-base with `main` (or `master` if main doesn't exist):
   ```
   git merge-base HEAD origin/main
   ```
3. Get the full diff:
   ```
   git diff $(git merge-base HEAD origin/main)..HEAD
   ```
4. Get the commit list:
   ```
   git log --oneline $(git merge-base HEAD origin/main)..HEAD
   ```
5. Read each changed file at its current state to see real context, not
   just diff hunks. Diff alone hides what's around a change.

## Report format

Group findings by severity. Each item: `path:line` reference + the
specific concern + suggested action in one sentence.

```
### Blockers (must fix before merge)
- apps/api/src/octosync_api/routers/jobs.py:42 — Missing await on
  `session.execute(...)`. Will return a coroutine, not a Result.
  Add `await`.

### Concerns (should address before merge)
- packages/integrations/src/octosync_integrations/jira/client.py:88 —
  Logs full response body, including `fields.description`. May
  contain PII. Log only `issue.key` and status.

### Nits (optional)
- apps/web/components/jobs/JobList.tsx:15 — Could destructure props
  for readability. Not a real issue.
```

## What to look hard at

- **Type hints**: missing returns, `dict[str, Any]` where a model
  would be better, `Optional` instead of `T | None`.
- **Untyped dicts and JSON columns**: any `Mapped[dict]` without a
  schema is a future bug.
- **Missing tests**: any new public function or route without an
  accompanying test.
- **Hardcoded secrets, tokens, URLs, or AWS account numbers** —
  immediate blocker.
- **Transaction boundaries**: writes outside a `session.commit()`
  block, or commits inside a loop.
- **Unhandled exceptions in Celery tasks**: silently dropped errors
  cause data loss.
- **Octo profiles started without a `finally` to stop them**.
- **Jira client bypass**: any direct `httpx.get(<jira_url>)` call.
- **CDK changes that loosen security**: `0.0.0.0/0`, public RDS,
  unencrypted S3 buckets, missing tags, missing log retention.
- **Migration safety**: NOT NULL columns on populated tables without
  a backfill, column renames done as drop-then-add.
- **Frontend error boundaries**: components that fetch without
  loading and error states.

If the diff is empty or only touches docs, report that and stop.
