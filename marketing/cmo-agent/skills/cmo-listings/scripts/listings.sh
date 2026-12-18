#!/usr/bin/env bash
# cmo-listings helper. READ-ONLY: GET requests to public pages named in references/checks.tsv, plus
# creating a dated folder under $CMO_DRAFTS. It never posts, submits, logs in or writes to a repo.
#   check            for each row of checks.tsv: id, HTTP code, hits ("listed" signal) or "unchecked: <why>"
#   dir <YYYY-MM-DD> create and print $CMO_DRAFTS/listings/<date>/
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tsv="$here/references/checks.tsv"
drafts="${CMO_DRAFTS:-$HOME/.local/share/genos-cmo/drafts}"
case "${1:-}" in
  check)
    command -v curl >/dev/null || { echo "curl missing" >&2; exit 1; }
    printf 'id\thttp\thits\tnote\n'
    grep -v '^[[:space:]]*#' "$tsv" | grep -v '^[[:space:]]*$' | while IFS=$'\t' read -r id kind url needle; do
      case "$url" in https://*) ;; *) printf '%s\t-\t-\tunchecked: not https\n' "$id"; continue;; esac
      body="$(mktemp)"
      code="$(curl -sL -m 25 -A 'genos-cmo-listings-check' -o "$body" -w '%{http_code}' "$url" || true)"
      case "$code" in
        000|401|403|429|5*) printf '%s\t%s\t-\tunchecked: HTTP %s\n' "$id" "$code" "$code"; rm -f "$body"; continue ;;
      esac
      if [ "$kind" = status ]; then
        if [ "$code" = "$needle" ]; then h=1; note='page exists'; else h=0; note='no page'; fi
        printf '%s\t%s\t%s\t%s\n' "$id" "$code" "$h" "$note"
      else
        case "$code" in 2*) ;; *) printf '%s\t%s\t-\tunchecked: HTTP %s\n' "$id" "$code" "$code"; rm -f "$body"; continue ;; esac
        if [ "$kind" = json ]; then n="$(grep -o -F -- "$needle" "$body" | wc -l | tr -d "[:space:]" || true)"; else n="$(grep -o -i -F -- "$needle" "$body" | wc -l | tr -d "[:space:]" || true)"; fi
        if [ "$n" -gt 0 ]; then note=FOUND; else note='not found'; fi
        printf '%s\t%s\t%s\t%s\n' "$id" "$code" "$n" "$note"
      fi
      rm -f "$body"
    done ;;
  dir)
    [ $# -eq 2 ] || { echo "usage: listings.sh dir <YYYY-MM-DD>" >&2; exit 2; }
    case "$2" in [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;; *) echo "bad date" >&2; exit 2;; esac
    mkdir -p "$drafts/listings/$2"; echo "$drafts/listings/$2" ;;
  *) echo "usage: listings.sh check | dir <YYYY-MM-DD>" >&2; exit 2 ;;
esac
