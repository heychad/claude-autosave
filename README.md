# Autosave for Claude Code

Session continuity — saves context between sessions, not files.

## Components

| Component | Trigger | What it does |
|-----------|---------|-------------|
| `/autosave` skill | Manual / proactive | Full context save from conversation history |
| Stop hook | Every response (30 min staleness check) | Background agent autosave if stale |
| SessionEnd hook | Session close | Minimal git state capture (safety net) |
| SessionStart hook | Session open | Inject previous session briefing |

## Install

```bash
./install.sh   # creates symlinks into ~/.claude/
```

Then add hooks to `~/.claude/settings.json` and the Session Continuity block to `~/.claude/CLAUDE.md`. See the [setup guide](docs/setup.md) when it exists, or check the repo's `.claude/CLAUDE.md` for details.

## Files per project

| File | Purpose | Behavior |
|------|---------|----------|
| `.claude/AUTOSAVE.md` | Latest session snapshot | Overwritten each run |
| `.claude/PROGRESS.md` | Full session history | Append-only |

## Configuration

```bash
AUTOSAVE_INTERVAL=900 claude   # override default 30 min
```
