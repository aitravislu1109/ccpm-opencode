# Execute — Start Building with Parallel Agents

This phase covers starting an epic, analyzing tasks for parallel work streams, and launching agents to execute them. `<skill_path>` is the directory that contains this skill's `SKILL.md`. Task IDs are the three-digit file names (`003` = `.claude/epics/<epic>/003.md`).

---

## Starting an Epic (creating its worktree)

**Trigger**: "start the <name> epic", or the first time any task of an epic is started.

### Preflight
- Verify `.claude/epics/<name>/epic.md` exists and the epic has task files. If none: "❌ No tasks yet. Decompose the epic first."
- Check for uncommitted changes in the main checkout: `git status --porcelain` — block if dirty.
- If the project has no commits yet, ask the user to make a first commit; a worktree needs one.

### Process

```bash
# Default branch: main, or master in older repositories
base=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')
[ -n "$base" ] || base=$(git rev-parse --verify -q main >/dev/null && echo main || echo master)

git checkout "$base"
# Only if the repository has a remote:
git remote | grep -q . && git pull origin "$base"

git worktree add ../epic-<name> -b epic/<name>

# Optional Neon branch. Exits 0 when the Neon CLI or NEON_PROJECT_ID is missing.
# Stop if this exits non-zero.
bash <skill_path>/references/scripts/neon-branch.sh create <name>
```

If `../epic-<name>` already exists, reuse it.

Set `status: in-progress` and `updated: <now>` in `epic.md`. Then continue with **Starting a Full Epic** below, unless the user asked for a single task.

---

## Task Analysis

**Trigger**: User wants to understand how to parallelize work on a task before starting.

### Preflight
- Find the task file `.claude/epics/*/<ID>.md`. If more than one epic has that ID, ask which epic.
- If not found: "❌ No task <ID>. Run `bash <skill_path>/references/scripts/search.sh <term>` to find it."

### Process

Read the task file fully. Identify independent work streams by asking:
- Which files will be created/modified?
- Which changes can happen simultaneously without conflict?
- What are the dependencies between changes?

**Common stream patterns:**
- Database Layer: schema, migrations, models
- Service Layer: business logic, data access
- API Layer: endpoints, validation, middleware
- UI Layer: components, pages, styles
- Test Layer: unit tests, integration tests

Create `.claude/epics/<epic_name>/<ID>-analysis.md`:

```markdown
---
task: <ID>
title: <title>
analyzed: <run: date -u +"%Y-%m-%dT%H:%M:%SZ">
estimated_hours: <total>
parallelization_factor: <1.0-5.0>
---

# Parallel Work Analysis: Task <ID>

## Overview

## Parallel Streams

### Stream A: <Name>
**Scope**: 
**Files**: 
**Can Start**: immediately
**Estimated Hours**: 
**Dependencies**: none

### Stream B: <Name>
**Scope**: 
**Files**: 
**Can Start**: after Stream A
**Dependencies**: Stream A

## Coordination Points
### Shared Files
### Sequential Requirements

## Conflict Risk Assessment

## Parallelization Strategy

## Expected Timeline
- With parallel execution: <max_stream_hours>h wall time
- Without: <sum_all_hours>h
- Efficiency gain: <pct>%
```

**Output**: "✅ Analysis complete for task <ID> — N parallel streams identified. Ready to start? Say: start task <ID>"

---

## Starting a Task

**Trigger**: User wants to begin work on a specific task.

### Preflight
1. Find the task file (as above). Its `status` must be `open`; if it is `closed`, ask whether to reopen it.
2. Check its dependencies are closed: `bash <skill_path>/references/scripts/blocked.sh`. If it is blocked, say which task it waits for and stop unless the user insists.
3. Check for analysis file: `.claude/epics/<epic>/<ID>-analysis.md` — if missing, run analysis first (or do both in sequence: analyze then start).
4. Verify the epic worktree exists: `git worktree list | grep "epic-<name>"` — if not, run **Starting an Epic** first.
5. If this task writes to the database, give it a Neon child branch. No-op when Neon is not configured. Load `../epic-<name>/.env.issue-<ID>` for this agent only. Do not commit it, and do not copy it over the shared worktree `.env`.
```bash
bash <skill_path>/references/scripts/neon-branch.sh create <epic_name> --issue <ID>
```

### Process

**Step 1 — Read the analysis**, identify which streams can start immediately vs. which have dependencies.

**Step 2 — Create progress tracking:**
```bash
mkdir -p .claude/epics/<epic>/updates/<ID>
current_date=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
```

