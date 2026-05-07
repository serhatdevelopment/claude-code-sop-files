---
name: python-test-writing
description: Use when writing or modifying pytest tests. Triggers on edits to test_*.py files, when the user asks to "add tests", "write a test for", "cover this with a test", or when implementing new code that needs test coverage. Enforces arrange-act-assert structure, descriptive test names, no test interdependence, fixtures for shared setup, parametrize over loops.
---

# Pytest conventions

## Test names

- One sentence describing what is being asserted, snake_cased.
- Read like: `test_<subject>_<scenario>_<expected>`.
- Examples:
  - `test_create_job_returns_201_for_valid_payload`
  - `test_create_job_returns_422_when_name_missing`
  - `test_run_octo_job_releases_profile_on_failure`

A good test name doubles as documentation. If you can't summarize
what the test asserts in its name, the test is doing too much.

## Structure — arrange / act / assert

```python
async def test_get_job_returns_404_when_missing(client, auth_headers):
    # arrange
    missing_id = uuid4()

    # act
    response = await client.get(f"/jobs/{missing_id}", headers=auth_headers)

    # assert
    assert response.status_code == 404
    assert response.json()["error"] == "not_found"
```

Three sections, in that order. Don't interleave. If "arrange" needs
a paragraph, you probably want a fixture.

## One assertion concept per test

A test can have multiple `assert` lines, but they should all be
asserting the same thing. Don't bolt on unrelated checks.

```python
# OK — one concept (the response shape)
assert response.status_code == 201
assert response.json()["id"]
assert response.json()["name"] == "job-x"

# Not OK — three different concepts
assert response.status_code == 201
assert db_count == 1
assert log_lines[-1] == "job created"
```

Split into separate tests instead.

## No interdependence

Tests must pass in any order. If `test_b` needs the state created by
`test_a`, you have a fixture, not two tests.

- ❌ Module-level state mutated by tests
- ❌ Tests that assume a previous test ran
- ❌ Database state that persists across tests (use rollback or
  truncate-per-test)

## Fixtures

Use fixtures for shared setup:

```python
import pytest


@pytest.fixture
async def seed_job(db_session):
    job = Job(name="test job", status=JobStatus.ACTIVE)
    db_session.add(job)
    await db_session.flush()
    return job
```

Fixture scope:
- `function` (default) — most tests; isolated state
- `module` — expensive setup that doesn't need isolation (e.g., a
  testcontainer)
- `session` — only when truly necessary

Fixtures should set up AND clean up. Use `yield` for fixtures that
need cleanup:

```python
@pytest.fixture
async def temp_octo_profile(octo_client):
    profile = await octo_client.create_profile(name="test")
    try:
        yield profile
    finally:
        await octo_client.delete_profile(profile.uuid)
```

## Parametrize, don't loop

```python
# Bad — one test that runs 4 cases; failure of one masks the others
async def test_status_transitions(db_session):
    for from_, to in [(QUEUED, RUNNING), (RUNNING, SUCCEEDED), ...]:
        ...

# Good — pytest reports each case separately
@pytest.mark.parametrize(
    ("from_status", "to_status"),
    [
        (RunStatus.QUEUED, RunStatus.RUNNING),
        (RunStatus.RUNNING, RunStatus.SUCCEEDED),
        (RunStatus.RUNNING, RunStatus.FAILED),
    ],
)
async def test_status_transition_valid(from_status, to_status):
    assert can_transition(from_status, to_status)
```

`parametrize` with `ids=[...]` for readable test names when the
parameter values aren't self-explanatory.

## Mocks

- Mock at the **HTTP boundary**, not at function-call boundaries.
  Use `respx` for httpx clients; use `responses` for `requests`.
- Mocking your own functions is usually a sign the code is wrong.
  Refactor instead.
- `unittest.mock.AsyncMock` for async functions; the regular `Mock`
  silently accepts `await`, which masks bugs.

## What to test

For a new function, write tests for:
1. Happy path with realistic input.
2. Edge cases on inputs (empty, max length, unicode, None where
  optional).
3. Each domain-error path (one test per error type).
4. State invariants if the function mutates state.
5. Integration with collaborators (with mocks at the HTTP boundary).

## What NOT to test

- Pydantic validation rules (Pydantic tests itself).
- Framework behavior (FastAPI's routing, SQLAlchemy's commit).
- Code you're about to delete.

## Async tests

```python
import pytest


pytestmark = pytest.mark.asyncio  # mark all tests in this module as async


async def test_thing(some_fixture):
    result = await some_fixture.do_thing()
    assert result == "expected"
```

If `pytest-asyncio` is configured with `asyncio_mode = "auto"`, the
`pytest.mark.asyncio` decoration is unnecessary. Check `pyproject.toml`.

## Anti-patterns

- ❌ `assert True` / `assert 1 == 1` after a function call (the call
  raised? Let it propagate)
- ❌ `try/except: pass` in a test — if you expect an exception, use
  `pytest.raises`
- ❌ `time.sleep(1)` in a test — use `pytest-asyncio` patterns or
  fake the clock
- ❌ Importing from `_private` modules — test the public API
- ❌ Test that takes >1s without a marker — mark with `@pytest.mark.slow`
  so fast feedback loops can skip them
