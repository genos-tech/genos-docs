#!/usr/bin/env bash
# Fixture tests for the Genos plugin hooks (plugins/genos-claude-plugin/hooks). Run: bash scripts/test_plugin_hooks.sh
# Runs on macOS bash 3.2 and Linux. Needs no jq and no network.
set -uo pipefail
H="$(cd "$(dirname "$0")/.." && pwd)/plugins/genos-claude-plugin/hooks"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export TMPDIR="$T"
# Isolate from the real machine: no real ~/.claude rules and no real project files are read.
export HOME="$T/home"; unset CLAUDE_CONFIG_DIR; export CLAUDE_PROJECT_DIR="$T/proj"
mkdir -p "$HOME/.claude/rules" "$CLAUDE_PROJECT_DIR/.claude/rules"
pass=0; failn=0
ok() { pass=$((pass+1)); echo "ok   $1"; }
bad() { failn=$((failn+1)); echo "FAIL $1"; shift; for l in "$@"; do echo "     $l"; done; }
# expect_out <name> <want-substring-or-empty> <script> <stdin>: exit 0 always; output holds the substring
# (or is empty when the substring is empty).
run() { # script stdin
    printf '%s' "$2" | bash "$H/$1" 2>"$T/err"; echo $? > "$T/rc"
}
expect_out() {
    local name=$1 want=$2 out rc
    shift 2
    out=$(run "$@"); rc=$(cat "$T/rc")
    if [ "$rc" != 0 ]; then bad "$name" "exit code $rc"; return; fi
    if [ -s "$T/err" ]; then bad "$name" "stderr: $(cat "$T/err")"; return; fi
    if [ -z "$want" ]; then
        [ -z "$out" ] && ok "$name" || bad "$name" "expected no output, got: $out"
    else
        case "$out" in *"$want"*) ok "$name" ;; *) bad "$name" "expected '$want', got: $out" ;; esac
    fi
}

# hooks.json is valid JSON and names real scripts (python3 is on every CI runner; skipped when absent).
if command -v python3 > /dev/null 2>&1; then
    python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert set(d["hooks"])=={"SessionStart","PostToolUse","Stop"}' "$H/hooks.json" > "$T/hj" 2>&1 && ok "hooks.json parses" || bad "hooks.json parses" "$(cat "$T/hj")"
fi
for s in lib.sh session-start.sh post-bash.sh stop.sh; do
    [ -f "$H/$s" ] && bash -n "$H/$s" && ok "syntax $s" || bad "syntax $s"
done

# SessionStart
expect_out "session-start emits additionalContext" '"hookEventName":"SessionStart","additionalContext":"Note from the Genos plugin' session-start.sh '{"session_id":"a","source":"startup"}'
out=$(run session-start.sh '{}'); lines=$(printf '%s' "$out" | wc -l | tr -d ' ')
[ "$lines" -le 1 ] && ok "session-start is one JSON line" || bad "session-start is one JSON line" "$out"
case "$out" in *'\\'*) bad "session-start has no backslash except \\n" ;; *) ok "session-start has no stray backslash" ;; esac
n=$(printf '%s' "$out" | sed 's/\\n/\n/g' | wc -l | tr -d ' ')
[ "$n" -le 4 ] && ok "session-start is at most 4 lines" || bad "session-start is at most 4 lines" "$n"
GENOS_HOOKS=off expect_out "GENOS_HOOKS=off silences session-start" "" session-start.sh '{}'
expect_out "session-start suggests /genos:setup when no rules block" "run /genos:setup" session-start.sh '{}'
# Rules block installed in any of the five places: only the one line. Other text in the same file does not count.
printf '%s\n' '# notes' 'genos is nice' > "$HOME/.claude/CLAUDE.md"
expect_out "session-start: file without marker still suggests setup" "run /genos:setup" session-start.sh '{}'
CUR=$(sed -n 's/.*genos-rules:begin v\([0-9][0-9]*\).*/\1/p' "$H/../skills/setup/references/rules-template.md" | head -n 1)
[ -n "$CUR" ] && ok "plugin rules template has a version (v$CUR)" || bad "plugin rules template has a version"
rules_at() { # file: put a CURRENT block there, check the short line replaces the setup note, remove it
    mkdir -p "$(dirname "$2")"; printf '%s\n' "<!-- genos-rules:begin v$CUR -->" 'x' '<!-- genos-rules:end -->' > "$2"
    expect_out "session-start one line: $1" '"additionalContext":"Genos tools may be listed only by name (deferred)' session-start.sh '{}'
    out=$(run session-start.sh '{}')
    case "$out" in
        *'/genos:setup'* | *'\n'* | *'\\'*) bad "session-start after setup is one short line: $1" "$out" ;;
        *) ok "session-start after setup is one short line: $1" ;;
    esac
    GENOS_HOOKS=off expect_out "GENOS_HOOKS=off silences session-start after setup: $1" "" session-start.sh '{}'
    rm -f "$2"
}
rules_at "~/.claude/rules/genos.md" "$HOME/.claude/rules/genos.md"
rules_at "~/.claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
rules_at "./CLAUDE.md" "$CLAUDE_PROJECT_DIR/CLAUDE.md"
rules_at "./.claude/rules/genos-team.md" "$CLAUDE_PROJECT_DIR/.claude/rules/genos-team.md"
rules_at "./CLAUDE.local.md" "$CLAUDE_PROJECT_DIR/CLAUDE.local.md"
expect_out "session-start: block removed -> suggests setup again" "run /genos:setup" session-start.sh '{}'

