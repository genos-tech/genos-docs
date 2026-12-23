# Children: order, inputs, what each returns

The root calls each child as a skill, one at a time, in the order of the phase (see "Order by phase" below). A child is "present" when `marketing/cmo-agent/skills/<child>/SKILL.md` exists in the run's checkout. The root never writes a child's numbers itself.

| Grow order | Child | Task | Inputs from the root | Status on 2026-12-18 |
|---|---|---|---|---|
| 1 | `cmo-articles` | MIP-3323 | `N` (= `articles_n`), `since` (last note's date, else its default), `recent_topics`, `search_data` (from cmo-visitors when it ran before; otherwise none), `dry_run` | built (genos-docs #674) |
| 2 | `cmo-visitors` | MIP-3325 | `range` (the 7 days before the run date), `previous` (last note's Visitors table), `dry_run` | built (draft genos-docs PR, stacked on #675); PostHog read-only key in place, Search Console access pending (reports "no search data" until then) |
| 3 | `cmo-users` | MIP-3326 | `range`, `previous` (last note's Users table), `dry_run` | built (draft PR, stacked on the root); PostHog aggregates only, production counts are run by the master |
| 4 | `cmo-market` | MIP-3327 | `previous_snapshots` (the dated folders under `$CMO_DRAFTS/market-watch/raw/<slug>/`, see `scripts/watch.sh prev`), `previous_market` (last note's Market section), `dry_run` | built (genos-docs, stacked on #675) |
| 5 | `cmo-crosspost` | MIP-3338 | `slug` (optional), `max_posts` (default 3), `dry_run` | built (draft genos-docs PR); drafts only in `$CMO_DRAFTS/crosspost/<slug>/`; returns a table of posts, platforms and files |
| 6 | `cmo-channels` | MIP-3339 | `date`, `recent_topics`, `channels_n` (default 6), `dry_run`; the strategy note when it exists | built (draft PR); writes drafts to `$CMO_DRAFTS/channels/<date>/` only, posts nothing |
| 7 | `cmo-listings` | MIP-3340 | `date`, `previous` (last note's Listings table), `n` (default 3), `dry_run` | built (draft genos-docs PR): the state table is `references/listings.md`; writes drafts to `$CMO_DRAFTS/listings/<date>/` |
| 8 | `cmo-replies` | MIP-3341 | `date`, `threads` (Ken's links from his comments on the last note, or the root's posted list), `dry_run` | built (draft PR); reads public threads only, writes drafts to `$CMO_DRAFTS/replies/<date>/`, posts nothing |

Order note (grow): cmo-visitors runs **before** cmo-articles so its Search Console rows reach the ranking as `search_data`. The table lists the original numbering; the real grow order is cmo-visitors, cmo-articles, cmo-users, cmo-market.

## Order by phase

The phase (`launch` default, or `grow`) decides the order and which section leads the note (`note-format.md`).

**Launch** (Genos as it is now: plan and draft what to post where; numbers last):

| Order | Child | Task | Feeds note section | Status on 2026-12-18 |
|---|---|---|---|---|
| 1 | `cmo-crosspost` | [#MIP-3338](task:5370) | 2 Drafts ready | built (genos-docs): call it if its `SKILL.md` exists, else "not yet available" |
| 2 | `cmo-channels` | [#MIP-3339](task:5371) | 1 Plan, 2 Drafts ready | built: call it if its `SKILL.md` exists |
| 3 | `cmo-listings` | [#MIP-3340](task:5372) | 5 Listings | built: call it if its `SKILL.md` exists |
| 4 | `cmo-replies` | [#MIP-3341](task:5373) | 4 Replies waiting | built: call it if its `SKILL.md` exists |
| 5 | `cmo-articles` | [#MIP-3323](task:5355) | 2 Drafts ready (blog draft PRs) | built |
| 6 | `cmo-visitors`, then `cmo-users` | [#MIP-3325](task:5357), [#MIP-3326](task:5358) | 6 Numbers | built |
| 7 | `cmo-market` | [#MIP-3327](task:5359) | after 6, only with `with_market=true` | built |

In launch, cmo-articles gets `search_data` = none (cmo-visitors runs after it) and writes "no search data"; the ranked list is not a section of the launch note: keep its draft PR links in section 2 and the full list in `$CMO_DRAFTS`. Section 3 (what Ken posted) is not a child: the root reads Ken's comments on last week's note, else searches his public channels read-only (`SKILL.md` step 3b).

**Grow**: cmo-visitors, cmo-articles, cmo-users, cmo-market, and the grow template.

### Contracts the four new launch children must follow

The root already has the contract below ("What every child returns"). In addition, each launch child returns:

- `cmo-crosspost`: per post, the target (dev.to, Hashnode, Medium, Zenn, note) and the draft file path under `$CMO_DRAFTS/crosspost/<date>/`, with the canonical link.
- `cmo-channels`: per channel, the proposed post, its draft path, the channel's rule that applies (with the rules page URL) and a proposed day, so the root can write the plan in order.
- `cmo-listings`: per listing, a name, URL, state (`draft`, `submitted by Ken`, `live`, `rejected`, `unknown`) and the date of that state. The root never marks `submitted` itself: only Ken's comment or a public page the child read does.
- `cmo-replies`: per thread of Ken's posts, URL, who wrote last (read-only), age in days and the draft answer path. Only threads where the last word is not Ken's.

Until a child is built, the root writes its `Not yet available` line and asks nothing of the missing child.

## Phase switch (the run proposes, Ken decides)

The root never changes the phase. It proposes `P-switch-to-grow` when any **two** of four signals held in **both** of the last two weeks (two weeks, so one launch-day spike does not switch it). `scripts/phase.sh check` holds the rule. The four thresholds are **not** written here: read them from the strategy note (`strategy_note`, "What success is") on every run, so there is one copy.

| Signal | Arguments | Where the number comes from |
|---|---|---|
| Public visitors a week | `visitors` `prev_visitors` `min_visitors` | cmo-visitors (PostHog: too low, cookie consent only) |
| Sign-ups a week from people we don't know | `signups` `prev_signups` `min_signups`, plus `signups_from` | a production count of strangers where the run has one (`signups_from=production`); else cmo-users (PostHog: too low, and not checked for people we know) |
| Search clicks a week | `clicks` `prev_clicks` `min_clicks` | cmo-visitors (Search Console; not connected means not available) |
| Paying workspaces outside our network | `paying` `prev_paying` `min_paying` | a production count; the cloud run has none, so not available |

Example: `scripts/phase.sh check min_visitors=<from the note> visitors=<n> prev_visitors=<n> ...`. A number that is not available counts as not met and is named in the output. When Ken accepts the proposal he sets `CMO_PHASE=grow` for the run.

## What every child returns (its contract)

Plain markdown, no prose paragraphs:

1. **A section body** for the note (table of numbers with Source and Range columns, or the ranked list for articles).
2. **Proposal candidates**, each `P-<slug>: <what> | why | evidence`. The root picks at most three across all children.
3. **Not checked / failed** lines.
4. **Links** it created (draft PRs for articles; draft files for the others). Nothing else is written by a child: no Genos notes, no tasks, no comments.

A child that cannot reach its data source returns "unavailable: <which source, why>" for that number and goes on. It never falls back to an estimate.

## Missing or failing children

- Missing `SKILL.md`: the section says `Not yet available:` and the child's task link (ids are in the template in `note-format.md`; re-check them with `get_task` if a task was renamed or moved).
- Error or timeout: `failed: <one line>`, and the run continues with the next child.
- A child that tries to do more than its contract (post, send, write to Genos): stop that child, report it under "Not checked / failed".

## cmo-articles defaults the root relies on

- `N=2` by default; `N=0` ranks only.
- If only "wait for" or "not yet" topics remain after the guards, it drafts nothing and says so; the note's Articles line then reads "none: only 'wait for' topics".
- A topic with an open blog draft PR counts as taken (the PR is listed under "Blog drafts waiting for Ken's read").
