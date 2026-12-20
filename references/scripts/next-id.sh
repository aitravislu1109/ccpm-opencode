#!/bin/bash
# Print the next free three-digit task ID in an epic (e.g. 007). Run from the project root.
#   bash <skill_path>/references/scripts/next-id.sh <epic-name>
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

epic_name="$1"
epic_dir=".claude/epics/$epic_name"
if [ -z "$epic_name" ] || [ ! -d "$epic_dir" ]; then
  echo "❌ Epic not found: $epic_name" >&2
  echo "Usage: next-id.sh <epic-name>" >&2
  exit 1
fi

max=0
for f in "$epic_dir"/*.md; do
  is_task_file "$f" || continue
  n=$((10#$(basename "$f" .md)))
  [ "$n" -gt "$max" ] && max=$n
done
printf '%03d\n' $((max + 1))
