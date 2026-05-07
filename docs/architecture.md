# Architecture (example stack)

> Template note: this is the architecture for the example stack the
> CLAUDE.md is tuned to (octosync — browser automation triggered by
> Jira). When you copy these templates into a new project, **replace
> this file** with your real architecture.

## System diagram

```mermaid
flowchart LR
    Jira[Jira Cloud] -- webhook --> CF[CloudFront]
    User[End user] --> CF
    CF --> ALB[ALB]
    ALB --> API[FastAPI on ECS Fargate]
    API <--> DB[(RDS Postgres)]
    API <--> Redis[(ElastiCache Redis)]
    API -- enqueue --> Worker[Celery Worker on ECS]
    Worker <--> Redis
    Worker <--> DB
    Worker --> Octo[Octo Browser local API]
    Octo --> Sites[Target websites]
    Worker -- screenshots --> S3[(S3 artifacts)]
    Worker -- comment --> Jira
    CF --> S3
    CF --> Web[Next.js on ECS Fargate]
    Web --> ALB
```

## Request flow: Jira-triggered job

1. Jira sends a webhook to `https://api.<domain>/webhooks/jira` with
   an `X-Hub-Signature-256` header.
2. CloudFront passes through to the ALB; ALB routes to the FastAPI
   `octosync-api` ECS service.
3. The route handler reads the raw body, verifies HMAC-SHA256 against
   `JIRA_WEBHOOK_SECRET` from Secrets Manager.
4. On success, parse the payload with `JiraWebhookEvent` (Pydantic),
   create a `JobRun` row in Postgres with status `queued`, enqueue
   the Celery task with `run_id`, and return 202 within ~100ms.
5. The Celery worker picks up the task, marks the run `running`,
   allocates an Octo Browser profile via the local API, attaches
   Playwright via CDP, performs the scripted actions, captures a
   screenshot to S3, posts a comment back to Jira, and marks the run
   `succeeded`.
6. On failure: capture failure screenshot to S3, mark run `failed`
   with the error message, post a failure comment to Jira (only on
   final attempt), let Celery retry transient errors with
   exponential backoff (max 3 attempts).
7. The dashboard (Next.js) polls `/runs/{id}` while the run is
   `running`; the user sees status, logs, and screenshots in real
   time.

## Deployment topology

| Component       | Where it runs                                |
|-----------------|----------------------------------------------|
| FastAPI API     | ECS Fargate, behind ALB, behind CloudFront   |
| Celery worker   | ECS Fargate, no public ingress               |
| Postgres        | RDS Postgres 16, multi-AZ in prod, single in dev |
| Redis           | ElastiCache, single node in dev, cluster in prod |
| Next.js web     | ECS Fargate (standalone build), behind ALB, behind CloudFront |
| Static assets   | CloudFront cache layer over Next.js / S3     |
| Screenshots     | S3 with lifecycle (IA after 30d, expire after 1y) |
| Octo Browser    | NOT in AWS — runs on dedicated VMs / desktops we control |

Octo Browser intentionally lives outside AWS — it's a desktop app
with anti-fingerprinting. The worker reaches it over a private
network or VPN tunnel.

## Secrets

All secrets live in AWS Secrets Manager. Services receive the **ARN**
via env var (or task-definition `secrets`) and the SDK fetches the
value at runtime. The DB never stores secret values — only ARNs.

| Secret                  | Used by             |
|-------------------------|---------------------|
| `JIRA_TOKEN`            | api, worker         |
| `JIRA_WEBHOOK_SECRET`   | api (webhook route) |
| `OCTO_API_TOKEN`        | worker              |
| `JWT_SECRET`            | api                 |
| `DATABASE_URL` password | api, worker         |

## Observability

| Signal           | Where                                                |
|------------------|------------------------------------------------------|
| Application logs | CloudWatch Logs, structured JSON via structlog       |
| Request traces   | AWS X-Ray (sampled 10% in prod)                      |
| Metrics          | CloudWatch metrics (custom + container-default)      |
| Alarms           | CloudWatch Alarms → SNS → PagerDuty                  |
| Worker errors    | Sentry (link via Secrets Manager)                    |
| Job dashboards   | The web app itself; no separate Grafana for v1       |

## What's NOT here yet

- Multi-tenant isolation — single-tenant for v1.
- Pluggable browser providers — only Octo for v1.
- Pluggable issue trackers — only Jira for v1.
- Real RBAC — single admin role for v1.

ADRs explain the rationale for each "not yet" decision; see
`docs/adr/`.
