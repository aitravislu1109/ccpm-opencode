#!/bin/bash
# What you can ask OpenCode once CCPM (local edition) is installed.
cat << 'EOF'
📚 CCPM - Project Management (OpenCode, local edition)
=====================================================

Just say these in OpenCode (Build agent):

🎯 Plan
  "I want to build <feature>"            - Write a PRD
  "turn the <name> PRD into an epic"     - Technical epic from the PRD
  "break down the <name> epic"           - Task files 001.md, 002.md, ...

🚀 Execute
  "start the <name> epic"                - Worktree + agents on all ready tasks
  "analyze task 003"                     - Split a task into parallel streams
  "start working on task 003"            - Agents on one task

📝 Record
  "update progress on task 003"          - Append a progress note
  "task 003 is done"                     - Close it, unblock the next tasks
  "found a bug in task 003"              - New bug task linked to 003
  "merge the <name> epic"                - Merge to main and archive

📊 Track (bash scripts, no AI needed)
  "show the board"     board.sh          - Kanban page: .claude/board.html
  "what's our status"  status.sh
  "standup"            standup.sh
  "what's next"        next.sh
  "what's blocked"     blocked.sh
  "what's in progress" in-progress.sh
  "list epics"         epic-list.sh
  "show the <name> epic"  epic-show.sh <name>
  "search <term>"      search.sh <term>
  "validate"           validate.sh

🗄️ Database (optional, Neon)
  neon-branch.sh create <epic> [--issue 003]   - Branch + write DATABASE_URL
  neon-branch.sh cleanup <epic> [--issue 003]  - Delete branch on merge or task close
EOF
exit 0
