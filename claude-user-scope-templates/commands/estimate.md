---
description: Produce a grounded estimate for a feature — files affected, lines of code, risks, unknowns.
allowed-tools: Read, Glob, Grep, Bash(git log:*), Bash(find:*), Bash(rg:*), Bash(wc:*)
argument-hint: <feature description>
---

Estimate the work needed to ship: `$ARGUMENTS`.

This is a grounded estimate, not a guess. **Read the code first.**

## Process

1. **Locate the relevant area** of the codebase. Use `Grep` and
   `Glob` to find files that look related. List them.

2. **Read the most relevant 3–8 files** to understand the current
   shape. Don't just glance at filenames.

3. **Count the work**:
   - New files vs modified files (give counts, with names).
   - Approximate lines of code added/changed (give a range, e.g.
     "150–250 LOC").
   - Tests required (count, where they go).
   - Migrations required (count, what tables).
   - Frontend / API / worker / infra surface affected.

4. **Identify unknowns** — places where the code's current shape
   doesn't tell you enough. Frame each as "to be confirmed":
   - "TBC: does this need to backfill historical data, or only
     apply to new rows?"
   - "TBC: should the worker handle retries inside the task or
     re-queue?"

5. **Risks** — what could blow up the estimate:
   - Unfamiliar third-party API (need to read docs)
   - Data migration with downtime implications
   - Cross-team coordination required (design review, security review)
   - Observability/alerting gap that needs filling

6. **Rough phasing** — break into 2–4 chunks roughly aligned to PRs.

## Output format

```
## Estimate: <feature>

**Surface area**
- Modified: 6 files (apps/api/routers/jobs.py, ...)
- New: 3 files
- LOC: ~200–300
- Tests: 5–8 new test functions
- Migrations: 1 (adds column to job_runs)

**Unknowns (need confirmation)**
- TBC: ...

**Risks**
- Medium: ...
- Low: ...

**Suggested phasing**
1. Schema + API endpoint (small PR, no UI)
2. Worker integration (medium, includes retry semantics)
3. UI + e2e test (small)

**Confidence**: medium. Mostly mechanical work; the worker
integration in phase 2 is where surprises are likely.
```

Do not propose code. This is planning only.
