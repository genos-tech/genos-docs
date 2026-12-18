#!/usr/bin/env bash
# Stop the CMO runs on this Mac: unload the launchd agents (weekly and daily) and remove their plists and wrappers.
# Keeps ~/genos-cmo/drafts, logs, usage.tsv, cap.env, the keys and the genos-docs checkout (delete them by hand if you want).
set -u
[ "$(uname -s)" = Darwin ] || { echo "uninstall.sh: this is for macOS" >&2; exit 1; }
for j in weekly daily; do
  label=dev.genosai.cmo-$j
  agent="$HOME/Library/LaunchAgents/$label.plist"
  launchctl bootout "gui/$(id -u)/$label" >/dev/null 2>&1 || true
  [ -f "$agent" ] && rm -f "$agent"
  [ -f "$HOME/genos-cmo/bin/cmo-$j.sh" ] && rm -f "$HOME/genos-cmo/bin/cmo-$j.sh"
done
echo "Removed the agents and the wrappers. Kept: ~/genos-cmo (drafts, logs, usage.tsv, cap.env, keys, run/genos-docs)."
