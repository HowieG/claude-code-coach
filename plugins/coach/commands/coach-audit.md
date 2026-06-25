---
description: Audit Claude Code config and recommend setup changes.
---

The user invoked `/coach-audit`. Run the audit and recommend changes.

**Workflow:**

1. Run the audit script and read its findings:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/config-audit.sh"
```

The script prints a series of `FINDING:` lines with format `FINDING: <key> | <state> | <recommendation>`.

2. Parse the findings. For each one, present it to the user with context. Group them:
   - **Quick wins** — single-key flips (auto-mode global, notification channel, cleanup period)
   - **Hooks worth installing** — typecheck-on-edit, test-on-stop
   - **Skills worth exploring** — gstack components they don't seem to use
   - **Already configured well** — confirm what's good

3. For each actionable recommendation, ask via AskUserQuestion whether to apply. **Never apply config changes silently.** Always confirm.

4. When applying a change:
   - For `~/.claude/settings.json`: read the file, modify in-place with the Edit tool, validate it's still valid JSON
   - For hooks: write hook files into `~/.claude/hooks/` (user-level, not in the plugin)
   - Always show the diff before writing

5. After applying, run the audit again to confirm the change took effect.

**Important:** This audit reads the user's `~/.claude/settings.json`. Do not write to it without explicit per-change confirmation. The audit is opinionated but the user has the final call.

If the audit script fails (file missing, permission denied), tell the user clearly what couldn't be read and skip that section.
