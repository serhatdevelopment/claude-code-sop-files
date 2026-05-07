---
description: Pre-flight checks before declaring a change ready. Runs lint, typecheck, tests, and frontend build.
allowed-tools: Read, Bash(uv run:*), Bash(pnpm:*), Bash(pytest:*), Bash(ruff:*), Bash(mypy:*), Bash(make:*)
---

Run every check that gates a "done" status. Report each step's result.
Stop on the first failure and tell me what failed and where.

Run in this order — earlier ones are cheap, later ones are expensive:

1. **Ruff lint**
   ```
   uv run ruff check .
   ```

2. **Ruff format check** (don't auto-fix; just report)
   ```
   uv run ruff format --check .
   ```

3. **mypy**
   ```
   uv run mypy apps packages
   ```

4. **ESLint**
   ```
   pnpm --filter web lint
   ```

5. **TypeScript noEmit**
   ```
   pnpm --filter web tsc --noEmit
   ```

6. **pytest**
   ```
   uv run pytest -q
   ```

7. **Vitest**
   ```
   pnpm --filter web vitest run
   ```

8. **Next.js build** (catches build-time errors that dev mode hides)
   ```
   pnpm --filter web build
   ```

9. **CDK synth** (catches CDK construct errors)
   ```
   cd infra/cdk && cdk synth --quiet
   ```

## Reporting format

```
✓ ruff check          (1.2s)
✓ ruff format --check (0.4s)
✗ mypy                (12.4s)
  apps/api/src/octosync_api/routers/jobs.py:42: error: Missing return
  → 1 error in 1 file
[stopped — fix mypy before continuing]
```

When everything passes, say one sentence: "All 9 checks passed.
Ready to commit." — nothing more.

Do NOT commit, do NOT push, do NOT modify any files. This command
is observational.
