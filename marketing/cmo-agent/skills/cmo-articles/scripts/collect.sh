#!/usr/bin/env bash
# cmo-articles step 1 and 2: last blog publish date, what shipped since, what already has a post.
# Read-only. Needs `gh` logged in and `jq`. Usage: collect.sh [since-date YYYY-MM-DD]
set -euo pipefail
ORG=genos-tech
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

gh api "repos/$ORG/genos-frontend/contents/src/lp/blog/articles.json" -H 'Accept: application/vnd.github.raw' >"$tmp/articles.json"
last=$(jq -r 'map(.publishedAt) | max' "$tmp/articles.json")
since="${1:-$last}"

echo "## last_publish_date"
echo "$last"
echo "## since_used"
echo "$since"

echo "## published_slugs (articles.json on genos-frontend main)"
jq -r '.[] | "\(.publishedAt) \(.language) \(.slug) | \(.title)"' "$tmp/articles.json" | sort -r

echo "## docs_sources_on_main (marketing/blog/*.md)"
gh api "repos/$ORG/genos-docs/contents/marketing/blog" --jq '.[] | select(.type=="file") | .name' | sed 's/\.md$//' | grep -vi '^readme$' || true

echo "## open_docs_prs_with_drafts (a topic with a draft PR is taken)"
for n in $(gh pr list -R "$ORG/genos-docs" --state open --limit 100 --json number,files --jq '.[] | select(.files | map(.path) | any(startswith("marketing/blog/"))) | .number'); do
  gh pr view "$n" -R "$ORG/genos-docs" --json number,title,url,files \
    --jq '"#\(.number) \(.title) \(.url) :: \([.files[].path | select(startswith("marketing/blog/") and (startswith("marketing/blog/ja/") | not))] | join(","))"'
done

for repo in genos-frontend genos-api; do
  echo "## merged_prs $repo (merged >= $since)"
  gh pr list -R "$ORG/$repo" --state merged --search "merged:>=$since" --limit 500 \
    --json number,title,mergedAt,url --jq '.[] | "\(.mergedAt[0:10]) #\(.number) \(.title) \(.url)"' | sort
done

echo "## plugin_releases (genos-claude-plugin, since)"
gh release list -R "$ORG/genos-claude-plugin" --limit 40 --json tagName,publishedAt \
  --jq ".[] | select(.publishedAt[0:10] >= \"$since\") | \"\(.publishedAt[0:10]) \(.tagName)\"" 2>/dev/null || echo "(no releases listed: read plugin.json history instead)"
