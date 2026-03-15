---
name: autosave
description: Autosave session state into AUTOSAVE.md (latest session) and PROGRESS.md (full history) for seamless context continuity across sessions. Use this skill whenever ending a session, wrapping up work, saying goodbye, or when the user asks to save progress. Also use proactively when significant work has been completed. Autosaves session context — always run it before any farewell or session wrap-up, even if the user doesn't explicitly ask.
---

# Autosave: Session State

You are autosaving session state to ensure seamless continuity between Claude sessions. This runs fully automatically — no user interaction needed. Derive everything from the conversation history and codebase state.

Two files are maintained in the project's `.claude/` directory:
- **`AUTOSAVE.md`** — Latest session snapshot (overwritten each time). The briefing for the next session. A fresh Claude should be able to read this in 30 seconds and know exactly where to pick up.
- **`PROGRESS.md`** — Append-only history log. The full record of all sessions. Never modify or delete previous entries.

## Process

### 1. Gather context silently

Read the following without asking questions or telling the user what you're doing:

- `git log --oneline -20` for recent changes
- `git status` for uncommitted work
- `git diff --stat` for what's changed
- The current `.claude/AUTOSAVE.md` (if it exists) for previous state
- The current `.claude/PROGRESS.md` (if it exists) for history continuity
- Any `PRD.json`, task tracking files, or specs
- Project config files (`package.json`, `pyproject.toml`, etc.) if they exist

### 2. Synthesize from conversation

Review the full conversation history to extract:

- What work was done this session
- Key decisions made and their reasoning
- Problems encountered and how they were resolved
- What the user was focused on and their intent
- Anything unfinished or blocked
- Context that isn't captured in the code (verbal decisions, constraints, reasoning)

### 3. Write PROGRESS.md (append-only)

Append a new session entry. If the file doesn't exist, create it with this header:

```
# [Project Name] — Session Progress Log

Full history of work sessions for cross-session continuity.
```

Then append:

```
---

## Session: [YYYY-MM-DD HH:MM]

### Work Done
- [Concrete bullets of what was accomplished]

### Decisions Made
- [Key decisions with brief reasoning]

### Issues & Resolutions
- [Problems hit and how they were solved — skip if none]

### Current State
[1-2 sentences: what's working, what's not]

### Unfinished / Blocked
- [Anything left incomplete, with context on where it stands — skip if none]

### Next Steps
- [Ordered list of what should happen next]

### Context
[Anything not in the code — verbal decisions, constraints, user intent, reasoning behind choices — skip if none]
```

### 4. Write AUTOSAVE.md (overwrite)

Overwrite with the latest session state:

```
# [Project Name] — Session Handoff

**Updated:** [YYYY-MM-DD HH:MM]
**Session Count:** [N] (count entries in PROGRESS.md)

## Current State
[1-3 sentences: what phase the project is in, what's working, what's not]

## What Exists
[Bullet list of key directories/files — what's built, scaffolded, or empty]

## What Was Decided
[Key architectural and design decisions — stack, patterns, constraints]

## What Was Done This Session
[Bullet list of concrete work completed this session]

## What's In Progress
[Uncommitted changes, half-finished work, open branches]

## What To Do Next
[Ordered list of immediate next steps — specific enough for a fresh context to act on]

## Gotchas
[Things that will trip up a fresh session — known bugs, quirks, "don't do X because Y"]

## Key Context
[Important context not in code — user intent, constraints, reasoning, verbal decisions]
```

### 5. Add Briefing section to AUTOSAVE.md

Before the `## Current State` section in AUTOSAVE.md, insert a `## Briefing` section at the very top (after the title block). This is what the SessionStart hook presents when a fresh session begins — it must stand alone as a 5-second read.

The full AUTOSAVE.md structure should be:

```
# [Project Name] — Session Handoff

**Updated:** [YYYY-MM-DD HH:MM]
**Session Count:** [N]

## Briefing
[2-3 sentences: natural-language summary of where things stand — branch, uncommitted work, what was done last session, current state. Written in first person as Claude speaking to the user.]

**Pick up where we left off:**
1. [Most logical next step]
2. [Second next step]
3. [Third next step, if applicable]

## Current State
...rest of AUTOSAVE.md as before...
```

Rules for the briefing:
- **First person, conversational** — "You left off working on..." or "Last session we..."
- **Specific** — branch names, file counts, feature names. Not vague generalities.
- **Short** — A user should read this in 5 seconds and know exactly where things stand.
- **Actionable** — The numbered list should be things the user can say "yes, do #1" to immediately.

### 6. Confirm briefly

One line: "Autosaved. [2-3 word summary of state]."

## Background Autosave (stop hook)

The stop hook `handoff-autosave.sh` triggers when AUTOSAVE.md is >30 minutes stale with active changes. It touches AUTOSAVE.md immediately to prevent duplicate triggers, then asks the main conversation to spawn a background subagent.

**When spawning the autosave subagent, the main conversation MUST:**

1. **Summarize session context in the prompt** — the subagent has no conversation history. Include: work done, decisions made, current state, uncommitted files, next steps, and any gotchas.
2. **Never spawn duplicates** — if an autosave agent was already launched this session (check agent IDs), skip. The script touches AUTOSAVE.md to reset the 30-minute window, so duplicate triggers should be rare, but if they happen, ignore them.
3. **Never run /autosave in the main conversation** for background autosave — it interrupts the user's flow.
4. **Verify completion if re-triggered** — if the hook fires again despite the touch (edge case), check whether AUTOSAVE.md was actually updated before launching another agent.

## Rules

- **No questions.** Gather everything from the codebase and conversation history.
- **Be specific.** File paths, branch names, error messages — not generalities.
- **Be concise.** A fresh session reads AUTOSAVE.md in 30 seconds.
- **Note uncommitted work** — exactly what files are changed and why.
- **Strip empty sections** rather than leaving them blank.
- **PROGRESS.md is append-only** — never modify or delete previous entries.
- **AUTOSAVE.md is self-contained** — a fresh session shouldn't need PROGRESS.md to get started, but PROGRESS.md provides deeper history when needed.

<!-- $ARGUMENTS is a Claude Code built-in placeholder. It resolves to any text the user
     typed after the skill name when invoking it (e.g., `/autosave quick note about X`).
     When invoked with no arguments, it resolves to an empty string. Always keep this
     as the final line so user-provided context appends naturally to the skill prompt. -->
$ARGUMENTS
