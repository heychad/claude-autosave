#!/bin/bash
# session-end-handoff.sh
# SessionEnd hook: auto-captures minimal state when session ends without a proper /autosave
# This is the safety net — catches hard closes, Ctrl+C, etc.
#
# Configuration:
#   AUTOSAVE_INTERVAL — staleness threshold in seconds (default: 1800 = 30 min)
#     Must match the value used in handoff-autosave.sh for consistent behavior.

AUTOSAVE_INTERVAL=${AUTOSAVE_INTERVAL:-1800}

INPUT=$(cat)
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')

# Need a valid project directory
[ -z "$CWD" ] || [ ! -d "$CWD" ] && exit 0

AUTOSAVE="$CWD/.claude/AUTOSAVE.md"
PROGRESS="$CWD/.claude/PROGRESS.md"

# Check if autosave was done recently (within the configured interval)
if [ -f "$AUTOSAVE" ]; then
  MOD=$(stat -f %m "$AUTOSAVE" 2>/dev/null || stat -c %Y "$AUTOSAVE" 2>/dev/null || echo 0)
  NOW=$(date +%s)
  AGE=$(( NOW - MOD ))
  if [ "$AGE" -lt "$AUTOSAVE_INTERVAL" ]; then
    exit 0  # Autosave was done recently, skip safety net
  fi
fi

# Ensure .claude directory exists
mkdir -p "$CWD/.claude"

# Capture git state
TIMESTAMP=$(date '+%Y-%m-%d %H:%M')
GIT_STATUS=""
GIT_LOG=""
GIT_BRANCH=""
GIT_DIFF_STAT=""

if cd "$CWD" && git rev-parse --git-dir >/dev/null 2>&1; then
  GIT_BRANCH=$(git branch --show-current 2>/dev/null || echo "unknown")
  GIT_STATUS=$(git status --short 2>/dev/null)
  GIT_LOG=$(git log --oneline -5 2>/dev/null)
  GIT_DIFF_STAT=$(git diff --stat 2>/dev/null)
fi

# Initialize PROGRESS.md if it doesn't exist
if [ ! -f "$PROGRESS" ]; then
  PROJECT_NAME=$(basename "$CWD")
  cat > "$PROGRESS" << HEADER
# $PROJECT_NAME — Session Progress Log

Full history of work sessions for cross-session continuity.
HEADER
fi

# Append minimal entry to PROGRESS.md
cat >> "$PROGRESS" << EOF

---

## Session: $TIMESTAMP (auto-captured)

> This entry was auto-captured at session end because /autosave was not run.

### Branch
${GIT_BRANCH:-N/A}

### Recent Commits
${GIT_LOG:-No commits found}

### Uncommitted Changes
${GIT_STATUS:-None}

### Changed Files
${GIT_DIFF_STAT:-None}
EOF

# Update AUTOSAVE.md with minimal state
cat > "$AUTOSAVE" << EOF
# Session Autosave (auto-captured)

**Updated:** $TIMESTAMP
**Note:** Auto-captured at session end. Run /autosave for richer context.

## Branch
${GIT_BRANCH:-N/A}

## Recent Commits
${GIT_LOG:-No commits found}

## Uncommitted Changes
${GIT_STATUS:-None}

## Changed Files
${GIT_DIFF_STAT:-None}

## Next Steps
- Review this auto-captured state
- Previous session did not run /autosave — check git log for context
EOF

exit 0
