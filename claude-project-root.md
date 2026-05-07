# octosync — project guide for Claude

> ## ⚠️ TEMPLATE FILE — RENAME WHEN COPYING
>
> When you copy this into your real project, you **must** rename it:
>
> | This template file       | Becomes (in your project) |
> |--------------------------|---------------------------|
> | `claude-project-root.md` | `<your-repo>/CLAUDE.md`   |
>
> Claude Code only auto-loads files named exactly `CLAUDE.md`. If you
> leave this file as `claude-project-root.md` in your project, Claude
> won't read it.
>
> **Drop-in template note:** this file is a project-scope `CLAUDE.md`
> tuned for a Python (FastAPI + Celery) + Next.js + AWS CDK monorepo
> built around browser automation (Octo Browser + Playwright) and Jira
> integration. Edit the **Stack**, **Layout**, and **Don't** sections
> to match the project you copy this into.

---

## What this project is

A platform that runs browser-automation jobs via Octo Browser, triggered by
Jira issue events. Each Jira ticket can spawn a job (scrape, fill form,
verify state). Results are written back to the Jira ticket and stored in
Postgres for audit. Users see job status, run history, and screenshots in
a Next.js dashboard.

## Stack

| Layer       | Choice                                                         |
|-------------|----------------------------------------------------------------|
| Language    | Python 3.12, TypeScript 5.x                                    |
| Backend     | FastAPI (async), SQLAlchemy 2.0 (async), Alembic, Pydantic v2  |
| Queue       | Celery on Redis                                                |
| Browser     | Octo Browser local API + Playwright (`connect_over_cdp`)       |
| Jira        | `atlassian-python-api` for sync calls, `httpx` for async paths |
| Database    | Postgres 16 (asyncpg driver)                                   |
| Infra       | AWS CDK (Python), ECS Fargate, RDS, ElastiCache, S3, CloudFront|
| Frontend    | Next.js 15 App Router, Tailwind, shadcn/ui, TanStack Query     |
| Auth        | JWT in httpOnly cookies (Next.js Route Handler)                |
| Pkg mgmt    | `uv` (Python), `pnpm` (JS)                                     |
| Tooling     | `ruff`, `mypy --strict`, `eslint`, `tsc --noEmit`              |
| Tests       | `pytest`, `pytest-asyncio`, `respx`, Vitest, Playwright        |

## Layout

```
/apps
  /api               FastAPI service
  /worker            Celery workers (browser jobs)
  /web               Next.js frontend
/packages
  /core              Shared Python: settings, logging, errors, types
  /db                SQLAlchemy models + Alembic
  /integrations      Vendor clients (octo, jira)
/infra
  /cdk               AWS CDK stacks
  /docker            Dockerfiles
  docker-compose.yml Local dev stack
/scripts             dev convenience scripts
/tests/{unit,integration,e2e}
```

## Naming

- Python modules and files: `snake_case`
- Python classes: `PascalCase`; functions/vars: `snake_case`
- Directories: `kebab-case` for top-level dirs that aren't Python packages;
  `snake_case` for Python package dirs
- React components: `PascalCase` files (`JobList.tsx`); hooks: `useThing.ts`
- Env vars: `SCREAMING_SNAKE_CASE`

## Before declaring done

Run **all of these** and report results. Do not say "done" if anything fails.

```
make lint        # ruff + eslint
make typecheck   # mypy --strict + tsc --noEmit
make test        # pytest + vitest
```

For changes to the API surface: `make gen-api` to regen frontend types.
For DB model changes: `make db-revision` and review the generated migration
**before** applying it. Don't apply migrations to anything but local.

For UI changes: start the dev server and exercise the change in a browser.
Type-checks and unit tests do not verify a feature works.

## Don't

- Don't bypass `JiraClient` with raw `requests`/`httpx` calls. Rate limiting
  and retry are baked into the client.
- Don't write to `/artifacts` directly from worker tasks. Go through the
  storage adapter so it works the same in dev (local volume) and prod (S3).
- Don't commit `.env`, `.env.local`, AWS credentials, or anything in
  `~/.aws/`. The `.gitignore` covers them — don't add bypasses.
- Don't run `alembic upgrade` against staging or prod from a dev machine.
  Migrations apply via the deploy pipeline.
- Don't `Bash(cdk deploy)` from inside Claude. Synth and diff only;
  deploys happen out-of-band.
- Don't add a dependency without surfacing it ("I'm adding X because Y").
  Prefer the standard library, then existing deps, then a new one.
- Don't introduce backwards-compat shims for code paths that aren't
  currently used. Delete dead code.
- Don't log Jira issue bodies — they may contain PII.
- Don't leave Octo Browser profiles open. Always `stop_profile` in `finally`.

## How to run things

```bash
# Whole stack, local
make up                                    # docker compose up
make down                                  # ... down -v

# Single test file
uv run pytest packages/integrations/tests/test_jira_client.py -xvs

# Single Vitest file
pnpm --filter web vitest run path/to/file.test.tsx

# Attach to an Octo profile from a REPL
uv run python -c "
import asyncio
from octosync_integrations.octo import OctoClient
from playwright.async_api import async_playwright

async def main():
    async with OctoClient(api_token='...') as octo:
        conn = await octo.start_profile('PROFILE-UUID')
        try:
            async with async_playwright() as p:
                browser = await p.chromium.connect_over_cdp(conn.ws_endpoint)
                ctx = browser.contexts[0]
                page = ctx.pages[0] if ctx.pages else await ctx.new_page()
                await page.goto('https://example.com')
                await page.screenshot(path='out.png')
        finally:
            await octo.stop_profile(conn.uuid)

asyncio.run(main())
"

# Apply migrations locally
make db-migrate

# Generate a new migration after editing models
make db-revision NAME='add foo to job'

# Synth CDK (always safe, never deploys)
make cdk-synth
```

## Commits and PRs

- Conventional commits (`feat:`, `fix:`, `chore:`, `refactor:`, `docs:`).
- Imperative subject ≤72 chars. Body explains why, not what.
- One logical change per PR. Mechanical refactors get their own PR
  separate from behavior changes.
- Never `git push --force` to `main`. The `git push` permission is denied
  in `.claude/settings.json` and a hook re-checks before push anyway.

## Where to look for context

- `docs/architecture.md` — system diagram and request flow
- `docs/runbooks/` — incident playbooks
- `docs/claude-code-setup.md` — what every Claude config file does
- `packages/integrations/CLAUDE.md` — adapter-specific rules
- `CLAUDE.local.md` — your personal overrides (gitignored)