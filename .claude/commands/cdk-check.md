---
description: Run cdk synth and cdk diff against dev. Summarize changes in plain English. Read-only — never deploys.
allowed-tools: Read, Glob, Grep, Bash(cdk synth:*), Bash(cdk diff:*), Bash(cdk ls:*)
---

Show me what would happen if these CDK changes were deployed to **dev**.

Steps:

1. From `infra/cdk`, list the stacks:
   ```
   cd infra/cdk && cdk ls
   ```

2. Synthesize all dev-context stacks (no-op if anything is broken):
   ```
   cd infra/cdk && cdk synth --context environment=dev --quiet
   ```

3. Diff each dev stack against its currently-deployed state:
   ```
   cd infra/cdk && cdk diff '*-Dev' --context environment=dev
   ```

4. **Summarize** the diff in plain English. Don't dump the raw output.
   Group changes by impact:

   ```
   ### Replacements (resource will be destroyed and recreated)
   - RDS instance octosync-db (downtime ~5 min)
     → cause: storage type change from gp2 to gp3

   ### Modifications (in-place updates)
   - ECS service octosync-api: desired count 2 → 3
   - ALB listener: added rule for /webhooks/jira

   ### Additions
   - New IAM role: jira-webhook-handler
   - New CloudWatch log group: /octosync/webhooks (retention 30d)

   ### Removals
   - (none)

   ### Security observations
   - The new IAM role has `secretsmanager:GetSecretValue` on
     JIRA_WEBHOOK_SECRET only — narrow, OK.
   - No new 0.0.0.0/0 ingress rules.
   ```

5. End with a **risk summary**: low / medium / high, and one sentence
   on why.

## Hard rules

- **NEVER run `cdk deploy`.** It's denied by permissions; even if it
  weren't, deploys go through the pipeline, not Claude.
- If you find something concerning (public ingress, missing
  encryption, downtime not flagged), surface it explicitly under
  "Security observations".
- If `cdk diff` shows no changes, say so in one sentence and stop.
