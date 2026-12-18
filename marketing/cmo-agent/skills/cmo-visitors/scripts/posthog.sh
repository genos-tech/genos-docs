#!/usr/bin/env bash
# cmo-visitors: READ-ONLY PostHog numbers for one date range, as markdown tables (aggregates only).
# Usage: posthog.sh <start YYYY-MM-DD> <end YYYY-MM-DD>   (both days inclusive, UTC)
# Key: file $POSTHOG_KEY_FILE (default ~/.config/genos-cmo/posthog.key), a READ-ONLY personal API key.
# Project: $POSTHOG_PROJECT (default 426668), host $POSTHOG_HOST (default https://us.posthog.com).
# Exit 0 with a line "unavailable: ..." when the key or the API cannot be used. Never prints the key.
set -uo pipefail
start="${1:-}"; end="${2:-}"
re='^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
[[ $start =~ $re && $end =~ $re ]] || { echo "usage: posthog.sh <start> <end> (YYYY-MM-DD)" >&2; exit 2; }
keyfile="${POSTHOG_KEY_FILE:-$HOME/.config/genos-cmo/posthog.key}"
project="${POSTHOG_PROJECT:-426668}"; host="${POSTHOG_HOST:-https://us.posthog.com}"
[ -r "$keyfile" ] || { echo "unavailable: PostHog: no key file"; exit 0; }
key=$(<"$keyfile")

# Public site = a $pageview that carries `lang` (only marketing pages send it) and is not an app path.
PUB="event = '\$pageview' AND properties.lang IS NOT NULL AND properties.path NOT LIKE '/workspace%'"
IN="toDate(timestamp) >= toDate('$start') AND toDate(timestamp) <= toDate('$end')"

q() { # query -> JSON rows on stdout, or nothing + a note on stderr
  curl -sS --max-time 60 -H "Authorization: Bearer $key" -H "Content-Type: application/json" \
    -X POST "$host/api/projects/$project/query/" \
    -d "$(jq -n --arg q "$1" '{query:{kind:"HogQLQuery",query:$q}}')" \
  | jq -c 'if .results then .results else empty end' 2>/dev/null
}
table() { # title, header(|-separated), query
  local rows; rows=$(q "$3")
  echo "### $1 (PostHog, $start to $end UTC)"
  if [ -z "$rows" ]; then echo "unavailable: PostHog query failed or key refused"; echo; return; fi
  echo "| $2 |"; echo "|$(echo "$2" | tr -cd '|' | sed 's/|/---|/g')---|"
  echo "$rows" | jq -r '.[] | "| " + (map(if .==null then "(none)" else tostring end) | join(" | ")) + " |"'
  [ "$(echo "$rows" | jq 'length')" = 0 ] && echo "| (no rows) |"
  echo
}

table "Totals: public pageviews, visitors, new vs returning" "pageviews | visitors | new visitors | returning visitors" "
select sum(n), count(), countIf(first_seen >= toDate('$start')), countIf(first_seen < toDate('$start'))
from (select distinct_id, min(timestamp) first_seen, countIf($IN) n from events where $PUB group by distinct_id
      having countIf($IN) > 0)"
table "Top pages" "path | pageviews | visitors" "
select properties.path, count(), count(distinct distinct_id) from events where $PUB AND $IN
group by 1 order by 2 desc limit 10"
table "Referrer (origin only)" "referrer | pageviews | visitors" "
select coalesce(properties.\$referrer, '(none)'), count(), count(distinct distinct_id) from events where $PUB AND $IN
group by 1 order by 2 desc limit 10"
table "Campaign (utm)" "utm_source | utm_medium | utm_campaign | pageviews" "
select properties.utm_source, properties.utm_medium, properties.utm_campaign, count() from events
where $PUB AND $IN AND properties.utm_source IS NOT NULL group by 1,2,3 order by 4 desc limit 10"
table "Language" "lang | pageviews" "
select properties.lang, count() from events where $PUB AND $IN group by 1 order by 2 desc"
table "Funnel: browsers per step" "step | events | distinct browsers/users" "
select event, count(), count(distinct distinct_id) from events
where $IN AND (($PUB) OR event IN ('cta_clicked','demo_started','demo_completed','demo_start_failed','signup_completed'))
group by event order by 3 desc"
table "Buttons pressed" "cta | page | clicks" "
select properties.cta, properties.page, count() from events where event='cta_clicked' AND $IN
group by 1,2 order by 3 desc limit 10"
table "Sign-ups by method" "method | sign-ups" "
select properties.method, count() from events where event='signup_completed' AND $IN group by 1 order by 2 desc"
