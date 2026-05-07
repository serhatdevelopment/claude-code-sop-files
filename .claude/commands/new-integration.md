---
description: Scaffold a new vendor integration adapter under packages/integrations/.
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(uv run:*), Bash(pytest:*), Bash(ls:*), Bash(mkdir:*)
argument-hint: <vendor_name>
---

You are scaffolding a new vendor integration adapter at
`packages/integrations/src/octosync_integrations/$ARGUMENTS/`.

Read these files first to match existing conventions exactly:
- `packages/integrations/CLAUDE.md` (the rules)
- `packages/integrations/src/octosync_integrations/base.py`
- `packages/integrations/src/octosync_integrations/errors.py`
- `packages/integrations/src/octosync_integrations/octo/client.py` (model adapter)
- `packages/integrations/tests/test_octo_client.py` (model test file)

Create:

1. `packages/integrations/src/octosync_integrations/$ARGUMENTS/__init__.py`
   — re-export the client and any public schemas.
2. `packages/integrations/src/octosync_integrations/$ARGUMENTS/errors.py`
   — `${VendorName}Error` plus `Auth`, `NotFound`, `Transient`,
   `RateLimit` subclasses inheriting from the project's
   `IntegrationError` hierarchy.
3. `packages/integrations/src/octosync_integrations/$ARGUMENTS/schemas.py`
   — Pydantic v2 models for the subset of the API you'll wrap. Use
   `ConfigDict(extra="ignore")`.
4. `packages/integrations/src/octosync_integrations/$ARGUMENTS/client.py`
   — `class ${VendorName}Client(IntegrationAdapter)`:
   - `async with` lifecycle (httpx.AsyncClient created in `__aenter__`,
     closed in `__aexit__`)
   - `tenacity` retry wrapper that retries only on transient errors
   - status code → typed exception mapping (401/403→Auth, 404→NotFound,
     429→RateLimit, 5xx→Transient, other 4xx→base error)
   - explicit `timeout_s` constructor arg, default 30
   - never log secrets; use `octosync_core.get_logger`
5. `packages/integrations/tests/test_${ARGUMENTS}_client.py`
   — at minimum:
   - happy path with `respx`
   - auth error not retried (asserts call_count == 1)
   - 5xx is retried (asserts call_count == 3)
   - 404 not retried

After writing files, run:
```
uv run pytest packages/integrations/tests/test_$ARGUMENTS_client.py -xvs
```

Report any test failures with file:line. Do not guess — read the
existing octo or jira adapters when in doubt.
