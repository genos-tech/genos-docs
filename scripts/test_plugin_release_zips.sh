#!/usr/bin/env bash
# Fixture tests for plugin_release_zips.sh and plugin_release_upload.sh (MIP-2093).
# Run: bash scripts/test_plugin_release_zips.sh   (never touches GitHub: `gh` is a fake)
set -uo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
Z="$D/plugin_release_zips.sh"
U="$D/plugin_release_upload.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; failn=0
expect() { # name want(0|1) cmd...
    local name=$1 want=$2; shift 2
    "$@" > "$T/out" 2> "$T/err"; local rc=$?
    if { [ "$want" = 0 ] && [ $rc -eq 0 ]; } || { [ "$want" != 0 ] && [ $rc -ne 0 ]; }; then
        pass=$((pass+1)); echo "ok   $name"
    else failn=$((failn+1)); echo "FAIL $name (rc=$rc)"; cat "$T/out" "$T/err"; fi
}
mk() { # root name version
    local d="$1/plugins/$2"
    mkdir -p "$d/.claude-plugin" "$d/skills/x"
    echo "{\"name\":\"$2\",\"version\":\"$3\"}" > "$d/.claude-plugin/plugin.json"
    echo "skill" > "$d/skills/x/SKILL.md"
}
repo() { # dir
    rm -rf "$1"; mkdir -p "$1"
    mk "$1" genos 0.5.1
    for n in engineering product designer founder marketing research sales student support teaching; do
        mk "$1" "genos-$n" 0.1.0
    done
    echo '{"mcpServers":{}}' > "$1/plugins/genos/.mcp.json"
}

R="$T/r"; repo "$R"
expect "all eleven zips build" 0 bash "$Z" "$R" v0.5.1 "$T/o1"
[ "$(wc -l < "$T/out")" -eq 11 ] && { pass=$((pass+1)); echo "ok   prints eleven zip names"; } || { failn=$((failn+1)); echo "FAIL zip names"; }
for z in genos-claude-plugin genos-engineering-plugin genos-product-plugin genos-designer-plugin genos-founder-plugin genos-marketing-plugin genos-research-plugin genos-sales-plugin genos-student-plugin genos-support-plugin genos-teaching-plugin; do
    if unzip -p "$T/o1/$z.zip" .claude-plugin/plugin.json | python3 -m json.tool > /dev/null; then
        pass=$((pass+1)); echo "ok   $z.zip manifest at root"; else failn=$((failn+1)); echo "FAIL $z.zip root"; fi
done
unzip -p "$T/o1/genos-claude-plugin.zip" .mcp.json > /dev/null && { pass=$((pass+1)); echo "ok   genos zip has .mcp.json"; } || { failn=$((failn+1)); echo "FAIL .mcp.json in zip"; }


repo "$R"
echo '{"mcpServers":{"genos":{"type":"http","url":"https://example.test/mcp","headersHelper":"bash x.sh"}}}' > "$R/plugins/genos/.mcp.json"
echo 'echo {}' > "$R/plugins/genos/mcp-headers.sh"
expect "zips build with a connect command" 0 bash "$Z" "$R" v0.5.1 "$T/oh"
unzip -p "$T/oh/genos-claude-plugin.zip" .mcp.json | python3 -c 'import json,sys; s=json.load(sys.stdin)["mcpServers"]["genos"]; sys.exit(0 if s=={"type":"http","url":"https://example.test/mcp"} else 1)' \
    && { pass=$((pass+1)); echo "ok   genos zip keeps the connector without the connect command"; } || { failn=$((failn+1)); echo "FAIL headersHelper in zip"; }
unzip -l "$T/oh/genos-claude-plugin.zip" | grep -q mcp-headers.sh \
    && { failn=$((failn+1)); echo "FAIL mcp-headers.sh in zip"; } || { pass=$((pass+1)); echo "ok   genos zip has no mcp-headers.sh"; }
repo "$R"

