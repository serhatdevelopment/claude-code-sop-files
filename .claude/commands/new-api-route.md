---
description: Scaffold a new FastAPI route under apps/api/routers/ with schema, deps, and an httpx test.
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(uv run:*), Bash(pytest:*)
argument-hint: <METHOD> <path>
---

Add a new FastAPI route. Arguments: `$ARGUMENTS` — first token is the
HTTP method (GET/POST/PUT/PATCH/DELETE), the rest is the path.

Examples:
- `/new-api-route GET /jobs/{job_id}/runs`
- `/new-api-route POST /webhooks/jira`

Steps:

1. Decide which router file the route belongs in (existing files in
   `apps/api/src/octosync_api/routers/`). If none fits, create a new
   one and wire it into `apps/api/src/octosync_api/main.py`.

2. **Pydantic schemas**: in `apps/api/src/octosync_api/schemas/<topic>.py`,
   add request and response models. Suffixes: `Create`, `Update`,
   `Read`. Never reuse a write schema as a response.

3. **Route function**: async, with type annotations on every parameter
   and return.
   - `db: Annotated[AsyncSession, Depends(get_session)]`
   - `current_user: Annotated[User, Depends(require_user)]` — unless
     this is an unauthenticated route (e.g. webhook), in which case
     justify why in a one-line comment.
   - Status code explicit: `@router.post(..., status_code=201)`.
   - OpenAPI tag matches the router's domain (`tags=["jobs"]`).
   - Raise typed domain errors (`NotFoundError`, `ValidationError`)
     — never `HTTPException` directly. The exception handlers in
     `apps/api/src/octosync_api/exceptions.py` map them.

4. **Service-layer call**: routes are thin. Heavy logic goes in
   `apps/api/src/octosync_api/services/`. If there's no fit, create
   a new service module rather than fattening the router.

5. **Test**: at `apps/api/tests/test_<topic>.py`, using the existing
   `client` fixture (httpx AsyncClient against the in-process app):
   - Happy path with seed data.
   - Auth-required path returns 401 without a token.
   - Validation failure returns 422.
   - One domain-error path (404 or 409 as appropriate).

6. After writing, run:
   ```
   uv run pytest apps/api/tests/test_<topic>.py -xvs
   uv run mypy apps/api/src
   ```
   and report results.
