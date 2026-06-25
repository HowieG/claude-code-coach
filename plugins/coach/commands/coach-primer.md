---
description: Short primer on a Claude Code concept (tasks, hooks, skills, loops, workflows, subagents, gstack).
argument-hint: [topic]
---

The user invoked `/coach-primer $ARGUMENTS`.

If `$ARGUMENTS` is non-empty and matches a known topic, deliver that primer directly (skip the menu).

Known topics and their primers:

**tasks** — Background work in *this* session. Fire-and-forget; you're notified when done. Use for "run the test suite while I keep coding." Created with the TaskCreate-style background tool the harness provides. Distinct from todo-style task tracking.

**auto-mode / auto-accept** — A permission mode (`acceptEdits`) that auto-approves file edits without prompting. Set globally in `~/.claude/settings.json` under `permissions.defaultMode`, or per-project in `.claude/settings.json`. Trade: faster flow vs. less visibility into what Claude touches. Pair with hooks (typecheck/test) to catch regressions.

**hooks** — Harness-enforced reflexes that fire on events (SessionStart, UserPromptSubmit, PostToolUse, Stop, Notification). Configured in `settings.json` or in a plugin's `hooks/hooks.json`. The harness runs them, not Claude — which is why they're the only way to enforce "every time X, do Y." Use for typecheck-on-edit, test-on-stop, or prompt linting.

**skills** — Reusable procedures with a `SKILL.md` file. Heavier than commands; can have sub-files, scripts, and templates. Invoked via the `Skill` tool or a slash command. Examples in your config: `/ship`, `/verify`, `/code-review`, `/office-hours`. Good when the procedure needs deterministic logic or reference material.

**commands** — Lightweight prompt templates in `.claude/commands/` or a plugin's `commands/` directory. Just a markdown file with frontmatter. No subfiles. Use for shortcuts like `/standup` (one prompt, no logic).

**subagents** — Spawn a fresh Claude context to handle a focused task. Defined in `.claude/agents/*.md`. The model calls them mid-turn to parallelize independent work (search, review) or keep big tool output out of the main context. Built-ins: `Explore`, `Plan`, `general-purpose`, `claude`. Custom ones earn their keep when they need a distinct system prompt or restricted tool set.

**loops** — Re-fire a prompt or slash command on a recurring interval. `/loop 5m /qa` re-runs `/qa` every 5 minutes. Or `/loop /foo` lets the model self-pace. State is the prompt itself; nothing persists between fires beyond what's written to disk. Good for polling, babysitting a deploy, "keep trying until X."

**workflows** — Deterministic JavaScript that orchestrates many subagents in one shot. Use when you need fan-out + verification structure (find → dedup → adversarially verify). Not for recurring work — that's what `/schedule` is for. Triggered with the keyword "workflow" or via skill/command.

**schedule / remote agents** — Cloud-side cron jobs that run without a local session. `/schedule` creates them. Good for nightly audits, periodic checks, "every Monday morning do X." Survive your laptop being asleep.

**goal mode** — Autonomous mode with a target state. `/goal <condition>` installs a session-scoped Stop hook that blocks ending the turn until the condition holds. Highest autonomy, narrowest scope per run.

**gstack** — A large skill pack (lives in `~/.claude/skills/gstack/`) that ships review, ship, qa, investigate, design, office-hours, and other procedures. Adds slash commands and a session preamble. Has its own update / telemetry / config system (`~/.claude/skills/gstack/bin/gstack-config`).

**coach hooks** — Two hooks installed by this plugin: a `SessionStart` first-run intro that routes you to `/coach`, and a `UserPromptSubmit` linter that scans your prompt for patterns suggesting a better tool (e.g., "every 5 minutes" → `/loop`). Lint is silent if no match. Toggle with `/coach-tip on|off`.

---

If `$ARGUMENTS` is empty or unrecognized, present a menu via AskUserQuestion:

> Which primer? Each is ~5 sentences.
>
> Options: tasks, auto-mode, hooks, skills, commands, subagents, loops, workflows, schedule, goal mode, gstack, coach hooks.

Pick the most relevant 4 if asking via the tool (it caps at 4); offer the rest via the "Other" path.
