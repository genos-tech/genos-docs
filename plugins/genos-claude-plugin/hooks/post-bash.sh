#!/usr/bin/env bash
# PostToolUse on Bash: after a git commit or a gh pr create, suggest linking the work to its Genos task.
# Suggestion only: one line of context, exits 0 always, and says nothing for any other command.
. "$(dirname "$0")/lib.sh" 2>/dev/null || exit 0
genos_hooks_off && exit 0
genos_read_input

# Only the command is read (tool_input.command), never the output: a `cat` of a file that mentions
# `gh pr create` opened no PR. A quote inside another JSON string is escaped, so this matches the key only.
command=$(printf '%s' "$HOOK_INPUT" |
    grep -Eo '"command"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' | head -n 1 |
    sed 's/^"command"[[:space:]]*:[[:space:]]*"//; s/"$//')

# Where a command starts: the beginning, after ; & | ( or a new line (`\n` in the JSON text), then any
# VAR=value or wrapper words. So `echo "gh pr create"` is not a match, `cd x && git commit` is.
start='(^|[;&|(]|\\n)[[:space:]]*(([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*|then|do|else|time|sudo|env|command|timeout[[:space:]]+[0-9]+[smh]?)[[:space:]]+)*'

# `git commit`, `git -C dir commit`, `gh pr create`.
if printf '%s' "$command" | grep -Eq "${start}"'gh[[:space:]]+pr[[:space:]]+create'; then
    genos_emit_context PostToolUse "Genos: if this PR belongs to a Genos task, link it with add_task_delivery (task id plus the PR url) and put the PR link in the task comment. Skip this if no Genos tools are available."
elif printf '%s' "$command" | grep -Eq "${start}"'git[[:space:]]+(-[cC][[:space:]]+[^[:space:]]+[[:space:]]+)*commit([^-[:alnum:]_]|$)'; then
    genos_emit_context PostToolUse "Genos: if this commit belongs to a Genos task, mention its id (for example MIP-123) in the branch or PR title so the task links itself, or use add_task_delivery. Skip this if no Genos tools are available."
fi
exit 0
