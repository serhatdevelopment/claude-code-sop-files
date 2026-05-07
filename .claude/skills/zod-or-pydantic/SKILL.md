---
name: zod-or-pydantic
description: Use whenever input validation crosses a boundary — HTTP request body, queue message, file upload, parsed JSON column, third-party webhook, environment variable, or anything coming from outside the trust boundary of the calling code. Triggers when you write or edit Pydantic models, Zod schemas, JSON parsing, FastAPI request bodies, Next.js Route Handler bodies, env var parsing. Pydantic for Python; zod for TypeScript. Never trust raw input. Validate at every boundary.
---

# Input validation — Pydantic (Python) and zod (TypeScript)

## When to validate

Validate at **every boundary** where data crosses from "I don't
control this" into "I do":

- HTTP request bodies (FastAPI, Next.js Route Handler)
- HTTP query string and path params with non-trivial shape
- Webhook payloads (Jira, GitHub, Stripe, etc.)
- Celery task arguments — yes, even in your own code; the broker
  is a serialization boundary
- Environment variables and config files
- JSON columns in the DB (when reading them back)
- Third-party API responses (these change without warning)
- Files uploaded by users
- Messages from queues (SQS, Redis Streams, Kafka)

## Python — Pydantic v2

### Request body

```python
from pydantic import BaseModel, ConfigDict, Field
from uuid import UUID


class JobCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    name: str = Field(min_length=1, max_length=200)
    description: str | None = Field(default=None, max_length=2000)
    jira_integration_id: UUID | None = None
    config: dict[str, object] = Field(default_factory=dict)
```

- `extra="forbid"` for inputs you OWN — reject unexpected fields.
- `extra="ignore"` for inputs you DON'T own (third-party webhooks)
  where the vendor adds fields without notice.
- `str_strip_whitespace=True` saves you from leading/trailing space
  bugs.
- Use `Field(min_length, max_length, ge, le, ...)` rather than
  validating in `model_validator` when constraints are simple.

### Custom validation

Use `field_validator` and `model_validator` for cross-field rules:

```python
from pydantic import field_validator, model_validator


class CreateRun(BaseModel):
    job_id: UUID
    jira_issue_key: str | None = None
    payload: dict[str, object]

    @field_validator("jira_issue_key")
    @classmethod
    def issue_key_format(cls, v: str | None) -> str | None:
        if v is not None and not re.match(r"^[A-Z][A-Z0-9]+-\d+$", v):
            raise ValueError("invalid Jira issue key format")
        return v
```

### Reading JSON columns

When a SQLAlchemy `JSONB` column comes back, validate it before use:

```python
class JobConfig(BaseModel):
    timeout_seconds: int = Field(ge=1, le=3600)
    screenshot: bool = True
    retry_on_failure: bool = False


# In service code:
config = JobConfig.model_validate(job.config)
```

### Env vars / settings

```python
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = Field(min_length=1)
    redis_url: str = Field(min_length=1)
    jwt_secret: str = Field(min_length=32)  # reject obviously-weak secrets
```

## TypeScript — zod

### Request body in Next.js Route Handler

```typescript
import { z } from "zod";
import { NextRequest, NextResponse } from "next/server";

const LoginRequest = z.object({
  email: z.string().email(),
  password: z.string().min(8).max(200),
});

export async function POST(req: NextRequest) {
  const parsed = LoginRequest.safeParse(await req.json());
  if (!parsed.success) {
    return NextResponse.json(
      { error: "validation", issues: parsed.error.issues },
      { status: 422 }
    );
  }
  const { email, password } = parsed.data;
  // ...
}
```

- Use `safeParse` in handlers — `parse` throws and pollutes logs.
- Return 422 with the issues array; the frontend can show
  field-level errors.

### Forms

```typescript
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";

const JobForm = z.object({
  name: z.string().min(1).max(200),
  description: z.string().max(2000).optional(),
});
type JobForm = z.infer<typeof JobForm>;

const form = useForm<JobForm>({ resolver: zodResolver(JobForm) });
```

### Env vars in Next.js

`process.env` is `Record<string, string | undefined>` — never trust
it without validation:

```typescript
import { z } from "zod";

const Env = z.object({
  NEXT_PUBLIC_API_URL: z.string().url(),
  SESSION_COOKIE_SECRET: z.string().min(32),
});

export const env = Env.parse(process.env);
```

## Hard rules

- ✅ Validate at every boundary, not at deeper layers. Once data is
  validated, downstream code can trust it.
- ✅ Strict types after validation: never re-introduce `any` or
  `dict[str, Any]` after parsing.
- ❌ Don't validate the same data twice — if the route validated it,
  the service trusts it.
- ❌ Don't catch validation errors and return 200. Return 422 with
  the structured error.
- ❌ Don't write a custom JSON schema validator when Pydantic/zod
  already does it.

## Errors that surface to users

- Always return field-level errors (which field failed and why).
- Never include the raw exception message in the response body —
  that may leak internals (file paths, stack traces).
- Pydantic's `errors()` method gives you a structured list; map
  to `{ loc, msg, type }` for the response.
