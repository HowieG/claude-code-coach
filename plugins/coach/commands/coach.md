---
description: Open the Claude Code coach — primers, config audit, prompt-lint toggle.
---

The user invoked `/coach`. Treat this as a request to enter the coaching flow.

**Workflow:**

1. Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/coach-init/SKILL.md` using the Read tool.
2. Follow its instructions from the top. The skill handles introduction, primer selection, config audit, and lint setup.
3. Do not improvise — follow the skill steps in order.

If the user has run `/coach` before (the marker file `~/.claude/coach/.intro-seen` exists), skip the long introduction and offer the menu directly:

> Welcome back. What do you want to work on?
>
> A) **Primer** — short explanation of a Claude Code concept
> B) **Audit my config** — recommend setup changes
> C) **Toggle prompt tips** — enable or disable the in-flight prompt linter
> D) **Status** — what's currently configured

Then follow the path the user picks (each branches into the skill).
