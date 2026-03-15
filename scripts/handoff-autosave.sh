#!/bin/bash
# handoff-autosave.sh
# Stop hook: autosaves session state every 30 minutes of active work
# Only triggers when AUTOSAVE.md is stale AND there are actual changes
#
# Configuration:
#   AUTOSAVE_INTERVAL — staleness threshold in seconds (default: 1800 = 30 min)
#     Set in your shell profile or before launching Claude to override.
#     Example: AUTOSAVE_INTERVAL=900 claude  # 15-minute autosave

AUTOSAVE_INTERVAL=${AUTOSAVE_INTERVAL:-1800}

INPUT=$(cat)
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')

[ -z "$CWD" ] || [ ! -d "$CWD" ] && exit 0

AUTOSAVE="$CWD/.claude/AUTOSAVE.md"

# No AUTOSAVE.md yet — let session proceed naturally, don't force on first response
[ ! -f "$AUTOSAVE" ] && exit 0

# Check freshness
MOD=$(stat -f %m "$AUTOSAVE" 2>/dev/null || stat -c %Y "$AUTOSAVE" 2>/dev/null || echo 0)
NOW=$(date +%s)
AGE=$(( NOW - MOD ))

[ "$AGE" -lt "$AUTOSAVE_INTERVAL" ] && exit 0

# Only trigger if there's been actual work (uncommitted changes or recent commits)
if cd "$CWD" && git rev-parse --git-dir >/dev/null 2>&1; then
  CHANGES=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  RECENT=$(git log --oneline --since="30 minutes ago" 2>/dev/null | wc -l | tr -d ' ')

  if [ "$CHANGES" -gt 0 ] || [ "$RECENT" -gt 0 ]; then
    # Touch AUTOSAVE.md immediately to prevent duplicate triggers while the background agent works.
    # The agent will overwrite it with real content when it completes (~60s).
    touch "$AUTOSAVE"
    echo "Autosave: AUTOSAVE.md was over 30 minutes stale. Spawn ONE background subagent to update it — summarize the key session context (work done, decisions, current state) in the subagent prompt so it can write meaningful AUTOSAVE.md and PROGRESS.md without access to this conversation. Do NOT run /autosave in the main conversation. Do NOT spawn a duplicate if one is already running." >&2
    exit 2
  fi
fi

exit 0