Create `.claude/epics/<epic>/updates/<ID>/progress.md` (`record.md`, `in-progress.sh` and the board read this file):
```markdown
---
task: <ID>
started: <datetime>
last_sync: <datetime>
completion: 0%
---
```

Set `status: in-progress` and `updated: <datetime>` in the task file `.claude/epics/<epic>/<ID>.md`.

Create `.claude/epics/<epic>/updates/<ID>/stream-<X>.md` for each stream:
```markdown
---
task: <ID>
stream: <stream_name>
started: <datetime>
status: in_progress
---
## Scope
## Progress
- Starting implementation
```

**Step 3 — Launch parallel agents** for each stream that can start immediately.

Use OpenCode's subagent tool (`task`) with the built-in `general` subagent, which can edit files and run commands. Launch every stream that can start now in the same response, so OpenCode can run them together. If your OpenCode version runs them one after another, that is fine: the scope, commit and worktree rules below still apply.

```yaml
subagent (OpenCode task tool):
  description: "Task <ID> Stream <X>"
  subagent_type: "general"
  prompt: |
    You are working on task <ID> in the epic worktree at: ../epic-<name>/
    
    Your stream: <stream_name>
    Your scope — files to modify: <file_patterns>
    Work to complete: <stream_description>
    
    Instructions:
    1. Read full task from: .claude/epics/<epic>/<ID>.md
    2. Read analysis from: .claude/epics/<epic>/<ID>-analysis.md
    3. Work ONLY in your assigned files
    4. Commit frequently: "Task <ID>: <specific change>"
    5. Update progress in: .claude/epics/<epic>/updates/<ID>/stream-<X>.md
    6. If you need to touch files outside your scope, note it in your progress file and wait
    7. Never use --force on git operations
    
    Complete your stream's work and mark status: completed when done.
```

The `.claude/` paths in the prompt are in the main project folder, not in the worktree: give the agent their absolute paths.

Streams with unmet dependencies are queued — launch them as their dependencies complete.

**Step 4 — Create execution status file** at `.claude/epics/<epic>/updates/<ID>/execution.md`:
```markdown
## Active Streams
- Stream A: <name> — Started <time>
- Stream B: <name> — Started <time>

## Queued
- Stream C: <name> — Waiting on Stream A

## Completed
(none yet)
```

**Output:**
```
✅ Started work on task <ID>

Launched N agents:
  Stream A: <name> ✓ Started
  Stream B: <name> ✓ Started
  Stream C: <name> ⏸ Waiting (depends on A)

Monitor: check progress in .claude/epics/<epic>/updates/<ID>/  or  "show the board"
Record progress: "update progress on task <ID>"
```

---

## Starting a Full Epic

**Trigger**: User wants to launch parallel agents across all ready tasks in an epic at once.

### Preflight
- Verify `.claude/epics/<name>/epic.md` exists.
- Verify the worktree `../epic-<name>` exists; if not, run **Starting an Epic** first.

### Process

**Step 1 — Read all task files** in `.claude/epics/<name>/` (only `<ID>.md`, not `<ID>-analysis.md`). Parse frontmatter for `status`, `depends_on`, `parallel`, `conflicts_with`.

**Step 2 — Categorize tasks:**
- Ready: status=open, every `depends_on` task is closed
- Blocked: has a `depends_on` task that is not closed
- In Progress: already has an execution file
- Complete: status=closed

**Step 3 — Analyze any ready tasks** that don't have an analysis file yet (run task analysis inline).

**Step 4 — Launch agents** for all ready tasks following the same per-task agent launch pattern above. Never run two tasks at the same time if one lists the other in `conflicts_with`, or if either has `parallel: false`. Queue the second one until the first is closed.

**Step 5 — Create/update** `.claude/epics/<name>/execution-status.md` with all active agents and queued tasks.

**Step 6 — As agents complete**, close finished tasks (`record.md`), then check which blocked or queued tasks are now free and launch those agents. `bash <skill_path>/references/scripts/next.sh` lists them.

---

## Agent Coordination Rules

When multiple agents work in the same worktree simultaneously:

- Each agent works only on files in its assigned stream scope.
- Agents commit frequently with `Task <ID>: <description>` format.
- Before modifying a shared file, check `git status <file>` and `git log -1 -- <file>` — if another agent has it modified and uncommitted, wait.
- All agents share one worktree and one branch (`epic/<name>`), so there is nothing to pull: each agent sees the others' commits immediately.
- Conflicts are never auto-resolved — agents report them and pause.
- No `--force` flags ever.

Shared files that commonly need coordination (types, config, package.json) should be handled by one designated stream; others start after that commit.
