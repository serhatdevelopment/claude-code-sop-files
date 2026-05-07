---
name: jira-api-call
description: Use on any Jira API interaction — get_issue, add_comment, transition_issue, search_jql, or webhook handling. Triggers when you import from octosync_integrations.jira, call atlassian-python-api, edit /webhooks/jira routes, or when the user asks to "comment on Jira", "find tickets matching", "react to a Jira event". Enforces use of JiraClient (no raw httpx/requests), rate-limit-aware retry via tenacity, no logging of issue body content, and HMAC signature verification on incoming webhooks.
---

# Jira API conventions

## Outbound calls

When you need to read or write Jira data:

```python
from octosync_integrations.jira import JiraClient

async with JiraClient(base_url, user_email, api_token) as jira:
    issue = await jira.get_issue("ABC-123")
    await jira.add_comment("ABC-123", f"Job run {run_id} completed.")
```

### Required

1. **Always go through `JiraClient`.** Never call Jira directly with
   `httpx`, `requests`, or `atlassian-python-api`. The client wraps
   rate-limit handling, retry, error mapping, and timeouts.
2. **Credentials from secrets.** `api_token` comes from Secrets
   Manager; the caller fetches it. The client never reads env vars
   itself.
3. **Use the context manager.** `async with JiraClient(...) as jira:`
   manages the underlying httpx client. Don't construct without
   `async with`.
4. **Catch typed errors.** `JiraAuthError`, `JiraNotFoundError`,
   `JiraRateLimitError`, `JiraTransientError`. Don't catch
   `Exception`.

### Don't

- ❌ Log full issue payloads or `fields.description` — may contain
  PII (customer data, employee info, internal URLs).
- ❌ Hardcode the base URL — pass via `JiraIntegration.base_url`.
- ❌ Iterate `search_jql` without pagination — for >50 results, page
  through with `startAt`. The current `search_jql` returns max 50;
  if you need more, extend it explicitly.
- ❌ Comment on every status transition silently — add comments with
  intent (run started, run failed, run produced output).

## Inbound webhooks

When you handle `/webhooks/jira`:

```python
from fastapi import APIRouter, Header, Request, status

from octosync_core.errors import AuthenticationError
from octosync_integrations.jira import (
    JiraWebhookEvent,
    verify_webhook_signature,
)

router = APIRouter(prefix="/webhooks", tags=["webhooks"])


@router.post("/jira", status_code=status.HTTP_202_ACCEPTED)
async def receive_jira_webhook(
    request: Request,
    x_hub_signature_256: str | None = Header(default=None, alias="X-Hub-Signature-256"),
) -> dict[str, str]:
    body = await request.body()

    if not verify_webhook_signature(
        secret=settings.jira_webhook_secret,
        body=body,
        provided_signature=x_hub_signature_256,
    ):
        raise AuthenticationError("invalid webhook signature")

    event = JiraWebhookEvent.model_validate_json(body)

    # Don't do work synchronously — enqueue and return 202 fast.
    # Jira retries if you take >10s.
    enqueue_jira_event.delay(event.model_dump())
    return {"status": "accepted"}
```

### Required

1. **Verify signature first**, before any parsing or business logic.
   Use the `verify_webhook_signature` helper — it does
   constant-time HMAC-SHA256 comparison.
2. **Read the raw body for signature verification.** `request.body()`
   gives you `bytes`. Don't use `request.json()` — it parses, and
   re-serializing to verify breaks the HMAC.
3. **Parse with `JiraWebhookEvent`** — don't trust webhook payloads.
   Pydantic's `model_validate_json(body)` validates and rejects
   malformed input.
4. **Enqueue async, respond fast.** Return 202 within ~1s. Jira
   retries aggressively on slow responses, which means duplicate
   work. The Celery task should be idempotent (see celery-task skill).
5. **Authenticate via signature, not session.** Webhook callers don't
   have a JWT — that's the whole point.

### Don't

- ❌ Skip signature verification "for testing" — use a test secret
  and verify in tests too.
- ❌ Process the event inline — always enqueue.
- ❌ Return 4xx/5xx for events you don't care about — return 202
  ("accepted") and ignore them. Otherwise Jira retries.
- ❌ Log the raw payload — it includes assignee email, summary, etc.
  Log only `webhookEvent` and `issue.key`.
