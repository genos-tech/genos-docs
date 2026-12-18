#!/usr/bin/env bash
# Install the CMO runs on this Mac (macOS only): the weekly (Monday 09:00) and the daily (weekdays 09:30). Safe to run again: it updates in place.
#   bash install.sh --plan          print what it would do and stop (changes nothing; works on any OS)
#   bash install.sh                 print the plan, then do it
#   bash install.sh --only=daily    (or --only=weekly) install one job only
# Puts everything under ~/genos-cmo, then loads the launchd agents dev.genosai.cmo-weekly and dev.genosai.cmo-daily (local time).
# Never deletes anything; ~/genos-cmo/usage.tsv and cap.env are never touched (cap.env is yours: no file = no cap).
# Keys are NOT copied: put posthog.key and gsc-reader.json into ~/genos-cmo/ yourself (the run reports "no data" without them).
set -eu

plan_only=0; only=both
for a in "$@"; do
  case "$a" in
    --plan) plan_only=1 ;;
    --only=daily) only=daily ;;
    --only=weekly) only=weekly ;;
    *) echo "install.sh: unknown argument $a (use --plan, --only=daily or --only=weekly)" >&2; exit 64 ;;
  esac
done
here="$(cd "$(dirname "$0")" && pwd)"
base="$HOME/genos-cmo"
uid="$(id -u)"
jobs=""
[ "$only" != daily ] && jobs="$jobs weekly"
[ "$only" != weekly ] && jobs="$jobs daily"

echo "Plan (nothing is deleted):"
echo "  1. create $base/{bin,run,drafts,logs} if missing"
for j in $jobs; do
  echo "  2. copy cmo-$j.sh to $base/bin/ ; write ~/Library/LaunchAgents/dev.genosai.cmo-$j.plist ; (re)load the launchd agent dev.genosai.cmo-$j"
done
echo "  3. clone or update the genos-docs checkout in $base/run/genos-docs (reset to origin/main)"
echo "  Not touched: $base/usage.tsv, $base/cap.env, the key files, existing logs and drafts."
if [ "$plan_only" = 1 ]; then echo "(--plan: stopped, nothing changed)"; exit 0; fi

[ "$(uname -s)" = Darwin ] || { echo "install.sh: this is for macOS (launchd); this machine is $(uname -s)" >&2; exit 1; }
agentdir="$HOME/Library/LaunchAgents"

for t in git gh jq python3 claude; do
  PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH" command -v "$t" >/dev/null 2>&1 || { echo "install.sh: '$t' not found" >&2; exit 1; }
done
export PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"
gh auth status >/dev/null 2>&1 || { echo "install.sh: gh is not logged in (run: gh auth login)" >&2; exit 1; }

umask 077
mkdir -p "$base/bin" "$base/run" "$base/drafts" "$base/logs" "$HOME/Library/LaunchAgents"

# 1. the wrappers
for j in $jobs; do
  cp "$here/cmo-$j.sh" "$base/bin/cmo-$j.sh"
  chmod 700 "$base/bin/cmo-$j.sh"
done

# 2. genos-docs checkout the run uses (the run resets it to origin/main every week)
docs="$base/run/genos-docs"
if [ -d "$docs/.git" ]; then
  git -C "$docs" fetch -q origin && git -C "$docs" checkout -q main && git -C "$docs" reset -q --hard origin/main
else
  gh repo clone genos-tech/genos-docs "$docs" -- -q
fi

# 3. the launchd agents, with the real home folder
for j in $jobs; do
  label=dev.genosai.cmo-$j
  agent="$agentdir/$label.plist"
  python3 -I -c 'import sys; sys.stdout.write(open(sys.argv[1], encoding="utf-8").read().replace("__HOME__", sys.argv[2]))' \
    "$here/$label.plist" "$HOME" > "$agent"
  plutil -lint "$agent" >/dev/null
  launchctl bootout "gui/$uid/$label" >/dev/null 2>&1 || true
  launchctl bootstrap "gui/$uid" "$agent"
  launchctl enable "gui/$uid/$label"
done

echo "Installed:$jobs. Files: $base  Agents: $agentdir/dev.genosai.cmo-*.plist"
for f in posthog.key gsc-reader.json; do
  if [ -f "$base/$f" ]; then chmod 600 "$base/$f"; else echo "MISSING $base/$f (copy it here; the run works without it but reports no data for that source)"; fi
done
[ -f "$base/product-marketing.md" ] || echo "Optional: $base/product-marketing.md (product marketing context; the run goes on without it)"
if [ "$only" != daily ]; then echo "Weekly: next Monday 09:00 (Mac local time). Check: launchctl print gui/$uid/dev.genosai.cmo-weekly"; fi
if [ "$only" != weekly ]; then echo "Daily: next weekday 09:30 (Mac local time); the first three runs are the cost trial. Check: launchctl print gui/$uid/dev.genosai.cmo-daily"; fi
echo "Cost: every run adds a line to $base/usage.tsv. Optional weekly cap: put CMO_WEEK_CAP=<usd> in $base/cap.env (no file = no cap)."
if [ "$only" != daily ]; then echo "Try the weekly now: $base/bin/cmo-weekly.sh --dry-run   (uses one Claude session; log: $base/logs/<date>-dry.log)"; fi
if [ "$only" != weekly ]; then echo "Try the daily now:  $base/bin/cmo-daily.sh --dry-run    (uses one Claude session; log: $base/logs/daily-<date>-dry.log)"; fi
