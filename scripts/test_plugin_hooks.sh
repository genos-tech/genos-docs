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
# No test ever reaches the network: a fake curl comes first on PATH. It logs each call to $T/curl.log and
# answers with $T/curl.body, or fails with the code in $T/curl.rc.
unset CLAUDE_PLUGIN_DATA CLAUDE_PLUGIN_ROOT CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC
mkdir -p "$T/bin"
cat > "$T/bin/curl" <<'FAKE'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$T/curl.log"
[ -f "$T/curl.rc" ] && exit "$(cat "$T/curl.rc")"
cat "$T/curl.body" 2>/dev/null
FAKE
chmod +x "$T/bin/curl"
export T PATH="$T/bin:$PATH"
pass=0; failn=0
ok() { pass=$((pass+1)); echo "ok   $1"; }
bad() { failn=$((failn+1)); echo "FAIL $1"; shift; for l in "$@"; do echo "     $l"; done; }
# expect_out <name> <want-substring-or-empty> <script> <stdin>: exit 0 always; output holds the substring
# (or is empty when the substring is empty).
run() { # script stdin
    # Not a pipe: a hook that is turned off exits without reading, and under load the writer's SIGPIPE
    # (141, with pipefail) would read as the hook's exit code.
    bash "$H/$1" 2>"$T/err" < <(printf '%s' "$2"); echo $? > "$T/rc"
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
    python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert set(d["hooks"])=={"SessionStart","UserPromptSubmit","PostToolUse","Stop"}' "$H/hooks.json" > "$T/hj" 2>&1 && ok "hooks.json parses" || bad "hooks.json parses" "$(cat "$T/hj")"
fi
# The after-compact read (MIP-3263): an mcp_tool hook on the plugin's own server, only the session id and source sent.
if command -v python3 > /dev/null 2>&1; then
    python3 - "$H/hooks.json" > "$T/hj2" 2>&1 <<'PY' && ok "hooks.json: after-compact mcp_tool hook" || bad "hooks.json: after-compact mcp_tool hook" "$(cat "$T/hj2")"
import json, sys
d = json.load(open(sys.argv[1]))
g = [e for e in d["hooks"]["SessionStart"] if e.get("matcher") == "compact,clear"]
assert len(g) == 1, g
h = g[0]["hooks"]
assert len(h) == 1 and h[0]["type"] == "mcp_tool", h
h = h[0]
assert h["server"] == "plugin:genos:genos" and h["tool"] == "hook_wip_tasks", h
assert h["input"] == {"session_id": "${session_id}", "source": "${source}"}, h["input"]
assert 0 < h["timeout"] <= 5, h
PY
fi
# The answers to Claude's questions (MIP-4196): with the prompt, and a note of which session asked.
# Both on the plugin's own server, 2 seconds at most, and neither sends the prompt or the comment.
if command -v python3 > /dev/null 2>&1; then
    python3 - "$H/hooks.json" > "$T/hj4" 2>&1 <<'PY' && ok "hooks.json: answers come with the prompt" || bad "hooks.json: answers come with the prompt" "$(cat "$T/hj4")"
import json, re, sys
d = json.load(open(sys.argv[1]))
[prompt] = d["hooks"]["UserPromptSubmit"]
[asked] = [e for e in d["hooks"]["PostToolUse"] if "add_comment" in e["matcher"]]
for entry, sent in ((prompt, {"session_id": "${session_id}"}),
                    (asked, {"session_id": "${session_id}", "asked": "${tool_input.question.text}"})):
    [h] = entry["hooks"]
    assert h["type"] == "mcp_tool" and h["server"] == "plugin:genos:genos", h
    assert h["tool"] == "hook_answers" and h["input"] == sent, h
    assert 0 < h["timeout"] <= 2 and "onFailure" not in h, h
m = asked["matcher"]
for name in ("mcp__plugin_genos_genos__add_comment", "mcp__claude_ai_Genos__add_comment"):
    assert re.search(m, name), name
for name in ("mcp__github__add_comment", "mcp__plugin_genos_genos__add_comment_reaction"):
    assert not re.search(m + "$", name), name
PY
fi
for s in lib.sh session-start.sh post-bash.sh post-write.sh stop.sh; do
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

# Plugin update notices (MIP-3124): a newer release, and one "what's new" line after an update.
RULES="$HOME/.claude/rules/genos.md"
printf '%s\n' "<!-- genos-rules:begin v$CUR -->" 'x' '<!-- genos-rules:end -->' > "$RULES"
P="$T/cache/genos/genos/copy"; D="$T/data" # where a copy from our own marketplace lives
plugin_at() { # version [skill...]: a throwaway plugin root with that version and those skills
    local v=$1 s; shift
    rm -rf "$P"; mkdir -p "$P/.claude-plugin" "$P/skills/setup/references"
    printf '{\n  "name": "genos",\n  "version": "%s",\n  "description": "d"\n}\n' "$v" > "$P/.claude-plugin/plugin.json"
    printf '<!-- genos-rules:begin v%s -->\n' "$CUR" > "$P/skills/setup/references/rules-template.md"
    for s in setup "$@"; do mkdir -p "$P/skills/$s"; : > "$P/skills/$s/SKILL.md"; done
}
release() { printf '{"url":"u","tag_name":"%s","name":"n","body":"b"}' "$1" > "$T/curl.body"; rm -f "$T/curl.rc"; }
fresh() { rm -rf "$D"; : > "$T/curl.log"; }
calls() { wc -l < "$T/curl.log" | tr -d ' '; }
start() { CLAUDE_PLUGIN_ROOT="$P" CLAUDE_PLUGIN_DATA="$D" run session-start.sh '{}'; }
has() { local out; out=$(start); case "$out" in *"$2"*) ok "$1" ;; *) bad "$1" "expected '$2', got: $out" ;; esac; }
lacks() { local out; out=$(start); case "$out" in *"$2"*) bad "$1" "did not expect '$2', got: $out" ;; *) ok "$1" ;; esac; }
check_calls() { [ "$(calls)" = "$2" ] && ok "$1" || bad "$1" "curl calls: $(calls), wanted $2"; }

