# Runbook: Jira webhook failures

- Date: 2026-05-07
- Last incident: TODO (link postmortem after first real incident)

## Symptom

One or more of:
- Jira webhooks not creating new `JobRun` rows.
- 4xx/5xx spike on `POST /webhooks/jira` in CloudWatch.
- Users report "Jira ticket update isn't triggering anything".

## Quick triage

1. Confirm the API is up:
   `curl https://api.<domain>/healthz`
2. Confirm the route is registered: search latest deploy logs for
   `POST /webhooks/jira` route registration line.
3. Check CloudWatch metric `octosync/api/webhook_jira_4xx` and `_5xx`
   for the last 30 min.
4. Check Jira's webhook delivery dashboard:
   `<jira_base>/plugins/servlet/webhooks` — does Jira show recent
   delivery failures (4xx, 5xx, timeout)?

If all clean here, escalate to platform.

## Likely causes (in order of frequency)

### 1. Webhook secret rotated but not propagated

Jira sends `X-Hub-Signature-256` computed with `JIRA_WEBHOOK_SECRET`.
If the secret in Jira and the secret in AWS Secrets Manager don't
match, every request returns 401.

**Confirm:**
- Pick a recent failing delivery from Jira's dashboard.
- Check API logs for `invalid webhook signature` lines around the same time.

**Remediate:**
- Compare the value in Secrets Manager (`JIRA_WEBHOOK_SECRET`) to
  the value configured in Jira's webhook settings.
- Rotate to a fresh secret in both places at the same time.
- Force a new ECS task deployment so the API picks up the new value.

### 2. Slow handler causes Jira to time out and retry

Jira retries aggressively if the handler takes >10s. That can produce
duplicate runs.

**Confirm:**
- API p99 latency for `POST /webhooks/jira` > 5s in CloudWatch.
- `JobRun` rows with the same `jira_issue_key` created within seconds.

**Remediate:**
- The handler should always enqueue and return 202 within ~1s.
- If it's blocking on something (DB, SecretsManager call), profile
  and move the slow work into the Celery task.
- If duplicates exist: rely on the task's idempotency check to
  swallow them. If that's broken, that's a separate incident.

### 3. ALB / CloudFront returning 5xx to Jira

Jira's webhook source IP isn't whitelisted, or CloudFront is rate-
limiting it as a single client.

**Confirm:**
- ALB access logs show 5xx for the route from Atlassian IP ranges.
- CloudFront `WAF` rules contain a rate-limit rule that matches.

**Remediate:**
- Add Atlassian's webhook IP ranges to a WAF allowlist.
- Bump rate-limit threshold for the webhook path.

### 4. Route returning 4xx for events we don't care about

If we're returning 422 or 400 for unknown event types, Jira retries.

**Confirm:**
- Code returns non-2xx for events outside the expected set.

**Remediate:**
- Return 202 ("accepted, ignored") for any event we don't act on.
  Reserve 4xx for malformed payloads only.

## Long-term fix

- ADR proposal: deduplicate at the queue layer using
  `(issue_key, webhookEvent, timestamp_minute)` as an idempotency key
  so duplicate Jira retries can never produce duplicate runs even if
  the task's idempotency check has a bug.
- Add a CloudWatch composite alarm on `5xx_rate > 1%` AND
  `webhook_signature_failures > 0` to page faster.

## Escalation

- Slack: `#octosync-oncall`
- PagerDuty: octosync-platform schedule
- Jira contact (if Atlassian-side): TODO
