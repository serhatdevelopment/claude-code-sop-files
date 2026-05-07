# Claude Code setup — detailed reference

This document describes every file in this template, what it does, and
how to extend it. Read it once when you set up a new project; refer
back when you want to tweak behavior.

## ⚠️ Template filenames vs. deployed filenames

In **this template repo**, the four `CLAUDE.md` files have descriptive
names so you can tell them apart at a glance. When you copy them into
a real project, you must rename them — Claude Code only auto-loads
files with the magic names below.

| Template filename (here)                                    | Deployed name and path                          |
|-------------------------------------------------------------|-------------------------------------------------|
| `claude-project-root.md`                                    | `<your-repo>/CLAUDE.md`                         |
| `claude-local-overrides.md`                                 | `<your-repo>/CLAUDE.local.md`                   |
| `packages/integrations/claude-subdirectory-example.md`      | `<your-repo>/<some-package>/CLAUDE.md`          |
| `claude-user-scope-templates/claude-user-global.md`         | `~/.claude/CLAUDE.md`                           |

The rest of this document refers to the **deployed names** (`CLAUDE.md`,
`CLAUDE.local.md`) because that's what they become once Claude Code is
actually using them. The template names only exist in this repo.

## The CLAUDE.md hierarchy

Claude Code loads CLAUDE.md files in priority order. Higher-priority
files override lower ones for conflicting guidance, but **all four are
loaded into context**, so they should complement, not duplicate.

| Scope        | Path                                        | When loaded                        |
|--------------|---------------------------------------------|------------------------------------|
| User         | `~/.claude/CLAUDE.md`                       | every session, every project       |
| Project      | `<repo>/CLAUDE.md`                          | sessions inside the repo           |
| Subdirectory | `<repo>/<path>/CLAUDE.md`                   | when working in that subtree       |
| Local        | `<repo>/CLAUDE.local.md`                    | sessions inside the repo (gitignored) |

### What goes where

- **User** — your personal preferences, applicable to any project:
  tone ("be terse"), code style ("strict typing always"), risky-action
  rules ("ask before pushing"), commit-message conventions.
- **Project root** — stack, layout, naming, "don't do X in this repo",
  how to run things, where to look for context. The team agrees on it.
- **Subdirectory** — rules specific to a part of the codebase. Example
  here: `packages/integrations/CLAUDE.md` enforces adapter conventions.
- **Local** — your personal overrides for THIS project: ports,
  paths, accounts, gotchas on your machine. Never committed.

## settings.json files

Three files, three scopes:

| File                                            | Scope         | Committed?     |
|-------------------------------------------------|---------------|----------------|
| `~/.claude/settings.json`                       | user-global   | no (personal)  |
| `<repo>/.claude/settings.json`                  | project       | yes            |
| `<repo>/.claude/settings.local.json`            | project-local | no (gitignored)|

Settings merge in that order: user → project → local.

**Permissions are special**: `deny` always wins. If user-scope denies
`Bash(rm -rf:*)`, no project allow can re-enable it. This is by design.

### Common edits

- **Allow a new tool**: add to `permissions.allow`. Use specific
  prefixes (`Bash(uv run:*)`) over broad ones (`Bash`).
- **Switch model**: change the `model` field. Project setting
  overrides user setting; local overrides project.
- **Add a hook**: see the Hooks section below.

## Slash commands

Slash commands live in `commands/` directories at user or project
scope. The filename (minus `.md`) is the command name, so
`new-integration.md` becomes `/new-integration`.

### File format

```markdown
---
description: One sentence describing what the command does.
allowed-tools: Read, Write, Bash(uv run:*)
argument-hint: <what the command takes>
---

The body of the command. Use `$ARGUMENTS` to interpolate user input.
```

- `description` shows in the slash-command picker.
- `allowed-tools` constrains the command's tool access — it can be
  more restrictive than the project's default permissions.
