# Conventions — File Formats, Paths & Rules

Read this before doing any file operations across all phases.

---

## Directory Structure

```
.claude/
├── prds/
│   └── <feature-name>.md          # Product requirement documents
├── epics/
│   ├── <feature-name>/
│   │   ├── epic.md                # Technical epic
│   │   ├── <ID>.md                # Task files: 001.md, 002.md, ... (permanent IDs)
│   │   ├── <ID>-analysis.md       # Parallel work stream analysis
│   │   ├── execution-status.md    # Active agents tracker
│   │   └── updates/
│   │       └── <ID>/
│   │           ├── stream-A.md    # Per-agent progress
│   │           ├── progress.md    # Progress log (the task's "comments")
│   │           └── execution.md  # Execution state
│   └── archived/
│       └── <feature-name>/        # Completed epics
├── board.html                     # Generated task board (board.sh)
└── context/                       # Project context docs (separate system)
```

---

## Frontmatter Schemas

### PRD (.claude/prds/<name>.md)
```yaml
---
name: <feature-name>        # kebab-case, matches filename
description: <one-liner>    # used in lists and summaries
status: backlog | active | completed
created: <ISO 8601>         # date -u +"%Y-%m-%dT%H:%M:%SZ"
---
```

### Epic (.claude/epics/<name>/epic.md)
```yaml
---
name: <feature-name>
status: backlog | in-progress | completed
created: <ISO 8601>
updated: <ISO 8601>
progress: 0%                # recalculated when tasks close
prd: .claude/prds/<name>.md
---
```

### Task (.claude/epics/<name>/<ID>.md)
```yaml
---
name: <Task Title>
status: open | in-progress | closed
created: <ISO 8601>
updated: <ISO 8601>
depends_on: []              # task IDs this must wait for, e.g. [001, 002]
parallel: true              # can run concurrently with non-conflicting tasks
conflicts_with: []          # task IDs that touch the same files
bug_for: <ID>               # only on bug tasks: the task the bug was found in
---
```

### Progress (.claude/epics/<name>/updates/<ID>/progress.md)
```yaml
---
task: <ID>
started: <ISO 8601>
last_sync: <ISO 8601>
completion: 0%
---
```

---

## Datetime Rule

Always get real current datetime from the system — never use placeholder text:
```bash
date -u +"%Y-%m-%dT%H:%M:%SZ"
```

---

## Frontmatter Update Pattern

When updating a single frontmatter field in an existing file:
```bash
sed -i.bak "/^<field>:/c\\<field>: <value>" <file>
rm <file>.bak
```

When you need a file's body without frontmatter, use `strip_frontmatter` from `scripts/lib.sh`. Do not use `sed '1,/^---$/d; 1,/^---$/d'`: on GNU sed it deletes the whole file.

---

## Task IDs

- A task's ID is its file name without `.md`: three digits, starting at `001` in each epic.
- IDs are permanent. Never rename a task file; a new task (for example a bug) takes the next free ID: `bash <skill_path>/references/scripts/next-id.sh <epic>`.
- `depends_on` and `conflicts_with` list IDs exactly as written in file names: `[001, 003]`, not `[1, 3]`.
- IDs are per epic. If the user names a task ID that exists in more than one epic, ask which epic.
- The user may say "task 3", "task 003", "#3" or "issue 3": all mean task `003`.

## No Issue Tracker

This edition never calls GitHub, GitLab, Azure DevOps or any other server. Everything an issue tracker would hold lives in files:

| Issue tracker | This edition |
|---|---|
| Issue | Task file `.claude/epics/<epic>/<ID>.md` |
| Open / closed | `status:` in the task file |
| Comments | Entries appended to `updates/<ID>/progress.md` |
| Assignee / labels | Not used |
| Linked bug | New task with `bug_for: <ID>` |
| Web board | `bash <skill_path>/references/scripts/board.sh` → `.claude/board.html` |

Never push to a git remote unless the user asks.

---

## Git / Worktree Conventions

- One branch per epic: `epic/<name>`
- Worktrees live at `../epic-<name>/` (sibling to project root)
- Always start branches from an up-to-date default branch (`main`, or `master` in older repositories):
  ```bash
  git checkout <default-branch>   # pull first only if there is a remote
  git worktree add ../epic-<name> -b epic/<name>
  ```
- Commit format inside epics: `Task <ID>: <description>`
- Never use `--force` in any git operation
- Optional database branch, after the worktree exists: `bash references/scripts/neon-branch.sh create <name>`. On merge: `bash references/scripts/neon-branch.sh cleanup <name>`. Exits 0 with a message when the Neon CLI or `NEON_PROJECT_ID` is missing. Never commit the env file it writes.

---

## Naming Conventions

- Feature names: kebab-case, lowercase, letters/numbers/hyphens, starts with a letter
- Task files: `001.md`, `002.md`, ... (sequential, never renamed)

---

## Epic Progress Calculation

```bash
total=$(ls .claude/epics/<name>/[0-9]*.md 2>/dev/null | wc -l)
closed=$(grep -l '^status: closed' .claude/epics/<name>/[0-9]*.md 2>/dev/null | wc -l)
progress=$((closed * 100 / total))
```

Update epic frontmatter when any task closes.
