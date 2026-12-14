#!/usr/bin/env bash
# Stage the outgoing plugin tree into a checkout of the public plugin repo (MIP-2270).
# Used by BOTH jobs of publish-plugin.yml, so the diff a reviewer approves is built by the same code
# that publishes. It only writes files into <public-dir>; it never commits or pushes.
#
# Usage: bash scripts/plugin_publish_stage.sh <public-dir>
# Run from the genos-docs checkout root.
set -euo pipefail

public=${1:?usage: plugin_publish_stage.sh <public-dir>}
[ -d "$public" ] || { echo "::error title=stage::$public is not a directory"; exit 1; }

mp="$public/.claude-plugin/marketplace.json"
python3 scripts/sync_plugin_skills.py --list-plugins | while read -r dir name; do
    mkdir -p "$public/plugins/$name"
    # --checksum: the default quick check (size + mtime) skips a same-size edit, such as a version bump,
    # when both checkouts carry the same timestamp (MIP-2669).
    rsync -a --checksum --delete --exclude README.md --exclude README.public.md --exclude '.DS_Store' \
        "plugins/$dir/" "$public/plugins/$name/"
    # README.md here is for maintainers. README.public.md is the one people read in the public repo and in
    # Anthropic's plugin directory, so it is published as README.md.
    if [ -f "plugins/$dir/README.public.md" ]; then
        cp "plugins/$dir/README.public.md" "$public/plugins/$name/README.md"
    fi
    bash scripts/plugin_publish_gate.sh staged "plugins/$dir/.claude-plugin/plugin.json" \
        "$public/plugins/$name/.claude-plugin/plugin.json"
    # Keep the marketplace entry in step with plugin.json (single source of truth for the version).
    if [ -f "$mp" ]; then
        bash scripts/plugin_publish_gate.sh marketplace "$mp" "$name" "plugins/$dir/.claude-plugin/plugin.json"
    fi
done

# The edition for Anthropic's plugin directory: the same skills and connector, no hooks or scripts (MIP-3127).
python3 scripts/build_directory_plugin.py "$public/directory/genos"

# The public repo's release workflow is generated from plugin-release/release.yml (MIP-2093).
mkdir -p "$public/.github/workflows" "$public/scripts"
cp plugin-release/release.yml "$public/.github/workflows/release.yml"
cp scripts/plugin_release_zips.sh scripts/plugin_release_upload.sh "$public/scripts/"
