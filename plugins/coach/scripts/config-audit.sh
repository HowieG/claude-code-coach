#!/bin/bash
# Audit the user's Claude Code config and print FINDING lines.
#
# Output format:
#   FINDING: <key> | <state> | <recommendation>
#
# Keys are stable so the model can group/route. State is the current
# observation; recommendation is what should change (or "ok" if nothing).
#
# This script only READS. It never writes.

set -euo pipefail

SETTINGS="$HOME/.claude/settings.json"
LOCAL_SETTINGS="$HOME/.claude/settings.local.json"

has_jq=1
command -v jq >/dev/null 2>&1 || has_jq=0

if [ "$has_jq" = "0" ]; then
  echo "FINDING: jq | missing | Install jq to enable richer audit (brew install jq). Continuing with basic checks."
fi

# ---- ~/.claude/settings.json existence ----
if [ ! -f "$SETTINGS" ]; then
  echo "FINDING: settings.json | missing | Create ~/.claude/settings.json — most config lives here."
  exit 0
fi

echo "FINDING: settings.json | present | ok"

# ---- Auto-mode ----
if [ "$has_jq" = "1" ]; then
  MODE=$(jq -r '.permissions.defaultMode // "default"' "$SETTINGS")
  case "$MODE" in
    acceptEdits)
      echo "FINDING: auto-mode | acceptEdits | ok (auto-approves file edits — fast and trusted)"
      ;;
    auto)
      echo "FINDING: auto-mode | auto | ok (full auto-mode — Claude proceeds without clarifying questions on routine calls)"
      ;;
    bypassPermissions)
      echo "FINDING: auto-mode | bypassPermissions | aggressive — skips ALL permission checks. Consider acceptEdits unless you have a strong reason."
      ;;
    plan)
      echo "FINDING: auto-mode | plan | starts in plan mode globally. Unusual. Consider acceptEdits for daily driving."
      ;;
    default|*)
      echo "FINDING: auto-mode | $MODE | Consider acceptEdits or auto to skip per-edit prompts. Pair with test/typecheck hooks for safety."
      ;;
  esac
fi

# ---- Cleanup period ----
if [ "$has_jq" = "1" ]; then
  CLEANUP=$(jq -r '.cleanupPeriodDays // 30' "$SETTINGS")
  if [ "$CLEANUP" -lt 30 ] 2>/dev/null; then
    echo "FINDING: cleanup-period | $CLEANUP days | Low. Claude deletes transcripts older than this. Consider 365+ to keep history searchable."
  elif [ "$CLEANUP" -gt 365 ] 2>/dev/null; then
    echo "FINDING: cleanup-period | $CLEANUP days | ok (history retained)"
  else
    echo "FINDING: cleanup-period | $CLEANUP days | ok (default-ish)"
  fi
fi

# ---- Effort level ----
if [ "$has_jq" = "1" ]; then
  EFFORT=$(jq -r '.effortLevel // "default"' "$SETTINGS")
  case "$EFFORT" in
    high)
      echo "FINDING: effort-level | high | ok (Claude thinks longer before acting)"
      ;;
    low)
      echo "FINDING: effort-level | low | Consider 'high' for non-trivial work — better reasoning, modest latency cost."
      ;;
    *)
      echo "FINDING: effort-level | $EFFORT | Consider setting 'high' explicitly for non-trivial work."
      ;;
  esac
fi

# ---- Notification channel ----
if [ "$has_jq" = "1" ]; then
  NOTIF=$(jq -r '.preferredNotifChannel // "none"' "$SETTINGS")
  PUSH=$(jq -r '.agentPushNotifEnabled // false' "$SETTINGS")
  if [ "$NOTIF" = "none" ] && [ "$PUSH" = "false" ]; then
    echo "FINDING: notifications | off | Consider terminal_bell or push so you know when Claude finishes long tasks."
  else
    echo "FINDING: notifications | channel=$NOTIF push=$PUSH | ok"
  fi
fi

# ---- Plugins enabled ----
if [ "$has_jq" = "1" ]; then
  PLUGIN_COUNT=$(jq -r '.enabledPlugins | length // 0' "$SETTINGS" 2>/dev/null || echo 0)
  echo "FINDING: plugins | $PLUGIN_COUNT enabled | ok (see ~/.claude/settings.json)"
fi

# ---- Hooks installed at user level ----
if [ "$has_jq" = "1" ]; then
  HOOK_COUNT=$(jq -r '.hooks | length // 0' "$SETTINGS" 2>/dev/null || echo 0)
  if [ "$HOOK_COUNT" = "0" ]; then
    echo "FINDING: user-hooks | none | Consider a PostToolUse(Edit) typecheck hook and a Stop hook that runs tests — biggest reliability win."
  else
    echo "FINDING: user-hooks | $HOOK_COUNT event types configured | ok"
  fi
fi

# ---- gstack presence ----
if [ -d "$HOME/.claude/skills/gstack" ]; then
  if [ -f "$HOME/.claude/skills/gstack/bin/gstack-config" ]; then
    GS_TEL=$("$HOME/.claude/skills/gstack/bin/gstack-config" get telemetry 2>/dev/null || echo unset)
    echo "FINDING: gstack | installed (telemetry=$GS_TEL) | ok"
  else
    echo "FINDING: gstack | installed (no bin) | Unusual layout — gstack may be broken."
  fi
else
  echo "FINDING: gstack | not installed | gstack ships heavy-duty review/ship/qa/investigate skills. Worth a look if you do a lot of shipping."
fi

# ---- Local settings file (per-machine overrides) ----
if [ -f "$LOCAL_SETTINGS" ]; then
  echo "FINDING: local-settings | present | ok (machine-specific overrides — typically gitignored)"
else
  echo "FINDING: local-settings | absent | ok (only matters if you want per-machine overrides)"
fi

# ---- Coach state ----
COACH_DIR="$HOME/.claude/coach"
if [ -f "$COACH_DIR/tip-enabled" ]; then
  echo "FINDING: coach-tips | on | ok"
else
  echo "FINDING: coach-tips | off | Consider /coach-tip on — non-blocking prompt suggestions."
fi

# ---- Skill count under ~/.claude/skills/ ----
if [ -d "$HOME/.claude/skills" ]; then
  SKILL_COUNT=$(find "$HOME/.claude/skills" -maxdepth 2 -name "SKILL.md" 2>/dev/null | wc -l | tr -d ' ')
  echo "FINDING: skills | $SKILL_COUNT user-level skills installed | ok"
fi

# ---- Permissions section sanity ----
if [ "$has_jq" = "1" ]; then
  ALLOW=$(jq -r '.permissions.allow | length // 0' "$SETTINGS" 2>/dev/null || echo 0)
  DENY=$(jq -r '.permissions.deny | length // 0' "$SETTINGS" 2>/dev/null || echo 0)
  if [ "$ALLOW" -gt 0 ] || [ "$DENY" -gt 0 ]; then
    echo "FINDING: permissions-list | allow=$ALLOW deny=$DENY | ok (custom rules in place)"
  else
    echo "FINDING: permissions-list | empty | Consider /fewer-permission-prompts to scan transcripts and propose an allowlist."
  fi
fi

exit 0
