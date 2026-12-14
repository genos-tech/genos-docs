#!/usr/bin/env bash
# Fail-closed gates for .github/workflows/publish-plugin.yml (MIP-1930).
#   plugin_publish_gate.sh ref <github.ref>
#   plugin_publish_gate.sh stale <check-command...>      (runs the staleness check)
#   plugin_publish_gate.sh version <src-plugin-dir> <public-plugin-dir>
#   plugin_publish_gate.sh staged <src-plugin.json> <staged-plugin.json>   (same version after the copy)
#   plugin_publish_gate.sh marketplace <marketplace.json> <name> <plugin.json>   (list the plugin, set its version)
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
    if diff -rq --exclude README.md --exclude README.public.md --exclude '.DS_Store' "$src" "$pub" > /dev/null 2>&1; then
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

cmd_staged() {
    local want got
    want=$(jq -r '.version // empty' "$1") || fail "unreadable plugin.json" "jq could not read $1."
    [ -n "$want" ] || fail "no plugin version" "$1 has no version."
    got=$(jq -r '.version // empty' "$2") || fail "unreadable plugin.json" "jq could not read $2."
    [ "$got" = "$want" ] || fail "staged version differs" "$2 has version '${got}' but $1 has '${want}'. The copy is incomplete."
}

cmd_marketplace() {
    local mp=$1 name=$2 manifest=$3 version desc
    [ -f "$mp" ] || fail "no marketplace" "$mp does not exist."
    version=$(jq -r '.version // empty' "$manifest")
    [ -n "$version" ] || fail "no plugin version" "$manifest has no version."
    desc=$(jq -r '.description // ""' "$manifest")
    # Add the entry when the plugin is not listed yet; otherwise only move its version. Other fields stay.
    jq --arg n "$name" --arg v "$version" --arg d "$desc" '
        .plugins = ((.plugins // []) as $p
            | if any($p[]; .name == $n)
              then $p | map(if .name == $n then .version = $v else . end)
              else $p + [{name: $n, source: ("./plugins/" + $n), description: $d, version: $v,
                          author: {name: "Genos"}, homepage: "https://genosai.dev", category: "productivity"}]
              end)' "$mp" > "$mp.tmp" || { rm -f "$mp.tmp"; fail "marketplace edit failed" "jq could not update $mp."; }
    mv "$mp.tmp" "$mp"
}

sub=${1:-}; shift || true
case "$sub" in
    ref) cmd_ref "$@" ;;
    stale) cmd_stale "$@" ;;
    version) cmd_version "$@" ;;
    staged) cmd_staged "$@" ;;
    marketplace) cmd_marketplace "$@" ;;
    *) echo "usage: $0 ref|stale|version|staged|marketplace ..." >&2; exit 2 ;;
esac
