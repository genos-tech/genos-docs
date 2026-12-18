# Children: order, inputs, what each returns

The root calls each child as a skill, in this order, one at a time. A child is "present" when `marketing/cmo-agent/skills/<child>/SKILL.md` exists in the run's checkout. The root never writes a child's numbers itself.

| Order | Child | Task | Inputs from the root | Status on 2026-12-18 |
|---|---|---|---|---|
| 1 | `cmo-articles` | MIP-3323 | `N` (= `articles_n`), `since` (last note's date, else its default), `recent_topics`, `search_data` (from cmo-visitors when it ran before; otherwise none), `dry_run` | built (genos-docs #674) |
| 2 | `cmo-visitors` | MIP-3325 | `range` (the 7 days before the run date), `previous` (last note's Visitors table), `dry_run` | built (draft genos-docs PR, stacked on #675); PostHog read-only key in place, Search Console access pending (reports "no search data" until then) |
| 3 | `cmo-users` | MIP-3326 | `range`, `previous` (last note's Users table), `dry_run` | built (draft PR, stacked on the root); PostHog aggregates only, production counts are run by the master |
| 4 | `cmo-market` | MIP-3327 | `previous_snapshots` (the dated folders under `$CMO_DRAFTS/market-watch/raw/<slug>/`, see `scripts/watch.sh prev`), `previous_market` (last note's Market section), `dry_run` | built (genos-docs, stacked on #675) |
| 6 | `cmo-replies` | MIP-3341 | `date`, `threads` (Ken's links from his comments on the last note, or the root's posted list), `dry_run` | built (draft PR); reads public threads only, writes drafts to `$CMO_DRAFTS/replies/<date>/`, posts nothing |

Order note: now that cmo-visitors exists, run it **before** cmo-articles so its Search Console rows reach the ranking as `search_data`. Until then the order above stands and cmo-articles writes "no search data".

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