- `argument-hint` shows when the user types the command.
- Body is the prompt. Use `$ARGUMENTS` for the user-provided string.

### Project-scope commands (10)

- `/new-integration <vendor>` — scaffold a new vendor adapter.
- `/new-job-task <name>` — scaffold a Celery task with retry config and tests.
- `/new-api-route <METHOD> <path>` — scaffold a FastAPI route with schema and test.
- `/new-cdk-stack <Name>` — scaffold a new CDK stack with security tests.
- `/db-migration <description>` — generate Alembic migration; review it; apply locally.
- `/new-component <Name>` — scaffold a shadcn-styled React component with demo and test.
- `/review-pr` — categorized review of the current branch's diff.
- `/ship-it` — run all pre-merge checks (lint, typecheck, tests, build, synth).
- `/cdk-check` — `cdk synth` + `cdk diff` against dev with a plain-English summary.
- `/find-dead-code` — vulture + ts-prune to find removal candidates.

### User-scope commands (2)

- `/explain-this` — senior-level explanation of the current selection.
- `/estimate <feature>` — grounded estimate based on actual code, not guesses.

## Skills

Skills live in `skills/<skill-name>/SKILL.md`. Each is a Markdown file
with YAML frontmatter that tells Claude **when** to load the skill —
not just what it contains. The description is the trigger.

### File format

```markdown
---
name: skill-name
description: A SPECIFIC description of when to use this skill — what
  files, what user phrases, what tasks. Vague descriptions don't trigger.
---

# Skill body — what to do once triggered.
```

### Project-scope skills (7)

- `fastapi-route` — triggers on FastAPI route work. Enforces Pydantic
  models, DI, exception handling, OpenAPI tags, tests.
- `celery-task` — triggers on Celery task work. Enforces idempotency,
  retry config, narrow exception filters, structured logging, cleanup.
- `octo-browser-session` — triggers on browser automation. Enforces
  OctoClient usage, CDP attach, try/finally, screenshots on failure.
- `jira-api-call` — triggers on Jira interaction. Enforces JiraClient
  usage, signature verification on webhooks, no PII logging.
- `sqlalchemy-query` — triggers on DB queries. Enforces async session
  use, eager loading, transaction boundaries, no f-string SQL.
- `cdk-stack` — triggers on CDK stack work. Enforces security
  baselines, encryption, tags, log retention, removal policy.
- `zod-or-pydantic` — triggers on input validation. Pydantic in
  Python, zod in TS. Validate at every boundary.

### User-scope skills (2)

- `commit-message` — triggers on commit work. Conventional commits,
  imperative subject ≤72 chars, why not what.
- `python-test-writing` — triggers on pytest work. AAA structure,
  descriptive names, no interdependence, parametrize.

## Subagents

Subagents live in `agents/<name>.md`. Each is a sandboxed agent with
a restricted tool set and a system prompt. The main session can
delegate to them via the Agent tool.

### File format

```markdown
---
name: agent-name
description: When to delegate to this agent. Be specific about triggers.
tools: Read, Glob, Grep, Bash(git diff:*)
---

# System prompt for the agent.
```

### Project-scope agents (5)

- `code-reviewer` — read-only diff review with categorized findings.
- `test-runner` — runs pytest + vitest, parses failures, reports
  prioritized root causes.
- `infra-reviewer` — read-only review of CDK changes for security
  and cost.
- `integration-debugger` — diagnoses Jira / Octo failures via local
  curl + logs.
- `docs-writer` — writes documentation only; can't modify source.

### User-scope agent (1)

- `rubber-duck` — read-only thinking partner. Asks clarifying
  questions, surfaces assumptions, does NOT propose code.

## Hooks

Hooks are shell commands that fire on specific events. Configured in
`.claude/settings.json` under the `hooks` field.

### Events

- `SessionStart` — every session start. Useful for showing context.
- `UserPromptSubmit` — every user prompt. Useful for logging.
- `PreToolUse` (matcher) — before a tool fires. Can block (exit 2).
- `PostToolUse` (matcher) — after a tool fires. Useful for formatters.
- `Notification` — when a notification is sent (less common).

