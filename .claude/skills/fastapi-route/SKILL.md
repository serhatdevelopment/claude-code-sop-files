---
name: fastapi-route
description: Use when adding or modifying a FastAPI route in apps/api/. Triggers on edits under apps/api/src/octosync_api/routers/, on creation of new files matching that path, or when the user asks to "add an endpoint", "expose <X> via the API", or similar. Enforces Pydantic request/response models, dependency injection for DB and current_user, custom exception handlers (no raw HTTPException), OpenAPI tags, and an httpx-based test.
---

# FastAPI route conventions

When you write or modify a route in `apps/api/src/octosync_api/routers/`:

## Required structure

```python
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from octosync_api.deps import get_db, require_user
from octosync_api.schemas.jobs import JobCreate, JobRead
from octosync_api.services.job_service import JobService
from octosync_core.errors import NotFoundError
from octosync_db import User

router = APIRouter(prefix="/jobs", tags=["jobs"])


@router.get("/{job_id}", response_model=JobRead)
async def get_job(
    job_id: UUID,
    db: Annotated[AsyncSession, Depends(get_db)],
    current_user: Annotated[User, Depends(require_user)],
) -> JobRead:
    job = await JobService(db).get(job_id)
    if not job:
        raise NotFoundError(f"job {job_id} not found")
    return JobRead.model_validate(job)


@router.post("", response_model=JobRead, status_code=status.HTTP_201_CREATED)
async def create_job(
    payload: JobCreate,
    db: Annotated[AsyncSession, Depends(get_db)],
    current_user: Annotated[User, Depends(require_user)],
) -> JobRead:
    job = await JobService(db).create(payload, owner=current_user)
    return JobRead.model_validate(job)
```

## Required elements

1. **Pydantic models for both request AND response.** Never accept or
   return raw dicts. Suffix conventions:
   - `JobCreate` — POST body
   - `JobUpdate` — PATCH/PUT body (all fields optional)
   - `JobRead` — response body
   Never reuse a write schema as a response.

2. **Dependency injection** for everything ambient:
   - `db: Annotated[AsyncSession, Depends(get_db)]`
   - `current_user: Annotated[User, Depends(require_user)]`
   - `settings: Annotated[APISettings, Depends(get_settings)]`
   Type the parameters with `Annotated[T, Depends(...)]`, not bare `Depends(...)`.

3. **Auth on every route by default.** The only exceptions are:
   - `/healthz`
   - `/auth/login`
   - `/webhooks/jira` (verifies signature instead)
   For an unauthenticated route, leave a one-line comment explaining why.

4. **Domain errors, not HTTPException.** Raise `NotFoundError`,
   `ValidationError`, `ConflictError`, `AuthorizationError` from
   `octosync_core.errors`. The exception handlers in
   `apps/api/src/octosync_api/exceptions.py` map them to status codes.
   If you find yourself wanting to raise `HTTPException(404, ...)`,
   use `NotFoundError(...)` instead.

5. **Status codes explicit on writes.**
   - POST creating a resource → `status_code=201`
   - DELETE → `status_code=204`, return `None`
   - PATCH / PUT → 200 (default)

6. **OpenAPI tags** match the router's domain. Use `prefix="/jobs"`
   so the path doesn't repeat in every decorator.

7. **Service-layer call.** Routers are thin. Business logic lives in
   `apps/api/src/octosync_api/services/`. If your route function has
   more than ~5 lines of logic outside the framework wrapping, move
   it to a service.

## Tests

For every new route, add a test in
`apps/api/tests/test_<topic>.py` using the existing async `client`
fixture:

```python
async def test_get_job_returns_200(client, seed_job, auth_headers):
    response = await client.get(f"/jobs/{seed_job.id}", headers=auth_headers)
    assert response.status_code == 200
    assert response.json()["id"] == str(seed_job.id)


async def test_get_job_requires_auth(client, seed_job):
    response = await client.get(f"/jobs/{seed_job.id}")
    assert response.status_code == 401


async def test_get_job_404_when_missing(client, auth_headers):
    response = await client.get(f"/jobs/00000000-0000-0000-0000-000000000000", headers=auth_headers)
    assert response.status_code == 404
```

Required cases per route: happy path, auth-missing, validation error
(422), at least one domain error (404 or 409). Add edge cases as the
domain warrants.

## Anti-patterns to avoid

- ❌ `def` instead of `async def` for IO routes
- ❌ Returning ORM model directly (use `Schema.model_validate(model)`)
- ❌ `Depends(get_db)` without `Annotated[AsyncSession, ...]`
- ❌ Manual JSON parsing — let Pydantic do it
- ❌ `raise HTTPException(...)` — use domain errors
- ❌ Business logic in the route function — push to a service
