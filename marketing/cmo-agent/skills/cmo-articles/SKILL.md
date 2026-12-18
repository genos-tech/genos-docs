---
name: cmo-articles
description: Weekly blog work for the CMO agent. Starts from demand (what people search for and ask in public, scripts/demand.sh), then checks what Genos shipped since the last blog publish date, drops topics that already have a post or an open draft, ranks the rest (unique to Genos, live and checkable, search interest), returns a short ranked list, and for the top N topics (default 2) writes English and Japanese drafts and opens DRAFT genos-docs pull requests marked "needs Ken's read" with a claims table. Never publishes, never marks a PR ready, never merges, never touches genos-frontend. Use when the root CMO skill asks for the weekly articles step, or when someone says "what should we blog about this week", "draft this week's posts", or types /cmo-articles.
---

# cmo-articles: weekly topic ranking and draft posts

You get: a ranked list of blog topics from what shipped since the last post, and EN + JA drafts of the top N as draft pull requests in genos-docs. Nothing is published: Ken reads every word first.

Read next to this file: `references/demand.md` (first), `references/ranking.md`, `references/post-format.md`, `references/claims-table.md`. Helpers: `scripts/demand.sh` (what people ask), `scripts/collect.sh` (what shipped).

Topics come from demand, not from what shipped (Ken, 2026-12-18: "Boring introducing-Genos articles are not needed"). What shipped only decides whether Genos can honestly appear in the answer.

## Parameters
- `N`: how many topics to draft. Default 2. Hard cap: never write more than N, whatever else looks good.
- `since`: date to list shipped work from. Default: the last `publishedAt` in `articles.json`.
- `ask_topic`: a topic Ken asked for by name. It skips the "proposed recently" guard and goes first.
- `recent_topics`: titles proposed in the last 4 weekly notes, passed by the root skill. When missing, `search_workspace` for the last 4 notes titled like "CMO weekly" and read their topic lists; if none exist, say "no earlier weekly notes".
- `search_data`: Search Console rows (query, clicks, impressions, position) when the visitors child skill provides them. When missing, write "no search data" in the output and rank without it. Never invent search volume.
- `dry_run`: when true, write drafts to a temp directory, open no pull request, return the paths.

## Steps
0. **Demand.** Run `scripts/demand.sh > "$CMO_DRAFTS/demand/<date>.tsv"` (read-only, free public sources) and compare it with last week's file: new autocomplete rows are rising questions. Cluster and score as `references/demand.md` says. The clusters are the candidate topics; steps 1 and 2 then tell which ones Genos can honestly appear in and which are already written.
1. **Collect.** Run `scripts/collect.sh [since]`. It prints the last publish date, every published slug, the blog sources on main, the open genos-docs PRs that carry blog files, merged PRs of genos-frontend and genos-api since the date, and plugin releases. It reads only. Add closed Genos tasks since the date (`list_tasks`, closed, with `get_task` for the ones that matter; search_workspace with `updated_after`). Group PRs by feature, not one line per PR: a topic is a feature a user can use, not a refactor.
2. **Drop what has a post.** Compare each candidate with the published slugs, the sources on main and the open draft PRs. A topic with an open draft PR is taken. A feature that only extends a published post is not a new topic: say "extends <slug>" and skip it.
3. **Rank.** Follow `references/ranking.md`. Keep at most 10 candidates.
4. **Write the ranked list** (format in `references/ranking.md`) into your output. The root skill puts it in the weekly note. Include the dropped topics and why.
5. **Draft the top N.** Pick the top N after the guards below. For each topic:
   - Check every claim against the code (and the manual in `genos-frontend/src/manual/<lang>/`) before writing it: `references/claims-table.md`.
   - Write the EN and JA posts exactly as `references/post-format.md` says: picture first, why it matters, short, JA in natural Japanese with the app's own Japanese words.
   - Work in your own git worktree of genos-docs off a freshly fetched `origin/main`. One branch and one PR per topic, EN and JA together. Branch `blog-<slug>` carries no task id.
   - Open the PR as **draft**, titled `Blog: <topic> (EN + JA), needs Ken's read`, with the claims table, "Left out, and why", and the proposed `articles.json` entries in the body. Say "merge now: no".
6. **Report**: the ranked list, each PR URL, the topics skipped by a guard, the claims left out.

## Guards (all of them, every run)
- **Recent proposal guard.** Skip a topic that appeared in the last 4 weekly notes, unless `ask_topic` names it. It stays in the list, marked "proposed recently".
- **Nothing ready, nothing drafted.** If every topic left after the guards is "wait for" or "not yet", draft nothing, open no PR, and say "none: only 'wait for' topics" in the output.
- **Stop after N drafts.** Count PRs you opened this run. At N, stop writing, even if more topics rank high.
- **Doubt means out.** If you cannot confirm a claim in the code or the manual, leave the claim out of the post and list it under "Left out, and why". If the whole topic rests on it, skip the topic and say why.
- **Drafts only.** Open pull requests as draft. Never click or run "ready for review", never merge, never push to main.
- **Do not touch genos-frontend.** `articles.json` and `src/lp/blog/articles/` belong to the later publish step. Propose the `articles.json` entries in the PR body; leave `publishedAt` out.
- **Public repo.** The post and the PR are public at once. No secrets, no customer names, no private numbers (usage counts, revenue, AI cost), no unfixed vulnerability, no strategy. Screenshots come from the demo workspace only.
- **No paid model calls** beyond this session itself; no billed evals.
- **Switches that are off.** A feature behind a switch that is off in production is "not yet": list it, do not write about it.
- **Dates.** Absolute dates (2026-12-18) in lists and PR bodies.

## Leaves behind
- The ranked list in your output (the root skill saves it in the weekly note).
- At most N draft PRs in genos-docs, each touching only `marketing/blog/<slug>.md` and `marketing/blog/ja/<slug>.md`.
- Nothing else: no change to genos-frontend, no status change on Genos tasks unless the root skill asks.

## Never
- Publish, mark ready, merge, or tell anyone a post is live.
- Invent a customer, number, quote, price or plan name; take plan limits from the code (`Core plan or above` style wording must match the app).
- Reuse text from another company's article.
- Link a Genos task or PR as plain text in notes saved in Genos: PRs as `[genos-docs #669](https://github.com/genos-tech/genos-docs/pull/669)`, tasks as `[#MIP-123](task:<numeric id from a tool result>)`.