plugin_at 0.8.13; release v0.8.14; fresh
out=$(start)
want='"systemMessage":"Genos plugin 0.8.14 is available (you have 0.8.13). Update: /plugin -> Installed -> genos -> Update now (or turn on auto-update), then run /genos:sync."'
case "$out" in *"$want"*) ok "newer release: the update line, to the user" ;; *) bad "newer release: the update line, to the user" "$out" ;; esac
case "$out" in *'"additionalContext":"Genos tools may be listed only by name'*) ok "newer release: Claude's context is still there" ;; *) bad "newer release: Claude's context is still there" "$out" ;; esac
[ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ] && ok "newer release: one JSON line" || bad "newer release: one JSON line" "$out"
if command -v python3 > /dev/null 2>&1; then
    printf '%s' "$out" | python3 -I -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null && ok "newer release: valid JSON" || bad "newer release: valid JSON" "$out"
fi
check_calls "newer release: one request" 1
call=$(cat "$T/curl.log")
case "$call" in -q\ *'--max-time 1.5'*'https://api.github.com/repos/genos-tech/genos-claude-plugin/releases/latest') ok "request: no curlrc, 1.5 s limit, the public release list" ;; *) bad "request: no curlrc, 1.5 s limit, the public release list" "$call" ;; esac
case "$call" in *Authorization*|*0.8.13*|*' -n '*|*--netrc*) bad "request carries no account or version details" "$call" ;; *) ok "request carries no account or version details" ;; esac
lacks "second start within a day: no line" "is available"
check_calls "second start within a day: no second request" 1
printf '%s\n' "$(( $(date +%s) - 86500 ))" > "$D/update-check"
has "a day later: the line again" "Genos plugin 0.8.14 is available"
check_calls "a day later: a second request" 2
plugin_at 0.8.14; release v0.8.14; fresh
lacks "same version: silent" "systemMessage"
check_calls "same version: it did ask" 1
plugin_at 0.8.15; fresh
lacks "older release than installed: silent" "systemMessage"
plugin_at 0.8.9; release v0.8.10; fresh
has "0.8.10 is newer than 0.8.9 (numbers, not text)" "Genos plugin 0.8.10 is available"
plugin_at 0.8.13; fresh; echo 28 > "$T/curl.rc"
lacks "offline or timed out: silent" "systemMessage"
lacks "offline: the next start is silent too" "systemMessage"
check_calls "offline: not retried within a day" 1
fresh; echo 22 > "$T/curl.rc"
lacks "blocked (HTTP error): silent" "systemMessage"
fresh; rm -f "$T/curl.rc"; printf '%s' '<html>blocked by proxy</html>' > "$T/curl.body"
lacks "not JSON: silent" "systemMessage"
fresh; release 'v9.0.0-rc1'
lacks "a tag that is not a plain version: silent" "systemMessage"
fresh; printf '%s' '{"tag_name":"v9.0.0\" x"}' > "$T/curl.body"
lacks "a tag with odd characters: silent" "systemMessage"
fresh; release v0.8.14
GENOS_HOOKS=off; export GENOS_HOOKS
out=$(start); [ -z "$out" ] && ok "GENOS_HOOKS=off: no line" || bad "GENOS_HOOKS=off: no line" "$out"
check_calls "GENOS_HOOKS=off: no request" 0
unset GENOS_HOOKS
[ ! -d "$D" ] && ok "GENOS_HOOKS=off: nothing written" || bad "GENOS_HOOKS=off: nothing written"
: > "$T/curl.log"
mkdir -p "$T/cache/claude-directory/genos"; cp -R "$P" "$T/cache/claude-directory/genos/copy"
fresh
out=$(CLAUDE_PLUGIN_ROOT="$T/cache/claude-directory/genos/copy" CLAUDE_PLUGIN_DATA="$D" run session-start.sh '{}')
case "$out" in *"is available"*) bad "another marketplace: no update line" "$out" ;; *) ok "another marketplace: no update line" ;; esac
check_calls "another marketplace: no request" 0
fresh
out=$(CLAUDE_PLUGIN_ROOT="$P" run session-start.sh '{}')
case "$out" in *systemMessage*) bad "no data directory: silent" "$out" ;; *) ok "no data directory: silent" ;; esac
check_calls "no data directory: no request (it could not be limited to once a day)" 0
fresh; : > "$D"
lacks "unusable data directory: silent" "systemMessage"
check_calls "unusable data directory: no request" 0
rm -f "$D"
fresh; CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1; export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC
lacks "nonessential traffic off: no line" "is available"
check_calls "nonessential traffic off: no request" 0
unset CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC
# Without /genos:setup the line still shows, next to the setup note.
rm -f "$RULES"; fresh
has "no rules block: update line still shown" "Genos plugin 0.8.14 is available"
printf '%s\n' "<!-- genos-rules:begin v$OLDV -->" 'x' '<!-- genos-rules:end -->' > "$RULES"; fresh
has "old rules block: the sync line names the plugin version" "Genos rules are out of date: tell the user once to run /genos:sync (plugin 0.8.13)."
printf '%s\n' "<!-- genos-rules:begin v$CUR -->" 'x' '<!-- genos-rules:end -->' > "$RULES"

