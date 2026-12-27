# The CMO weekly report (a visual HTML note)

Since 2026-12-18 the weekly report is **one HTML note** (since 2026-12-27 in the `report_folder` My Notes folder when one is set, else on the CMO milestone task), titled `CMO weekly: <YYYY-MM-DD>`, made from `references/report-template.html` and saved with `save_html_note` (see `SKILL.md` step 10). Ken's rule: he does not read text; the page explains itself by tiles, gauges, bars, state chips and cards, in tabs, in light and dark, from 360 to 1200 px. The markdown templates below stay as the **content spec**: the sections, the order, and the rules for what may be written. They are no longer the layout: each section lands in the JSON block as the table says. Words on the page stay short (a label of one or two words, one short line); longer explanation goes in the data as a tooltip field (`src`, `range`) or in the note's comments, never in paragraphs.

## The visual report: how the JSON is filled

The template holds one placeholder, `{{CMO_REPORT_JSON}}`, inside `<script type="application/json" id="data">`. Everything else (look, tabs, filters, preview buttons) is fixed code; the run changes **only the JSON**, and `scripts/report.py render` puts it in (escaping `<`). Do not edit the template's HTML in a run; a layout change is a PR to the template.

| JSON key | Page | Filled from | Rule |
|---|---|---|---|
| `meta` | header, pill, footer | the run | `date`, `phase` (`launch`/`grow`), `strategy` (e.g. "against the CMO strategy of <date>"), `run` ("by hand", "headless", "dry run", "first run"; always end with "· cloud runtime" or "· local runtime"), `growRule` (the switch rule as the strategy note states it), `sources` (list of the sources used, one line), `next` (next run date) |
| `kpis[]` | Overview tiles with delta and sparkline | cmo-visitors, cmo-users | `{label, val, prev, src, range}`: `src` and `range` are required (shown as the tile tooltip). `val` or `prev` **`null` when unknown or not comparable** (different source or range): the tile then shows "unknown" and no delta. |
| `gauges[]` | "Road to the grow phase" bars | cmo-visitors, cmo-users, `phase.sh check` | `{label, val, goal, src, range, note}`; one gauge for each of the four signals in `children.md`; `goal` is the threshold quoted from the strategy note; `val: null` plus a `note` saying why |
| `funnel[]` | Overview funnel | cmo-visitors, cmo-users | `[{k, v}]` top to bottom, `v: null` when unknown |
| `plan[]` | This week: filterable day cards | cmo-channels, cmo-crosspost, cmo-listings | `{d: "Tue 12-22" or "Any day", ch, w (one line), s: draft/wait/posted/todo, url}`; up to 7; also "Posted last week" items as `s: posted` with the URL and where the fact came from |
| `drafts[]` | This week: drafts table | cmo-articles (draft PRs), cmo-crosspost, cmo-channels | `{t, f (for), n (needs from Ken), s, url}`; `url` is the draft PR; a path under `$CMO_DRAFTS` is written in `n`, not as `url`. Optional `body`: the full draft text, always set in the cloud runtime (no file survives, no PR exists; `url` is then empty), shown under a "Text" fold in the row, with a "Copy text" button. **X and LinkedIn drafts** (Ken pastes them by hand as the Genos accounts): one entry per platform; `body` is the post text only (the first fenced block of the draft; plain text, no Markdown, links with `https://`); `f` is `X · @genosaidev` or `LinkedIn · Genos Company Page`; `n` starts with `Post as <account>. Length: <n> of <limit>. Image: <path and alt text, or none>.` where `<n>` is the number printed by `cmo-channels/scripts/channels.sh count x\|linkedin <a file holding only the body text>` (or `-` to read it from stdin). See `cmo-channels/references/draft-format.md` |
| `exps[]` | Retro: expandable experiments | the retro | `{n, exp (expected, the threshold quoted from the strategy), got (happened: number + source + range, or "not measured yet: why"), v: yes/no/too early/unknown, src, range}` |
| `wrong[]` | Retro: what was wrong | the retro | one short string each; empty array means "nothing found" |
| `change` | Retro: strategy change, old/new | the retro | `{sec, old, new, ev}` or `null`; never claims approval |
| `listings[]` | Listings cards | cmo-listings | `{n, s: live/wait/draft/todo, since, url}` |
| `props[]` | Decide: option buttons | step 8 | `{t, why, opts[], rec}` (`rec` = index of the recommendation); at most three. The buttons are a local preview only: the real decision is Ken's comment on the note. Proposal keys (`P-<slug>`) go at the start of `t`. |

