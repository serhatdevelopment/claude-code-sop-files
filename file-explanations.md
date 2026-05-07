# File explanations

Every file in this repo, what it's for, and what it becomes when you
deploy it. Use this as your index when copying templates into a new
project.

**Legend**:
- 📝 **CLAUDE.md template** — descriptive name in this repo; **must be
  renamed** to `CLAUDE.md` (or `CLAUDE.local.md`) when deployed.
- ⚙️ **Settings template** — descriptive name; rename when deployed.
- 📂 **Copied verbatim** — same filename in the destination.
- 🔧 **Hook script** — bash script wired into `.claude/settings.json`.
- 🪪 **Skill / Subagent / Slash command / Output style** — uses the
  filename's basename as its identifier (so the filename matters).

---

## Top level

### `README.md`
📂 The entry point for this template repo. Explains what's here, the
naming convention (template names vs. deployed magic names), and how
to install both user-scope and project-scope files. Read it first.

### `file-explanations.md`
📂 (This file.) One-paragraph index of every file. Useful when you're
deciding which templates to take and which to skip.

### `.gitignore`
📂 Protects local-only files (`.claude/settings.local.json`,
`CLAUDE.local.md`, `.claude/session.log`, OS junk). When you copy
these templates into a real project, **add the same patterns** to
that project's `.gitignore` — these patterns refer to the deployed
filenames, not the template names.

### `claude-project-root.md`
📝 → **deployed as `<your-repo>/CLAUDE.md`**.
The main project guide Claude reads on every session inside the repo.
Defines the stack, the layout, naming conventions, "before declaring
done" checklist, things not to do, how to run common operations,
commit conventions. Tuned for the example stack (FastAPI + Celery +
Next.js + AWS CDK + Octo + Jira) — adapt the Stack/Layout/Don't
sections per project.

### `claude-local-overrides.md`
📝 → **deployed as `<your-repo>/CLAUDE.local.md`** (gitignored).
A per-machine personal-overrides template. Use it for things that
diverge from team defaults: local Postgres on a different port, your
Octo running on a non-default address, AWS sandbox profile name. Get
this gitignored in every project — never commit it.

---

## `.claude/` (project scope — committed with the repo)

### `.claude/settings.json`
⚙️ The project's permission baseline, default model, and hooks
configuration. Allows Claude to run common dev commands (`uv run`,
`pnpm`, `pytest`, `ruff`, `mypy`, `make`, safe `git`); denies
destructive ones (`rm -rf`, `git push`, `cdk deploy`, `dropdb`,
`pip install`, etc.). Wires the five hook scripts to the right
events. Sets default model to `claude-opus-4-7`. Anyone working on
the project gets these rules automatically.

### `.claude/settings.local.json.template`
⚙️ → **rename to `.claude/settings.local.json`** when copying into a
real project; keep it gitignored.
A starter for personal-only overrides (e.g., re-enabling AWS reads
for someone with a sandbox account, switching the model, injecting
local env vars). Pure template — heavily commented examples.

### `.claude/commands/cdk-check.md`
🪪 Slash command `/cdk-check`. Runs `cdk synth` and `cdk diff` against
the dev environment, summarizes the changes in plain English
(replacements, modifications, additions, removals, security
observations, risk level). Read-only — never deploys.

### `.claude/commands/db-migration.md`
🪪 Slash command `/db-migration <description>`. Generates an Alembic
migration after a model change, opens it for human review (because
autogenerate misses things like enum changes and column renames),
applies it locally, and runs the test suite.

### `.claude/commands/find-dead-code.md`
🪪 Slash command `/find-dead-code`. Runs vulture (Python) and ts-prune
(TypeScript) and lists removal candidates grouped by package. Includes
a list of common false positives (Pydantic validators, Celery tasks
registered by name, Alembic migration functions, etc.).

### `.claude/commands/new-api-route.md`
🪪 Slash command `/new-api-route <METHOD> <path>`. Scaffolds a new
FastAPI route with Pydantic request/response, dependency injection
for DB and current user, custom exception mapping, OpenAPI tags,
and an httpx-based test stub.

### `.claude/commands/new-cdk-stack.md`
🪪 Slash command `/new-cdk-stack <StackName>`. Scaffolds a new CDK
stack (snake_case file, PascalCase class), wires it into `app.py`,
adds tests with security invariants (no public ingress, encryption
on storage, log retention, etc.).

