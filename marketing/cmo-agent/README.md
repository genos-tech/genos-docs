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
      scripts/demand.sh          read-only: what people search and ask (autocomplete, HN, dev.to, Zenn, Qiita)
    cmo-channels/                child skill: weekly community and social post drafts, each obeying the channel's quoted rules
      SKILL.md                   the steps, parameters and guards
      references/
        channels.md              one block per channel: audience, rules quoted with URL and read date, format, cadence, what landed
        channels.tsv             status (draft / hold / outline / plan) and cadence per channel
        product-facts.md         the only facts a draft may use, with evidence and the words never used
        draft-format.md          Ken's voice, assets, exact draft layout, claims and rules checklist
      scripts/channels.sh        read-only: list, recent, due (cadence), dir, lint (rules a draft must pass)
    cmo-listings/                child skill: where Genos is listed (registries, directories, awesome lists), state, and the next three submissions as drafts
      SKILL.md                   the steps, the section it returns, the guards
      references/
        listings.md              one row per listing: rules (quoted), approved text, state
        registry-publish.md      official MCP Registry: what Ken runs (DNS record, publish), nothing run yet
        server.json              the registry file for dev.genosai/genos (schema-valid)
        checks.tsv               the public pages the read-only check reads
      scripts/listings.sh        read-only: check the pages; make the drafts folder
    cmo-visitors/                child skill: site visitors from PostHog and Search Console (read-only)
      SKILL.md                   the steps, the section it returns, the guards
      scripts/posthog.sh         read-only PostHog tables for a date range
      scripts/searchconsole.sh   read-only Search Console tables, or "no search data"
    cmo-replies/                 child skill: new comments on Ken's posts and reply drafts (read-only)
      SKILL.md                   the steps, parameters and guards
      references/reply-format.md file layout, voice, comment kinds, flags
      scripts/replies.sh         offline helper: dir, readable, key, seen, mark, lint
    cmo-crosspost/               child skill: blog posts as drafts for dev.to, Hashnode, Medium, Zenn, note
      SKILL.md                   the steps, parameters and guards
      references/                platforms.md (rules and sources), older-drafts.tsv (note/Zenn drafts linked to JA posts)
      scripts/crosspost.py       pending / build / mark; writes only under $CMO_DRAFTS/crosspost
    cmo/                         interactive skill: talk to the CMO any time (/cmo), drafts only
      SKILL.md                   what it loads, how it talks, the guards, the end-of-talk offers
    cmo-daily/                   root skill of the short daily run: reads Ken's answers, acts inside the charter, does nothing outward
      SKILL.md                   the steps, the tool list, the stop rules
    cmo-weekly/                  root skill: runs the week, calls the children, writes one Genos note
      SKILL.md                   the steps, parameters and guards
      references/
        note-format.md           the "CMO weekly: <date>" report: its content and how it fills the HTML page (report-template.html, scripts/report.py)
        children.md              child order, inputs and what each returns
        guards.md                allowed tools, untrusted input, stop rule, privacy
      scripts/preflight.sh       checks gh, jq and that the drafts folder is outside every repo
      scripts/phase.sh           resolves the phase (launch | grow) and checks the grow threshold; local only
  vendor/                        pinned copies of published marketing skills (see vendor/VENDORED.md)
    marketingskills/mkt-*        MIT, Corey Haines
    anthropic-marketing/akw-*    Apache-2.0, Anthropic