# What's new: once, after an update.
release v0.8.1
plugin_at 0.8.13 catchup; fresh
lacks "first run: no what's-new line" "updated"
plugin_at 0.8.14 catchup sync
has "after an update: one line naming the new skill" '"systemMessage":"Genos plugin updated from 0.8.13 to 0.8.14. New: /genos:sync."'
lacks "after an update: only once" "updated"
plugin_at 0.8.15 catchup sync
has "update without new skills" '"systemMessage":"Genos plugin updated from 0.8.14 to 0.8.15."'
plugin_at 0.8.16 catchup sync aa bb
has "two new skills" "New: /genos:aa, /genos:bb."
# A session still running the older plugin (Claude Code keeps its path until reload) says nothing, and
# does not make the newer one announce itself again.
plugin_at 0.8.12 catchup; release v0.8.16; printf '%s\n' 0 > "$D/update-check"
lacks "older plugin after a newer one was seen: no what's-new line" "updated"
printf '%s\n' 0 > "$D/update-check"
lacks "older plugin after a newer one was seen: no update line for that version" "is available"
plugin_at 0.8.16 catchup sync aa bb
lacks "back on the newest: not announced twice" "updated"
fresh; plugin_at 0.8.13; start > /dev/null; plugin_at 0.8.14 sync; release v0.9.0
printf '%s\n' 0 > "$D/update-check"
has "updated and still behind: both lines" 'Genos plugin updated from 0.8.13 to 0.8.14. New: /genos:sync.\nGenos plugin 0.9.0 is available (you have 0.8.14).'
printf '%s\n' 'garbage' > "$D/seen"; printf '%s\n' 'garbage' > "$D/update-check"; release v0.8.14
lacks "damaged state files: silent" "systemMessage"
# The shipped plugin itself is readable by the hook.
fresh; release v99.0.0
rm -rf "$P"; cp -R "$H/.." "$P"
out=$(start)
case "$out" in *'Genos plugin 99.0.0 is available (you have '[0-9]*) ok "shipped plugin: its version is read" ;; *) bad "shipped plugin: its version is read" "$out" ;; esac
rm -f "$RULES"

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

# A page written to disk (MIP-3407): a page for a person speaks, source code and everything else is silent.
if command -v python3 > /dev/null 2>&1; then
    python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert [(g["matcher"], g["hooks"][0]["command"].split("/")[-1].strip("\"")) for g in d["hooks"]["PostToolUse"] if g["hooks"][0]["type"]=="command"]==[("Bash","post-bash.sh"),("Write","post-write.sh")]' "$H/hooks.json" > "$T/hj3" 2>&1 && ok "hooks.json: Bash and Write each run their script" || bad "hooks.json: Bash and Write each run their script" "$(cat "$T/hj3")"
fi
PAGE='<!DOCTYPE html>\n<html lang=\"en\"><body><button>Copy</button> \"file_path\": \"/x/y.html\"</body></html>'
put() { mkdir -p "$(dirname "$1")"; printf '%b' "${2:-$PAGE}" > "$1"; } # file [text]
write_in() { printf '{"session_id":"%s","cwd":"/","tool_name":"Write","tool_input":{"file_path":"%s","content":"%s"},"tool_response":{"type":"create","filePath":"%s"}}' "$1" "$2" "${3:-$PAGE}" "$2"; }
W="$T/work" # a workspace folder that is not a repository, with a repository inside it
put "$W/kit/index.html"
expect_out "write: a page for a person -> save_html_note" '"hookEventName":"PostToolUse","additionalContext":"Genos: if a person will open this page' post-write.sh "$(write_in p1 "$W/kit/index.html")"
expect_out "write: the same page again in the session is silent" "" post-write.sh "$(write_in p1 "$W/kit/index.html")"
expect_out "write: the same page by another spelling of its path is silent" "" post-write.sh "$(write_in p1 "$W/kit/../kit/index.html")"
put "$W/kit/two words.htm"
expect_out "write: a second page in the session -> suggestion" "save_html_note" post-write.sh "$(write_in p1 "$W/kit/two words.htm")"
expect_out "write: the first page in another session -> suggestion" "save_html_note" post-write.sh "$(write_in p2 "$W/kit/index.html")"
out=$(run post-write.sh "$(write_in p3 "$W/kit/index.html")")
[ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ] && ok "write: one line" || bad "write: one line" "$out"
case "$out" in *'"decision"'* | *'"permissionDecision"'*) bad "write never blocks" "$out" ;; *) ok "write never blocks" ;; esac
if command -v python3 > /dev/null 2>&1; then
    printf '%s' "$out" | python3 -I -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null && ok "write: valid JSON" || bad "write: valid JSON" "$out"