### `.claude/commands/new-component.md`
🪪 Slash command `/new-component <Name>`. Scaffolds a shadcn-styled
React component in `apps/web/components/`, with a demo route showing
each variant and state, plus a Vitest test.

### `.claude/commands/new-integration.md`
🪪 Slash command `/new-integration <vendor>`. Scaffolds a new vendor
adapter under `packages/integrations/`: client, errors, schemas, and
tests. Enforces the project's adapter conventions (HTTPX, tenacity
retry, typed error hierarchy).

### `.claude/commands/new-job-task.md`
🪪 Slash command `/new-job-task <task_name>`. Scaffolds a new Celery
task with retry config, idempotency check, structured logging, and
a unit test using a fake DB session.

### `.claude/commands/review-pr.md`
🪪 Slash command `/review-pr`. Diffs the current branch against `main`,
returns a categorized review (blocker / concern / nit) with file:line
references. Pays special attention to missing types, untyped dicts,
missing tests, hardcoded secrets, transaction boundaries, unhandled
exceptions, and infra security regressions.

### `.claude/commands/ship-it.md`
🪪 Slash command `/ship-it`. Pre-flight check: ruff, ruff format check,
mypy, ESLint, tsc, pytest, vitest, Next build, CDK synth — in that
order, fail-fast. Reports per-step results. Blocks "done" if anything
fails.

### `.claude/skills/cdk-stack/SKILL.md`
🪪 Skill that triggers when editing CDK stacks. Enforces no public RDS,
encryption at rest, least-privilege IAM, secrets via Secrets Manager
(never env vars in task defs), tags on every construct, explicit
removal_policy, explicit log retention.

### `.claude/skills/celery-task/SKILL.md`
🪪 Skill that triggers when adding/modifying a Celery task. Enforces
idempotency via `run_id`, narrow `autoretry_for` filters (only
transient errors), exponential backoff, structured logging with
bound `task_id`, cleanup in `finally` (especially Octo profiles),
fresh DB session per phase.

### `.claude/skills/fastapi-route/SKILL.md`
🪪 Skill that triggers on FastAPI route work. Enforces Pydantic
request AND response models, dependency-injected DB and current
user, domain errors over `HTTPException`, OpenAPI tags, status codes,
and a test for every route covering happy / auth-missing / validation /
domain-error.

### `.claude/skills/jira-api-call/SKILL.md`
🪪 Skill that triggers on Jira interaction. Enforces use of `JiraClient`
(never raw HTTP), HMAC-SHA256 webhook signature verification,
no-PII-in-logs (issue bodies often contain PII), enqueue-fast/respond-fast
for incoming webhooks, idempotent processing.

### `.claude/skills/octo-browser-session/SKILL.md`
🪪 Skill that triggers on browser-automation flows. Enforces
`OctoClient.start_profile`, Playwright `connect_over_cdp(ws_endpoint)`,
reuse of the existing browser context (don't `new_context()`),
try/finally with cleanup, screenshot on failure, sensible
navigation waits.

### `.claude/skills/sqlalchemy-query/SKILL.md`
🪪 Skill that triggers on DB queries. Enforces async session usage,
SQLAlchemy 2.0 select() style (not 1.x query()), explicit
`selectinload`/`joinedload` (no implicit lazy loading on async),
transactions for multi-step writes, no f-string SQL, IntegrityError
mapped at the service boundary.

### `.claude/skills/zod-or-pydantic/SKILL.md`
🪪 Skill that triggers on input validation. Pydantic in Python, zod in
TypeScript. Validate at every boundary: HTTP, queue, DB JSON columns,
env vars, third-party responses, file uploads. Stricter `extra="forbid"`
for inputs you own, lenient `extra="ignore"` for third-party webhooks.

### `.claude/agents/code-reviewer.md`
🪪 Read-only subagent. Diffs current branch against main, returns
categorized review (blocker / concern / nit / praise) with file:line
refs. Specific watchlist: missing `await`, untyped dicts, missing
tests, hardcoded secrets, transaction boundaries, security
regressions, migration safety, unhandled task exceptions.

### `.claude/agents/docs-writer.md`
🪪 Subagent restricted to `*.md` and `/docs/**`. Writes READMEs, ADRs,
runbooks, architecture docs in the project's house style (active
voice, concrete examples, mermaid for diagrams, dated entries). Will
NOT modify source code.

### `.claude/agents/infra-reviewer.md`
🪪 Read-only subagent for CDK changes. Synthesizes stacks, diffs
against deployed dev, reports security risks (public ingress,
unencrypted storage, broad IAM), cost surprises (instance types, NAT
Gateways, unbounded log retention), and operational concerns (missing
tags, aggressive health checks, replacement-vs-modify).

