---
name: ccpm
description: "CCPM (local edition) - spec-driven project management with no issue tracker: PRD → Epic → task files → parallel agents → shipped code, all kept in local files and git. Use this skill for anything in the software delivery lifecycle: writing a PRD ('write a PRD for X', 'let's plan X', 'scope this out'), parsing a PRD into an epic, decomposing an epic into tasks, starting an epic or a task ('start the X epic', 'start working on task 003'), analyzing parallel work streams, recording progress, closing tasks, reporting bugs against a task, running standups ('standup'), checking status ('what's next', 'what's blocked', 'what are we working on'), showing the task board ('show the board'), or merging an epic. Use ccpm any time the user is talking about shipping a feature, managing work, or tracking progress — even if they don't say 'ccpm' or 'PRD'. Do NOT use for: debugging code, writing tests, or reviewing code with no delivery context."
---

# CCPM - Project Manager for AI coding agents (OpenCode, local edition)

A spec-driven development workflow: PRD → Epic → Task files → Parallel Agents → Shipped Code.

This is the local edition of CCPM for OpenCode. It uses no issue tracker (no GitHub, GitLab or Azure DevOps): every PRD, epic, task, progress note and status lives in Markdown files under `.claude/`, and code lives in local git. It needs only `bash` and `git`; a git remote is optional. It runs in OpenCode (installed at `.opencode/skills/ccpm/` or `.claude/skills/ccpm/`); `<skill_path>` in the references means that folder. Parallel agents are OpenCode's built-in `general` subagent, launched with the `task` tool.

A task is identified by its file name: `.claude/epics/<epic>/003.md` is task **003** of that epic. IDs are three digits, are never renamed, and are what the user means by "task 3", "task 003" or "issue 3".

## Core Philosophy

Requirements live in files, not heads. Every feature starts as a PRD, becomes a technical epic, decomposes into task files, and gets executed by parallel agents with full traceability.

## File Conventions

Before doing anything, read `references/conventions.md` for path standards, frontmatter schemas, and task ID rules. These apply to all phases.

## The Five Phases

### 1. Plan — Capture requirements
**When**: User wants to define a new feature, product requirement, or scope of work.
**Read**: `references/plan.md`
**Covers**: Writing PRDs through guided brainstorming, converting PRDs to technical epics.

### 2. Structure — Break it down
**When**: An epic exists and needs to be decomposed into concrete tasks.
**Read**: `references/structure.md`
**Covers**: Epic decomposition into numbered task files with dependencies and parallelization.

### 3. Execute — Start building
**When**: User wants to start an epic or one or more tasks with parallel agents.
**Read**: `references/execute.md`
**Covers**: Starting an epic (worktree), task analysis (parallel work streams), launching parallel agents.

### 4. Record — Progress, closing, bugs, merging
**When**: Progress needs to be written down, a task is done, a bug is found, or an epic is finished.
**Read**: `references/record.md`
**Covers**: Progress notes, closing tasks, reporting bugs as new tasks, merging and archiving an epic.

### 5. Track — Know where things stand
**When**: User asks for status, standup report, what's blocked, what's next, the board, or needs to validate state.
**Read**: `references/track.md`
**Covers**: Status, standup, search, in-progress, next priority, blocked items, task board, validation.

---

## Script-First Rule

For deterministic operations — anything that reads and reports without needing reasoning — always run the bash script directly rather than doing the work manually:

| What the user wants | Script to run |
|---|---|
| Project status | `bash references/scripts/status.sh` |
| Standup report | `bash references/scripts/standup.sh` |
| Task board (HTML) | `bash references/scripts/board.sh` |
| List all epics | `bash references/scripts/epic-list.sh` |
| Show epic details | `bash references/scripts/epic-show.sh <name>` |
| Epic status | `bash references/scripts/epic-status.sh <name>` |
| List PRDs | `bash references/scripts/prd-list.sh` |
| PRD status | `bash references/scripts/prd-status.sh` |
| Search tasks | `bash references/scripts/search.sh <query>` |
| What's in progress | `bash references/scripts/in-progress.sh` |
| What's next | `bash references/scripts/next.sh` |
| What's blocked | `bash references/scripts/blocked.sh` |
| Validate project state | `bash references/scripts/validate.sh` |
| Next free task ID in an epic | `bash references/scripts/next-id.sh <epic>` |
| Neon branch for an epic (optional) | `bash references/scripts/neon-branch.sh create <epic>` |
| Remove that Neon branch on merge | `bash references/scripts/neon-branch.sh cleanup <epic>` |

Use the LLM for work that requires reasoning: writing PRDs, analyzing parallelism, launching agents, synthesizing updates.

---

## Quick Reference

```
Plan a feature:     "I want to build X" or "create a PRD for X"
Parse to epic:      "turn the X PRD into an epic"
Decompose:          "break down the X epic into tasks"
Start an epic:      "start the X epic"
Start a task:       "start working on task 003"
Record progress:    "update progress on task 003"
Close a task:       "task 003 is done"
Check status:       "what's our status" / "standup"
Task board:         "show the board"
What's next:        "what should I work on next"
Merge epic:         "merge the X epic"
Report a bug:       "found a bug in task 003"
```