expect "tag differs from genos version" 1 bash "$Z" "$R" v0.5.2 "$T/o2"
expect "tag without v" 1 bash "$Z" "$R" 0.5.1 "$T/o2"
repo "$R"; echo '{ nope' > "$R/plugins/genos-product/.claude-plugin/plugin.json"
expect "invalid role pack plugin.json" 1 bash "$Z" "$R" v0.5.1 "$T/o3"
repo "$R"; echo '{ nope' > "$R/plugins/genos/.mcp.json"
expect "invalid .mcp.json" 1 bash "$Z" "$R" v0.5.1 "$T/o4"
repo "$R"; rm "$R/plugins/genos/.mcp.json"
expect "genos without .mcp.json" 1 bash "$Z" "$R" v0.5.1 "$T/o5"
repo "$R"; mk "$R" genos-engineering latest
expect "role pack version not semver" 1 bash "$Z" "$R" v0.5.1 "$T/o6"
repo "$R"; echo '{"name":"other","version":"0.1.0"}' > "$R/plugins/genos-engineering/.claude-plugin/plugin.json"
expect "role pack name differs from folder" 1 bash "$Z" "$R" v0.5.1 "$T/o7"
repo "$R"; rm -r "$R/plugins/genos"
expect "missing genos plugin" 1 bash "$Z" "$R" v0.5.1 "$T/o8"
repo "$R"; mk "$R" extra-new-pack 0.1.0
expect "a new folder is zipped without editing the script" 0 bash "$Z" "$R" v0.5.1 "$T/o8b"
[ -f "$T/o8b/extra-new-pack-plugin.zip" ] && { pass=$((pass+1)); echo "ok   new folder zip exists"; } || { failn=$((failn+1)); echo "FAIL new folder zip"; }
repo "$R"; mk "$R" genos-engineering 0.9.0
expect "role pack keeps its own version (differs from tag)" 0 bash "$Z" "$R" v0.5.1 "$T/o9"

# upload script with a fake gh: records calls, `release view` succeeds only when EXISTS=1
mkdir -p "$T/bin"
printf '#!/bin/sh\necho "gh $*" >> "$GH_LOG"\nif [ "$1 $2" = "release view" ]; then [ "${EXISTS:-0}" = 1 ] && exit 0; echo "release not found" >&2; exit 1; fi\nif [ -n "${GH_FAIL:-}" ]; then echo "HTTP 403: Resource not accessible by integration" >&2; exit 1; fi\nexit 0\n' > "$T/bin/gh"
chmod +x "$T/bin/gh"
touch "$T/a.zip" "$T/b.zip"
export GH_LOG="$T/gh.log"; : > "$GH_LOG"
EXISTS=1 PATH="$T/bin:$PATH" expect "existing release: upload" 0 bash "$U" v0.5.1 "$T/a.zip" "$T/b.zip"
grep -q "release upload v0.5.1 .*a.zip .*b.zip --clobber" "$GH_LOG" && ! grep -q "release create" "$GH_LOG" \
    && { pass=$((pass+1)); echo "ok   uploaded with --clobber, no create"; } || { failn=$((failn+1)); echo "FAIL clobber"; cat "$GH_LOG"; }
: > "$GH_LOG"
EXISTS=0 PATH="$T/bin:$PATH" expect "new release: create" 0 bash "$U" v0.5.2 "$T/a.zip" "$T/b.zip"
grep -q "release create v0.5.2 .*a.zip .*b.zip" "$GH_LOG" && ! grep -q "release upload" "$GH_LOG" \
    && { pass=$((pass+1)); echo "ok   created, no upload"; } || { failn=$((failn+1)); echo "FAIL create"; cat "$GH_LOG"; }
GH_FAIL=1 EXISTS=1 PATH="$T/bin:$PATH" expect "upload failure exits non-zero" 1 bash "$U" v0.5.1 "$T/a.zip"
grep -q "HTTP 403" "$T/err" && { pass=$((pass+1)); echo "ok   upload failure prints gh error"; } || { failn=$((failn+1)); echo "FAIL gh error not printed"; }
GH_FAIL=1 EXISTS=0 PATH="$T/bin:$PATH" expect "create failure exits non-zero" 1 bash "$U" v0.5.2 "$T/a.zip"
grep -q "HTTP 403" "$T/err" && { pass=$((pass+1)); echo "ok   create failure prints gh error"; } || { failn=$((failn+1)); echo "FAIL gh error not printed"; }
PATH="$T/bin:$PATH" expect "missing zip refused" 1 bash "$U" v0.5.1 "$T/none.zip"
PATH="$T/bin:$PATH" expect "no files refused" 1 bash "$U" v0.5.1

echo "passed $pass, failed $failn"
[ "$failn" -eq 0 ]
