#!/usr/bin/env bash
# PreToolUse on Bash matching `git push`: belt-and-suspenders gate.
# `git push` is also denied via permissions, but if it's ever explicitly
# allowed (settings.local.json), this hook still enforces a clean tree.
#
# Runs: ruff, mypy, pytest. Blocks on any failure.

set -u

CMD="${CLAUDE_TOOL_INPUT_COMMAND:-}"
if [ -z "$CMD" ] && [ -n "${CLAUDE_TOOL_INPUT:-}" ] && command -v jq >/dev/null 2>&1; then
  CMD="$(printf '%s' "$CLAUDE_TOOL_INPUT" | jq -r '.command // empty' 2>/dev/null || true)"
fi

# Only fire on `git push` (not on every Bash command)
case "$CMD" in
  "git push"*) ;;
  *) exit 0 ;;
esac

PROJECT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$PROJECT_ROOT" || exit 0

fail() {
  printf '\nBLOCKED: pre-push checks failed at: %s\n' "$1" >&2
  printf 'Fix the above and try again, or push from a terminal at your own risk.\n' >&2
  exit 2
}

if command -v uv >/dev/null 2>&1; then
  printf '[pre-push] ruff check\n' >&2
  uv run ruff check . >&2 || fail "ruff check"
  printf '[pre-push] mypy\n' >&2
  uv run mypy apps packages >&2 || fail "mypy"
  printf '[pre-push] pytest\n' >&2
  uv run pytest -q >&2 || fail "pytest"
fi

if command -v pnpm >/dev/null 2>&1 && [ -f "apps/web/package.json" ]; then
  printf '[pre-push] tsc --noEmit\n' >&2
  pnpm --filter web tsc --noEmit >&2 || fail "tsc"
  printf '[pre-push] vitest\n' >&2
  pnpm --filter web vitest run >&2 || fail "vitest"
fi

printf '[pre-push] all checks passed\n' >&2
exit 0
