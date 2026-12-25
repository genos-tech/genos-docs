#!/usr/bin/env bash
# Tests for the approval gate on publish-plugin.yml and its stage/summary scripts (MIP-2270).
# Run: bash scripts/test_plugin_publish_workflow.sh   (needs python3, git, rsync; PyYAML is not needed)
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)"
W="$R/.github/workflows/publish-plugin.yml"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; failn=0
check() { # name cmd...
    local name=$1; shift
    if "$@" > "$T/out" 2>&1; then pass=$((pass+1)); echo "ok   $name"
    else failn=$((failn+1)); echo "FAIL $name"; cat "$T/out"; fi
}
# Text of one job: from "  <job>:" to the next two-space-indented key (or end of file).
job() { awk -v j="  $1:" '$0==j{p=1;next} p&&/^  [a-z_-]+:/{exit} p' "$W"; }

check "two jobs: preview and publish" bash -c "grep -qx '  preview:' '$W' && grep -qx '  publish:' '$W'"
check "publish runs in the environment plugin-publish (only main may use it)" bash -c "awk '/^  publish:/{p=1;next} p' '$W' | grep -qx '    environment: plugin-publish'"
check "publish runs only on workflow_dispatch" bash -c "awk '/^  publish:/{p=1;next} p' '$W' | grep -E '^    if:' | grep -q \"github.event_name == 'workflow_dispatch'\""
check "publish is guarded to main" bash -c "awk '/^  publish:/{p=1;next} p' '$W' | grep -E '^    if:' | grep -q \"github.ref == 'refs/heads/main'\""
check "publish is guarded to the owner" bash -c "awk '/^  publish:/{p=1;next} p' '$W' | grep -E '^    if:' | grep -q \"github.actor == 'kentarokamiyajp'\""
check "publish waits for preview" bash -c "awk '/^  publish:/{p=1;next} p' '$W' | grep -qE '^    needs: preview\$'"
check "preview job never references the token" bash -c "! awk '/^  preview:/{p=1;next} /^  publish:/{exit} p' '$W' | grep -q PLUGIN_REPO_TOKEN"
check "preview job has no environment (so no environment secret)" bash -c "! awk '/^  preview:/{p=1;next} /^  publish:/{exit} p' '$W' | grep -qE '^    environment:'"
check "preview writes the diff to the run summary" bash -c "awk '/^  preview:/{p=1;next} /^  publish:/{exit} p' '$W' | grep -q 'plugin_publish_summary.sh public >> \"\$GITHUB_STEP_SUMMARY\"'"
check "token is used only in the publish job (once as env, once as checkout token)" bash -c "test \$(grep -c 'secrets.PLUGIN_REPO_TOKEN' '$W') = 2"
check "publish job checks out with persist-credentials false for genos-docs" bash -c "awk '/^  publish:/{p=1;next} p' '$W' | grep -q 'persist-credentials: false'"
check "no step pushes outside the publish job" bash -c "test \$(grep -c 'git push' '$W') = 1 && awk '/^  publish:/{p=1;next} p' '$W' | grep -q 'git push'"

# Functional: stage into a fake public repo and read the summary.
cd "$R"
mkdir -p "$T/public/.claude-plugin"
git -C "$T/public" init -q
git -C "$T/public" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
check "stage runs" bash scripts/plugin_publish_stage.sh "$T/public"
E="$T/public/directory/genos"
check "directory edition: same version as the plugin" bash -c "[ \"\$(jq -r .version '$E/.claude-plugin/plugin.json')\" = \"\$(jq -r .version plugins/genos-claude-plugin/.claude-plugin/plugin.json)\" ]"
check "directory edition: every skill but sync" bash -c "[ \"\$(ls '$E/skills')\" = \"\$(ls plugins/genos-claude-plugin/skills | grep -vx sync)\" ]"
check "directory edition: no hooks folder" test ! -e "$E/hooks"
check "directory edition: only markdown, JSON and the icon" bash -c "! find '$E' -type f ! -name '*.md' ! -name '*.json' ! -name icon.png | grep -q ."
check "directory edition: setup does not send people to our marketplace" bash -c "! grep -qE '/plugin (install|marketplace)|auto-update' '$E/skills/setup/SKILL.md'"
check "directory edition: no server the plugin does not declare" bash -c "! grep -rnE 'claude mcp|mcp add|/mcp/|ApiKey' '$E/skills'"
# A refused word anywhere stops the build. Work on a copy of the sources.
for word in 'Read CLAUDE.md first.' 'See https://example.com now.' 'The key is in .mcp.json.'; do
    rm -rf "$T/bad"; mkdir -p "$T/bad"; cp -r scripts plugins plugin-directory "$T/bad/"
    printf '\n%s\n' "$word" >> "$T/bad/plugins/genos-claude-plugin/skills/triage/SKILL.md"
    check "directory edition refuses: $word" bash -c "cd '$T/bad' && ! python3 scripts/build_directory_plugin.py '$T/bad/out/genos' >/dev/null 2>&1"
