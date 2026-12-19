#!/usr/bin/env bash
# cmo-channels helper. READ-ONLY apart from `lint` printing and `dir` printing a path.
# Usage:
#   channels.sh list                     table of channels (key, status, cadence, kind)
#   channels.sh recent [days]            last draft date per channel under $CMO_DRAFTS/channels (default window 28 days)
#   channels.sh due <key> <date>         exit 0 if the channel's cadence allows a new draft on <date>, else 1 (prints why)
#   channels.sh dir <date>               print $CMO_DRAFTS/channels/<date> (creating nothing)
#   channels.sh lint <file>              check one draft file against the rules; exit 1 on a failure
#   channels.sh count x|linkedin [file]  length of a post text as the platform counts it ("187 of 280"); reads stdin without a file
# Needs: bash (3.2 is enough), awk, grep, date, python3 (date maths and the post length; works the same on macOS and Linux). No network, no writes.
set -u
# whole days between two YYYY-MM-DD dates (first minus second); no GNU date -d, so it runs on macOS too
days_between() { python3 -I -c 'import sys, datetime as d; a, b = [d.date.fromisoformat(x) for x in sys.argv[1:3]]; print((a - b).days)' "$1" "$2"; }
here="$(cd "$(dirname "$0")" && pwd)"
tsv="$here/../references/channels.tsv"
drafts="${CMO_DRAFTS:-$HOME/.local/share/genos-cmo/drafts}"
root="$drafts/channels"
demo="https://genosai.dev/signin"