fi
GENOS_HOOKS=off expect_out "GENOS_HOOKS=off silences post-write" "" post-write.sh "$(write_in p4 "$W/kit/index.html")"
mkdir -p "$W/repo/.git"; put "$W/repo/src/pages/index.html"
expect_out "write: inside a git repository is silent" "" post-write.sh "$(write_in p5 "$W/repo/src/pages/index.html")"
put "$W/tree/index.html"; echo 'gitdir: /x' > "$W/tree/.git"
expect_out "write: inside a git worktree (.git is a file) is silent" "" post-write.sh "$(write_in p5 "$W/tree/index.html")"
ln -s "$W/repo/src" "$W/link"
expect_out "write: through a link into a repository is silent" "" post-write.sh "$(write_in p5 "$W/link/pages/index.html")"
put "$W/kit/part.html" '<li>{{ name }}</li>'
expect_out "write: a fragment, not a whole page, is silent" "" post-write.sh "$(write_in p5 "$W/kit/part.html" '<li>{{ name }}</li>')"
put "$W/kit/notes.md"
expect_out "write: another file type is silent" "" post-write.sh "$(write_in p5 "$W/kit/notes.md")"
expect_out "write: a file that is not there is silent" "" post-write.sh "$(write_in p5 "$W/kit/nope.html")"
expect_out "write: no session id is silent (once per session could not be kept)" "" post-write.sh "$(write_in '' "$W/kit/index.html")"
expect_out "write: empty input is silent" "" post-write.sh ''
big=$(head -c 250000 /dev/zero | tr '\0' 'x')
put "$W/kit/big.html"
expect_out "write: a page over the input cap -> suggestion" "save_html_note" post-write.sh "$(write_in p6 "$W/kit/big.html" "é$big")"

# The same from Bash, only where the command itself names the page it wrote.
in_bash() { printf '{"session_id":"%s","tool_name":"Bash","tool_input":{"command":"%s"}}' "$1" "$2"; }
DOC="<<'EOF'\\n<!doctype html>\\nEOF"
expect_out "bash: cat > page.html <<EOF -> suggestion" "save_html_note" post-bash.sh "$(in_bash b1 "mkdir -p $W/kit && cat > $W/kit/index.html $DOC")"
expect_out "bash: the same page again is silent" "" post-bash.sh "$(in_bash b1 "cat > $W/kit/index.html $DOC")"
expect_out "write after bash: the same page is silent" "" post-write.sh "$(write_in b1 "$W/kit/index.html")"
expect_out "bash: quoted path -> suggestion" "save_html_note" post-bash.sh "$(in_bash b2 "cat > \\\"$W/kit/index.html\\\" $DOC")"
expect_out "bash: cat <<EOF > page.html -> suggestion" "save_html_note" post-bash.sh "$(in_bash b3 "cat <<'EOF' > $W/kit/index.html\\n<html>\\nEOF")"
put "$HOME/kit.html"
expect_out "bash: a path from ~ -> suggestion" "save_html_note" post-bash.sh "$(in_bash b4 "cat > ~/kit.html $DOC")"
expect_out "bash: inside a git repository is silent" "" post-bash.sh "$(in_bash b5 "cat > $W/repo/src/pages/index.html $DOC")"
GENOS_HOOKS=off expect_out "GENOS_HOOKS=off silences a page from bash" "" post-bash.sh "$(in_bash b5 "cat > $W/kit/index.html $DOC")"
for c in "cat $W/kit/index.html" "curl -s https://example.com > $W/kit/index.html" "python3 make_page.py $W/kit/index.html" \
    "grep -c x $W/kit/index.html > $W/kit/n.txt" "echo \\\"cat > $W/kit/index.html <<EOF\\\"" "cat > \$D/index.html $DOC"; do
    expect_out "bash is silent: $(printf '%s' "$c" | sed "s#$W/##g" | cut -c1-50)" "" post-bash.sh "$(in_bash b5 "$c")"
done
touch -t 202001010000 "$W/kit/index.html"
expect_out "bash: a page that is not fresh is silent" "" post-bash.sh "$(in_bash b5 "cat > $W/kit/index.html $DOC")"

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
# MIP-3230: only a Genos call that writes counts. A session that only read Genos has nothing to report.
tool_call() { printf '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"%s","input":{}}]}}\n' "$1"; }
expect_out "stop: one Genos read is silent" "" stop.sh "$(stop_in g0 "$T/genos.jsonl" false)"
for t in get_current_user get_my_briefing list_my_tasks search_workspace fetch_note find_task_by_delivery run_skill get_skill list_my_skills; do
    tool_call "mcp__plugin_genos_genos__$t"
done > "$T/reads.jsonl"
expect_out "stop: a session of Genos reads only is silent" "" stop.sh "$(stop_in r1 "$T/reads.jsonl" false)"
# MIP-4266: a write alone is not work to wrap up. No line after writes that leave nothing open: a comment, a
# note, a task filed and not started, a milestone, a reply on a task's body.
n=0
for t in mcp__claude_ai_Genos_MCP__add_comment mcp__genos__create_task mcp__plugin_genos_genos__create_task_plan \
    mcp__plugin_genos_genos__save_html_note mcp__plugin_genos_genos__edit_note_block mcp__plugin_genos_genos__create_note \
    mcp__plugin_genos_genos__manage_milestone mcp__plugin_genos_genos__comment_on_task_body; do
    n=$((n+1)); { cat "$T/reads.jsonl"; tool_call "$t"; } > "$T/w$n.jsonl"
    expect_out "stop: reads plus ${t##*__} -> silent" "" stop.sh "$(stop_in "w$n" "$T/w$n.jsonl" false)"
