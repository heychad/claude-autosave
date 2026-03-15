# Autosave System — Project Context

## What This Is

A session continuity system for Claude Code. When working in a project, Claude automatically saves session state so the next session can pick up exactly where things left off.

Three components:
1. **`/autosave` skill** — Run manually before ending a session. Writes rich structured context.
2. **Stop hook** (`handoff-autosave.sh`) — Fires every 30 min of active work. Spawns background subagent to autosave.
3. **SessionEnd hook** (`session-end-handoff.sh`) — Safety net. Captures minimal git state if session ends without autosave.

## Repo Structure

```
autosave/
├── install.sh                    # Idempotent installer — creates symlinks into ~/.claude/
├── scripts/
│   ├── handoff-autosave.sh       # Stop hook (exit 2 injects message into conversation)
│   └── session-end-handoff.sh    # SessionEnd hook (async, minimal git capture)
└── skill/
    └── SKILL.md                  # /autosave skill definition
```

## Installation

```bash
./install.sh
```

Creates symlinks:
- `~/.claude/scripts/handoff-autosave.sh` → `scripts/handoff-autosave.sh`
- `~/.claude/scripts/session-end-handoff.sh` → `scripts/session-end-handoff.sh`
- `~/.claude/skills/autosave/SKILL.md` → `skill/SKILL.md`

Hook configuration in `~/.claude/settings.json` must be done manually (install.sh checks and warns).

## Configuration

The staleness interval defaults to 30 minutes. Override via environment variable:

```bash
AUTOSAVE_INTERVAL=900 claude   # 15-minute autosave
```

Both scripts (`handoff-autosave.sh` and `session-end-handoff.sh`) respect this variable.

## File Conventions

Projects using autosave maintain files in `.claude/`:
- **`AUTOSAVE.md`** — Latest session snapshot. Overwritten each run. Includes a `## Briefing` section at the top for the SessionStart hook.
- **`PROGRESS.md`** — Append-only session history. Never modified.

## SessionStart Hook Behavior

The hook reads `AUTOSAVE.md` and injects it as context. Claude presents the `## Briefing` section as its opening message. If no `## Briefing` section exists (auto-captured sessions), Claude summarizes the full AUTOSAVE.md instead.

## How the Stop Hook Works

1. Reads CWD from hook input JSON
2. Checks if `.claude/AUTOSAVE.md` is stale (older than `AUTOSAVE_INTERVAL` seconds)
3. Checks for active changes (uncommitted files or recent commits)
4. If stale + active: touches AUTOSAVE.md (prevents duplicate triggers), exits with code 2
5. Exit 2 injects a message into the conversation instructing Claude to spawn a background subagent

## Key Behaviors / Gotchas

- The skill's SKILL.md is a **symlink** (`~/.claude/skills/autosave/SKILL.md` → repo `skill/SKILL.md`). Edits are live.
- Scripts are also symlinks. Changes to the repo affect the running system immediately.
- The Stop hook fires on EVERY Claude response — it must be fast. The freshness check exits early in milliseconds.
- `session-end-handoff.sh` runs async — it cannot inject conversation messages.
- Background autosave subagents have NO conversation history — all context must be passed in the spawn prompt.
- Never spawn duplicate autosave agents in the same session.