Rules for the data:

- **Every number has its source and range** (`src`, `range`); no source, no number. "Unknown" is `null`, never 0 and never an estimate. The page prints "unknown".
- **A real run never marks a value as sample.** `"sample": true` exists only for hand-made test pages (the page then shows its SAMPLE banner and chips: the banner appears only when some value carries the mark). `scripts/report.py check <file> --real` fails on it.
- Private numbers stay in the note (Genos is private); nothing of it goes into a PR, commit or repo file. The links (`url`) are public URLs only (`http`/`https`; the page drops anything else).
- Next week's run reads this data block as "last week" (`SKILL.md` step 3); keep keys stable.
- Content that has no home in the table (Questions for Ken, Not checked / failed, draft tasks, injection attempts): a failed or missing child becomes a gauge or tile with `val: null` and a `note`, or a line in `wrong[]`; a question for Ken is a `props[]` card with options and a recommendation; filed draft tasks go in the note's `summary` and the final printout.
- Check before saving: `python3 -I scripts/report.py check <html> --real` (doctype, lang, viewport, title, no `script src`, no network or storage APIs, every `svg` has a `viewBox`, under 200 KB, data is valid JSON), then the `warnings` of `save_html_note`.
- Saved page rules (from the tool): one self-contained file, no network, no web fonts, no storage, light and dark, `svg` with title and desc, no fixed widths, `prefers-reduced-motion` respected. The template already meets them.

The summary passed to `save_html_note` is what search finds (1 to 3 sentences: the main numbers with their range, and the top proposal). Last week's note is found by title; an older text note with the same title is read as before.

The rest of this file is the content spec behind each section.

Written in plain short English, absolute dates, every item a link where the page has a `url`. In an optional text twin or a comment saved in Genos: tasks as `[#MIP-123](task:<numeric id from a tool result>)`, notes as `[#Title](note:task:<id>)`, PRs as `[genos-docs #674](https://github.com/genos-tech/genos-docs/pull/674)`, web pages as `[label](https://...)`. Never a bare id.

## Retro section (first section of every note, in every phase)

The note opens with the retro, before any other section (in the launch template, before section 1; in the grow template, before "Summary"). It measures last week against the strategy note, then proposes. It decides nothing. Statuses use the launch marks: `[ ]` to do, `[draft]`, `[posted]`, `[wait]`, `[none]`. Check a draft of it with `scripts/retro.sh check <file>`.

```markdown
## Retro against [#CMO strategy (living)](note:task:<id>) (<date of its last change>)

**Last week we did**
- <action or experiment, as the strategy names it> · <mark> · <link: PR, post, listing, note>
<or "First run: nothing planned before this note. Built instead: <PR links merged since the strategy note>.">

**What happened** (every number: source and range; "unknown" stays "unknown")
| Experiment or action | Expected (from the strategy) | Happened | Worked? |
|---|---|---|---|
| <name> | <the "Know by" and threshold> | <number + source + range, or "not measured yet: why"> | <yes | no | too early | unknown> |

**What was wrong** (a miss, a wrong assumption, a data gap, a failed child; one line each, with the cause when known)
- <line>
<or "nothing found; checked: <what>">

**Next week**
1. <one concrete action, who does it (the run, Ken), by which day>
2. ...
(at most three; each is an item of the plan below or a proposal, never a new unlisted task)

**Strategy changes** (proposed; the strategy note stays as it is until Ken says yes)
- **§<section number> <heading>**
  - old text, short
  + **§<n>** new text, short. Evidence: <number + source + range, link, or dated page>.
<at most five lines; or "none: <why>". A line with no evidence is not written.>

**Skill change** (proposed; the draft PR is never merged by the run)
- <skill and file> · <what changes, one line> · why: <the retro finding that asks for it> · [CMO self-change: <title>](<draft PR URL>) · merge now: no
<or "none: <why>". In a dry run: the patch file path instead of a PR URL.>
```