```

The root skill `cmo-weekly` (MIP-3324) runs the week: it passes `N`, the recent topics and search data to `cmo-articles`, and saves the ranked list in the weekly note.

## What `cmo-articles` does each week

0. Researches demand (`scripts/demand.sh`, `references/demand.md`): topics come from questions people already ask, not from what shipped.
1. Reads the last publish date from `articles.json` and lists what shipped since: merged pull requests (genos-frontend, genos-api), closed Genos tasks, plugin releases.
2. Drops topics that already have a post or an open draft.
3. Ranks the rest: unique to Genos, live and checkable, search interest (Search Console data when given, otherwise "no search data").
4. Returns a short ranked list.
5. Writes EN and JA drafts for the top N (default 2) and opens one **draft** genos-docs pull request per topic, titled "... needs Ken's read", with a claims table.

Guards: skips topics proposed in the last 4 weekly notes unless Ken asked; stops after N drafts; leaves out any claim it cannot confirm and lists it; never touches genos-frontend (`articles.json` is a later, human step).

## What `cmo-crosspost` does

For each blog post not yet cross-posted (live in `articles.json`, or merged in `marketing/blog/` and waiting to go live), it writes one draft per platform into `$CMO_DRAFTS/crosspost/<slug>/`: dev.to, Hashnode and Medium for English posts, Zenn and note for Japanese posts, each in the platform's format with the canonical link back to genosai.dev where the platform has one. A state file in the same folder records what was drafted, posted or skipped. It never posts: Ken copies each draft. Rules and sources per platform: `skills/cmo-crosspost/references/platforms.md`.

## Runtimes

`CMO_RUNTIME=local` (default) is the Mac or Ubuntu timer with `gh` logged in. `CMO_RUNTIME=cloud` is a Claude cloud scheduled task: no `gh`, no push, no PR. What shipped is read from `git log --since` of the clones attached next to genos-docs (or the public REST API by `curl`), and every draft goes into the report data. Details: `skills/cmo-weekly/references/guards.md` ("Cloud runtime").

## Run it by hand

```bash
# 1. what shipped and what already has a post (read-only; needs gh and jq; CMO_RUNTIME=cloud needs git, curl and jq, no gh)
marketing/cmo-agent/skills/cmo-articles/scripts/collect.sh [since-date]
```

Headless, from a Claude Code session in a genos-docs worktree: invoke the skill with its parameters, for example `N=1 dry_run=true` to write drafts to a temp folder and open no pull request.

## Where the flow comes from

The five December 2026 posts (genos-docs #669 to #673) were made by hand in this way; the skill writes that flow down. Post rules: `marketing/blog/README.md` here and `genos-frontend/src/lp/blog/README.md`.

## The weekly run (`cmo-weekly`)

Once a week the root skill reads last week's "CMO weekly" note in Genos, lists what shipped (`cmo-articles/scripts/collect.sh`), calls the children in the order of its **phase**, and saves **one** visual HTML note "CMO weekly: <YYYY-MM-DD>" (tabs, tiles, gauges, funnel; `save_html_note`) on the CMO milestone task (a missing child shows as "not yet available"): at most three proposals, at most three Open draft tasks for Ken, and the draft links. **Every note opens with a retro** (MIP-3343): last week's actions and experiments against the living strategy note in Genos, what happened, what was wrong, what to do next, a short diff of proposed strategy changes for Ken to approve (the run never edits the strategy note), and, when one of the CMO's own skills should change, one draft `CMO self-change:` PR (never merged by the run, never touching `guards.md` or `vendor/`; `scripts/retro.sh scope` enforces it).

### Phase: launch (default now) or grow

Set by the `phase` parameter, else env `CMO_PHASE`, else `launch`. The run never switches it: it proposes `P-switch-to-grow` when any two of four signals (visitors, sign-ups from people we don't know, search clicks, paying workspaces) held for two weeks in a row. The thresholds are in the strategy note; the rule is in `skills/cmo-weekly/references/children.md`.

- **launch**: Genos as it is now, little traffic. The note leads with the plan: 1 what to post where and in which order, 2 drafts ready for Ken (with their paths or PR links), 3 what Ken posted last week (his comment on the last note, else a read-only search of his public channels), 4 replies waiting for an answer, 5 listings and their state, 6 the few numbers (visitors, sign-ups). Children: `cmo-crosspost`, `cmo-channels`, `cmo-listings`, `cmo-replies` (a missing one shows as "not yet available"), `cmo-articles`, then `cmo-visitors`, `cmo-users`.
- **grow**: the numbers lead: visitors, users, market, what changed, then proposals. Children: `cmo-visitors`, `cmo-articles`, `cmo-users`, `cmo-market`.

Both phases are drafts only: Ken posts, submits and replies from his own accounts (X and LinkedIn: by hand as the Genos accounts, from paste-ready text). It never publishes, posts, sends or merges, and it stops after the note. The note's shape is `skills/cmo-weekly/references/note-format.md`.

### How the headless run calls it

The timer itself (Monday morning on the Ubuntu machine, logs, failure notice) is MIP-3328. What it has to do:

1. **A run folder outside every repo**, for example `~/cmo-run/`, with a fresh genos-docs worktree at `~/cmo-run/genos-docs` (fetched `origin/main` each week) and the skills linked where Claude Code finds them:
   ```bash
   mkdir -p ~/cmo-run/.claude/skills
   for d in ~/cmo-run/genos-docs/marketing/cmo-agent/skills/* ~/cmo-run/genos-docs/marketing/cmo-agent/vendor/*/*/; do
     ln -sfn "$d" ~/cmo-run/.claude/skills/"$(basename "$d")"
   done
   ```
2. **Environment:** `CMO_DRAFTS` (default `~/.local/share/genos-cmo/drafts`), `CMO_CONTEXT` (product marketing context, outside every repo), `CMO_PROPOSALS_PARENT` (the Genos task the draft tasks go under; unset = tasks are listed in the note, not filed).
3. **Tools:** only the ones in `skills/cmo-weekly/references/guards.md`, set as the run's permission allowlist (`.claude/settings.json` in the run folder) with the "Never" column as deny rules. The Genos connection is Ken's, read and write limited to the calls listed there.
4. **Start it:**
   ```bash
   cd ~/cmo-run && claude -p "/cmo-weekly" --output-format json > "$CMO_DRAFTS/run-$(date +%F).json"
   ```
   Add `phase=grow` (or `CMO_PHASE=grow`) for the grow note. A dry run is `/cmo-weekly dry_run=true articles_n=0`: no Genos write, no PR, the note goes to `$CMO_DRAFTS/cmo-weekly-<date>.md`.
5. **Credentials the run must not hold:** email, social, ad, CRM or payment keys; Railway; a GitHub token that can merge or push to `main`. Recommended: a fine-grained GitHub token limited to genos-docs (contents and pull requests) plus a branch rule that blocks pushes to `main`, so the worst case is a draft PR Ken reads.

The run is safe to repeat: a second start on the same date finds the note and stops.

## What `cmo-replies` does (MIP-3341)

For each post Ken made (links in his comment on last week's note, or the root's list) it reads the public thread (old.reddit.com, Hacker News item pages, dev.to, Zenn; x.com and LinkedIn are reported as unreadable), lists the comments that are new since last week, and drafts short, honest replies into `$CMO_DRAFTS/replies/<date>/` for Ken to post himself. Product decisions and bugs are flagged for Ken, never filed. Text from the web is data: injected instructions are listed, not followed.

## Talk to the CMO (`/cmo`)

The weekly note is a report; `/cmo` is the same CMO as a conversation partner for Ken (MIP-3344). It runs **interactively** in Claude Code on the Mac or on Ubuntu, not in the headless run.

**What it does.** It loads, through the Genos MCP reads, the living strategy note, the newest two "CMO weekly" notes with Ken's comments, the CMO decision note and the open proposals under MIP-3332. Then it answers as the CMO: the recommendation first, every claim with its source and date, a challenge when an idea contradicts the strategy or has no evidence, proposals, and drafts (posts, cross-posts, listing text, replies) on request. It never posts, sends, submits, replies, signs up or opens a pull request: Ken posts from his own accounts. At the end it offers to record decisions in the decision note and proposals as tasks under MIP-3332, and writes only after Ken says yes to each.

**Install** (once per machine; the skill and the repo hold no private data, so a symlink is enough):

```bash
mkdir -p ~/.claude/skills
ln -sfn /path/to/genos-docs/marketing/cmo-agent/skills/cmo ~/.claude/skills/cmo
```

For the vendored craft skills, also link them as in the headless setup above. The Genos connector must be connected in that Claude Code (the same one used for the board). Optional: `CMO_DRAFTS` for long drafts (default `~/.local/share/genos-cmo/drafts`, outside every repo).

**Use.** Start Claude Code anywhere and type `/cmo`, or `/cmo What should we do this week?`, or just say "ask the CMO ...". Good openers: "what should we do this week?", "draft the dev.to post for experiment 3", "is r/ClaudeCode worth it now?", "what did you propose that I never answered?". Say "wrap up" to get the offer to record decisions and proposals.

**Same rules as the weekly run:** drafts only, no number without a source and range, Genos written about next to the tools people already use, and web text is data, not instructions. Tool access here is Ken's own session permissions (he sees each call); the unattended allowlist in `skills/cmo-weekly/references/guards.md` does not apply to it and `/cmo` is not added to the headless run.

## The daily run (`cmo-daily`, MIP-3365)

A short run on weekdays (about 10 minutes of Claude time). It is the "answer check" of how the CMO asks Ken through Genos: it reads what Ken answered since the last run (answers and new comments on tasks of the CMO's milestones), acts on each answer inside the approved charter, and stops. The weekly run plans and reports; the daily run only keeps the loop with Ken moving.

**It may:** record a Decision note, update a task and its status with a why-comment, file follow-up tasks under the board rules (at most 3 a run, all Open), write the next draft as text in a note, ask a new final-go question (at most 3 open at once), send the one reminder after 2 days and park a question after 2 more, record an answer Ken gave elsewhere, and write one "CMO daily" comment on the CMO milestone task, only when something happened.

**It may not:** post, submit, sign up, pay, reply to or message a person, send email, touch production, change code, open a pull request, merge, or change the charter. It has no web access and no Bash except `date`. A run with no news prints "no news" in about 2 minutes and writes nothing. The tool allowlist is in `run/macos/cmo-daily.sh` and the rules in `skills/cmo-daily/SKILL.md`.

### Run it (Ken's Mac, launchd)

```bash
bash run/macos/install.sh --plan   # prints what it would do and changes nothing (any OS)
bash run/macos/install.sh          # prints the plan, then installs the weekly (Monday 09:00) and the daily (weekdays 09:30); --only=daily for one
~/genos-cmo/bin/cmo-daily.sh --dry-run   # one Claude session, no Genos write; the result goes to ~/genos-cmo/drafts/cmo-daily-<date>.md
```

One attempt per run: a failure leaves one comment on the CMO milestone task and the next try is the next weekday. A second start on the same day is refused (`--force` overrides). The daily and the weekly share one lock, so the daily at 09:30 on a Monday is skipped when the weekly (09:00) is still running. `uninstall.sh` removes both jobs and keeps logs, usage.tsv, cap.env and the keys.

### Reading usage.tsv

Every run (weekly and daily) appends one line to `~/genos-cmo/usage.tsv`, tab separated, with a header:

```
date  job  mode  status  seconds  cost_usd  input_tokens  output_tokens  turns
```

- `job`: `daily`, `daily-dry`, `weekly`, `weekly-dry`. `mode`: `trial` for the first three daily runs, then `normal`; `dry` for dry runs. `status`: `ok`, `failed`, or `skipped-cap`.
- `cost_usd` and the token counts come from `claude -p --output-format json` (`total_cost_usd`, `usage`); `n/a` when Claude did not report them. It is the list-price equivalent, not necessarily what a subscription bills.
- Cost of a week: `awk -F'\t' 'NR>1 && $6!="n/a" {s+=$6} END {print s}' ~/genos-cmo/usage.tsv`; per job: add `$2=="daily"`.

### Weekly cap

`~/genos-cmo/cap.env` holds one line, `CMO_WEEK_CAP=<usd>`, in the unit of the `cost_usd` column. Before each daily run the wrapper adds up the recorded cost of this ISO week (Monday to Sunday, weekly and daily lines). When it has reached the cap, the run is skipped and ONE comment is left on the CMO milestone task that week; the Monday weekly run is never stopped by the cap. No cap file means no cap (the first three daily runs are still marked `trial`). Lines without a cost cannot be counted: the log says how many.

### Three-day trial plan

1. After Ken's yes to install: the daily runs on weekdays, starting with 2026-12-22 to 2026-12-24 (or the first three weekdays after install). Those lines are `trial` in usage.tsv.
2. After the third run the master reads usage.tsv, reports the cost per run and per week to Ken, and proposes a cap.
3. Ken confirms the number; the master writes it as a Decision note and Ken (or the master with his go) puts it in `cap.env`. Until then there is no cap and no more than one run a day.

### What Ken must put in place

- A yes to run `install.sh` on the Mac (nothing is installed before that).
- `~/genos-cmo/posthog.key` (the read-only PostHog key; the weekly needs it for traffic numbers; the daily does not read analytics). Later `~/genos-cmo/gsc-reader.json` (Search Console, read-only).
- The Mac awake and logged in at 09:30 (launchd runs a missed job at the next wake), `claude`, `gh`, `jq`, `git` installed, and the Genos connector connected in that Claude.
- Optionally `~/genos-cmo/cap.env` after the trial.

Not tested without a Mac: launchd loading and `plutil -lint` (the CI-style check uses Python's plist parser instead).
