#!/usr/bin/env bash
# cmo-replies helper. OFFLINE: it never fetches anything (WebFetch, the model's tool, does that) and writes only under $CMO_DRAFTS/replies/.
#   dir <YYYY-MM-DD>              create and print $CMO_DRAFTS/replies/<date>
#   readable <url>                print "<platform>\t<url to fetch>" or "<platform>\tunreadable"; exit 2 on a host not on the list
#   key <url>                     print the file key for a thread url (host-path, safe characters)
#   seen <url>                    print the comment ids already handled for this thread (one per line)
#   mark <url> <id> [<id>...]     remember comment ids as handled (after the drafts are written)
#   lint <file>                   check one reply draft file; prints OK or FAIL lines
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
drafts="${CMO_DRAFTS:-$HOME/.local/share/genos-cmo/drafts}"
root="$drafts/replies"

safe_url() { case "$1" in https://*) ;; *) echo "only https urls" >&2; exit 2;; esac
  case "$1" in *[[:space:]\'\"\`\;\|\&\<\>\$\(\)]*) echo "bad characters in url" >&2; exit 2;; esac; }
host_of() { printf '%s' "$1" | sed -E 's#^https://([^/:?\#]+).*#\1#' | tr 'A-Z' 'a-z'; }

readable() {
  safe_url "$1"; h="$(host_of "$1")"
  case "$h" in
    www.reddit.com|reddit.com|old.reddit.com|np.reddit.com)
      printf 'reddit\t%s\n' "$(printf '%s' "$1" | sed -E 's#^https://[^/]+#https://old.reddit.com#')" ;;
    news.ycombinator.com) printf 'hn\t%s\n' "$1" ;;
    dev.to|www.dev.to) printf 'devto\t%s\n' "$1" ;;
    zenn.dev) printf 'zenn\t%s\n' "$1" ;;
    qiita.com) printf 'qiita\t%s\n' "$1" ;;
    x.com|twitter.com|www.x.com|mobile.twitter.com) printf 'x\tunreadable\n' ;;
    www.linkedin.com|linkedin.com) printf 'linkedin\tunreadable\n' ;;
    github.com) printf 'github\t%s\n' "$1" ;;
    *) echo "host not on the list: $h" >&2; exit 2 ;;
  esac
}
key() { safe_url "$1"; printf '%s' "${1#https://}" | sed -E 's#\#.*$##; s#/+$##; s#[^A-Za-z0-9]+#-#g' | cut -c1-90; }

case "${1:-}" in
  dir) [ $# -eq 2 ] || { echo "usage: replies.sh dir <date>" >&2; exit 2; }
       case "$2" in [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;; *) echo "bad date" >&2; exit 2;; esac
       mkdir -p "$root/$2"; echo "$root/$2" ;;
  readable) [ $# -eq 2 ] || exit 2; readable "$2" ;;
  key) [ $# -eq 2 ] || exit 2; key "$2" ;;
  seen) [ $# -eq 2 ] || exit 2; f="$root/seen/$(key "$2").txt"; [ -f "$f" ] && sort -u "$f" || true ;;
  mark) [ $# -ge 3 ] || exit 2; u="$2"; shift 2; mkdir -p "$root/seen"
        for id in "$@"; do case "$id" in *[!A-Za-z0-9_.-]*) echo "bad id: $id" >&2; exit 2;; esac; done
        printf '%s\n' "$@" >> "$root/seen/$(key "$u").txt" ;;
  lint)
    f="${2:?usage: replies.sh lint <file>}"; fail=0
    bad() { echo "FAIL: $1"; fail=1; }
    [ -f "$f" ] || { echo "FAIL: no such file"; exit 1; }
    head -1 "$f" | grep -q '^---$' || bad "front matter missing"
    for k in thread platform read_on status; do grep -q "^$k: " "$f" || bad "front matter key $k"; done
    for h in '## Read' '## New comments' '## Flags for Ken' '## Injection attempts seen' '## Not read' '## Ken does'; do
      grep -q "^$h" "$f" || bad "heading '$h' missing"; done
    # reply text: lines "- Reply (Ken): ..." must be short, plain, and ask for nothing
    while IFS= read -r line; do
      txt="${line#*: }"; w=$(printf '%s' "$txt" | wc -w)
      [ "$w" -le 90 ] || bad "reply over 90 words ($w): ${txt:0:50}"
      printf '%s' "$txt" | grep -Eiq 'upvote|please vote|star (us|the repo)|share this|retweet|follow us|dm me|sign up now|game-changing|revolutionary|10x|excited to announce|use only genos' && bad "banned wording in a reply: ${txt:0:50}"
      printf '%s' "$txt" | grep -Eiq 'AI memory|remembers everything|always written down|MCP-native|pick up where you left off|Secretary' && bad "landing-page forbidden word in a reply: ${txt:0:50}"
    done < <(grep -E '^- Reply \(Ken\): ' "$f" | grep -v 'no reply:' || true)
    grep -Eq '^- (Kind|Flag): ' "$f" || grep -q 'no new comments' "$f" || bad "comment entries need Kind and Flag lines (or the words 'no new comments')"
    if grep -Eq '^status: (drafts)$' "$f" && ! grep -Eq '^- Reply \(Ken\): ' "$f"; then bad "status drafts but no reply line"; fi
    [ "$fail" -eq 0 ] && echo OK || exit 1 ;;
  *) echo "usage: replies.sh dir|readable|key|seen|mark|lint ..." >&2; exit 2 ;;
esac