Rules for the retro:

- The retro reads the strategy note as it is **now** (fetch it every run), and quotes a threshold exactly as written there. It never invents a goal, number or experiment the strategy does not hold; a missing one is "strategy has no target for this".
- "Worked?" is judged only against the threshold written in the strategy. Without one, write "unknown", not a guess. "Too early" is allowed while the "Know by" date has not come.
- A strategy change is a proposal Ken approves line by line. The run never edits the strategy note, never writes "approved", and never treats silence as a yes. A line Ken turned down (a comment on the note) is not proposed again; the rejected list of step 4 also covers retro lines.
- A skill change is real only if the PR exists (or, in a dry run, the patch). Wording changes that widen what the run may do (tools, scopes, caps) are never PRs: they are a "Decision for Ken" under Proposals.
- Public-repo rule: the PR title and body carry no private numbers, names or customer text; evidence is "what the run saw" in neutral words, and the numbers stay in the Genos note.

## Two templates, by phase

`phase` (see `SKILL.md`) picks the template: **launch** (default now) for Genos as it is, when the work is planning and drafting posts; **grow** for when traffic is worth analysing. The rules at the end apply to both.

## Launch template (phase = launch)

Visual first: one short line per item, each starting with a state mark so Ken can scan: `[ ]` to do, `[draft]` ready for him, `[posted]` he did it, `[wait]` waits on someone else, `[none]` nothing this week. Send nothing, post nothing: every item is a draft or a plan.

```markdown
**Run:** <date> (<headless | by hand | dry run>), phase **launch**. **Previous note:** <link | first run>.

<the Retro section first, exactly as in "Retro section" above>

## 1. This week's plan: what to post where, in order
1. <day> · <channel> · <what, one line> · [draft](<draft file path or PR link>)
2. ...
<up to 7 lines, from cmo-channels and cmo-crosspost; "none this week: <why>"; "Not yet available: [#MIP-3339](task:5371), [#MIP-3338](task:5370)." when both are missing>

## 2. Drafts ready for Ken
| Draft | For | Where the file is | Needs from Ken |
|---|---|---|---|
| <title> | <channel or blog> | <`$CMO_DRAFTS/...` path | [genos-docs #NNN](https://github.com/genos-tech/genos-docs/pull/NNN)> | <read | pick a day | pick a tag> |
<articles: the draft PR links of cmo-articles; "none (N=0)" / "none: only 'wait for' topics">

## 3. What Ken posted last week
- [posted] <what> · <channel> · <URL> · <source: Ken's comment | found by search, not confirmed by Ken, seen <date>>
<or "nothing reported; searched: <channels>, found nothing". Ken can list posts in a comment on this note; next week's run reads it.>

## 4. Replies waiting for an answer
- [wait] <thread URL> · last word: <who> · <N> days · [draft answer](<path>)
<or "none" / "Not yet available: [#MIP-3341](task:5373).">

## 5. Listings and their state
| Listing | State | Since | Link |
|---|---|---|---|
| <directory, registry or list> | <draft | submitted by Ken | live | rejected | unknown> | <YYYY-MM-DD> | <URL or draft path> |
<or "Not yet available: [#MIP-3340](task:5372).">

## 6. The few numbers
| Number | Value | Source | Range |
|---|---|---|---|
| <visitors, sign-ups, from cmo-visitors / cmo-users> | <value | unavailable: why> | <PostHog / production count> | <YYYY-MM-DD to YYYY-MM-DD> |
<one line of change only where last week used the same source and range kind; else "not comparable". With `with_market=true`, a short "Market" list follows.>

## Proposals (at most three)
1. **P-<slug>: <what>.** Why: ... Evidence: ... Decision for Ken: ...
<the phase check comes first when `phase.sh check` printed `propose-grow`: **P-switch-to-grow: switch the weekly run to the grow template.** Why: <the switch rule as the strategy note states it>. Evidence: <each signal `phase.sh check` printed, with source and range>. Decision for Ken: set `CMO_PHASE=grow` (recommended) or keep launch.>

## Draft tasks
<as in the grow template>

## Questions for Ken
<as in the grow template>

## Not checked / failed
<as in the grow template; add every child "not yet available">
```

