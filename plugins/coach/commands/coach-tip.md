---
description: Toggle the in-flight prompt linter on or off (or check status).
argument-hint: [on|off|status]
---

The user invoked `/coach-tip $ARGUMENTS`.

The prompt linter is a `UserPromptSubmit` hook that scans each prompt the user sends. When it spots a pattern that suggests a better tool — like "every 5 minutes" → `/loop`, or "find all the places" → `Explore` subagent — it injects a one-line hint as additional context. It never blocks the prompt.

State is stored at `~/.claude/coach/tip-enabled` (file exists → on, absent → off). Default: on.

**If `$ARGUMENTS` is `on`:**

```bash
mkdir -p ~/.claude/coach && touch ~/.claude/coach/tip-enabled && echo "Prompt tips: ON"
```

Tell the user: "Prompt tips are on. I'll suggest a better tool when your prompt matches a known pattern. Hints are non-blocking. Toggle off any time with `/coach-tip off`."

**If `$ARGUMENTS` is `off`:**

```bash
rm -f ~/.claude/coach/tip-enabled && echo "Prompt tips: OFF"
```

Tell the user: "Prompt tips are off."

**If `$ARGUMENTS` is `status` or empty:**

```bash
if [ -f ~/.claude/coach/tip-enabled ]; then echo "Prompt tips: ON"; else echo "Prompt tips: OFF"; fi
```

Then summarize: current state + how to toggle.

**If `$ARGUMENTS` is anything else:** explain the three valid args.
