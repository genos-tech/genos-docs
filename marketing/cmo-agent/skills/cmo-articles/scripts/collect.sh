#!/usr/bin/env bash
# cmo-articles step 1 and 2: last blog publish date, what shipped since, what already has a post.
# Read-only. Usage: collect.sh [since-date YYYY-MM-DD]
#   CMO_RUNTIME=local (default): needs `gh` logged in and `jq`.
#   CMO_RUNTIME=cloud: no gh. Reads `git log --since` of the clones found next to genos-docs
#     (../genos-frontend, ../genos-api), else the public GitHub REST API by curl (GET, no token).
#     Open draft PRs are not listed (the cloud run opens no PRs).
set -euo pipefail
ORG=genos-tech
RUNTIME="${CMO_RUNTIME:-local}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if [ "$RUNTIME" = "cloud" ]; then
  here="$(cd "$(dirname "$0")" && pwd)"
  docs_root="$(cd "$here/../../../../.." && pwd)"   # genos-docs checkout
  sib="$(dirname "$docs_root")"
  pub() { curl -fsSL --max-time 30 -H 'Accept: application/vnd.github+json' "https://api.github.com/$1"; }
  # last-resort file read of a public repo: raw GET, no token
  raw() { curl -fsSL --max-time 30 "https://raw.githubusercontent.com/$ORG/$1/main/$2"; }
  if [ -f "$sib/genos-frontend/src/lp/blog/articles.json" ]; then
    cp "$sib/genos-frontend/src/lp/blog/articles.json" "$tmp/articles.json"
  else
    raw genos-frontend src/lp/blog/articles.json >"$tmp/articles.json"
  fi
else
  gh api "repos/$ORG/genos-frontend/contents/src/lp/blog/articles.json" -H 'Accept: application/vnd.github.raw' >"$tmp/articles.json"
fi
last=$(jq -r 'map(.publishedAt) | max' "$tmp/articles.json")
since="${1:-$last}"

echo "## last_publish_date"
echo "$last"
echo "## since_used"
echo "$since"

echo "## published_slugs (articles.json on genos-frontend main)"
jq -r '.[] | "\(.publishedAt) \(.language) \(.slug) | \(.title)"' "$tmp/articles.json" | sort -r

echo "## docs_sources_on_main (marketing/blog/*.md)"
if [ "$RUNTIME" = "cloud" ]; then
  # the checkout the run started in is genos-docs itself
  find "$docs_root/marketing/blog" -maxdepth 1 -type f -name '*.md' | sed 's|.*/||; s/\.md$//' | grep -vi '^readme$' | sort || true
  echo "## open_docs_prs_with_drafts"
  echo "(cloud runtime: no PRs are opened or listed; a topic is taken only when it is in the published slugs, the sources above or last week's report)"
else
  gh api "repos/$ORG/genos-docs/contents/marketing/blog" --jq '.[] | select(.type=="file") | .name' | sed 's/\.md$//' | grep -vi '^readme$' || true

  echo "## open_docs_prs_with_drafts (a topic with a draft PR is taken)"
  for n in $(gh pr list -R "$ORG/genos-docs" --state open --limit 100 --json number,files --jq '.[] | select(.files | map(.path) | any(startswith("marketing/blog/"))) | .number'); do
    gh pr view "$n" -R "$ORG/genos-docs" --json number,title,url,files \
      --jq '"#\(.number) \(.title) \(.url) :: \([.files[].path | select(startswith("marketing/blog/") and (startswith("marketing/blog/ja/") | not))] | join(","))"'
  done
fi

for repo in genos-frontend genos-api; do
  if [ "$RUNTIME" = "cloud" ]; then
    if [ -d "$sib/$repo/.git" ]; then
      echo "## merged_prs $repo (git log --since $since, from the clone next to genos-docs)"
      git -C "$sib/$repo" fetch -q origin 2>/dev/null || echo "(fetch failed: using the clone as it is)"
      ref=origin/main; git -C "$sib/$repo" rev-parse -q --verify "$ref" >/dev/null || ref=HEAD
      git -C "$sib/$repo" log "$ref" --first-parent --since="$since" --reverse --format='%cs %s (%h)'
    else
      echo "## merged_prs $repo (public REST GET, no clone present; merged >= $since)"
      q="repo:$ORG/$repo+is:pr+is:merged+merged:>=$since"
      pub "search/issues?q=$q&per_page=100&sort=created&order=asc" \
        | jq -r '.items[] | "\(.closed_at[0:10]) #\(.number) \(.title) \(.html_url)"' || echo "(REST read failed: shipped list unavailable; say so in the report)"
    fi
  else
    echo "## merged_prs $repo (merged >= $since)"
    gh pr list -R "$ORG/$repo" --state merged --search "merged:>=$since" --limit 500 \
      --json number,title,mergedAt,url --jq '.[] | "\(.mergedAt[0:10]) #\(.number) \(.title) \(.url)"' | sort
  fi
done

echo "## plugin_releases (genos-claude-plugin, since)"
if [ "$RUNTIME" = "cloud" ]; then
  pub "repos/$ORG/genos-claude-plugin/releases?per_page=40" \
    | jq -r --arg s "$since" '.[] | select(.published_at[0:10] >= $s) | "\(.published_at[0:10]) \(.tag_name)"' 2>/dev/null \
    || echo "(no releases listed: read plugin.json history instead)"
else
  gh release list -R "$ORG/genos-claude-plugin" --limit 40 --json tagName,publishedAt \
    --jq ".[] | select(.publishedAt[0:10] >= \"$since\") | \"\(.publishedAt[0:10]) \(.tagName)\"" 2>/dev/null || echo "(no releases listed: read plugin.json history instead)"
fi
