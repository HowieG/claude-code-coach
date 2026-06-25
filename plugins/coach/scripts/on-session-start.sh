#!/bin/bash
# Coach SessionStart hook.
# On the very first session after install, prints a one-line invitation to
# run /coach. Marker file at ~/.claude/coach/.intro-prompted ensures this only
# fires once per machine.
#
# Output goes to additionalContext (JSON to stdout) so the model sees it but
# the user doesn't get a wall of text — the model decides whether to surface
# it given current context.

set -euo pipefail

STATE_DIR="$HOME/.claude/coach"
MARKER="$STATE_DIR/.intro-prompted"

# Already prompted before — exit silently.
if [ -f "$MARKER" ]; then
  exit 0
fi

mkdir -p "$STATE_DIR"
touch "$MARKER"

# Emit additional context. The model can choose to mention this; it's not a
# hard message to the user.
cat <<'JSON'
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "Claude Code Coach plugin is installed and this is the first session since install. If the user hasn't already opted in, mention once that they can run /coach to see what it does (primers, config audit, prompt tips). Do not auto-run anything — just inform."
  }
}
JSON
