---
description: Run vulture (Python) and ts-prune (TypeScript) to find dead code candidates. Lists results grouped by package.
allowed-tools: Read, Glob, Grep, Bash(uv run:*), Bash(pnpm:*), Bash(vulture:*), Bash(ts-prune:*)
---

Find unused exports, functions, classes, and variables across the
codebase. Report candidates — do NOT delete anything.

## Steps

1. **Python (vulture)**:
   ```
   uv run vulture apps packages --min-confidence 80
   ```
   Higher `--min-confidence` = fewer false positives. 80 is usually a
   good baseline; report what it flags.

2. **TypeScript (ts-prune)**:
   ```
   pnpm --filter web exec ts-prune
   ```

3. **Manual check for orphan files**: any `.py` or `.ts(x)` file in
   `apps/` or `packages/` that nothing imports.

## Report format

Group by package, then by file. For each candidate, show:
- Path:line
- The unused symbol
- Why it might still be needed (false-positive guesses)

```
### packages/integrations
- packages/integrations/src/octosync_integrations/octo/client.py:142
    `_legacy_start_profile` — possible false positive: may be called
    by tests via getattr.

- packages/integrations/src/octosync_integrations/jira/schemas.py:55
    `JiraIssueLegacy` — no callers found. Likely safe to remove.

### apps/web
- apps/web/components/jobs/OldJobBadge.tsx
    not imported anywhere. Replaced by JobStatusBadge in PR #142.
    Probably safe to remove.
```

## False positives to watch for

- **FastAPI/Pydantic**: Pydantic field validators look unused but are
  called by Pydantic at validation time. Anything decorated with
  `@field_validator`, `@model_validator`, etc.
- **SQLAlchemy**: relationship back-populates targets look unused.
- **Celery tasks**: registered by string name; vulture won't see them.
- **Alembic migrations**: `upgrade()` and `downgrade()` are called
  by Alembic, not imported.
- **Next.js route handlers**: `GET`, `POST` exports are called by the
  framework, not directly imported.
- **`__all__` re-exports**: re-exported types in `__init__.py` look
  unused but are part of the package's public API.

When in doubt, mark as "possible false positive — verify". Do NOT
delete code as part of this command.
