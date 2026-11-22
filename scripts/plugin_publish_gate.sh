#!/usr/bin/env bash
# Fail-closed gates for .github/workflows/publish-plugin.yml (MIP-1930).
#   plugin_publish_gate.sh ref <github.ref>
#   plugin_publish_gate.sh stale <check-command...>      (runs the staleness check)
#   plugin_publish_gate.sh version <src-plugin-dir> <public-plugin-dir>
# Every error path exits non-zero; nothing here may print a token.
set -euo pipefail

fail() { echo "::error title=$1::$2"; exit 1; }

cmd_ref() {
    [ "${1:-}" = "refs/heads/main" ] || fail "not main" "Publishing is allowed only from refs/heads/main, got '${1:-}'."
}

cmd_stale() {
    local log
    log=$(mktemp)
    "$@" > "$log" || { cat "$log"; fail "check crashed" "The staleness check exited non-zero."; }
    cat "$log"
    if grep -q '^::warning' "$log" || ! grep -q 'matches skills/' "$log"; then
        fail "plugin copy stale" "Run scripts/sync_plugin_skills.py and commit the result first."
    fi
}

cmd_version() {
    local src=$1 pub=$2 new old
    if diff -rq --exclude README.md --exclude '.DS_Store' "$src" "$pub" > /dev/null 2>&1; then
        echo "The plugin content is unchanged; no version bump needed."
        return 0
    fi
    new=$(jq -r '.version // empty' "$src/.claude-plugin/plugin.json")
    [ -n "$new" ] || fail "no plugin version" "plugin.json has no version."
    old=""
    if [ -f "$pub/.claude-plugin/plugin.json" ]; then
        old=$(jq -r '.version // empty' "$pub/.claude-plugin/plugin.json")
    fi
    if [ -n "$old" ]; then
        # Strictly higher, by version sort. Equal or lower both fail.
        if [ "$new" = "$old" ] || [ "$(printf '%s\n%s\n' "$old" "$new" | sort -V | tail -n1)" != "$new" ]; then
            fail "bump version" "The plugin content changed but plugin.json version is ${new} (published: ${old}). It must go up; bump it in the same PR."
        fi
    fi
    echo "Version ${old:-none} -> ${new}: ok."
}

sub=${1:-}; shift || true
case "$sub" in
    ref) cmd_ref "$@" ;;
    stale) cmd_stale "$@" ;;
    version) cmd_version "$@" ;;
    *) echo "usage: $0 ref|stale|version ..." >&2; exit 2 ;;
esac
