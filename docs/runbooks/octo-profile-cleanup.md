# Runbook: Octo profile cleanup

- Date: 2026-05-07
- Last incident: TODO

## Symptom

One or more of:
- New worker tasks fail to start with "profile already running".
- Octo Browser shows N profiles in `STARTED` state but no tasks
  active in our DB.
- Worker tasks block on `start_profile` and time out.

## Quick triage

1. Confirm: how many profiles are currently `STARTED` in Octo?
   ```
   curl -sS "http://<octo-host>:58888/api/profiles/active" \
        -H "X-Octo-Api-Token: $OCTO_TOKEN" | jq '. | length'
   ```
2. How many `RunStatus.RUNNING` rows in our DB?
   ```sql
   SELECT count(*) FROM job_runs WHERE status = 'running';
   ```
3. If (1) > (2), there's leakage — profiles started but our DB doesn't
   think a task is running.

## Likely causes (in order of frequency)

### 1. Worker process killed mid-task without cleanup

Celery workers terminated by ECS during deploy or auto-scaling
without graceful shutdown. The task's `finally` block didn't run.

**Confirm:**
- ECS service event log shows recent task replacements / draining.
- Worker logs show `SIGTERM` followed by termination, no
  `octo_stop_profile` line.

**Remediate (immediate):**
Manually stop leaked profiles via the Octo API. Identify by
cross-referencing active profiles with `RUNNING` runs:
```
diff <(curl ... /profiles/active | jq -r '.[].uuid' | sort) \
     <(psql ... -tAc "SELECT octo_profile_id FROM job_runs WHERE status='running'" | sort)
```
The lines on the left side that don't appear on the right are
leaked.

For each leaked uuid:
```
curl -X POST "http://<octo-host>:58888/api/profiles/stop" \
     -H "X-Octo-Api-Token: $OCTO_TOKEN" \
     -d '{"uuid":"<uuid>"}'
```

**Remediate (longer-term):**
- Increase ECS task graceful-stop timeout to give the task's
  `finally` block enough time to run.
- Configure Celery's `worker_proc_alive_timeout` and
  `task_acks_late=True` so a killed task is re-delivered to another
  worker.
- Add a periodic janitor task that compares active profiles vs.
  RUNNING rows and stops orphans.

### 2. Exception in finally block masking cleanup

If `octo.stop_profile(uuid)` itself raises (e.g., Octo API timeout),
the cleanup is incomplete. The skill `octo-browser-session` requires
wrapping `stop_profile` in its own try/except — verify that.

**Confirm:**
- Worker logs show `octo_stop_failed` lines.

**Remediate:**
- Find any task that doesn't follow the skill's pattern.
- Add the guarding try/except around `stop_profile`.

### 3. Octo Browser host out of memory / unresponsive

Profiles can be in `STARTED` state but the Octo daemon itself is
hung. New requests pile up.

**Confirm:**
- `curl <octo-host>:58888/api/health` times out or 5xx.
- Octo host CPU/memory at 100%.

**Remediate:**
- Restart the Octo daemon on the host.
- If recurring: either reduce concurrent profile limit per host, or
  add a second Octo host and load-balance.

## Long-term fix

- ADR proposal: track Octo profile state in our DB, not just in Octo.
  A `octo_profile_session` row with status (allocated/active/released)
  lets the janitor reconcile faster.
- Add a `stop_all_profiles` admin endpoint guarded by JWT for
  emergency cleanup without curl gymnastics.

## Escalation

- Slack: `#octosync-oncall`
- PagerDuty: octosync-platform schedule
- Octo Browser support contact: TODO