### Hook scripts in this template

| Event              | Script                                     | What it does |
|--------------------|--------------------------------------------|--------------|
| SessionStart       | `.claude/hooks/session-start.sh`           | Prints project name, branch, last commit, pending migrations |
| UserPromptSubmit   | `.claude/hooks/log-prompt.sh`              | Appends to `.claude/session.log` |
| PostToolUse Edit/Write | `.claude/hooks/format-on-write.sh`     | Runs ruff format / prettier on the touched file |
| PreToolUse Bash    | `.claude/hooks/block-destructive.sh`       | Blocks dangerous commands (rm -rf, force push, dropdb, cdk deploy) |
| PreToolUse Bash    | `.claude/hooks/pre-push-checks.sh`         | On `git push`: runs ruff/mypy/pytest, blocks on failure |

### Writing new hooks

Hook scripts get tool input via env vars (`CLAUDE_TOOL_INPUT_*`) or as
JSON in `CLAUDE_TOOL_INPUT`. Exit code 0 = proceed, exit code 2 =
block (and the message goes to both Claude and the user).

Make scripts POSIX-portable; use defensive quoting; don't fail the
session for non-essential checks (return 0, not 2, on hook errors
unrelated to the user's intent).

## Output styles

Output styles change Claude's prose style without changing what it
*does*. Three are provided:

- `terse` — minimal narration; diffs and commands only.
- `teaching` — explains reasoning, links docs, names tradeoffs.
- `review-mode` — read-only analysis; no edits.

Switch via the model picker in the Claude Code UI, or pin one in
`settings.json` under a setting your version of Claude Code supports.

## First 30 minutes — new contributor checklist

1. **Read CLAUDE.md** — the project-root one. Top to bottom.
2. **Skim `docs/architecture.md`** — see the request flow at least
   once.
3. **Copy `CLAUDE.local.md` template** — if a teammate shared theirs,
   ask for it; otherwise leave it empty.
4. **Make a copy of `.claude/settings.local.json.template`** as
   `.claude/settings.local.json` if you want any personal overrides.
5. **Verify hooks are executable**: `chmod +x .claude/hooks/*.sh`.
6. **Run `/ship-it`** in a Claude Code session — confirms your local
   environment runs lint, typecheck, tests, and build.
7. **Try `/review-pr`** on a small PR you have open — get a feel for
   the review style.
8. **Skim `claude-user-scope-templates/`** and decide whether to copy
   the user-scope files to `~/.claude/`.

## Customizing for your stack

If you're starting a new project that isn't FastAPI + Next.js + CDK +
Jira/Octo:

1. **Keep**: the file structure, the hook scripts, the user-scope
   files, output styles, the `code-reviewer` / `test-runner` /
   `docs-writer` / `rubber-duck` agents (their content is mostly
   stack-agnostic).
2. **Adapt**:
   - `CLAUDE.md` (root) — change Stack, Layout, Don't sections.
   - `packages/integrations/CLAUDE.md` — keep if you have an
     integrations package; adapt to your conventions.
   - Slash commands — `/new-integration`, `/new-job-task`,
     `/new-api-route`, `/new-cdk-stack`, `/new-component`,
     `/db-migration`. Each references stack-specific paths and
     conventions; rewrite the body or remove the file.
   - Skills — `fastapi-route`, `celery-task`,
     `octo-browser-session`, `jira-api-call`, `sqlalchemy-query`,
     `cdk-stack` are stack-specific. `zod-or-pydantic` is reusable
     for any Python+TS stack. Remove or adapt.
   - Subagents — `infra-reviewer`, `integration-debugger` are
     stack-specific.
3. **Rebuild incrementally**: don't try to adapt everything at once.
   Start with `CLAUDE.md` and one or two key slash commands, then add
   skills as patterns repeat.