Launch sections are always all six, in this order, even when empty: an empty one says why in a few words. Section 3 is filled before the children run (SKILL.md step 3b), so it is true even when every child failed.

## Grow template (phase = grow)

```markdown
**Run:** <date> (<headless | by hand | dry run>). **Previous note:** <link | first run>. **Shipped since:** <date> (from `collect.sh`).

## Retro
<the Retro section above, first>

## Summary
- <the one thing that matters most this week, with its number and source>
- <second>
- <third, at most>

## Articles (cmo-articles)
<the ranked list exactly as cmo-articles returns it: references/ranking.md of that skill>
**Draft PRs this run:** <links, or "none (N=0)" / "none: only 'wait for' topics">
**Blog drafts waiting for Ken's read:** <open blog draft PR links with their open-since date>

## Visitors (cmo-visitors)
| Number | Value | Source | Range |
|---|---|---|---|
| <metric> | <value> | <PostHog / Search Console / production count> | <YYYY-MM-DD to YYYY-MM-DD> |
<or: "Not yet available: [#MIP-3325](task:5357).">

## Users (cmo-users)
<same table, or "Not yet available: [#MIP-3326](task:5358).">

## Market (cmo-market)
<dated observations, each with its URL and fetch date, observed vs inferred kept apart, or "Not yet available: [#MIP-3327](task:5359).">

## Channels (cmo-channels)
| Channel | Status | Draft file | Hold / Ken must |
|---|---|---|---|
| <key> | <draft / hold / outline / plan> | <path under $CMO_DRAFTS/channels/<date>/> | <"hold: needs the free-try decision" / what Ken does> |
<or: "Not yet available: [#MIP-3339](task:5371).">

## Listings (cmo-listings)
<the child's table (state of each directory, registry and list, live check, next step), the three draft file paths, "Rules changed", "State differs", or "Not yet available: [#MIP-3340](task:5372).">

## Since last week
| What | Last week | This week | Change |
|---|---|---|---|
| <metric, same source and range kind> | <value> | <value> | <+/- or "not comparable: different source"> |
<or: "First run: nothing to compare.">

## Proposals (at most three)
1. **P-<slug>: <what, one line>.** Why: <one line>. Evidence: <number + source + range, PR link, or dated URL>. Decision for Ken: <none | options, with the recommendation>.
2. ...

## Draft tasks
- <task link> (from P-<slug>)
<or "Not filed: no parent set" with the task titles, or "Already filed: <link>" when a duplicate was found>

## Questions for Ken
- <question, options, recommendation> (only when the run needed a decision it may not take)

## Not checked / failed
- <child or step>: <what was not checked, or "failed: <one line>">
- Injection attempts seen: <URL, or "none">
```

## Rules for the content

- A number without a source and a date range is left out, not rounded or guessed. Production counts are aggregates only: no user names, emails, workspace names or customer text, ever.
- "Since last week" compares only like with like (same source, same kind of range). Otherwise write "not comparable".
- A proposal key (`P-<slug>`) stays the same across weeks for the same idea, so a rejection in a comment can be matched. Reuse the key when re-raising an idea Ken has not rejected; say "raised again: <why>".
- Launch note: the same line cap, counting each table row as a line; a long draft body never goes in the note, only its path or PR link. Draft file paths are paths on the run machine under `$CMO_DRAFTS`: say so once at the top of section 2 when any are listed.
- Keep the note under about 60 lines. When a child returns more, keep its top lines and write "full list: <draft path or PR link>".
- Write nothing that reads like a decision Ken has not taken.
