#!/bin/bash
# install.sh — Create symlinks for autosave scripts and skill into ~/.claude/

set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$HOME/.claude/scripts"
SKILLS_DIR="$HOME/.claude/skills/autosave"

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
ok()   { echo -e "${GREEN}[ok]${NC}    $1"; }
skip() { echo -e "${YELLOW}[skip]${NC}  $1"; }
fail() { echo -e "${RED}[fail]${NC}  $1"; }

link_it() {
  local src="$1" target="$2" label="$3"
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$src" ]; then
    skip "$label"
  elif [ -e "$target" ]; then
    fail "$label: already exists (not a symlink to this repo)"
  else
    ln -s "$src" "$target"
    ok "$label"
  fi
}

mkdir -p "$SCRIPTS_DIR" "$SKILLS_DIR"

link_it "$REPO_DIR/scripts/handoff-autosave.sh"    "$SCRIPTS_DIR/handoff-autosave.sh"    "handoff-autosave.sh"
link_it "$REPO_DIR/scripts/session-end-handoff.sh" "$SCRIPTS_DIR/session-end-handoff.sh" "session-end-handoff.sh"
link_it "$REPO_DIR/skill/SKILL.md"                 "$SKILLS_DIR/SKILL.md"                "skill/SKILL.md"

chmod +x "$REPO_DIR/scripts/"*.sh

echo ""
echo "Symlinks created. You still need to configure hooks in ~/.claude/settings.json"
echo "and add the Session Continuity block to ~/.claude/CLAUDE.md — see README.md."
