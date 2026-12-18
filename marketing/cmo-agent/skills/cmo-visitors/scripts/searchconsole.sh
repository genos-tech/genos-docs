#!/usr/bin/env bash
# cmo-visitors: READ-ONLY Search Console numbers for one date range (aggregates by query and page).
# Usage: searchconsole.sh <start YYYY-MM-DD> <end YYYY-MM-DD>
# Credentials: service account JSON at $GSC_KEY_FILE (default ~/.config/genos-cmo/gsc-reader.json), scope webmasters.readonly.
# Property: $GSC_PROPERTY, else the first of sc-domain:genosai.dev / https://genosai.dev/ the account can see.
# Prints markdown tables, or ONE line "no search data: <reason>" and exit 0 (no access, no key, API error). Never guesses.
set -uo pipefail
start="${1:-}"; end="${2:-}"
re='^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
[[ $start =~ $re && $end =~ $re ]] || { echo "usage: searchconsole.sh <start> <end>" >&2; exit 2; }
kf="${GSC_KEY_FILE:-$HOME/.config/genos-cmo/gsc-reader.json}"
[ -r "$kf" ] || { echo "no search data: no service-account file"; exit 0; }
command -v openssl >/dev/null && command -v jq >/dev/null || { echo "no search data: openssl or jq missing"; exit 0; }

b64() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }
email=$(jq -r .client_email "$kf"); pk=$(mktemp); trap 'rm -f "$pk"' EXIT
jq -r .private_key "$kf" > "$pk"
now=$(date +%s)
hdr=$(printf '{"alg":"RS256","typ":"JWT"}' | b64)
cl=$(jq -nc --arg i "$email" --argjson n "$now" \
  '{iss:$i,scope:"https://www.googleapis.com/auth/webmasters.readonly",aud:"https://oauth2.googleapis.com/token",iat:$n,exp:($n+3000)}' | b64)
sig=$(printf '%s.%s' "$hdr" "$cl" | openssl dgst -sha256 -sign "$pk" -binary | b64)
tok=$(curl -sS --max-time 30 https://oauth2.googleapis.com/token \
  --data-urlencode "grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer" \
  --data-urlencode "assertion=$hdr.$cl.$sig" | jq -r '.access_token // empty')
[ -n "$tok" ] || { echo "no search data: could not get a token"; exit 0; }

prop="${GSC_PROPERTY:-}"
if [ -z "$prop" ]; then
  sites=$(curl -sS --max-time 30 -H "Authorization: Bearer $tok" https://www.googleapis.com/webmasters/v3/sites | jq -r '.siteEntry[]?.siteUrl')
  for c in "sc-domain:genosai.dev" "https://genosai.dev/"; do
    echo "$sites" | grep -qxF "$c" && { prop="$c"; break; }
  done
fi
[ -n "$prop" ] || { echo "no search data: the service account has no access to the genosai.dev property"; exit 0; }

enc=$(jq -rn --arg p "$prop" '$p|@uri')
sq() { # dimensions JSON array
  curl -sS --max-time 60 -H "Authorization: Bearer $tok" -H "Content-Type: application/json" \
    -X POST "https://www.googleapis.com/webmasters/v3/sites/$enc/searchAnalytics/query" \
    -d "$(jq -nc --arg s "$start" --arg e "$end" --argjson d "$1" '{startDate:$s,endDate:$e,dimensions:$d,rowLimit:10}')"
}
show() { # title, dims, header
  local r; r=$(sq "$2")
  echo "### $1 (Search Console, $start to $end, $prop)"
  if ! echo "$r" | jq -e 'has("rows") or has("responseAggregationType")' >/dev/null 2>&1; then
    echo "no search data: API refused ($(echo "$r" | jq -r '.error.message // "no reply"' | head -c 120))"; echo; return
  fi
  if [ "$(echo "$r" | jq '.rows|length // 0')" = 0 ]; then echo "no search data: no rows in this range"; echo; return; fi
  echo "| $3 | clicks | impressions | CTR | avg position |"; echo "|---|---|---|---|---|"
  echo "$r" | jq -r '.rows[] | "| \(.keys|join(" ")) | \(.clicks) | \(.impressions) | \((.ctr*1000|round)/10)% | \((.position*10|round)/10) |"'
  echo
}
show "Top queries" '["query"]' "query"
show "Top pages" '["page"]' "page"
