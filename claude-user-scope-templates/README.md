# claude-user-scope-templates

Files in this directory belong in `~/.claude/`, not in any individual
project. They configure Claude Code globally for your user account and
apply to every session you start, unless a project-level config overrides.

## What's in here

```
claude-user-scope-templates/
├── claude-user-global.md  → ~/.claude/CLAUDE.md
├── settings.json          → ~/.claude/settings.json
├── commands/              → ~/.claude/commands/
│   ├── explain-this.md
│   └── estimate.md
├── skills/                → ~/.claude/skills/
│   ├── commit-message/
│   │   └── SKILL.md
│   └── python-test-writing/
│       └── SKILL.md
└── agents/                → ~/.claude/agents/
    └── rubber-duck.md
```

> ⚠️ **Note the rename**: `claude-user-global.md` → `CLAUDE.md`.
> Claude Code only auto-loads the file at `~/.claude/CLAUDE.md` —
> it won't pick up `claude-user-global.md`. The descriptive name is
> only for clarity inside this template repo.

## How to install

```bash
# From this repo's root:
mkdir -p ~/.claude/commands ~/.claude/skills ~/.claude/agents

# Rename happens here: claude-user-global.md → CLAUDE.md
cp claude-user-scope-templates/claude-user-global.md ~/.claude/CLAUDE.md
cp claude-user-scope-templates/settings.json         ~/.claude/settings.json
cp -R claude-user-scope-templates/commands/.         ~/.claude/commands/
cp -R claude-user-scope-templates/skills/.           ~/.claude/skills/
cp -R claude-user-scope-templates/agents/.           ~/.claude/agents/
```

> **Don't blow away an existing `~/.claude/CLAUDE.md`** without diffing
> it first — you may have personal notes there already.

```bash
# Safer: diff before overwrite
diff ~/.claude/CLAUDE.md claude-user-scope-templates/claude-user-global.md
```

## How user scope and project scope interact

- **User scope** (`~/.claude/`) — applies to every Claude Code session.
- **Project scope** (`<repo>/.claude/`) — applies inside that repo only.
- **Project-local** (`<repo>/.claude/settings.local.json`,
  `<repo>/CLAUDE.local.md`) — your personal overrides for one repo;
  gitignored.

For settings.json, project-scope merges over user-scope, and project-local
merges over project-scope. For CLAUDE.md files, all four levels are
loaded into context (user → project root → subdirectory → local).

For permissions specifically: `deny` always wins, regardless of scope.
If user scope denies `Bash(rm -rf:*)`, no project allow can re-enable it.

## What goes here vs. in a project

| Belongs in user scope                            | Belongs in project scope               |
|--------------------------------------------------|----------------------------------------|
| Personal tone preferences                        | Stack and conventions                  |
| Universal habits (verify before "done")          | Project-specific "don't do X"         |
| Slash commands you want everywhere               | Stack-specific scaffolding commands    |
| Skills tied to *how you work*                    | Skills tied to *this codebase*         |
| `rubber-duck` (independent thinking partner)     | `code-reviewer`, `test-runner`         |
| Globally-denied destructive Bash patterns        | Repo-specific allowed Bash patterns    |
