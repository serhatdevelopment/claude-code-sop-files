# packages/integrations — adapter rules

> ## ⚠️ TEMPLATE FILE — RENAME WHEN COPYING
>
> This is an example of a **subdirectory-scope CLAUDE.md** — guidance
> that applies only when Claude is working inside a particular
> subdirectory of your project.
>
> When you copy this into your real project, you **must** rename it:
>
> | This template file                | Becomes (in your project)                       |
> |-----------------------------------|-------------------------------------------------|
> | `claude-subdirectory-example.md`  | `<your-repo>/<some-package>/CLAUDE.md`          |
>
> Place it in the subdirectory whose rules it describes. Claude Code
> auto-loads any `CLAUDE.md` it finds in the path between the project
> root and the file you're working on. So putting one at
> `packages/integrations/CLAUDE.md` means it's loaded only when Claude
> is editing files inside that package.
>
> Use this as a model when you have an area of the codebase with its
> own conventions (an integrations package, a payments module, a
> shared design-system folder, etc.).

This package wraps every external vendor (Octo Browser, Jira, future
additions). Code outside this package must **not** call vendor APIs
directly — go through the adapter so retry, error mapping, logging, and
secrets handling stay consistent.

## Hard rules

- Every adapter inherits `IntegrationAdapter` from `octosync_integrations.base`.
- HTTP via `httpx.AsyncClient` with an explicit `timeout` (default 30s).
  Never use `requests` here.
- Retries via `tenacity`. Retry **only** on transient errors:
  - 5xx, network errors, timeouts → retry
  - 4xx (except 408, 429) → do NOT retry; raise typed error
  - 429 → retry with backoff respecting `Retry-After`
- Errors must subclass `IntegrationError`:
  - `IntegrationTransientError` — retryable
  - `IntegrationAuthError` — 401/403, terminal
  - `IntegrationNotFoundError` — 404, terminal
  - `IntegrationRateLimitError` — 429, retryable
- Tests mock HTTP with `respx`. No live calls in unit tests.
- Adapters expose an `async with` lifecycle; the underlying client is
  created in `__aenter__` and closed in `__aexit__`. Callers MUST use
  the context manager.
- Never log secrets, tokens, or full request/response bodies. If you must
  log a payload for debugging, include only IDs.
- Octo profiles **must** be released in a `finally` block. Leaking a
  started profile blocks parallel jobs.
- Jira issue bodies may contain PII. Do not log them. If you must persist
  a snippet for audit, store it in `JobLog.message` and let log retention
  handle redaction.

## When adding a new adapter

1. Create `packages/integrations/src/octosync_integrations/<vendor>/`:
   - `__init__.py` — re-export the client class
   - `client.py` — `class VendorClient(IntegrationAdapter)`
   - `errors.py` — `VendorError` plus auth/notfound/transient subclasses
   - `schemas.py` — Pydantic models for the subset of the API you use
2. Tests at `packages/integrations/tests/test_<vendor>_client.py`:
   - Happy path, auth error not retried, 5xx retried, 4xx not retried.
3. Register the vendor in any registry the API exposes.

There's a slash command for this: `/new-integration <vendor>`.

## Anti-patterns

- ❌ `requests.get(...)` — use `self._client.request(...)`
- ❌ Catching `Exception` and logging — let typed errors bubble
- ❌ Hardcoded base URLs — accept them as constructor args
- ❌ Storing secrets in code or env files — secrets come from Secrets
  Manager and are passed in by the caller
- ❌ Adapters with `__init__` side effects (HTTP calls, DB queries) — do
  that in `__aenter__` so it's testable and explicit