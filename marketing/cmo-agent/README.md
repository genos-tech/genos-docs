# CMO agent (our own marketing)

What the weekly marketing agent for Genos uses. It works on **our own** marketing only and prepares **drafts only**: it never publishes, never marks a pull request ready and never merges. Ken reads and decides.

This folder is public. Keep secrets, customer names and private numbers out.

## Layout

```
marketing/cmo-agent/
  README.md                      this file
  skills/
    cmo-articles/                child skill: weekly blog topics and EN + JA drafts
      SKILL.md                   the steps, parameters and guards
      references/
        ranking.md               how topics are ranked, and the list format
        post-format.md           how a post is written (picture first, JA rules)
        claims-table.md          how claims are checked, and the PR body template
      scripts/collect.sh         read-only: last publish date, shipped PRs, existing posts
```

The root skill that runs the week and calls its children (articles, visitors and others) comes later (MIP-3324). It will pass `N`, the recent topics, and search data to `cmo-articles`, and save the ranked list in the weekly note.

## What `cmo-articles` does each week

1. Reads the last publish date from `articles.json` and lists what shipped since: merged pull requests (genos-frontend, genos-api), closed Genos tasks, plugin releases.
2. Drops topics that already have a post or an open draft.
3. Ranks the rest: unique to Genos, live and checkable, search interest (Search Console data when given, otherwise "no search data").
4. Returns a short ranked list.
5. Writes EN and JA drafts for the top N (default 2) and opens one **draft** genos-docs pull request per topic, titled "... needs Ken's read", with a claims table.

Guards: skips topics proposed in the last 4 weekly notes unless Ken asked; stops after N drafts; leaves out any claim it cannot confirm and lists it; never touches genos-frontend (`articles.json` is a later, human step).

## Run it by hand

```bash
# 1. what shipped and what already has a post (read-only; needs gh and jq)
marketing/cmo-agent/skills/cmo-articles/scripts/collect.sh [since-date]
```

Headless, from a Claude Code session in a genos-docs worktree: invoke the skill with its parameters, for example `N=1 dry_run=true` to write drafts to a temp folder and open no pull request.

## Where the flow comes from

The five December 2026 posts (genos-docs #669 to #673) were made by hand in this way; the skill writes that flow down. Post rules: `marketing/blog/README.md` here and `genos-frontend/src/lp/blog/README.md`.
