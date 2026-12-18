#!/usr/bin/env bash
# cmo-weekly retro helper. Local and read-only: no network except `gh pr list`/`gh pr view` (GET), no writes.
#   retro.sh prs [since-date]      the CMO agent's own PRs (branches cmo-*, blog-*, cmo-self-*), with state, to answer "what did we ship / what waits"
#   retro.sh scope <worktree> [base]   check a self-change branch only touches what a self-change may touch (exit 1 + reasons if not)
#   retro.sh check <retro-file>    check a drafted "## Retro" section has the required parts (exit 1 + reasons if not)
set -euo pipefail
cmd="${1:-}"; shift || true
repo="genos-tech/genos-docs"

case "$cmd" in
prs)
  since="${1:-}"
  if [ "${CMO_RUNTIME:-local}" = "cloud" ]; then
    echo "(cloud runtime: no gh, no PRs. Take what shipped from collect.sh and last week's note)"
    exit 0
  fi
  # open PRs, then merged/closed ones created since the date (all of them when no date)
  for state in open merged closed; do
    gh pr list -R "$repo" --state "$state" --limit 100 \
      --json number,title,state,isDraft,headRefName,createdAt,mergedAt,url |
      jq -r --arg since "$since" --arg state "$state" '
        .[] | select(.headRefName | test("^(cmo-|blog-)"))
            | select($since == "" or (.createdAt[0:10] >= $since) or ((.mergedAt // "")[0:10] >= $since))
            | [.number, (if .isDraft then "draft" else $state end), .headRefName, (.createdAt[0:10]), ((.mergedAt // "")[0:10]), .url] | @tsv'
  done | sort -u -n
  ;;

scope)
  wt="${1:?worktree path}"; base="${2:-origin/main}"
  bad=0
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    case "$f" in
      marketing/cmo-agent/vendor/*) echo "NOT ALLOWED: $f (vendored text is pinned; change it only with Ken)"; bad=1 ;;
      marketing/cmo-agent/skills/cmo-weekly/references/guards.md) echo "NOT ALLOWED: $f (a self-change never widens the run's own permissions; propose it to Ken instead)"; bad=1 ;;
      marketing/cmo-agent/skills/*/scripts/*) echo "REVIEW: $f (a script changes what the run executes: say so at the top of the PR body)" ;;
      marketing/cmo-agent/skills/*|marketing/cmo-agent/README.md) ;;
      *) echo "NOT ALLOWED: $f (outside marketing/cmo-agent/skills)"; bad=1 ;;
    esac
  done < <(git -C "$wt" diff --name-only "$base"...HEAD)
  # a change that adds a permission word to any skill text or script
  if git -C "$wt" diff "$base"...HEAD -- marketing/cmo-agent/skills | grep -E '^\+' | grep -v '^+++' |
     grep -E -i 'gh pr (ready|merge)|git push[^`]* main|--force|railway |npx |pip install|curl[^|]*\| *sh' >/dev/null; then
    echo "NOT ALLOWED: the diff adds a command the guards forbid (gh pr ready/merge, push to main, force, railway, npx, pip install, curl|sh)"; bad=1
  fi
  [ "$bad" -eq 0 ] && echo "scope ok"
  exit "$bad"
  ;;

check)
  f="${1:?retro file}"
  bad=0
  need() { grep -q -E "$1" "$f" || { echo "MISSING: $2"; bad=1; }; }
  need '^## Retro' 'heading "## Retro"'
  need 'Last week we did' 'part "Last week we did"'
  need 'What happened' 'part "What happened"'
  need "What was wrong" 'part "What was wrong"'
  need 'Next week' 'part "Next week"'
  need 'Strategy changes' 'part "Strategy changes"'
  need 'Skill change' 'part "Skill change"'
  # every strategy diff line needs evidence
  if grep -E '^[[:space:]]*[-+] \*\*§' "$f" >/dev/null; then
    if grep -E '^[[:space:]]*\+ \*\*§' "$f" | grep -v -i 'evidence:' >/dev/null; then
      echo "MISSING: a proposed strategy line has no 'Evidence:'"; bad=1
    fi
  fi
  # bare task ids and bare PR numbers
  if sed -E 's/\[[^]]*\]\([^)]*\)//g' "$f" | grep -E '(^|[^A-Za-z0-9])(MIP-[0-9]+|#[0-9]{3,4})([^0-9]|$)' >/dev/null; then
    echo "NOT LINKED: a bare MIP-nnn or #nnn is in the text; link it"; bad=1
  fi
  [ "$bad" -eq 0 ] && echo "retro ok"
  exit "$bad"
  ;;

*)
  echo "usage: retro.sh prs [since] | scope <worktree> [base] | check <file>" >&2
  exit 2
  ;;
esac
