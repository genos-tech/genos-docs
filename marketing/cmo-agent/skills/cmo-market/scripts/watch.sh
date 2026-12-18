#!/usr/bin/env bash
# cmo-market helper. OFFLINE and read-only apart from creating folders under $CMO_DRAFTS.
# It never fetches anything: WebFetch (the model's tool) does that. Subcommands:
#   list                       print the watchlist rows (group slug name kind url), comments dropped
#   prev [slug]                print each slug's newest earlier snapshot folder under $CMO_DRAFTS/market-watch/raw/<slug>/
#   dir <slug> <YYYY-MM-DD>    create and print today's snapshot folder (one file per page: <kind>.md)
#   diff <slug> <old-date> <new-date>   unified diff of two snapshot folders (text only)
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
list="$here/references/watchlist.tsv"
drafts="${CMO_DRAFTS:-$HOME/.local/share/genos-cmo/drafts}"
raw="$drafts/market-watch/raw"
case "${1:-}" in
  list) grep -v '^[[:space:]]*#' "$list" | grep -v '^[[:space:]]*$' ;;
  prev)
    slugs="${2:-$(grep -v '^[[:space:]]*#' "$list" | cut -f2 | sort -u)}"
    for s in $slugs; do
      d="$(ls -1 "$raw/$s" 2>/dev/null | sort | tail -1 || true)"
      printf '%s\t%s\n' "$s" "${d:-none}"
    done ;;
  dir)
    [ $# -eq 3 ] || { echo "usage: watch.sh dir <slug> <date>" >&2; exit 2; }
    case "$2$3" in *..*|*/*) echo "bad argument" >&2; exit 2;; esac
    mkdir -p "$raw/$2/$3"; echo "$raw/$2/$3" ;;
  diff)
    [ $# -eq 4 ] || { echo "usage: watch.sh diff <slug> <old> <new>" >&2; exit 2; }
    case "$2$3$4" in *..*|*/*) echo "bad argument" >&2; exit 2;; esac
    diff -ru "$raw/$2/$3" "$raw/$2/$4" || true ;;
  *) echo "usage: watch.sh list | prev [slug] | dir <slug> <date> | diff <slug> <old> <new>" >&2; exit 2 ;;
esac
