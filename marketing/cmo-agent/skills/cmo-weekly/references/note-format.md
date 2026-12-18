# The CMO weekly note

One task note on the CMO milestone task, titled `CMO weekly: <YYYY-MM-DD>`, tag `Findings`. Written in plain short English, absolute dates, every item a link. Ken reads it in five minutes: numbers in small tables, one line per point, no paragraphs.

Links inside the note (it is saved in Genos): tasks as `[#MIP-123](task:<numeric id from a tool result>)`, notes as `[#Title](note:task:<id>)`, PRs as `[genos-docs #674](https://github.com/genos-tech/genos-docs/pull/674)`, web pages as `[label](https://...)`. Never a bare id.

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
<the phase check comes first when `phase.sh check` printed `propose-grow`: **P-switch-to-grow: switch the weekly run to the grow template.** Why: <the rule and the threshold from children.md>. Evidence: <the four numbers with source and range>. Decision for Ken: set `CMO_PHASE=grow` (recommended) or keep launch.>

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