# /genos:sync (MIP-3122): installed-current adds no sync line, installed-old says run /genos:sync, not-installed says setup.
OLDV=$((CUR-2)); f="$HOME/.claude/rules/genos.md"
printf '%s\n' "<!-- genos-rules:begin v$CUR -->" 'x' '<!-- genos-rules:end -->' > "$f"
out=$(run session-start.sh '{}')
case "$out" in *'/genos:sync'*|*'/genos:setup'*) bad "installed-current: no sync or setup line" "$out" ;; *) ok "installed-current: no sync or setup line" ;; esac
printf '%s\n' "<!-- genos-rules:begin v$OLDV (written by /genos:setup) -->" 'x' '<!-- genos-rules:end -->' > "$f"
expect_out "installed-old (v$OLDV): out-of-date line names /genos:sync" "Genos rules are out of date: tell the user once to run /genos:sync" session-start.sh '{}'
out=$(run session-start.sh '{}')
case "$out" in *'run /genos:setup'*) bad "installed-old does not suggest setup" "$out" ;; *) ok "installed-old does not suggest setup" ;; esac
n=$(printf '%s' "$out" | sed 's/\\n/\n/g' | wc -l | tr -d ' ')
[ "$n" -le 2 ] && ok "installed-old is at most 2 lines" || bad "installed-old is at most 2 lines" "$n"
printf '%s\n' '<!-- genos-rules:begin -->' 'x' '<!-- genos-rules:end -->' > "$f"
expect_out "installed, marker without a version counts as old" "run /genos:sync" session-start.sh '{}'
printf '%s\n' "<!-- genos-rules:begin v$((CUR+5)) -->" 'x' '<!-- genos-rules:end -->' > "$f"
out=$(run session-start.sh '{}')
case "$out" in *'/genos:sync'*) bad "newer block than the plugin is not flagged" "$out" ;; *) ok "newer block than the plugin is not flagged" ;; esac
printf '%s\n' "<!-- genos-rules:begin v$OLDV -->" 'x' '<!-- genos-rules:end -->' > "$f"
GENOS_HOOKS=off expect_out "GENOS_HOOKS=off silences the out-of-date line" "" session-start.sh '{}'
: > "$f"
expect_out "not-installed: still suggests /genos:setup" "run /genos:setup" session-start.sh '{}'

# PostToolUse Bash
bash_in() { printf '{"session_id":"a","tool_name":"Bash","tool_input":{"command":"%s"}}' "$1"; }
expect_out "git commit -> link suggestion" "add_task_delivery" post-bash.sh "$(bash_in 'git commit -m fix')"
expect_out "git -C dir commit -> suggestion" "this commit" post-bash.sh "$(bash_in 'git -C /x commit -am y')"
expect_out "chained cd && git commit -> suggestion" "this commit" post-bash.sh "$(bash_in 'cd /x && git add -A && git commit -m y')"
expect_out "gh pr create -> PR suggestion" "this PR" post-bash.sh "$(bash_in 'gh pr create --draft --title t')"
expect_out "git status is silent" "" post-bash.sh "$(bash_in 'git status')"
expect_out "git commit-tree is silent" "" post-bash.sh "$(bash_in 'git commit-tree abc')"
expect_out "git log is silent" "" post-bash.sh "$(bash_in 'git log --oneline')"
expect_out "empty input is silent" "" post-bash.sh ''
# MIP-2626: only the command is read, and only where it runs something: not its output, not a mention.
expect_out "output mentioning gh pr create is silent" "" post-bash.sh '{"tool_name":"Bash","tool_input":{"command":"cat notes.txt"},"tool_response":{"stdout":"we run gh pr create later"}}'
expect_out "output mentioning git commit is silent" "" post-bash.sh '{"tool_name":"Bash","tool_input":{"command":"cat notes.txt","description":"d"},"tool_response":{"stdout":"then git commit -m x\n\"command\": \"git commit\""}}'
expect_out "command quoting gh pr create is silent" "" post-bash.sh "$(bash_in 'echo \"we run gh pr create later\"')"
expect_out "grep for git commit is silent" "" post-bash.sh "$(bash_in 'grep -rn \"git commit\" .')"
expect_out "commit after an escaped quote -> suggestion" "this commit" post-bash.sh "$(bash_in 'echo \"a\" && git commit -m y')"
expect_out "commit on a second line -> suggestion" "this commit" post-bash.sh "$(bash_in 'cd /x\ngit commit -m y')"
expect_out "env prefix gh pr create -> suggestion" "this PR" post-bash.sh "$(bash_in 'GH_TOKEN=x timeout 60 gh pr create --title t')"
expect_out "gh pr create in a substitution -> suggestion" "this PR" post-bash.sh "$(bash_in 'url=$(gh pr create --fill)')"
GENOS_HOOKS=off expect_out "GENOS_HOOKS=off silences post-bash" "" post-bash.sh "$(bash_in 'git commit -m x')"

