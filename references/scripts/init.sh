#!/bin/bash
# Set up CCPM (local edition) in the current project. Run from the project root.
# Needs only bash and git. Installs nothing and contacts no server.

echo ""
echo " ██████╗ ██████╗██████╗ ███╗   ███╗"
echo "██╔════╝██╔════╝██╔══██╗████╗ ████║"
echo "██║     ██║     ██████╔╝██╔████╔██║"
echo "╚██████╗╚██████╗██║     ██║ ╚═╝ ██║"
echo " ╚═════╝ ╚═════╝╚═╝     ╚═╝     ╚═╝"
echo "CCPM · OpenCode · local edition"
echo "Based on https://github.com/automazeio/ccpm"
echo ""

echo "🔍 Checking dependencies..."
if command -v git &> /dev/null; then
  echo "  ✅ git $(git --version | awk '{print $3}')"
else
  echo "  ❌ git not found. CCPM needs git for epic branches and worktrees."
  exit 1
fi

echo ""
echo "📁 Creating directory structure..."
mkdir -p .claude/prds .claude/epics .claude/rules
echo "  ✅ .claude/prds, .claude/epics, .claude/rules"

echo ""
echo "🔗 Checking Git repository..."
if git rev-parse --git-dir > /dev/null 2>&1; then
  echo "  ✅ Git repository detected"
  if git rev-parse --verify -q HEAD > /dev/null; then
    echo "  ✅ Has commits (worktrees can be created)"
  else
    echo "  ⚠️ No commits yet. Make a first commit before starting an epic:"
    echo "     git add -A && git commit -m \"Initial commit\""
  fi
  if git remote | grep -q .; then
    echo "  ℹ️ Remote found: $(git remote get-url "$(git remote | head -1)"). CCPM never pushes without asking."
  else
    echo "  ℹ️ No remote. That is fine: everything stays on this machine."
  fi
else
  echo "  ⚠️ Not a git repository. Initialize with:"
  echo "     git init && git add -A && git commit -m \"Initial commit\""
fi

# Create AGENTS.md (OpenCode's project instructions) if the project has none
if [ ! -f "AGENTS.md" ] && [ ! -f "CLAUDE.md" ]; then
  echo ""
  echo "📄 Creating AGENTS.md..."
  cat > AGENTS.md << 'EOF'
# AGENTS.md

> Think carefully and implement the most concise solution that changes as little code as possible.

## Project-Specific Instructions

Add your project-specific instructions here.

## Testing

Always run tests before committing:
- `npm test` or equivalent for your stack

## Code Style

Follow existing patterns in the codebase.
EOF
  echo "  ✅ AGENTS.md created"
fi

echo ""
echo "✅ Initialization Complete!"
echo ""
echo "🎯 Next Steps:"
echo "  1. Create your first PRD: tell OpenCode \"I want to build <feature>\""
echo "  2. See the task board:   tell OpenCode \"show the board\""
echo "  3. Check status:         tell OpenCode \"what's our status\""
exit 0