done
# A call with its input, and the answer that names a new task.
made=0
call() { made=$((made+1)); printf '{"type":"assistant","message":{"model":"m","id":"msg_1","content":[{"type":"tool_use","id":"toolu_k%s","name":"mcp__plugin_genos_genos__%s","input":{%s}}]},"timestamp":"2027-01-02T10:00:%02dZ"}\n' "$made" "$1" "$2" "$made"; }
answer() { printf '{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"toolu_k%s","content":[{"type":"text","text":"{\\"task_id\\":%s,\\"display_id\\":\\"MW-%s\\"}"}]}]},"timestamp":"2027-01-02T10:00:%02dZ"}\n' "$made" "$1" "$1" "$made"; }
reminds() { made=0; eval "$3" > "$T/$2.jsonl"; expect_out "stop: $1 -> reminder" '"systemMessage":"Genos:' stop.sh "$(stop_in "$2" "$T/$2.jsonl" false)"; }
silent() { made=0; eval "$3" > "$T/$2.jsonl"; expect_out "stop: $1 -> silent" "" stop.sh "$(stop_in "$2" "$T/$2.jsonl" false)"; }
silent "a decision note and nothing else" k1 'call create_note "\"note_type\":\"personal\",\"title\":\"Decision: launch on the 22nd\""'
reminds "a task set in progress" k2 'call update_task "\"task_id\":\"7\",\"status\":\"WIP\""'
reminds "a task set in progress with a reason" k3 'call update_task "\"task_id\":\"7\",\"status\":\"WIP\",\"reason\":\"starting\""'
reminds "a task created in progress" k4 'call create_task "\"title\":\"t\",\"status\":\"WIP\""; answer 101'
reminds "a project status in progress" k5 'call update_task "\"task_id\":\"7\",\"custom_status\":\"In Progress\""'
reminds "a status moved with no reason" k6 'call update_task "\"task_id\":\"7\",\"status\":\"Pending\""'
reminds "a bulk update that starts a task" k7 'call update_tasks_bulk "\"updates\":[{\"task_id\":\"7\",\"status\":\"WIP\",\"rationale\":\"go\"}]"'
reminds "a comment on another task" k8 'call update_task "\"task_id\":\"7\",\"status\":\"WIP\""; call add_comment "\"task_id\":\"8\""'
silent "closed with a reason" k9 'call create_task "\"title\":\"t\",\"status\":\"WIP\""; answer 101; call update_task "\"task_id\":\"101\",\"status\":\"Closed\",\"reason\":\"done\""'
silent "closed with no reason" k10 'call update_task "\"task_id\":\"7\",\"status\":\"Closed\""'
silent "a comment after, naming the new task by its display id" k11 'call create_task "\"title\":\"t\",\"status\":\"WIP\""; answer 101; call add_comment "\"task_id\":\"MW-101\""'
silent "waiting, and the reason said" k12 'call update_task "\"task_id\":\"7\",\"status\":\"Pending\",\"reason\":\"waits for a date\""'
silent "moved, then commented on" k13 'call update_task "\"task_id\":\"7\",\"status\":\"Pending\""; call add_comment "\"task_id\":\"7\""'
silent "a priority changed" k14 'call update_task "\"task_id\":\"7\",\"priority\":\"High\""'
silent "a task filed and not started" k15 'call create_task "\"title\":\"t\",\"status\":\"Open\""; answer 101'
silent "a plan, its note and its comment" k16 'call create_task_plan "\"tasks\":[{\"title\":\"a\",\"custom_status\":\"Ready\"}]"; call create_note "\"title\":\"Plan: x\""; call add_comment "\"task_id\":\"9\""'
silent "a failed move" k17 'call update_task "\"task_id\":\"7\",\"status\":\"WIP\""; printf "{\"type\":\"user\",\"message\":{\"content\":[{\"type\":\"tool_result\",\"tool_use_id\":\"toolu_k1\",\"is_error\":true}]}}\n"'
commit_at() { printf '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_m%s","name":"Bash","input":{"command":"git commit -m x"}}]},"timestamp":"2027-01-02T10:00:%02dZ"}\n' "$1" "$1"; }
silent "a commit, then a comment" k18 'commit_at 0; call add_comment "\"task_id\":\"7\""'
silent "a commit, then a note" k19 'commit_at 0; call create_note "\"title\":\"Findings\""'
reminds "a commit after the comment" k20 'call add_comment "\"task_id\":\"7\""; commit_at 30'
# Claude Code gives every call of one message the same message id, before the call's own id.
silent "two calls of one message: a note and a close" k21 'call update_task "\"task_id\":\"7\",\"status\":\"WIP\""; call create_note "\"title\":\"x\""; call update_task "\"task_id\":\"7\",\"status\":\"Closed\""'
reminds "two calls of one message: one task closed, another started" k22 'call update_task "\"task_id\":\"7\",\"status\":\"Closed\""; call update_task "\"task_id\":\"8\",\"status\":\"WIP\""'
reminds "two new tasks in progress, a comment on one" k23 'call create_task "\"status\":\"WIP\""; answer 101; call create_task "\"status\":\"WIP\""; answer 102; call add_comment "\"task_id\":\"101\""'
reminds "a comment on another task after a new one in progress" k24 'call create_task "\"status\":\"WIP\""; answer 101; call add_comment "\"task_id\":\"55\""'
silent "an old task started by display id, commented on by number" k25 'call update_task "\"task_id\":\"MW-7\",\"status\":\"WIP\""; answer 7; call add_comment "\"task_id\":\"7\""'
silent "an old task started by number, closed by a lower-case display id" k26 'call update_task "\"task_id\":\"7\",\"status\":\"WIP\""; answer 7; call update_task "\"task_id\":\"mw-7\",\"status\":\"Closed\""'
reminds "a commit, then another task filed" k27 'commit_at 0; call create_task "\"title\":\"bug\",\"status\":\"Open\""; answer 101'
reminds "a commit, then a note deleted" k28 'commit_at 0; call delete_note "\"note_id\":\"3\""'
silent "a commit, then a task filed as done" k29 'commit_at 0; call create_task "\"title\":\"fix\",\"status\":\"Closed\""; answer 101'
tool_call mcp__other__create_task > "$T/other.jsonl"
expect_out "stop: another server's write is silent" "" stop.sh "$(stop_in x1 "$T/other.jsonl" false)"
expect_out "stop: Genos only, second stop is silent" "" stop.sh "$(stop_in k2 "$T/k2.jsonl" false)"
# Loading a tool's schema writes its name into the transcript without calling it.
printf '%s\n' '{"type":"attachment","attachment":{"tools":[{"name":"mcp__plugin_genos_genos__create_task","description":"d"}]}}' > "$T/schema.jsonl"
expect_out "stop: a loaded write tool that was not called is silent" "" stop.sh "$(stop_in s1 "$T/schema.jsonl" false)"
printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_1","name":"mcp__plugin_genos_genos__update_task","input":{"task_id":"1","status":"WIP"},"caller":{"type":"direct"}}]}}' > "$T/real.jsonl"
expect_out "stop: a call as Claude Code writes it (with an id) -> reminder" '"systemMessage"' stop.sh "$(stop_in s2 "$T/real.jsonl" false)"
# MIP-3235: a subagent's calls are in <session>/subagents/, not in the main transcript.
sub_session() { # name subagent-file: a main transcript that only spawned an agent, plus that agent's file
    mkdir -p "$T/$1/subagents/$(dirname "$2")"
    tool_call Agent > "$T/$1.jsonl"
    cat > "$T/$1/subagents/$2"
}
wip_call() { call update_task '"task_id":"7","status":"WIP"'; }
wip_call | sub_session sub1 agent-a1.jsonl
expect_out "stop: a subagent's Genos write -> reminder" '"systemMessage"' stop.sh "$(stop_in sa1 "$T/sub1.jsonl" false)"
bash_call 'git commit -m x' 'commit' | sub_session sub2 agent-a2.jsonl
expect_out "stop: a subagent's commit -> reminder" '"systemMessage"' stop.sh "$(stop_in sa2 "$T/sub2.jsonl" false)"
wip_call | sub_session sub3 workflows/wf_1/agent-a3.jsonl
expect_out "stop: a workflow agent's Genos write -> reminder" '"systemMessage"' stop.sh "$(stop_in sa3 "$T/sub3.jsonl" false)"
tool_call mcp__plugin_genos_genos__get_task | sub_session sub4 agent-a4.jsonl
expect_out "stop: a subagent that only read Genos is silent" "" stop.sh "$(stop_in sa4 "$T/sub4.jsonl" false)"
wip_call | sub_session "sub 5" agent-a5.jsonl
expect_out "stop: a transcript path with a space" '"systemMessage"' stop.sh "$(stop_in sa5 "$T/sub 5.jsonl" false)"
mkdir -p "$T/sub6/subagents"; made=0
call update_task '"task_id":"7","status":"WIP"' > "$T/sub6.jsonl"
call add_comment '"task_id":"7"' > "$T/sub6/subagents/agent-a6.jsonl"
expect_out "stop: a subagent's comment after the move -> silent" "" stop.sh "$(stop_in sa6 "$T/sub6.jsonl" false)"
expect_out "stop_hook_active true is silent (no loop)" "" stop.sh "$(stop_in c9 "$T/commit.jsonl" true)"
expect_out "stop: missing transcript is silent" "" stop.sh "$(stop_in m1 "$T/nope.jsonl" false)"
expect_out "stop: empty input is silent" "" stop.sh ''
GENOS_HOOKS=off expect_out "GENOS_HOOKS=off silences stop" "" stop.sh "$(stop_in o1 "$T/commit.jsonl" false)"

