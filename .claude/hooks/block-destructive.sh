#!/usr/bin/env bash
# PreToolUse on Bash: hard-block destructive patterns even if permissions
# would otherwise allow. Belt-and-suspenders against accidents.
#
# Exit codes:
#   0  — proceed
#   2  — block (the harness shows the message to Claude AND the user)

set -u

CMD="${CLAUDE_TOOL_INPUT_COMMAND:-}"
if [ -z "$CMD" ] && [ -n "${CLAUDE_TOOL_INPUT:-}" ] && command -v jq >/dev/null 2>&1; then
  CMD="$(printf '%s' "$CLAUDE_TOOL_INPUT" | jq -r '.command // empty' 2>/dev/null || true)"
fi
[ -z "$CMD" ] && exit 0

block() {
  printf 'BLOCKED by .claude/hooks/block-destructive.sh: %s\n' "$1" >&2
  printf 'Pattern matched: %s\n' "$2" >&2
  printf 'If you genuinely need this, run it outside Claude.\n' >&2
  exit 2
}

# rm -rf with anything dangerous
case "$CMD" in
  *"rm -rf /"*|*"rm -rf /*"|*"rm -rf ~"*|*"rm -rf $HOME"*|*"rm -rf .."*)
    block "rm -rf against root, home, or parent" "$CMD" ;;
  *"rm -rf "*|*"rm -fr "*)
    # Allow rm -rf within build/ test/ tmp / out / dist / node_modules / .venv / cdk.out
    case "$CMD" in
      *"rm -rf node_modules"*|*"rm -rf .venv"*|*"rm -rf dist"*|*"rm -rf build"*|*"rm -rf cdk.out"*|*"rm -rf .next"*|*"rm -rf tmp"*|*"rm -rf .pytest_cache"*|*"rm -rf .ruff_cache"*|*"rm -rf .mypy_cache"*) ;;
      *) block "rm -rf outside known-safe build dirs" "$CMD" ;;
    esac
    ;;
esac

# DB destructive
case "$CMD" in
  *"DROP DATABASE"*|*"drop database"*|*"DROP TABLE"*|*"drop table"*|*"TRUNCATE"*|*"truncate "*)
    block "SQL destructive statement" "$CMD" ;;
  *"alembic downgrade"*)
    block "alembic downgrade — bring schema forward instead" "$CMD" ;;
  *"dropdb"*)
    block "dropdb" "$CMD" ;;
esac

# Git destructive
case "$CMD" in
  *"git push --force"*|*"git push -f"*|*"git push --force-with-lease"*)
    block "force push — never from Claude" "$CMD" ;;
  *"git reset --hard"*)
    block "git reset --hard — review first, then run yourself" "$CMD" ;;
  *"git clean -fd"*|*"git clean -fdx"*)
    block "git clean removes untracked files irreversibly" "$CMD" ;;
  *"git branch -D "*)
    block "git branch -D forces delete an unmerged branch" "$CMD" ;;
esac

# Cloud destructive
case "$CMD" in
  *"cdk deploy"*|*"cdk destroy"*)
    block "CDK deploy/destroy — out-of-band only" "$CMD" ;;
  *"terraform apply"*|*"terraform destroy"*)
    block "terraform apply/destroy — out-of-band only" "$CMD" ;;
  *"kubectl delete"*|*"kubectl drain"*)
    block "kubectl mutation — confirm out-of-band" "$CMD" ;;
  *"aws s3 rb"*|*"aws s3 rm"*|*"aws ec2 terminate"*|*"aws rds delete"*|*"aws iam delete"*)
    block "destructive aws CLI command" "$CMD" ;;
esac

# Fork bombs and obvious malice
case "$CMD" in
  *":(){ :|:& };:"*|*":(){ :|: & };:"*)
    block "fork bomb pattern" "$CMD" ;;
  *"curl http://169.254.169.254"*)
    block "EC2 instance metadata — credential exfil pattern" "$CMD" ;;
esac

exit 0
