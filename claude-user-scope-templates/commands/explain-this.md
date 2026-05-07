---
description: Explain a file, function, or selection at a senior-engineer level — what it does and why.
allowed-tools: Read, Glob, Grep, Bash(git log:*), Bash(git blame:*)
---

Explain the code currently in my IDE selection (or, if no selection,
the file I'm asking about).

## Audience

Senior engineer who is competent but new to this code. Don't insult
their intelligence by explaining what `def` means; do explain
non-obvious framework behavior, why a pattern was chosen, or what
constraints shaped the design.

## Output structure

1. **One-sentence summary**: what this code is for. Single sentence.
2. **How it works**: 3–6 bullets walking through the meaningful steps.
   Skip mechanical lines (imports, trivial assignments).
3. **Why it's like this**: the design decisions visible in the code.
   Where would a naive implementation differ? Look at:
   - Async vs sync choices
   - Generator/iterator vs collected list
   - Custom exception hierarchy vs raising the framework's
   - Caching, batching, deduplication
   - Defensive checks (what edge case is each guarding?)
   - Type narrowing patterns
4. **Where it fits**: callers and dependencies. Use `git grep` /
   `Grep` to find them, don't guess.
5. **What might surprise you**: gotchas — implicit behavior, hidden
   side effects, places where naming hides intent, framework magic.
6. **History note** (optional): if `git log` on this file reveals
   meaningful churn ("this was rewritten 3 months ago in PR #142
   because of incident X"), include it.

## What to avoid

- Don't restate the code line-by-line. Explain meaning, not syntax.
- Don't speculate ("this might do X"). If you don't know, say so.
- Don't propose changes. This is read-only commentary.
- Don't grade the code (no "this is well-written" / "this is
  fragile"). Just explain it.

If the code is trivial (obvious one-liner), say so in one sentence
and stop.