# MIP-4222: one more turn, once, when the record is missing. Only with the rules installed. It is non-error
# feedback (additionalContext), never a "block".
edit_call() { printf '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_e","name":"%s","input":{"file_path":"%s","old_string":"a","new_string":"b"}}]}}\n' "$1" "$2"; }
calls_made=0
status_call() { calls_made=$((calls_made+1)); printf '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_s%s","name":"mcp__plugin_genos_genos__%s","input":{"task_id":"%s","status":"%s"}}]}}\n' "$calls_made" "$1" "${3:-1}" "$2"; }
LISTED='{"type":"attachment","attachment":{"type":"deferred_tools_delta","addedNames":["mcp__plugin_genos_genos__create_task","mcp__plugin_genos_genos__update_task"]}}'
export CLAUDE_CONFIG_DIR="$T/cfg" CLAUDE_PROJECT_DIR="$T/proj"
mkdir -p "$CLAUDE_CONFIG_DIR" "$CLAUDE_PROJECT_DIR"
{ echo "$LISTED"; edit_call Edit /home/x/site/index.html; } > "$T/edit.jsonl"
expect_out "nudge: rules not installed -> silent" "" stop.sh "$(stop_in u0 "$T/edit.jsonl" false)"
echo '<!-- genos-rules:begin v17 -->' > "$CLAUDE_CONFIG_DIR/CLAUDE.md"
expect_out "nudge: files changed, nothing in Genos -> one more turn" '"hookSpecificOutput":{"hookEventName":"Stop","additionalContext":"Genos: a file change or commit' stop.sh "$(stop_in u1 "$T/edit.jsonl" false)"
expect_out "nudge: never twice in a session" "" stop.sh "$(stop_in u1 "$T/edit.jsonl" false)"
out=$(run stop.sh "$(stop_in u2 "$T/edit.jsonl" false)")
if command -v python3 > /dev/null 2>&1; then
    printf '%s' "$out" | python3 -I -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null && ok "nudge: valid JSON" || bad "nudge: valid JSON" "$out"
