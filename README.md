# Autosave for Claude Code

Session continuity for Claude Code. Saves session state so the next session picks up exactly where you left off.

**What it does:**
- `/autosave` — run before ending a session. Writes structured context to `.claude/AUTOSAVE.md` (latest state) and `.claude/PROGRESS.md` (append-only history)
- **Stop hook** — every 30 min of active work, spawns a background agent to autosave without interrupting you
- **SessionEnd hook** — safety net that captures minimal git state if you close without running `/autosave`
- **SessionStart hook** — greets you with a briefing from the previous session

## Setup

### 1. Install

```bash
git clone <this-repo>
cd autosave
./install.sh
```

This creates symlinks into `~/.claude/`:
- `~/.claude/scripts/handoff-autosave.sh`
- `~/.claude/scripts/session-end-handoff.sh`
- `~/.claude/skills/autosave/SKILL.md`

### 2. Configure hooks

Add these to your `~/.claude/settings.json` inside the `"hooks"` object:

```json
"Stop": [{
  "matcher": "",
  "hooks": [{
    "type": "command",
    "command": "~/.claude/scripts/handoff-autosave.sh"
  }]
}],
"SessionStart": [{
  "matcher": "",
  "hooks": [{
    "type": "command",
    "command": "if [ -f \"$CLAUDE_PROJECT_DIR/.claude/AUTOSAVE.md\" ]; then echo '=== SESSION AUTOSAVE ==='; cat \"$CLAUDE_PROJECT_DIR/.claude/AUTOSAVE.md\"; echo; echo '=== ACTION REQUIRED: Greet the user with the Briefing section above as your opening message. If no Briefing section exists, summarize the state in 2-3 sentences + numbered next steps. ==='; fi"
  }]
}],
"SessionEnd": [{
  "matcher": "",
  "hooks": [{
    "type": "command",
    "command": "~/.claude/scripts/session-end-handoff.sh",
    "async": true
  }]
}]
```

If you don't have a `"hooks"` key yet, wrap the above in `"hooks": { ... }`.

### 3. Add to your CLAUDE.md

Add this to your `~/.claude/CLAUDE.md` (create it if it doesn't exist):

```markdown
## Session Continuity
Before ending any session — before any farewell, wrap-up, or "let me know if you need anything" — run `/autosave`. This writes `AUTOSAVE.md` (latest session briefing) and appends to `PROGRESS.md` (full history). A `SessionEnd` hook auto-captures minimal git state as a safety net if `/autosave` wasn't run, but the skill produces much richer context. No session should end without an autosave.

**Autosave:** A Stop hook checks every response whether `AUTOSAVE.md` is >30 min stale with active changes. The script touches `AUTOSAVE.md` immediately to reset the 30-minute window and prevent duplicate triggers. When triggered:
1. **Check for existing handoff agent** — if one was already spawned this session, skip (never launch duplicates).
2. Spawn ONE **background subagent** — summarize key session context (work done, decisions, current state) in the subagent prompt so it can write meaningful files without conversation access.
3. **Never run /autosave in the main conversation** for autosave — it interrupts the user's flow.
```

This tells Claude *how* to use the autosave system. Without it, the hooks fire but Claude won't know what to do with them.

## How it works

Each project gets two files in `.claude/`:

| File | Purpose | Behavior |
|------|---------|----------|
| `AUTOSAVE.md` | Latest session snapshot | Overwritten each run |
| `PROGRESS.md` | Full session history | Append-only |

**Manual save:** Run `/autosave` before ending a session. Claude reads the conversation history, git state, and writes rich context.

**Auto save:** The Stop hook checks after every Claude response. If `AUTOSAVE.md` is >30 min stale and there are uncommitted changes or recent commits, it injects a message telling Claude to spawn a background agent to autosave.

**Safety net:** If you close the session without autosaving, the SessionEnd hook captures minimal git state (branch, status, recent commits, diff stats).

**Session start:** When you start a new session in a project with an `AUTOSAVE.md`, Claude presents a briefing of where things stand and suggests next steps.

## Configuration

Override the staleness interval (default 30 min / 1800 seconds):

```bash
AUTOSAVE_INTERVAL=900 claude   # 15-minute autosave
```

## Repo structure

```
autosave/
├── install.sh                    # Symlink installer
├── scripts/
│   ├── handoff-autosave.sh       # Stop hook
│   └── session-end-handoff.sh    # SessionEnd hook
└── skill/
    └── SKILL.md                  # /autosave skill definition
```