done
check "directory edition refuses another folder name" bash -c "! python3 scripts/build_directory_plugin.py '$T/other' 2>/dev/null"
check "stage wrote the release workflow" test -f "$T/public/.github/workflows/release.yml"
export GITHUB_SHA=abc123
bash scripts/plugin_publish_summary.sh "$T/public" > "$T/summary.md" 2>&1
check "summary names the target repo and the sha" bash -c "grep -q 'genos-claude-plugin' '$T/summary.md' && grep -q abc123 '$T/summary.md'"
check "summary lists changed files" grep -q 'release.yml' "$T/summary.md"
check "summary has a diff block" grep -q '^```diff' "$T/summary.md"
# Cut: a tiny cap must say so and still list files.
git -C "$T/public" reset -q
bash scripts/plugin_publish_summary.sh "$T/public" 200 > "$T/cut.md" 2>&1
check "summary says when the diff was cut" grep -q 'diff was cut' "$T/cut.md"
# No change: commit what is staged, stage again, expect "No change".
git -C "$T/public" -c user.email=t@t -c user.name=t commit -q -m staged
bash scripts/plugin_publish_stage.sh "$T/public"
bash scripts/plugin_publish_summary.sh "$T/public" > "$T/same.md" 2>&1
check "summary says no change when the public repo matches" grep -q 'No change' "$T/same.md"
# A same-size edit with the same timestamp must still be copied (MIP-2669). Work on a copy of the sources.
mkdir -p "$T/src" "$T/public2"
cp -r scripts skills plugins plugin-release plugin-directory "$T/src/"
cd "$T/src"
bash scripts/plugin_publish_stage.sh "$T/public2"
src_manifest=plugins/genos-claude-plugin/.claude-plugin/plugin.json
pub_manifest="$T/public2/plugins/genos/.claude-plugin/plugin.json"
# Give the published copy another version of the same length, and both files one timestamp.
sed -E 's/("version": *"[0-9.]*)([0-9])"/\1X"/' "$src_manifest" > "$pub_manifest"
touch -t 202601010000 "$src_manifest" "$pub_manifest"
check "fixture: same size, same mtime, different content" bash -c "[ \$(wc -c < '$src_manifest') -eq \$(wc -c < '$pub_manifest') ] && [ ! '$src_manifest' -nt '$pub_manifest' ] && [ ! '$pub_manifest' -nt '$src_manifest' ] && ! cmp -s '$src_manifest' '$pub_manifest'"
cp "$pub_manifest" "$T/old.json"
check "stage runs over the stale copy" bash scripts/plugin_publish_stage.sh "$T/public2"
check "the same-size, same-mtime plugin.json was copied" cmp "$src_manifest" "$pub_manifest"
# If the copy is ever skipped again, stage must fail: an rsync that copies nothing stands in for that.
cp "$T/old.json" "$pub_manifest"
mkdir -p "$T/shim"; printf '#!/bin/sh\nexit 0\n' > "$T/shim/rsync"; chmod +x "$T/shim/rsync"
check "stage fails when a staged version differs from the source" bash -c "! PATH='$T/shim':\$PATH bash scripts/plugin_publish_stage.sh '$T/public2' > '$T/skip.log' 2>&1 && grep -q 'staged version differs' '$T/skip.log'"
cd "$R"

check "stage refuses a missing directory" bash -c "! bash scripts/plugin_publish_stage.sh '$T/nope'"

echo "$pass passed, $failn failed"; [ $failn -eq 0 ]