fi
expect_out "nudge: stop_hook_active -> silent (no loop)" "" stop.sh "$(stop_in u3 "$T/edit.jsonl" true)"
GENOS_HOOKS=off expect_out "nudge: GENOS_HOOKS=off -> silent" "" stop.sh "$(stop_in u4 "$T/edit.jsonl" false)"
edit_call Edit /home/x/site/index.html > "$T/nogenos.jsonl"
expect_out "nudge: no Genos connection -> silent" "" stop.sh "$(stop_in u5 "$T/nogenos.jsonl" false)"
{ echo "$LISTED"; echo '{"type":"assistant","message":{"content":[{"type":"text","text":"42"}]}}'; } > "$T/chat.jsonl"
expect_out "nudge: nothing changed (a question) -> silent" "" stop.sh "$(stop_in u6 "$T/chat.jsonl" false)"
{ echo "$LISTED"; edit_call Write "$CLAUDE_CONFIG_DIR/projects/p/memory/a.md"; edit_call Write /tmp/claude-1000/s/scratchpad/x.py; } > "$T/own.jsonl"
expect_out "nudge: memory and scratch files do not count" "" stop.sh "$(stop_in u7 "$T/own.jsonl" false)"
{ echo "$LISTED"; edit_call Write /home/x/repo/.claude/worktrees/w/a.py; } > "$T/wt.jsonl"
expect_out "nudge: a file in a worktree under .claude counts" '"hookEventName":"Stop","additionalContext"' stop.sh "$(stop_in u8 "$T/wt.jsonl" false)"
{ echo "$LISTED"; bash_call 'git commit -m x' 'commit'; } > "$T/nc.jsonl"
expect_out "nudge: a commit with nothing in Genos" '"hookEventName":"Stop","additionalContext"' stop.sh "$(stop_in u9 "$T/nc.jsonl" false)"
{ echo "$LISTED"; edit_call Edit /home/x/a.py; status_call create_task WIP; status_call update_task Closed; } > "$T/done.jsonl"
out=$(run stop.sh "$(stop_in v1 "$T/done.jsonl" false)"); case "$out" in *'"additionalContext"'*) bad "nudge: record there and moved on -> no extra turn" "$out" ;; *) ok "nudge: record there and moved on -> no extra turn" ;; esac
{ echo "$LISTED"; edit_call Edit /home/x/a.py; status_call create_task WIP; tool_call mcp__plugin_genos_genos__add_comment; } > "$T/wip.jsonl"
expect_out "nudge: a task left in progress -> one more turn" '"hookSpecificOutput":{"hookEventName":"Stop","additionalContext":"Genos: a task this session set to WIP' stop.sh "$(stop_in v2 "$T/wip.jsonl" false)"
expect_out "nudge: after it, the usual reminder to the person as before" '"systemMessage"' stop.sh "$(stop_in v2 "$T/wip.jsonl" false)"
{ echo "$LISTED"; status_call update_task Closed 1; status_call update_task WIP 2; status_call update_task Closed 3; } > "$T/two.jsonl"
expect_out "nudge: one task left in progress between two closed ones -> one more turn" '"hookEventName":"Stop","additionalContext"' stop.sh "$(stop_in v3 "$T/two.jsonl" false)"
{ echo "$LISTED"; edit_call Edit /home/x/a.py; status_call update_task Closed; edit_call Edit /home/x/a.py; } > "$T/later.jsonl"
expect_out "nudge: a change after the last Genos write -> one more turn" '"hookSpecificOutput":{"hookEventName":"Stop","additionalContext":"Genos: a file change or commit' stop.sh "$(stop_in v4 "$T/later.jsonl" false)"
{ echo "$LISTED"; status_call update_task Closed; bash_call 'git commit -m x' 'commit'; } > "$T/latec.jsonl"
expect_out "nudge: a commit after the last Genos write -> one more turn" '"hookEventName":"Stop","additionalContext"' stop.sh "$(stop_in v5 "$T/latec.jsonl" false)"
{ echo "$LISTED"; edit_call Edit /home/x/a.py; status_call update_task Closed; bash_call 'git log --grep commit' 'read'; } > "$T/read.jsonl"
out=$(run stop.sh "$(stop_in v6 "$T/read.jsonl" false)"); case "$out" in *'"additionalContext"'*) bad "nudge: reading git history after the record -> no extra turn" "$out" ;; *) ok "nudge: reading git history after the record -> no extra turn" ;; esac
# A real transcript holds a call's input twice in one line, and repeats calls later in a blob entry.
real_status() { printf '{"parentUuid":"x","message":{"content":[{"type":"tool_use","id":"toolu_%s","name":"mcp__plugin_genos_genos__update_task","input":{"task_id":"1","status":"%s"}}]},"wireToolInputs":{"toolu_%s":{"status":"%s"}},"type":"assistant"}\n' "$1" "$2" "$1" "$2"; }
{ echo "$LISTED"; real_status a WIP; edit_call Edit /home/x/a.py; real_status b Pending
  printf '{"type":"api-request-blob","hash":"h","message":{"content":[%s,%s]}}\n' '{"type":"tool_use","id":"toolu_a","name":"mcp__plugin_genos_genos__update_task","input":{"status":"WIP"}}' '{"type":"tool_use","id":"toolu_e","name":"Edit","input":{"file_path":"/home/x/a.py"}}'
} > "$T/blob.jsonl"
out=$(run stop.sh "$(stop_in v7 "$T/blob.jsonl" false)"); case "$out" in *'"additionalContext"'*) bad "nudge: repeated entries of a real transcript are counted once" "$out" ;; *) ok "nudge: repeated entries of a real transcript are counted once" ;; esac
{ echo "$LISTED"; status_call create_task WIP; status_call update_task Pending; edit_call Edit /home/x/a.py; status_call update_task WIP; } > "$T/again.jsonl"
expect_out "nudge: set back to WIP as the last status -> one more turn" '"hookSpecificOutput":{"hookEventName":"Stop","additionalContext":"Genos: a task this session set to WIP' stop.sh "$(stop_in v8 "$T/again.jsonl" false)"
no_block() { out=$(run stop.sh "$(stop_in "$2" "$3" false)"); case "$out" in *'"additionalContext"'*) bad "$1" "$out" ;; *) ok "$1" ;; esac; }
create_call() { printf '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_c%s","name":"mcp__plugin_genos_genos__create_task","input":{"title":"t","status":"WIP"}}]}}\n' "$1"
    printf '{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"toolu_c%s","content":[{"type":"text","text":"{\\"task_id\\":%s,\\"display_id\\":\\"MW-%s\\"}"}]}]}}\n' "$1" "$2" "$2"; }
{ echo "$LISTED"; create_call 1 101; status_call update_task WIP MW-101; status_call update_task Closed 101; } > "$T/made.jsonl"
no_block "nudge: a new task closed under either of its ids" w1 "$T/made.jsonl"
{ echo "$LISTED"; create_call 1 101; create_call 2 102; status_call update_task Closed MW-101; } > "$T/made2.jsonl"
expect_out "nudge: two new tasks, one closed -> one more turn" '"hookEventName":"Stop","additionalContext"' stop.sh "$(stop_in w2 "$T/made2.jsonl" false)"
{ echo "$LISTED"; status_call update_task WIP 1; status_call update_task WIP 1; status_call update_task WIP 2
  printf '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_b","name":"mcp__plugin_genos_genos__update_tasks_bulk","input":{"updates":[{"task_id":"1","status":"Closed","rationale":"done"},{"rationale":"done","status":"Pending","task_id":"2"}]}}]}}\n'; } > "$T/bulk.jsonl"
