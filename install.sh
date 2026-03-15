#!/bin/bash
# install.sh
# Idempotent installer for the autosave system.
# Creates symlinks for scripts and skill into ~/.claude/
# Safe to re-run — checks existing symlinks and skips or warns.
#
# Does NOT modify ~/.claude/settings.json — hook configuration must be done manually.
# See "Hook Configuration" section below for required settings.

set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
SCRIPTS_DIR="$CLAUDE_DIR/scripts"
SKILLS_DIR="$CLAUDE_DIR/skills"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

ok()   { echo -e "${GREEN}[ok]${NC}    $1"; }
skip() { echo -e "${YELLOW}[skip]${NC}  $1"; }
warn() { echo -e "${YELLOW}[warn]${NC}  $1"; }
fail() { echo -e "${RED}[fail]${NC}  $1"; }

echo "Autosave System Installer"
echo "========================="
echo ""

# Ensure required directories exist
mkdir -p "$SCRIPTS_DIR"
mkdir -p "$SKILLS_DIR"

# ─── Helper: create or verify a symlink ───────────────────────────────────────
# Usage: link_it <source_abs_path> <target_abs_path> <label>
link_it() {
  local src="$1"
  local target="$2"
  local label="$3"

  if [ ! -e "$src" ]; then
    fail "$label: source not found at $src"
    return 1
  fi

  if [ -L "$target" ]; then
    current=$(readlink "$target")
    if [ "$current" = "$src" ]; then
      skip "$label: symlink already correct"
    else
      warn "$label: symlink exists but points to '$current' (expected '$src') — skipping. Remove manually to fix."
    fi
  elif [ -e "$target" ]; then
    warn "$label: a non-symlink file already exists at $target — skipping. Remove manually to replace with symlink."
  else
    ln -s "$src" "$target"
    ok "$label: symlink created → $src"
  fi
}

# ─── Script symlinks ──────────────────────────────────────────────────────────
echo "Scripts:"
link_it \
  "$REPO_DIR/scripts/handoff-autosave.sh" \
  "$SCRIPTS_DIR/handoff-autosave.sh" \
  "handoff-autosave.sh"

link_it \
  "$REPO_DIR/scripts/session-end-handoff.sh" \
  "$SCRIPTS_DIR/session-end-handoff.sh" \
  "session-end-handoff.sh"

# Ensure scripts are executable
chmod +x "$REPO_DIR/scripts/handoff-autosave.sh"
chmod +x "$REPO_DIR/scripts/session-end-handoff.sh"

echo ""

# ─── Skill symlink ────────────────────────────────────────────────────────────
echo "Skill:"
mkdir -p "$SKILLS_DIR/autosave"
link_it \
  "$REPO_DIR/skill/SKILL.md" \
  "$SKILLS_DIR/autosave/SKILL.md" \
  "autosave/SKILL.md"

echo ""

# ─── Hook configuration check ────────────────────────────────────────────────
SETTINGS="$CLAUDE_DIR/settings.json"
echo "Hook configuration:"

if [ ! -f "$SETTINGS" ]; then
  warn "settings.json not found at $SETTINGS"
  HOOKS_OK=false
else
  STOP_OK=false
  SESSION_END_OK=false
  SESSION_START_OK=false

  grep -q "handoff-autosave.sh" "$SETTINGS" 2>/dev/null && STOP_OK=true
  grep -q "session-end-handoff.sh" "$SETTINGS" 2>/dev/null && SESSION_END_OK=true
  grep -q "SESSION_BRIEFING\|AUTOSAVE" "$SETTINGS" 2>/dev/null && SESSION_START_OK=true

  $STOP_OK && ok "Stop hook: handoff-autosave.sh found in settings.json" \
             || warn "Stop hook: handoff-autosave.sh NOT found in settings.json"

  $SESSION_END_OK && ok "SessionEnd hook: session-end-handoff.sh found in settings.json" \
                   || warn "SessionEnd hook: session-end-handoff.sh NOT found in settings.json"

  $SESSION_START_OK && ok "SessionStart hook: autosave reference found in settings.json" \
                     || warn "SessionStart hook: no AUTOSAVE reference found in settings.json"
fi

echo ""

# ─── Hook configuration instructions ─────────────────────────────────────────
if [ "${STOP_OK:-false}" = false ] || [ "${SESSION_END_OK:-false}" = false ] || [ "${SESSION_START_OK:-false}" = false ]; then
  echo "Manual hook configuration required in ~/.claude/settings.json:"
  echo ""
  echo '  "hooks": {'
  echo '    "Stop": [{'
  echo '      "matcher": "",'
  echo '      "hooks": [{'
  echo '        "type": "command",'
  echo '        "command": "~/.claude/scripts/handoff-autosave.sh"'
  echo '      }]'
  echo '    }],'
  echo '    "SessionStart": [{'
  echo '      "matcher": "",'
  echo '      "hooks": [{'
  echo '        "type": "command",'
  echo '        "command": "if [ -f \"$CLAUDE_PROJECT_DIR/.claude/AUTOSAVE.md\" ]; then echo '"'"'=== SESSION AUTOSAVE ==='"'"'; cat \"$CLAUDE_PROJECT_DIR/.claude/AUTOSAVE.md\"; echo; echo '"'"'=== ACTION REQUIRED: Greet the user with the Briefing section above as your opening message. If no Briefing section exists, summarize the state in 2-3 sentences + numbered next steps. ==='"'"'; fi"'
  echo '      }]'
  echo '    }],'
  echo '    "SessionEnd": [{'
  echo '      "matcher": "",'
  echo '      "hooks": [{'
  echo '        "type": "command",'
  echo '        "command": "~/.claude/scripts/session-end-handoff.sh",'
  echo '        "async": true'
  echo '      }]'
  echo '    }]'
  echo '  }'
  echo ""
fi

echo "Done."
