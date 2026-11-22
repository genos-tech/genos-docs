#!/usr/bin/env bash
# Fixture tests for plugin_publish_gate.sh. Run: bash scripts/test_plugin_publish_gate.sh
set -uo pipefail
G="$(cd "$(dirname "$0")" && pwd)/plugin_publish_gate.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; failn=0
expect() { # name want_rc cmd...
    local name=$1 want=$2; shift 2
    "$@" > "$T/out" 2>&1; local rc=$?
    if { [ "$want" = 0 ] && [ $rc -eq 0 ]; } || { [ "$want" != 0 ] && [ $rc -ne 0 ]; }; then
        pass=$((pass+1)); echo "ok   $name"
    else failn=$((failn+1)); echo "FAIL $name (rc=$rc)"; cat "$T/out"; fi
}
mk() { # dir version [body]
    mkdir -p "$1/.claude-plugin"; echo "{\"name\":\"genos\",\"version\":\"$2\"}" > "$1/.claude-plugin/plugin.json"
    echo "${3:-x}" > "$1/skill.md"
}
# ref gate
expect "ref main ok" 0 "$G" ref refs/heads/main
expect "ref other branch refused" 1 "$G" ref refs/heads/evil
expect "ref empty refused" 1 "$G" ref ""
# staleness gate
printf '#!/bin/sh\necho "plugin matches skills/"\n' > "$T/ok.sh"
printf '#!/bin/sh\necho "::warning::differs"\necho "plugin matches skills/"\n' > "$T/warn.sh"
printf '#!/bin/sh\nexit 3\n' > "$T/crash.sh"
printf '#!/bin/sh\necho "nothing useful"\n' > "$T/silent.sh"
expect "stale: clean passes" 0 "$G" stale sh "$T/ok.sh"
expect "stale: warning fails" 1 "$G" stale sh "$T/warn.sh"
expect "stale: crash fails" 1 "$G" stale sh "$T/crash.sh"
expect "stale: missing matches-line fails" 1 "$G" stale sh "$T/silent.sh"
expect "stale: missing script fails" 1 "$G" stale python3 "$T/nope.py"
# version gate
mk "$T/a_src" 0.1.2 same; mk "$T/a_pub" 0.1.2 same
expect "unchanged content, same version ok" 0 "$G" version "$T/a_src" "$T/a_pub"
mk "$T/b_src" 0.1.2 new; mk "$T/b_pub" 0.1.2 old
expect "changed, no bump refused" 1 "$G" version "$T/b_src" "$T/b_pub"
mk "$T/c_src" 0.1.3 new; mk "$T/c_pub" 0.1.2 old
expect "changed, bump ok" 0 "$G" version "$T/c_src" "$T/c_pub"
mk "$T/d_src" 0.1.9 new; mk "$T/d_pub" 0.1.10 old
expect "changed, lower (0.1.9 < 0.1.10) refused" 1 "$G" version "$T/d_src" "$T/d_pub"
mk "$T/e_src" 0.1.10 new; mk "$T/e_pub" 0.1.9 old
expect "changed, 0.1.9 -> 0.1.10 ok (not lexical)" 0 "$G" version "$T/e_src" "$T/e_pub"
mk "$T/f_src" 0.1.0 new; mkdir -p "$T/f_pub"
expect "first publish (empty public) ok" 0 "$G" version "$T/f_src" "$T/f_pub"
mk "$T/g_src" 0.1.2 new; echo '{"name":"genos"}' > "$T/g_src/.claude-plugin/plugin.json"; mk "$T/g_pub" 0.1.1 old
expect "changed, no version in source refused" 1 "$G" version "$T/g_src" "$T/g_pub"
# marketplace listing
cat_mp() { jq -c "$1" "$T/mp.json"; }
echo '{"name":"genos","plugins":[{"name":"genos","source":"./plugins/genos","version":"0.1.0","category":"x"}]}' > "$T/mp.json"
mk "$T/m_gen" 0.3.0; mk "$T/m_eng" 0.1.0; mk "$T/m_prod" 0.2.0
expect "marketplace: existing entry version moves" 0 "$G" marketplace "$T/mp.json" genos "$T/m_gen/.claude-plugin/plugin.json"
expect "marketplace: engineering added" 0 "$G" marketplace "$T/mp.json" genos-engineering "$T/m_eng/.claude-plugin/plugin.json"
expect "marketplace: product added" 0 "$G" marketplace "$T/mp.json" genos-product "$T/m_prod/.claude-plugin/plugin.json"
expect "marketplace: rerun is idempotent" 0 "$G" marketplace "$T/mp.json" genos-product "$T/m_prod/.claude-plugin/plugin.json"
expect "marketplace lists the three plugins" 0 test "$(cat_mp '[.plugins[].name]|join(",")')" = '"genos,genos-engineering,genos-product"'
expect "marketplace: existing field kept, version moved" 0 test "$(cat_mp '.plugins[0]|[.category,.version]|join(",")')" = '"x,0.3.0"'
expect "marketplace: new entry source and version" 0 test "$(cat_mp '.plugins[2]|[.source,.version]|join(",")')" = '"./plugins/genos-product,0.2.0"'
expect "marketplace: no duplicate after rerun" 0 test "$(cat_mp '.plugins|length')" = 3
expect "marketplace: missing file refused" 1 "$G" marketplace "$T/none.json" genos "$T/m_gen/.claude-plugin/plugin.json"
echo '{"name":"genos"}' > "$T/m_gen/.claude-plugin/plugin.json"
expect "marketplace: manifest without version refused" 1 "$G" marketplace "$T/mp.json" genos "$T/m_gen/.claude-plugin/plugin.json"
echo "not json" > "$T/bad.json"
expect "marketplace: invalid json refused, file kept" 1 "$G" marketplace "$T/bad.json" genos "$T/m_eng/.claude-plugin/plugin.json"
expect "marketplace: invalid file untouched" 0 test "$(cat "$T/bad.json")" = "not json"
echo "$pass passed, $failn failed"; [ $failn -eq 0 ]
