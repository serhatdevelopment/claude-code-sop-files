# Claude Code config templates

Reusable Claude Code configuration tuned for full-stack Python +
TypeScript + AWS work — specifically: FastAPI + Celery + Next.js +
AWS CDK + browser automation (Octo Browser + Playwright) + Jira.

Drop the relevant pieces into a new project and adapt as needed.

> **For a one-line description of every file in this repo, see
> [`file-explanations.md`](file-explanations.md).**

---

## ⚠️ Important: filenames matter

Claude Code only auto-loads files with **specific magic names**:

| What                                  | Magic filename Claude looks for      |
|---------------------------------------|--------------------------------------|
| Project guide                         | `CLAUDE.md`                          |
| Personal local overrides              | `CLAUDE.local.md`                    |
| Subdirectory guide                    | `CLAUDE.md` (in the subdir)          |
| User-global guide                     | `~/.claude/CLAUDE.md`                |
| Skill                                 | `SKILL.md` (in a skill dir)          |
| Project settings                      | `.claude/settings.json`              |
| Project local settings                | `.claude/settings.local.json`        |
| Slash command                         | `<name>.md` in a `commands/` dir     |
| Subagent                              | `<name>.md` in an `agents/` dir      |
| Output style                          | `<name>.md` in `output-styles/`      |

In **this template repo**, the four `CLAUDE.md` files are renamed to
descriptive names so you can tell them apart at a glance. **You must
rename them back when you copy them into your real project.** Each
template file has a yellow header at the top reminding you of the
target name and path.

---

## What's here

```
.
├── claude-project-root.md            → project's CLAUDE.md
├── claude-local-overrides.md         → project's CLAUDE.local.md (gitignored)
│
├── packages/integrations/
│   └── claude-subdirectory-example.md → packages/integrations/CLAUDE.md
│
├── .claude/
│   ├── settings.json                  Project permissions, hooks, model
│   ├── settings.local.json.template   Personal-overrides template
│   ├── commands/                      10 project slash commands
│   ├── skills/                        7 project skills (each in own dir)
│   ├── agents/                        5 project subagents
│   ├── output-styles/                 3 output styles
│   └── hooks/                         5 hook scripts (POSIX, executable)
│
├── claude-user-scope-templates/      → contents go to ~/.claude/
│   ├── claude-user-global.md         → ~/.claude/CLAUDE.md
│   ├── settings.json                 → ~/.claude/settings.json
│   ├── commands/                     → ~/.claude/commands/   (2 files)
│   ├── skills/                       → ~/.claude/skills/     (2 files)
│   ├── agents/                       → ~/.claude/agents/     (1 file)
│   └── README.md                      How to install user-scope
│
├── docs/
│   ├── claude-code-setup.md          Detailed reference for every config file
│   ├── architecture.md               Example-stack system diagram
│   └── runbooks/                     3 incident playbook stubs
│
├── file-explanations.md              One-liner for every file in this repo
└── README.md                         (you are here)
```

## How to use these templates

### One-time: install user-scope files

These apply globally to every Claude Code session you run.

```bash
mkdir -p ~/.claude/commands ~/.claude/skills ~/.claude/agents

# Diff first if ~/.claude/CLAUDE.md already exists — you may have notes
diff ~/.claude/CLAUDE.md claude-user-scope-templates/claude-user-global.md 2>/dev/null

# IMPORTANT: rename claude-user-global.md → CLAUDE.md when copying
cp claude-user-scope-templates/claude-user-global.md  ~/.claude/CLAUDE.md
cp claude-user-scope-templates/settings.json          ~/.claude/settings.json
cp -R claude-user-scope-templates/commands/.          ~/.claude/commands/
cp -R claude-user-scope-templates/skills/.            ~/.claude/skills/
cp -R claude-user-scope-templates/agents/.            ~/.claude/agents/
```

### Per project: copy the project-scope files

When you start a new project, copy the project-scope files into it.
**Note the renames** — Claude Code needs the magic names.

```bash
NEW_PROJECT="/path/to/your/new/project"

# CLAUDE.md hierarchy — rename as you copy
cp claude-project-root.md     "$NEW_PROJECT/CLAUDE.md"
cp claude-local-overrides.md  "$NEW_PROJECT/CLAUDE.local.md"

# Subdirectory example — rename + place in the actual subdirectory
mkdir -p "$NEW_PROJECT/packages/integrations"   # adjust path for your project
cp packages/integrations/claude-subdirectory-example.md \
   "$NEW_PROJECT/packages/integrations/CLAUDE.md"

# Everything else — copy verbatim
cp -R .claude  "$NEW_PROJECT/"
cp -R docs     "$NEW_PROJECT/"   # optional; adapt or remove

# Hook scripts must be executable in the new project
chmod +x "$NEW_PROJECT/.claude/hooks/"*.sh
```

Then **edit** the copied `CLAUDE.md` — change the **What this project
is**, **Stack**, **Layout**, and **Don't** sections to match the actual
project. The other sections (Naming, Before declaring done, Commits)
are usually reusable as-is.

### Important: add to the new project's `.gitignore`

```gitignore
.claude/settings.local.json
CLAUDE.local.md
.claude/session.log
```

These files are **personal overrides** and should never be committed.

## What's tuned for the example stack

`CLAUDE.md`, slash commands like `/new-cdk-stack` and
`/new-integration`, skills like `octo-browser-session` and
`jira-api-call`, and the `infra-reviewer` agent assume the example
stack (Python FastAPI + Celery + Next.js + AWS CDK + Octo Browser +
Jira).

If you copy these into a different stack:
- Keep the **structural patterns** (skill file shape, agent permission
  set, hook architecture, slash command frontmatter format).
- **Replace the content** of skills/commands that reference Octo, Jira,
  CDK, etc. with equivalents for your stack.
- Most files have a `> Drop-in template note` or `> ⚠️ TEMPLATE FILE`
  header calling out what to adapt.

The user-scope files (`claude-user-scope-templates/`) are stack-agnostic
and don't need adapting.

## See also

- [`file-explanations.md`](file-explanations.md) — one-line description
  of every single file in this repo. Read it first.
- [`docs/claude-code-setup.md`](docs/claude-code-setup.md) — detailed
  reference: what each file does, when it triggers, how to extend it.
- [`docs/architecture.md`](docs/architecture.md) — system diagram for
  the example stack. Replace per project.
- [`docs/runbooks/`](docs/runbooks/) — runbook stubs in the example
  stack's pattern. Add your own real ones as incidents happen.