# Stop
printf '%s\n' '{"type":"user","message":{"content":"hello"}}' '{"type":"assistant","message":{"content":[{"type":"text","text":"hi"}]}}' > "$T/quiet.jsonl"
printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Bash","input":{"command":"git commit -m x"}}]}}' > "$T/commit.jsonl"
printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"mcp__plugin_genos_genos__get_task","input":{"task_id":"1"}}]}}' > "$T/genos.jsonl"
stop_in() { printf '{"session_id":"%s","transcript_path":"%s","stop_hook_active":%s}' "$1" "$2" "$3"; }
expect_out "stop: nothing happened is silent" "" stop.sh "$(stop_in q1 "$T/quiet.jsonl" false)"
expect_out "stop: commit -> reminder (systemMessage, no block)" '"systemMessage":"Genos:' stop.sh "$(stop_in c1 "$T/commit.jsonl" false)"
out=$(run stop.sh "$(stop_in c2 "$T/commit.jsonl" false)"); case "$out" in *'"decision"'*) bad "stop never blocks" "$out" ;; *) ok "stop never blocks" ;; esac
expect_out "stop: same work again is silent (once per piece of work)" "" stop.sh "$(stop_in c1 "$T/commit.jsonl" false)"
printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Bash","input":{"command":"gh pr create --title t"}}]}}' >> "$T/commit.jsonl"
expect_out "stop: new work -> reminder again" '"systemMessage"' stop.sh "$(stop_in c1 "$T/commit.jsonl" false)"
# MIP-2632: only a command that runs a commit or opens a PR counts, not a mention of one.
bash_call() { printf '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Bash","input":{"command":"%s","description":"%s"}}]}}\n' "$1" "$2"; }
{ bash_call 'grep -rn \"git commit\" .' 'find mentions'
  bash_call 'echo \"then gh pr create\"' 'print'
  bash_call 'git log --oneline' 'check before git commit and gh pr create'
  bash_call 'git commit-tree abc' 'plumbing'
  printf '%s\n' '{"type":"user","message":{"content":[{"type":"tool_result","content":"\"name\":\"Bash\",\"command\":\"git commit -m x\""}]}}'
} > "$T/mention.jsonl"
expect_out "stop: mentions of git commit / gh pr create are silent" "" stop.sh "$(stop_in n1 "$T/mention.jsonl" false)"
bash_call 'cd /x\ngit -C /x commit -am y' 'commit' > "$T/chain.jsonl"
expect_out "stop: commit on a second line -> reminder" '"systemMessage"' stop.sh "$(stop_in n2 "$T/chain.jsonl" false)"
bash_call 'url=$(gh pr create --fill)' 'open the PR' > "$T/sub.jsonl"
expect_out "stop: gh pr create in a substitution -> reminder" '"systemMessage"' stop.sh "$(stop_in n3 "$T/sub.jsonl" false)"
expect_out "stop: Genos tool use -> reminder" '"systemMessage"' stop.sh "$(stop_in g1 "$T/genos.jsonl" false)"
expect_out "stop: Genos only, second stop is silent" "" stop.sh "$(stop_in g1 "$T/genos.jsonl" false)"
expect_out "stop_hook_active true is silent (no loop)" "" stop.sh "$(stop_in c9 "$T/commit.jsonl" true)"
expect_out "stop: missing transcript is silent" "" stop.sh "$(stop_in m1 "$T/nope.jsonl" false)"
expect_out "stop: empty input is silent" "" stop.sh ''
GENOS_HOOKS=off expect_out "GENOS_HOOKS=off silences stop" "" stop.sh "$(stop_in o1 "$T/commit.jsonl" false)"

echo "passed $pass, failed $failn"
[ "$failn" -eq 0 ]
