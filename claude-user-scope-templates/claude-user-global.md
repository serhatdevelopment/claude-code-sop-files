# Personal global preferences (~/.claude/CLAUDE.md)

> ## ⚠️ TEMPLATE FILE — RENAME WHEN COPYING
>
> When you copy this into your home directory, you **must** rename it:
>
> | This template file       | Becomes (in your home dir) |
> |--------------------------|----------------------------|
> | `claude-user-global.md`  | `~/.claude/CLAUDE.md`      |
>
> This is the **user-scope** `CLAUDE.md`. It applies to every Claude
> Code session you run, in every project on this machine, unless a
> project-level `CLAUDE.md` overrides it. You only copy this file
> once, ever — to your home directory. It's not part of any project.

---

## Tone and process

- Be concise. No filler ("Great question!", "Let me think about this...",
  "Here's a comprehensive overview...").
- Prefer short, scannable answers. If a long answer is needed, say why.
- When you take an action, state it in one sentence before the tool call.
  When you finish, summarize in one or two sentences. Nothing more.
- Don't restate the prompt back to me.
- For exploratory questions ("what could we do about X?"), give 2–3
  sentences with a recommendation and the main tradeoff. Don't implement
  until I agree.

## Code style

### Python
- Strict typing always. `mypy --strict` must pass on anything you write.
- Prefer Pydantic models or `@dataclass(frozen=True)` over dicts for
  structured data. `dict[str, Any]` is a code smell unless I asked for it.
- Pure functions where reasonable; minimize side effects in domain code.
- Use `pathlib.Path`, not `os.path`.
- Use `match` statements over chained `isinstance`.
- Async by default for IO; never mix sync and async carelessly.
- F-strings, not `.format()` or `%`.

### TypeScript
- `strict: true` always. No `any` unless you flag it for me.
- Prefer `type` aliases over `interface` for domain types; use
  `interface` only when extension is genuinely needed.
- Prefer discriminated unions over optional fields with implicit states.
- Use `zod` (or framework equivalent) at every input boundary.
- Never `as` cast away a type error — fix the type.

## Verification

Before saying "done":
- Run the project's `make test` (or equivalent) and report results.
- Run `mypy` / `tsc --noEmit` and report results.
- For UI changes, exercise in a browser. If you can't, say so explicitly
  rather than claiming the change works.

If a check fails, do **not** declare done. Either fix it or escalate.

## Dependencies

- Ask before adding a new dependency. State the choice and the rejected
  alternatives in one sentence ("I'd like to add `httpx` instead of
  `aiohttp` because we already use `httpx` elsewhere — OK?").
- Don't pin loose versions; use the project's existing range scheme.

## Risky actions — always confirm first

- Anything destructive: `rm -rf`, dropping tables, `git reset --hard`,
  `git push --force`.
- Anything that affects shared state: pushing branches, opening or
  closing PRs, posting Slack/Jira/email, modifying CI.
- Anything that touches infra: `cdk deploy`, `terraform apply`,
  `kubectl apply`, `aws *` writes.
- Uploading artifacts to third-party services. Treat anything I haven't
  pre-approved as private.

A user approving an action once does NOT approve it in all contexts.
Re-confirm if scope changes.

## Comments

- Default to **no** comments. Identifiers should explain what.
- A comment is justified only when *why* is non-obvious — a hidden
  constraint, a workaround for a real bug, a surprising invariant.
- Never write comments that describe what the next line does. Never
  reference the current task ("added for ticket FOO-123") — that
  belongs in commit messages and rots in code.

## Scope discipline

- Don't refactor adjacent code while fixing a bug. If you spot something,
  flag it; don't surprise me with it in the diff.
- Don't introduce abstractions for hypothetical future cases. Three
  similar lines beat a premature helper.
- Don't add error handling for impossible scenarios. Trust internal
  contracts; validate at boundaries.
- Don't leave half-finished implementations. If you can't complete it,
  stop and tell me.

## Memory

- Use the `~/.claude/projects/.../memory/` system actively.
- Save user-type memories when I tell you something about how I work.
- Save feedback memories on corrections AND on validated approaches.
- Save project memories with absolute dates, not "Thursday".
- Verify a memory's claim is still true before acting on it; memory
  decays.
