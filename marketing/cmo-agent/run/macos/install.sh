#!/usr/bin/env bash
# Install the CMO weekly run on this Mac (macOS only). Safe to run again: it updates in place.
#   bash install.sh
# Puts everything under ~/genos-cmo, then loads the launchd agent dev.genosai.cmo-weekly (Monday 09:00 local time).
# Keys are NOT copied: put posthog.key and gsc-reader.json into ~/genos-cmo/ yourself (the run reports "no data" without them).
set -eu

[ "$(uname -s)" = Darwin ] || { echo "install.sh: this is for macOS (launchd); this machine is $(uname -s)" >&2; exit 1; }
here="$(cd "$(dirname "$0")" && pwd)"
label=dev.genosai.cmo-weekly
base="$HOME/genos-cmo"
agent="$HOME/Library/LaunchAgents/$label.plist"
uid="$(id -u)"

for t in git gh jq python3 claude; do
  PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH" command -v "$t" >/dev/null 2>&1 || { echo "install.sh: '$t' not found" >&2; exit 1; }
done
export PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"
gh auth status >/dev/null 2>&1 || { echo "install.sh: gh is not logged in (run: gh auth login)" >&2; exit 1; }

umask 077
mkdir -p "$base/bin" "$base/run" "$base/drafts" "$base/logs" "$HOME/Library/LaunchAgents"

# 1. the wrapper
cp "$here/cmo-weekly.sh" "$base/bin/cmo-weekly.sh"
chmod 700 "$base/bin/cmo-weekly.sh"

# 2. genos-docs checkout the run uses (the run resets it to origin/main every week)
docs="$base/run/genos-docs"
if [ -d "$docs/.git" ]; then
  git -C "$docs" fetch -q origin && git -C "$docs" checkout -q main && git -C "$docs" reset -q --hard origin/main
else
  gh repo clone genos-tech/genos-docs "$docs" -- -q
fi

# 3. the launchd agent, with the real home folder
python3 -I -c 'import sys; sys.stdout.write(open(sys.argv[1], encoding="utf-8").read().replace("__HOME__", sys.argv[2]))' \
  "$here/$label.plist" "$HOME" > "$agent"
plutil -lint "$agent" >/dev/null
launchctl bootout "gui/$uid/$label" >/dev/null 2>&1 || true
launchctl bootstrap "gui/$uid" "$agent"
launchctl enable "gui/$uid/$label"

echo "Installed. Files: $base  Agent: $agent"
for f in posthog.key gsc-reader.json; do
  if [ -f "$base/$f" ]; then chmod 600 "$base/$f"; else echo "MISSING $base/$f (copy it here; the run works without it but reports no data for that source)"; fi
done
[ -f "$base/product-marketing.md" ] || echo "Optional: $base/product-marketing.md (product marketing context; the run goes on without it)"
echo "Next run: next Monday 09:00 (Mac local time). Check: launchctl print gui/$uid/$label"
echo "Try it now: $base/bin/cmo-weekly.sh --dry-run   (uses one Claude session; log: $base/logs/<date>-dry.log)"
