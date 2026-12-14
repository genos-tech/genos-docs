#!/usr/bin/env bash
# Print the outgoing change to the public plugin repo as markdown (MIP-2270): a file list, then the
# full diff (cut at a size cap, with a note). Run it in the public checkout AFTER plugin_publish_stage.sh.
# The preview job appends this to $GITHUB_STEP_SUMMARY, so the reviewer reads it before approving.
#
# Usage: bash scripts/plugin_publish_summary.sh <public-dir> [max-diff-bytes]
set -euo pipefail

public=${1:?usage: plugin_publish_summary.sh <public-dir> [max-diff-bytes]}
cap=${2:-900000}   # GitHub caps a step summary at 1 MiB

cd "$public"
git add -A plugins directory .claude-plugin .github scripts
echo "## Outgoing change to genos-tech/genos-claude-plugin"
echo
echo "Built from genos-docs \`${GITHUB_SHA:-local}\`. Approving the \`plugin-publish\` environment pushes exactly this to the public repo's main branch."
echo
if git diff --cached --quiet; then
    echo "**No change:** the public plugin already matches."
    exit 0
fi
echo '### Files'
echo '```'
git diff --cached --stat=120 | cat
echo '```'
echo
echo '### Diff'
echo '```diff'
# Cut at a byte cap so the summary is never rejected; the file list above is always complete.
# Write to a file first: piping straight into head would SIGPIPE git and trip pipefail.
full=$(mktemp); trap 'rm -f "$full"' EXIT
git diff --cached --no-color > "$full"
head -c "$cap" "$full"
echo
echo '```'
size=$(wc -c < "$full")
if [ "$size" -gt "$cap" ]; then
    echo
    echo "**The diff was cut at ${cap} bytes (full size ${size}).** Read the rest in the genos-docs commit before approving."
fi
