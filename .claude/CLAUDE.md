# Autosave System

Scripts and skill for Claude Code session continuity. Symlinked into `~/.claude/`.

## Structure

```
autosave/
├── install.sh                    # Symlink creator
├── scripts/
│   ├── handoff-autosave.sh       # Stop hook (exit 2 → injects message)
│   └── session-end-handoff.sh    # SessionEnd hook (async safety net)
└── skill/
    └── SKILL.md                  # /autosave skill
```

## Key behaviors

- Stop hook runs on every Claude response — must be fast (early-exit in ms)
- Scripts use `jq` to parse hook input JSON from stdin
- SessionStart hook uses `D=$(pwd)` to find `.claude/AUTOSAVE.md` — NOT `$CLAUDE_PROJECT_DIR` (that var doesn't exist)
- Background autosave subagents have no conversation history — all context passed in spawn prompt
- `AUTOSAVE_INTERVAL` env var (default 1800s) configures staleness threshold
