#!/usr/bin/env bash
# SessionStart hook: print a brief project summary so I know what state I'm in.
# POSIX-portable, defensive quoting; never fails the session start.

set -u

PROJECT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$PROJECT_ROOT" || exit 0

PROJECT_NAME="$(basename "$PROJECT_ROOT")"
BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo '(no git)')"
LAST_COMMIT="$(git log -1 --pretty=format:'%h %s' 2>/dev/null || echo '(no commits)')"

printf '────────────────────────────────────────\n'
printf 'project:  %s\n' "$PROJECT_NAME"
printf 'branch:   %s\n' "$BRANCH"
printf 'last:     %s\n' "$LAST_COMMIT"

# Unmigrated alembic revisions, if alembic is configured here
if [ -f "packages/db/alembic.ini" ] && command -v uv >/dev/null 2>&1; then
  CURRENT="$(cd packages/db && uv run alembic current 2>/dev/null | tail -n 1 || true)"
  HEAD_REV="$(cd packages/db && uv run alembic heads 2>/dev/null | tail -n 1 || true)"
  if [ -n "$CURRENT" ] && [ -n "$HEAD_REV" ] && [ "$CURRENT" != "$HEAD_REV" ]; then
    printf 'alembic:  PENDING migrations — current=%s head=%s\n' "$CURRENT" "$HEAD_REV"
  fi
fi

# Uncommitted changes summary
DIRTY="$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ' || echo 0)"
if [ "${DIRTY:-0}" != "0" ]; then
  printf 'changes:  %s file(s) modified\n' "$DIRTY"
fi

printf '────────────────────────────────────────\n'
exit 0
