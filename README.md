# Claude Code Coach

A live coach that teaches your team to get more out of Claude Code.

Three things:

1. **Primers** — short explainers on hooks, skills, subagents, loops, workflows, scheduled agents, gstack.
2. **Config audit** — reads `~/.claude/settings.json` and recommends quick wins (auto-mode, hooks, cleanup period, notifications).
3. **Prompt tips** — a non-blocking `UserPromptSubmit` hook that watches your prompts and suggests a better tool when one fits. Opt-in.

Nothing here is silent. Every config change is confirmed first.

## Install

### Option A — direct from this repo

```bash
# In Claude Code, add this repo as a marketplace and enable the plugin:
/plugin marketplace add howardgil/claude-code-coach
/plugin install coach@claude-code-coach
```

Replace `howardgil/claude-code-coach` with whatever org/repo you publish under.

### Option B — local clone for development

```bash
git clone https://github.com/howardgil/claude-code-coach ~/Desktop/Projects/claude-code-coach
/plugin marketplace add ~/Desktop/Projects/claude-code-coach
/plugin install coach@claude-code-coach
```

## First run

The plugin's `SessionStart` hook will mention itself once after install. Run:

```
/coach
```

You'll get the intro, a primer offer, the config audit, and a chance to turn on prompt tips. Takes about 5 minutes.

## Commands

- `/coach` — the main menu (primers, audit, tip toggle).
- `/coach-primer [topic]` — jump straight to a primer. Topics: `hooks`, `skills`, `commands`, `subagents`, `loops`, `workflows`, `schedule`, `tasks`, `auto-mode`, `gstack`, `coach hooks`.
- `/coach-audit` — re-run the config audit.
- `/coach-tip on|off|status` — toggle the in-flight prompt linter.

## Prompt tips — what gets suggested

When tips are on, the linter scans each non-slash prompt and may inject a hint. Each hint fires at most once per session. Examples of patterns it catches:

| Pattern in your prompt           | Hint                          |
|----------------------------------|-------------------------------|
| "every 5 minutes…"               | `/loop` or `/schedule`        |
| "review the diff"                | `/code-review`                |
| "does this work / verify"        | `/verify`                     |
| "why isn't this / debug this"    | `/investigate`                |
| "ship it / deploy to prod"       | `/ship` / `/land-and-deploy`  |
| "test the app"                   | `/qa`                         |
| "make it look better"            | `/design-review`              |
| "brainstorm / what should we"    | `/office-hours`               |
| "find all places that…"          | `Explore` subagent            |
| "audit the whole codebase"       | Workflow                      |
| "save context / I'm leaving"     | `/context-save`               |
| "research X"                     | `/deep-research`              |

The lint is fully opt-in (`/coach-tip on`) and you can toggle it off any time. It never blocks your prompt — it just adds context the model can choose to surface.

## What the audit checks

- `permissions.defaultMode` — auto-mode setting
- `cleanupPeriodDays` — transcript retention
- `effortLevel` — Claude's thinking budget
- Notification channel
- User-level hooks (typecheck-on-edit, test-on-stop)
- Whether `gstack` is installed
- Per-machine local settings
- Skill count under `~/.claude/skills/`
- Permission allow/deny lists

For each finding, you can apply the recommendation, defer, or skip.

## Project layout

```
claude-code-coach/
├── .claude-plugin/
│   └── marketplace.json    # marketplace metadata (entry point)
└── plugins/
    └── coach/
        ├── .claude-plugin/
        │   └── plugin.json
        ├── commands/
        │   ├── coach.md
        │   ├── coach-primer.md
        │   ├── coach-audit.md
        │   └── coach-tip.md
        ├── hooks/
        │   └── hooks.json
        ├── scripts/
        │   ├── on-session-start.sh
        │   ├── on-prompt-submit.sh
        │   └── config-audit.sh
        └── skills/
            └── coach-init/
                └── SKILL.md
```

## Customizing — sharing across a team

Fork this repo. Edit `plugins/coach/scripts/on-prompt-submit.sh` to add team-specific patterns (your private skill names, your conventional commands). Publish under your org. Your team installs from your marketplace instead of upstream.

The "personal vs team" reconciliation strategy:

- **Team plugin ships defaults.** Hooks compose, so team hooks + personal hooks both fire.
- **Personal overrides live in `~/.claude/`** — copy a skill or command there to override the plugin's version (last-write-wins by name).
- **`~/.claude/settings.local.json`** is the right home for per-developer tweaks (gitignored by convention).

## State files written

- `~/.claude/coach/.intro-prompted` — marker that the SessionStart intro fired (one-time)
- `~/.claude/coach/.intro-seen` — marker that the user has seen the long intro
- `~/.claude/coach/tip-enabled` — presence = lint is on
- `~/.claude/coach/seen/<session_id>/<hint_id>` — per-session dedup for hints

All under `~/.claude/coach/`. Safe to delete the directory to reset.

## License

MIT.
