#!/usr/bin/env bash
# UserPromptSubmit hook: append timestamp + branch + first 80 chars of prompt
# to .claude/session.log. Useful for "what was I doing yesterday?".
#
# Reads the prompt from $CLAUDE_USER_PROMPT (stdin alternative the hook
# runtime sets); falls back to stdin for portability.

set -u

PROJECT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
LOG="${PROJECT_ROOT}/.claude/session.log"
mkdir -p "$(dirname "$LOG")"

TS="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
BRANCH="$(git -C "$PROJECT_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '-')"

# Prefer env var; fall back to stdin
PROMPT="${CLAUDE_USER_PROMPT:-}"
if [ -z "$PROMPT" ] && [ ! -t 0 ]; then
  PROMPT="$(cat)"
fi

# Truncate to 80 chars and replace newlines with spaces
SNIPPET="$(printf '%s' "$PROMPT" | tr '\n' ' ' | cut -c1-80)"

printf '%s  [%s]  %s\n' "$TS" "$BRANCH" "$SNIPPET" >> "$LOG"
exit 0
