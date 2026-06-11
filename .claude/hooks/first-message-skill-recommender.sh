#!/usr/bin/env bash
# UserPromptSubmit hook: on the FIRST user prompt of each session, inject a
# directive telling the model to recommend applicable skills/commands/hooks
# before doing the task. Subsequent prompts are ignored (exit 0 silently).

set -e

INPUT=$(cat)
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty' 2>/dev/null)
[[ -z "$SESSION_ID" ]] && exit 0

MARKER_DIR="/tmp/claude-recommender"
mkdir -p "$MARKER_DIR" 2>/dev/null || exit 0
MARKER="$MARKER_DIR/$SESSION_ID"

# Already fired for this session — stay silent.
[[ -f "$MARKER" ]] && exit 0
touch "$MARKER"

cat <<'DIRECTIVE'
<first_message_skill_recommendation>
This is the FIRST user prompt of this session. BEFORE executing the task:

1. Scan the available skills, slash commands, GSD/superpowers/context-mode plugins, and configured hooks for ones that directly apply to this specific request.
2. Output a short "Recommended:" block — max 3 items, one line each, format `- /skill-or-command — why it fits in <8 words`.
3. If nothing concretely applies, output `Recommended: none specifically apply` and continue.
4. Keep the entire recommendation block under 6 lines. Do NOT recommend skills that only loosely match — only concrete fits.
5. Then proceed with the task normally.

This recommendation runs ONCE per session (first prompt only). Do not repeat it on later turns.
</first_message_skill_recommendation>
DIRECTIVE