cmd="${1:-}"; shift || true
case "$cmd" in
  list) column -t -s "$(printf '\t')" "$tsv" ;;
  dir)  echo "$root/${1:?date YYYY-MM-DD}" ;;
  count) python3 -I "$here/social_post.py" count "${1:?x or linkedin}" "${2:--}" ;;
  recent)
    win="${1:-28}"
    awk -F'\t' 'NR>1{print $1}' "$tsv" | while read -r k; do
      last=""
      for f in "$root"/*/"$k".md; do
        [ -f "$f" ] || continue
        d="$(basename "$(dirname "$f")")"
        [ -z "$last" ] || [ "$d" \> "$last" ] && last="$d"
      done
      if [ -n "$last" ] && [ "$(days_between "$(date +%Y-%m-%d)" "$last")" -le "$win" ]; then
        printf '%s\t%s\n' "$k" "$last"
      fi
    done ;;
  due)
    key="${1:?key}"; day="${2:?date}"
    cad="$(awk -F'\t' -v k="$key" '$1==k{print $3}' "$tsv")"
    [ -n "$cad" ] || { echo "unknown channel: $key"; exit 1; }
    last=""
    for f in "$root"/*/"$key".md; do
      [ -f "$f" ] || continue
      d="$(basename "$(dirname "$f")")"
      [ "$d" \< "$day" ] && { [ -z "$last" ] || [ "$d" \> "$last" ]; } && last="$d"
    done
    if [ -n "$last" ] && [ "$cad" -gt 0 ]; then
      age="$(days_between "$day" "$last")"
      [ "$age" -lt "$cad" ] && { echo "not due: last draft $last, cadence $cad days"; exit 1; }
    fi
    echo "due" ;;
  lint)
    f="${1:?file}"; [ -f "$f" ] || { echo "no such file: $f"; exit 1; }
    key="$(basename "$f" .md)"; fail=0
    bad() { echo "FAIL ($key): $*"; fail=1; }
    # the text a reader would see: the file without the rules section (it quotes rules that mention votes)
    body="$(awk '/^## /{skip=($0 ~ /^## Rules this draft obeys/)} !skip' "$f")"
    status="$(awk -F'\t' -v k="$key" '$1==k{print $2}' "$tsv")"
    [ -n "$status" ] || bad "file name is not a channel key: $key"
    for h in '^## Post|^## Outline|^## Plan|^## Issue' '^## Asset' '^## Rules this draft obeys' '^## Claims' '^## Ken does' '^## Not checked'; do
      grep -Eq "$h" "$f" || bad "missing section matching: $h"
    done
    if [ "$status" = "hold" ]; then
      head -12 "$f" | grep -q 'hold: needs the free-try decision' || bad "hold channel without the line 'hold: needs the free-try decision' in the first 12 lines"
    fi
    if [ "$status" = "outline" ]; then
      grep -q 'outline only: Ken writes this in his own voice' "$f" || bad "outline channel without the line 'outline only: Ken writes this in his own voice'"
      awk 'length($0)>400' "$f" | grep -q . && bad "an outline line is longer than 400 characters (looks like finished prose)"
    fi
    if [ "$status" = "draft" ] || [ "$status" = "hold" ]; then
      grep -q "$demo" "$f" || bad "no-sign-up demo link $demo not in the draft"
      grep -Eqi 'Core plan|Core or above' "$f" || bad "the Core-plan limit is not stated"
    fi
    if grep -Eqi '30 days|30-day|free trial|first month' "$f" || [ "$key" = "show-hn" ] || [ "$key" = "awesome-claude-code" ]; then
      grep -Fqi 'for now' "$f" && grep -Fqi 'first 30 days of the Core plan are free, once per account, and no card is needed to start' "$f" || bad "the free offer is missing or not worded as the pricing FAQ does ('for now', 'first 30 days of the Core plan are free, once per account, and no card is needed to start')"
    fi
    grep -Eqi 'AI memory|remembers everything|always written down|Secretary|MCP-native|pick up where you left off|game.?chang|revolutioni|10x' "$f" && bad "a word the landing page forbids or a hype word"
    printf '%s\n' "$body" | grep -Eqi 'upvote|please star|please share|retweet this|smash|let me know what you think' && bad "asks for votes, stars or shares"
    grep -E '^- \[ \]' "$f" | grep -Evq 'Ken (reads|checks)|NOT fully kept' && bad "an unchecked rule line that is not 'Ken reads/checks ...' or 'NOT fully kept': write [x] with the quote, or change the draft"
    grep -Eqi 'sk-[A-Za-z0-9]{20}|api[_-]?key *[:=]|@gmail\.com|password *[:=]' "$f" && bad "looks like a secret or private address"
    grep -Eq '^## Claims' "$f" && ! grep -Eq '\| *(src/|genos-|https://)' "$f" && bad "claims table has no evidence column entries"
    # X and LinkedIn are pasted by hand as the Genos accounts: text in a code block, plain, counted, account named
    if [ "$status" = "draft" ]; then
      case "$key" in x-en|x-ja|linkedin)
        # a crash of the checker must fail the draft, never pass it
        social_out="$(python3 -I "$here/social_post.py" lint "$key" "$f" 2>&1)" || bad "the X/LinkedIn check could not run: $social_out"
        [ -z "$social_out" ] || { echo "$social_out"; fail=1; } ;;
      esac
    fi
    if [ "$key" = "show-hn" ]; then
      t="$(grep -m1 '^Title: ' "$f" | sed 's/^Title: //')"
      [ -n "$t" ] || bad "no 'Title:' line"
      [ "${#t}" -le 80 ] || bad "title is ${#t} characters, over 80"
      case "$t" in "Show HN: "*) ;; *) bad "title must start with 'Show HN: '";; esac
    fi
    if [ "$key" = "awesome-claude-code" ]; then
      python3 -I -c 'import re, sys; sys.exit(0 if re.search("[\U0001F300-\U0001FAFF]", open(sys.argv[1], encoding="utf-8", errors="ignore").read()) else 1)' "$f" && bad "emoji in an awesome-claude-code issue (rule: no emojis)"
    fi
    [ "$fail" = 0 ] && echo "OK: $f" || exit 1 ;;
  *) sed -n '2,10p' "$0"; exit 2 ;;
esac
