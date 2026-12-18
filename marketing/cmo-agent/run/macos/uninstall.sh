#!/usr/bin/env bash
# Stop the CMO weekly run on this Mac: unload the launchd agent and remove its plist and wrapper.
# Keeps ~/genos-cmo/drafts, ~/genos-cmo/logs, the keys and the genos-docs checkout (delete them by hand if you want).
set -u
[ "$(uname -s)" = Darwin ] || { echo "uninstall.sh: this is for macOS" >&2; exit 1; }
label=dev.genosai.cmo-weekly
agent="$HOME/Library/LaunchAgents/$label.plist"
launchctl bootout "gui/$(id -u)/$label" >/dev/null 2>&1 || true
[ -f "$agent" ] && rm -f "$agent"
[ -f "$HOME/genos-cmo/bin/cmo-weekly.sh" ] && rm -f "$HOME/genos-cmo/bin/cmo-weekly.sh"
echo "Removed the agent and the wrapper. Kept: ~/genos-cmo (drafts, logs, keys, run/genos-docs)."
