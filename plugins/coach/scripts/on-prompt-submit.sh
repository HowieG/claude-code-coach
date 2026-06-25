#!/bin/bash
# Coach UserPromptSubmit hook.
# Reads the user's prompt from stdin, pattern-matches against signals that
# suggest a better tool (loop, schedule, skill, subagent, workflow), and if
# one matches, injects a one-line hint as additionalContext.
#
# Silent when no pattern matches. Never blocks the prompt.
# Rate-limited: the same hint won't fire more than once per session.

set -euo pipefail

STATE_DIR="$HOME/.claude/coach"
TIP_ENABLED="$STATE_DIR/tip-enabled"
SESSION_SEEN_DIR="$STATE_DIR/seen"

# Off by default — exit silently if not enabled.
if [ ! -f "$TIP_ENABLED" ]; then
  exit 0
fi

# Need jq to parse the input JSON.
if ! command -v jq >/dev/null 2>&1; then
  exit 0
fi

INPUT=$(cat)
PROMPT=$(printf '%s' "$INPUT" | jq -r '.prompt // empty' 2>/dev/null || true)
SESSION_ID=$(printf '%s' "$INPUT" | jq -r '.session_id // empty' 2>/dev/null || echo unknown)

# No prompt — silent exit.
if [ -z "$PROMPT" ]; then
  exit 0
fi

# Don't lint slash-command invocations — they already chose a tool.
case "$PROMPT" in
  /*) exit 0 ;;
esac

# Per-session dedup directory.
SESSION_DIR="$SESSION_SEEN_DIR/$SESSION_ID"
mkdir -p "$SESSION_DIR"

# Lowercase for matching (preserve original for display).
PROMPT_LC=$(printf '%s' "$PROMPT" | tr '[:upper:]' '[:lower:]')

# Pattern table. Each entry:
#   ID|REGEX|HINT
#
# Order matters: more specific patterns first. First match wins.
match_hint() {
  local id="$1"
  local regex="$2"
  local hint="$3"
  if printf '%s' "$PROMPT_LC" | grep -Eq "$regex"; then
    # Dedup per session.
    if [ ! -f "$SESSION_DIR/$id" ]; then
      touch "$SESSION_DIR/$id"
      printf '%s' "$hint"
      return 0
    fi
  fi
  return 1
}

HINT=""

# Recurring / polling → /loop or /schedule
HINT=$(match_hint "loop" \
  '(every [0-9]+ ?(s|sec|second|m|min|minute|h|hour)|keep (checking|polling|trying)|poll the|babysit)' \
  'Tip: this sounds recurring. Try `/loop <interval> <command>` for local polling, or `/schedule` for a cloud cron that runs without your laptop awake. (Toggle these tips off with /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "code-review" \
  '(review (the |my |this )?(diff|changes|pr|pull request|branch)|check (my|the) (diff|changes) for)' \
  'Tip: `/code-review` reviews the current diff for bugs and simplifications. Add `--fix` to apply. For deep multi-agent cloud review, `/code-review ultra`. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "verify" \
  '(does (it|this) (actually )?work|verify (the|my|this) (fix|change|feature)|sanity check (it|the))' \
  'Tip: `/verify` runs the app and observes the change to confirm it actually works (not just typechecks). (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "investigate" \
  '(why (is|isn'\''t|does|doesn'\''t)|something'\''s (wrong|broken)|i(t)?s (broken|failing|crashing)|debug (this|the))' \
  'Tip: `/investigate` does systematic root-cause debugging instead of guess-and-check fixes. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "ship" \
  '(ship (it|this)|deploy (this|it|to (prod|production))|land and deploy|make a pr|create (a |the )?pull request)' \
  'Tip: `/ship` runs tests, reviews the diff, bumps version, commits, pushes, and opens a PR — one command. `/land-and-deploy` extends it through deployment. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "qa" \
  '(qa (this|the)|test (the|my) (app|site|ui|feature)|click through (the|my))' \
  'Tip: `/qa` headlessly drives your app and fixes bugs it finds. `/qa-only` reports without fixing. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "design-review" \
  '(visual (review|audit|polish)|design (review|audit)|make (it|this) look (better|nicer|polished))' \
  'Tip: `/design-review` audits visual hierarchy, spacing, and inconsistency, then fixes. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "office-hours" \
  '(brainstorm|what should (we|i) (do|build)|thinking about|product idea|should we (build|ship|add))' \
  'Tip: `/office-hours` is a structured product/strategy conversation — useful before you commit to building. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "explore" \
  '(find all (places|files|usages|callers|references)|where is .{1,40} defined|grep (the|my) (codebase|repo) for|search (the|my) (codebase|repo))' \
  'Tip: spawn an `Explore` subagent (fast read-only search) instead of doing this inline — keeps the result excerpts out of your main context. I can do this for you. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "workflow" \
  '(audit (the|my|all|every)|comprehensive (review|audit)|fan out|across the (whole )?(codebase|repo)|all the (places|callers|files) (that|where))' \
  'Tip: this sounds like fan-out work. Consider a `Workflow` (multi-agent orchestration) — say "run a workflow" if you want that. Workflows can spawn many agents in parallel; opt-in only. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "context-save" \
  '(save (my |this |the )?context|context dump|hand off (to|the) (next|another) session|i(am|'\''m) leaving)' \
  'Tip: `/context-save` writes a structured snapshot so `/context-restore` in your next session picks up where you left off. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
HINT=$(match_hint "deep-research" \
  '(research (about|on|into)|find out everything|deep (dive|research)|comprehensive (notes|brief) on)' \
  'Tip: `/deep-research` fans out web searches, fetches sources, adversarially verifies claims, and writes a cited report. Better than one-shot WebSearch for anything you actually care about. (Toggle: /coach-tip off.)') && [ -n "$HINT" ] || \
true

# No match — silent exit.
if [ -z "${HINT:-}" ]; then
  exit 0
fi

# Emit hint as additionalContext. The model sees it and can surface it (or
# not) depending on context. Non-blocking.
jq -n --arg ctx "$HINT" '{
  hookSpecificOutput: {
    hookEventName: "UserPromptSubmit",
    additionalContext: $ctx
  }
}'
