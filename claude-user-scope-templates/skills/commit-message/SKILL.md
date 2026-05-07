---
name: commit-message
description: Use when generating any git commit message. Triggers when the user asks to "commit", "write a commit message", or runs git commit -m without a message. Conventional commits, imperative subject capped at 72 chars, body explains why not what.
---

# Commit message conventions

## Format

```
<type>(<scope>): <imperative subject ≤72 chars>

<optional body — wrap at 72 cols, explains WHY not WHAT>

<optional footer — refs, breaking changes, co-authors>
```

## Type

Pick the most accurate one. If two fit, prefer the one that describes
the user-visible impact:

- `feat` — new user-facing capability
- `fix` — bug fix
- `refactor` — internal restructuring, no behavior change
- `perf` — performance improvement (still no behavior change)
- `docs` — documentation only
- `test` — tests only
- `chore` — tooling, deps, build, CI
- `style` — formatting, no logic change (rare; usually a sign of a
  bigger problem)
- `revert` — reverting a prior commit

## Scope (optional)

Project-conventional scopes: `api`, `worker`, `web`, `db`, `cdk`,
`integrations`, `ci`. Use one when the change is contained to one
area. Skip if the change spans the codebase.

## Subject

- Imperative mood: "add", "fix", "remove" — not "added", "fixes".
- ≤72 characters, hard limit. Tools truncate at 72.
- No period at the end.
- Lowercase first letter (after the type/scope), unless it's a
  proper noun.

## Body

- Wrap at 72 cols.
- Explain **why** the change exists, not what the diff already shows.
  The diff says what changed; the body says why it had to change.
- Mention non-obvious tradeoffs.
- Reference incidents, tickets, or prior commits when context lives
  there.

If the why is obvious from the subject, **skip the body**. Don't
pad with restatements.

## Footer

- `Refs: #142` for referencing issues without auto-closing.
- `Closes: #142` to auto-close.
- `BREAKING CHANGE: <description>` for any backward-incompatible
  change. Include even when the subject already hints at it.
- `Co-Authored-By: Name <email>` for pair programming or AI
  assistance.

## Examples

**Good** — small fix, why is obvious:
```
fix(api): handle empty assignee in Jira webhook

Jira sends `null` for assignee on issues created without one;
JiraIssueSummary previously crashed on `.get('emailAddress')`.
Default to `None` and let downstream skip the lookup.
```

**Good** — refactor with reason:
```
refactor(worker): use idempotency key, not run_id, for dedupe

Run_id was set late in the lifecycle, so duplicate Celery deliveries
within the first 200ms could double-execute. Idempotency key is
generated at enqueue time and stable across retries.

Refs: incident 2026-04-22
```

**Bad** — restates the diff:
```
chore: update file

Updated jira_client.py to add a new method for getting issues.
```

**Bad** — too long, not imperative:
```
feat: I added a new endpoint that allows users to retrieve their job runs filtered by status which was requested by the team
```

## When generating

- If the diff touches multiple unrelated changes, suggest splitting
  into separate commits before writing a message.
- If you can't write a meaningful body, leave it off — silence is
  better than padding.
- For AI-assisted commits, add the user's preferred Co-Authored-By
  trailer (check ~/.gitconfig or ask once).
