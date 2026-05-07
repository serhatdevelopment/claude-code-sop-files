#!/usr/bin/env bash
# PostToolUse on Edit|Write — auto-format the file Claude just touched.
#
# Reads the path from $CLAUDE_TOOL_INPUT_FILE_PATH (the harness exposes
# tool-input fields as env vars) or from $CLAUDE_TOOL_INPUT (a JSON blob).
# If it can't determine the path, exits silently.
#
# Skips:
#   - files outside the project root
#   - files whose extension we don't have a formatter for
#   - hook reminders for migrations (those are handled by a separate hook)

set -u

PROJECT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$PROJECT_ROOT" || exit 0

# Resolve the file path from whichever env the harness provided
FILE_PATH="${CLAUDE_TOOL_INPUT_FILE_PATH:-}"
if [ -z "$FILE_PATH" ] && [ -n "${CLAUDE_TOOL_INPUT:-}" ] && command -v jq >/dev/null 2>&1; then
  FILE_PATH="$(printf '%s' "$CLAUDE_TOOL_INPUT" | jq -r '.file_path // empty' 2>/dev/null || true)"
fi
[ -z "$FILE_PATH" ] && exit 0
[ ! -f "$FILE_PATH" ] && exit 0

# Make sure it's inside the repo
case "$FILE_PATH" in
  "$PROJECT_ROOT"/*) ;;
  /*) exit 0 ;;
  *) FILE_PATH="$PROJECT_ROOT/$FILE_PATH" ;;
esac

# Migration-edited reminder
case "$FILE_PATH" in
  */packages/db/src/octosync_db/models/*.py)
    printf '\n[hook] models edited — remember to run: make db-revision NAME="..."\n' >&2
    ;;
esac

# Dispatch by extension
case "$FILE_PATH" in
  *.py)
    if command -v uv >/dev/null 2>&1; then
      uv run ruff format "$FILE_PATH" >/dev/null 2>&1 || true
      uv run ruff check --fix --select I "$FILE_PATH" >/dev/null 2>&1 || true
    elif command -v ruff >/dev/null 2>&1; then
      ruff format "$FILE_PATH" >/dev/null 2>&1 || true
      ruff check --fix --select I "$FILE_PATH" >/dev/null 2>&1 || true
    fi
    ;;
  *.ts|*.tsx|*.js|*.jsx|*.json|*.md|*.css|*.yml|*.yaml)
    # Use Prettier from the web workspace if available
    if command -v pnpm >/dev/null 2>&1 && [ -f "apps/web/package.json" ]; then
      pnpm --filter web exec prettier --write --log-level silent "$FILE_PATH" >/dev/null 2>&1 || true
    elif command -v prettier >/dev/null 2>&1; then
      prettier --write --log-level silent "$FILE_PATH" >/dev/null 2>&1 || true
    fi
    ;;
esac

exit 0
