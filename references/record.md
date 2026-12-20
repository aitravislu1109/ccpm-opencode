# Record — Progress, Closing, Bugs & Merging

This edition has no issue tracker. Everything that would be an issue comment, a closed issue or a linked bug is written into local files under `.claude/epics/<epic>/`. Those files are the record: commit them with the code so the team sees them.

`<skill_path>` is the directory that contains this skill's `SKILL.md`. Run commands from the project root.

---

## Recording Progress on a Task

**Trigger**: "update progress on task 003", "log what we did on 003", or when a stream of agents finishes a chunk of work.

### Preflight
- Find the task file `.claude/epics/*/<ID>.md`. If more than one epic has that ID, ask which epic.
- Check `.claude/epics/<epic>/updates/<ID>/progress.md` exists. If not, the task was never started: create it as in `execute.md` Step 2.

### Process

Gather updates from `.claude/epics/<epic>/updates/<ID>/` (stream-*.md, notes.md) and `git log --oneline --grep "Task <ID>:"` in the epic worktree.

Append an entry to the end of `progress.md` (never rewrite older entries):

```markdown
## 🔄 Progress Update - <date>

### ✅ Completed Work
### 🔄 In Progress
### 📝 Technical Notes
### 📊 Acceptance Criteria Status
### 🚀 Next Steps
### ⚠️ Blockers

*Progress: N% | Recorded at <timestamp>*
```

Then update the frontmatter of `progress.md`: `completion: N%` and `last_sync: <now>`, and `updated: <now>` in the task file.

---

## Closing a Task

**Trigger**: "task 003 is done", "close task 003", "mark 003 complete".

### Process

1. Find the task file `.claude/epics/<epic>/<ID>.md`.
2. Check its acceptance criteria. If any is unchecked, ask before closing.
3. Update frontmatter: `status: closed`, `updated: <now>`.
4. Append to `.claude/epics/<epic>/updates/<ID>/progress.md` (create it if missing):
```markdown
## ✅ Closed - <date>
All acceptance criteria met.
```
5. Tick the task in the `## Tasks Created` list of `epic.md`, if it is listed there:
```bash
sed -i.bak "s/^- \[ \] <ID>\.md/- [x] <ID>.md/" .claude/epics/<epic>/epic.md && rm .claude/epics/<epic>/epic.md.bak
```
6. Recalculate epic progress (see `conventions.md`) and write it to `progress:` in `epic.md`. If it is the first task closed and the epic is still `backlog`, set `status: in-progress`.
7. If this task had its own Neon branch, delete just that child. No-op when Neon is not configured:
```bash
bash <skill_path>/references/scripts/neon-branch.sh cleanup <epic> --issue <ID>
```
8. Tell the user which tasks are now unblocked: `bash <skill_path>/references/scripts/next.sh`.

---

## Reporting a Bug Against a Task

**Trigger**: "found a bug in task 003", "email validation is broken, came up while testing 003".

The bug becomes a new task in the same epic, linked to the original with `bug_for`.

### Process

**Step 1 — Read the original task** `.claude/epics/<epic>/<original_ID>.md` and its `updates/<original_ID>/progress.md` for context.

**Step 2 — Get the next free ID:**
```bash
new_id=$(bash <skill_path>/references/scripts/next-id.sh <epic>)
```

**Step 3 — Create `.claude/epics/<epic>/<new_id>.md`:**

```markdown
---
name: Bug: <short description>
status: open
created: <run: date -u +"%Y-%m-%dT%H:%M:%SZ">
updated: <same>
depends_on: []
parallel: false
conflicts_with: []
bug_for: <original_ID>
---

# Bug: <short description>

## Context
Found while working on / testing task <original_ID>: <original title>

## Description
<what's broken>

## Steps to Reproduce
<steps>

## Expected vs Actual
- Expected: 
- Actual: 

## Acceptance Criteria
- [ ] Bug is fixed
- [ ] Original task <original_ID> behaviour is unaffected

## Effort Estimate
- Size: XS/S
```

**Step 4 — Add it to the epic:** append `- [ ] <new_id>.md - Bug: <short description> (parallel: false)` to the `## Tasks Created` list in `epic.md`, and recalculate epic progress. If the epic was `completed`, set it back to `in-progress`.

**Output:**
```
✅ Bug task created: <new_id> — "Bug: <short description>"
  For: task <original_ID>
  Epic: <epic>

Start fixing it: "start working on task <new_id>"
```

---

## Merging an Epic

**Trigger**: User wants to merge a completed epic back to the main branch.

### Preflight
- Verify worktree `../epic-<name>` exists.
- Check for uncommitted changes in the worktree — block if dirty.
- Warn if any task is not `closed` (`bash <skill_path>/references/scripts/epic-status.sh <name>`).

### Process

```bash
# From worktree: run project tests if detectable
cd ../epic-<name>
# detect and run: npm test / pytest / cargo test / go test / etc.
cd -

# Default branch: main, or master in older repositories
base=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')
[ -n "$base" ] || base=$(git rev-parse --verify -q main >/dev/null && echo main || echo master)

git checkout "$base"
git merge epic/<name> --no-ff -m "Merge epic: <name>"
```

If the repository has a remote (`git remote` prints something), ask the user before pushing; do not push on your own:
```bash
git push origin "$base"
```

**After the merge:**
```bash
# Delete Neon branches for this epic (children first). No-op when Neon is not configured.
# Stop if this exits non-zero.
bash <skill_path>/references/scripts/neon-branch.sh cleanup <name>

git worktree remove ../epic-<name>
git branch -d epic/<name>

# Archive
mkdir -p .claude/epics/archived/
mv .claude/epics/<name> .claude/epics/archived/
```

Update the archived `epic.md` frontmatter: `status: completed`, `progress: 100%`, `updated: <now>`. Mark the PRD `status: completed` if every epic for it is done. Commit the `.claude/` changes.