### `.claude/agents/integration-debugger.md`
🪪 Subagent for diagnosing failing Jira / Octo integrations. Reads
adapters, hits curl against localhost, reads docker compose logs.
Reports root cause + verification steps + suggested fix paths
(without applying any). Local + dev only — no prod access.

### `.claude/agents/test-runner.md`
🪪 Subagent that runs pytest + vitest + mypy, parses failures, groups
them by root cause (so 8 failures from one broken fixture don't read
as 8 separate problems), and reports prioritized findings. Doesn't
fix code unless explicitly told to.

### `.claude/output-styles/review-mode.md`
🪪 Read-only output style. Disables Edit/Write tool usage; produces
analysis only. Pair with the `code-reviewer` subagent for full PR
review pass.

### `.claude/output-styles/teaching.md`
🪪 Output style for learning a new part of the stack. Explains why a
choice was made over alternatives, names tradeoffs, links to docs,
calls out limitations. More verbose than default; less than a
beginner tutorial.

### `.claude/output-styles/terse.md`
🪪 Minimal-narration output style. Diffs and command results only;
silence after success unless something material changed. Use when
you know what you want and need execution, not explanation.

### `.claude/hooks/block-destructive.sh`
🔧 PreToolUse hook on Bash. Hard-blocks dangerous commands even if
permissions would otherwise allow: `rm -rf` outside known build dirs,
`alembic downgrade`, `dropdb`, `git push --force`, `git reset --hard`,
`cdk deploy`, `terraform apply`, `aws s3 rb`, EC2 metadata exfil
patterns, fork bombs. Belt-and-suspenders against accidents.

### `.claude/hooks/format-on-write.sh`
🔧 PostToolUse hook on Edit|Write. Auto-formats the file Claude just
touched: ruff format + ruff isort fix on `.py`, prettier on
`.ts/.tsx/.json/.md/.yml`. Also prints a reminder if you edited a
SQLAlchemy model (run `make db-revision`).

### `.claude/hooks/log-prompt.sh`
🔧 UserPromptSubmit hook. Appends `<timestamp> [<branch>] <first 80
chars of prompt>` to `.claude/session.log`. Useful for "what was I
doing yesterday" recall. The log is gitignored.

### `.claude/hooks/pre-push-checks.sh`
🔧 PreToolUse hook on Bash matching `git push`. Runs ruff, mypy,
pytest, tsc, vitest. Blocks the push on failure. Belt-and-suspenders
in case `git push` ever gets allowed via `settings.local.json`.

### `.claude/hooks/session-start.sh`
🔧 SessionStart hook. Prints a one-screen summary at session start:
project name, current branch, last commit, pending Alembic
migrations, count of modified files. Saves you a `git status` /
`alembic current`.

---

## `packages/integrations/claude-subdirectory-example.md`

📝 → **deployed as `<your-repo>/<some-package>/CLAUDE.md`**.
Example of a subdirectory-scope `CLAUDE.md`. Claude auto-loads any
`CLAUDE.md` in the path between the project root and the file
you're working on, so a CLAUDE.md placed in a specific package only
applies when Claude is editing that package. This example codifies
adapter-package conventions (HTTP via httpx, retry via tenacity,
typed error hierarchy, async with lifecycle, no PII in logs, always
release Octo profiles in `finally`). Use it as a model for your own
"this folder has special rules" docs.

---

## `claude-user-scope-templates/` (user scope — copy to `~/.claude/`)

### `claude-user-scope-templates/README.md`
📂 Install instructions for the user-scope files. Read this once when
setting up a new machine; you only do it once per machine.

### `claude-user-scope-templates/claude-user-global.md`
📝 → **deployed as `~/.claude/CLAUDE.md`**.
Your personal preferences applied to every Claude session everywhere.
Tone (concise, no filler), code-style baseline (strict typing,
Pydantic over dicts, `pathlib` over os.path, async by default),
verification habits (run tests before "done"), risky-action rules
(always confirm pushes, deploys, third-party uploads), comment
discipline, scope discipline, memory-system usage. Stack-agnostic.

### `claude-user-scope-templates/settings.json`
⚙️ → **deployed as `~/.claude/settings.json`**.
Your global permission baseline. Allows safe read-only commands (`ls`,
`rg`, `git status`, `git diff`, `jq`); denies a long list of
universally-dangerous patterns (`rm -rf` against root or home, force
push, AWS deletes, kubectl destroys, package publishing). Sets the
default model. These rules apply on top of any project's settings.

