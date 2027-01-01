#!/usr/bin/env bash
# The window name the plugin sends when Claude Code connects (mcp-headers.sh, MIP-4240).
# Run: bash scripts/test_plugin_mcp_headers.sh
# A python3 process stands in for Claude Code and starts the command the way Claude Code does:
# through a `sh` that stays as the script's parent.
set -uo pipefail
D="$(cd "$(dirname "$0")/.." && pwd)"
P="$D/plugins/genos-claude-plugin"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; failn=0
ok() { pass=$((pass+1)); echo "ok   $1"; }
bad() { failn=$((failn+1)); echo "FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1: '$2' != '$3'"; fi; }

# window <script>: one "Claude Code" that connects three times; prints one line per connection.
window() {
    python3 -c '
import subprocess, sys
direct = "bash \"$0\"; :"
nested = "sh -c \"bash \\\"$0\\\"; :\"; :"
for command in (direct, direct, nested):
    sys.stdout.write(subprocess.run(["sh", "-c", command, sys.argv[1]], capture_output=True, text=True).stdout)
' "$1"
}

name_of() { python3 -c 'import json,re,sys
d = json.loads(sys.argv[1])
ok = list(d) == ["X-Genos-Session"] and re.fullmatch(r"[0-9]+-[0-9]+", d["X-Genos-Session"])
print(d["X-Genos-Session"] if ok else "BAD " + sys.argv[1])' "$1"; }

run() { # label script
    local one two
    one=($(window "$2")) # one word per line: the JSON holds no space (bash 3.2 has no mapfile)
    two=($(window "$2"))
    local a b; a=$(name_of "${one[0]-null}"); b=$(name_of "${two[0]-null}")
    case $a in BAD*|'') bad "$1: prints one header with a number: $a" ;; *) ok "$1: prints one header with a number" ;; esac
    check "$1: the same window gets the same name when it connects again" "${one[1]-}" "${one[0]-}"
    check "$1: a second shell in between does not change it" "${one[2]-}" "${one[0]-}"
    if [ "$a" != "$b" ]; then ok "$1: another window gets another name"; else bad "$1: two windows share $a"; fi
}

[ -d /proc/self ] && run "linux" "$P/mcp-headers.sh"
# The macOS branch reads `ps`: run it here by hiding /proc from a copy of the script.
sed 's#/proc/#/no-proc/#g' "$P/mcp-headers.sh" > "$T/mcp-headers.sh"
run "ps" "$T/mcp-headers.sh"

# Nothing to read: it must print an empty object, never a made-up or shared name.
sed 's#/proc/#/no-proc/#g; s#ps -o#false -o#g' "$P/mcp-headers.sh" > "$T/none.sh"
check "prints {} when the process cannot be read" "$(bash "$T/none.sh")" "{}"
# Its name cannot be read but its start time can: never the short-lived shell's id as a name.
sed 's#/proc/#/no-proc/#g; s#ps -o ppid=,comm=#false -o#g' "$P/mcp-headers.sh" > "$T/noname.sh"
check "prints {} when the parent's name cannot be read" "$(bash "$T/noname.sh")" "{}"

# .mcp.json runs this script and sends no credential of its own.
python3 - "$P" <<'PY' && ok ".mcp.json runs the script and holds no credential" || bad ".mcp.json"
import json, os, sys
server = json.load(open(os.path.join(sys.argv[1], ".mcp.json")))["mcpServers"]["genos"]
assert server["headersHelper"] == 'bash "${CLAUDE_PLUGIN_ROOT}/mcp-headers.sh"'
assert os.path.isfile(os.path.join(sys.argv[1], "mcp-headers.sh"))
assert "headers" not in server
PY

echo "$pass passed, $failn failed"
[ "$failn" = 0 ]
