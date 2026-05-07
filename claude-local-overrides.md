# Personal local overrides — NOT committed

> ## ⚠️ TEMPLATE FILE — RENAME WHEN COPYING
>
> When you copy this into your real project, you **must** rename it:
>
> | This template file          | Becomes (in your project)        |
> |-----------------------------|----------------------------------|
> | `claude-local-overrides.md` | `<your-repo>/CLAUDE.local.md`    |
>
> `CLAUDE.local.md` is the magic name Claude Code looks for. Make sure
> your project's `.gitignore` lists `CLAUDE.local.md` so it never gets
> committed — anything in it is personal-machine-only.

> Copy this file's pattern into your fresh checkout. It's gitignored, so
> anything you put here stays on your machine. Use it for things that
> diverge from the team defaults: ports, paths, accounts, personal
> shortcuts.

---

## Local services

<!-- Uncomment and edit what's true for your machine -->

<!-- - My Postgres runs on port `5433`, not 5432. -->
<!-- - My Redis runs on port `6380`. -->
<!-- - I keep Octo Browser running on `127.0.0.1:58889` (default is 58888). -->
<!-- - Local artifacts go to `~/dev/octo-profiles/artifacts`, not the
       in-repo `.local-data/artifacts`. -->

## AWS

<!-- - I use the `dev-sandbox` profile for CDK synth. -->
<!-- - My account number is `123456789012`; region is `eu-west-1`. -->

## Jira

<!-- - I test against `mycorp-sandbox.atlassian.net`. -->
<!-- - My API token lives in 1Password vault "work" item "jira-sandbox". -->

## Personal preferences

<!-- - Don't auto-run `make test` after edits. I prefer to run it
       manually when I'm at a stopping point. -->
<!-- - When generating commit messages, default to concise bodies — I
       fill in detail myself. -->
<!-- - I review CDK diffs before any synth narration. -->

## Gotchas on this machine

<!-- - Docker Desktop has 4GB allocated; the worker container OOMs if I
       run more than 2 concurrent browser jobs. -->
<!-- - Playwright browsers are at /Users/me/Library/Caches/ms-playwright. -->