### `claude-user-scope-templates/commands/estimate.md`
🪪 → **deployed as `~/.claude/commands/estimate.md`** → slash command
`/estimate <feature>`. Produces a grounded estimate based on actually
reading the code: surface area (files modified vs. new), LOC range,
unknowns ("TBC: ..."), risks, suggested phasing. Read-only; no
implementation.

### `claude-user-scope-templates/commands/explain-this.md`
🪪 → **deployed as `~/.claude/commands/explain-this.md`** → slash
command `/explain-this`. Explains the file or selection at
senior-engineer level: one-sentence summary, how it works, *why* it's
shaped this way, where it fits in the codebase, what might surprise
you. No code suggestions.

### `claude-user-scope-templates/skills/commit-message/SKILL.md`
🪪 → **deployed as `~/.claude/skills/commit-message/SKILL.md`** → skill
`commit-message`. Triggers on commit work. Conventional commits,
imperative subject ≤72 chars, body explains WHY not what. Includes
good and bad examples.

### `claude-user-scope-templates/skills/python-test-writing/SKILL.md`
🪪 → **deployed as `~/.claude/skills/python-test-writing/SKILL.md`** →
skill `python-test-writing`. Triggers on pytest work. Arrange-act-assert,
descriptive names, no test interdependence, fixtures over module-state,
parametrize over loops, AsyncMock for async, mock at HTTP boundary not
function boundary.

### `claude-user-scope-templates/agents/rubber-duck.md`
🪪 → **deployed as `~/.claude/agents/rubber-duck.md`** → subagent
`rubber-duck`. Read-only thinking partner. Asks better questions than
you're asking yourself, surfaces unstated assumptions, points out
gaps in your reasoning. Does NOT propose code or implementations —
when you're ready to build, switch agents.

---

## `docs/`

### `docs/architecture.md`
📂 The example stack's system diagram (mermaid), request-flow
walkthrough for a Jira-triggered job, deployment topology, secrets
inventory, observability pointers. **Replace this entirely** when
you copy these templates into a project with a different
architecture.

### `docs/claude-code-setup.md`
📂 Detailed reference for every Claude Code config file: what it
does, when it triggers, how to extend it. Includes the
template-vs-deployed-name table, hierarchy of config scopes (user →
project → subdirectory → local), and the new-contributor
"first 30 minutes" checklist.

### `docs/runbooks/db-migration-rollback.md`
📂 Stub runbook for DB migration rollback scenarios: schema-ahead /
schema-behind, partially-applied DDL, bad backfill data, RDS
point-in-time recovery. Heavy on "don't downgrade — roll forward".
**Replace per project**; keep the structure.

### `docs/runbooks/jira-webhook-failures.md`
📂 Stub runbook for Jira webhook failures: secret rotation
mismatches, slow handlers triggering Jira retry, ALB/CloudFront 5xx,
4xx for events we don't care about. Replace per project; keep the
structure.

### `docs/runbooks/octo-profile-cleanup.md`
📂 Stub runbook for leaked Octo Browser profiles: worker killed
without graceful shutdown, exception in finally block, Octo daemon
unresponsive. Replace per project; keep the structure.

---

## A note on filename conventions

| File type           | Filename rule                             | Why                                                   |
|---------------------|-------------------------------------------|-------------------------------------------------------|
| `CLAUDE.md`         | Magic — must be exactly `CLAUDE.md`       | Claude Code auto-loads files with this name           |
| `CLAUDE.local.md`   | Magic — must be exactly `CLAUDE.local.md` | Claude Code auto-loads this for local overrides       |
| `SKILL.md`          | Magic — must be exactly `SKILL.md`        | Lives in a directory; the directory name is the skill |
| Slash command       | `<command-name>.md`                       | The basename (no extension) is the command name       |
| Subagent            | `<agent-name>.md`                         | The basename is the agent name; referenced by it      |
| Output style        | `<style-name>.md`                         | The basename is the style name                        |
| Hook scripts        | Any name; conventionally `*.sh`           | Path is referenced from `settings.json`               |
| `settings.json`     | Magic — must be exactly `settings.json`   | Claude Code reads this directly                       |

In this template repo, only the four `CLAUDE.md` files are renamed
for clarity. Everything else uses the magic filename or the
basename-is-identifier convention, because renaming those would
break the feature the file enables.