no_block "nudge: one bulk update moves several tasks" w3 "$T/bulk.jsonl"
{ edit_call Edit /home/x/a.py; printf '{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"toolu_t","content":"see mcp__plugin_genos_genos__create_task and \\"type\\":\\"deferred_tools_delta\\""}]}}\n'; } > "$T/text.jsonl"
no_block "nudge: a tool name in plain text is not a connection" w4 "$T/text.jsonl"
failed_result() { printf '{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"%s","is_error":true,"content":"no"}]}}\n' "$1"; }
{ echo "$LISTED"; edit_call Edit /home/x/a.py; failed_result toolu_e; } > "$T/refused.jsonl"
no_block "nudge: a declined edit is no change" w5 "$T/refused.jsonl"
{ echo "$LISTED"; edit_call Edit /home/x/a.py
  printf '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_f","name":"mcp__plugin_genos_genos__create_task","input":{"title":"t"}}]}}\n'; failed_result toolu_f; } > "$T/failed.jsonl"
expect_out "nudge: a failed Genos write records nothing -> one more turn" '"hookEventName":"Stop","additionalContext"' stop.sh "$(stop_in w6 "$T/failed.jsonl" false)"
{ echo "$LISTED"; edit_call Write "$CLAUDE_CONFIG_DIR/memory/a.md"; } > "$T/slash.jsonl"
CLAUDE_CONFIG_DIR="$CLAUDE_CONFIG_DIR/" no_block "nudge: a settings folder written with a trailing slash" w7 "$T/slash.jsonl"
unset CLAUDE_CONFIG_DIR CLAUDE_PROJECT_DIR

echo "passed $pass, failed $failn"
[ "$failn" -eq 0 ]
