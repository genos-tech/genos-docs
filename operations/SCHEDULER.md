# Member scheduler

How a member's own schedules run. Written for MIP-1147 (step 1 of the member
scheduler, MIP-598, milestone MIP-1068). Code: genos-api `origin/services/schedules.py`,
`origin/management/commands/schedule_tick.py`, `origin/models/common/schedule_models.py`.

**What exists (2026-11-07):** the table, the arithmetic and the tick (MIP-1147), the first two
jobs (MIP-1148, "The jobs"), delivery to the Inbox (MIP-1149, "Delivery: the Inbox"), the MCP
tools (MIP-1151, `MCP_SERVER.md` §3.10) and the REST API behind Settings > Schedules
(MIP-1150, "The REST API"), two more jobs (MIP-1152, "The jobs") and a fifth, `project_updates` (MIP-628, 2026-11-16), the two suggested schedules
(MIP-1152), created for every member without being asked (MIP-1178, "Suggested schedules"), and
retention for reports (MIP-1159). Scheduled reports are **Core and up** (MIP-1213, 2026-11-08, "Plans"). Until the `schedule-tick` Railway service has its
variables and a first heartbeat, a schedule is saved but nothing runs it (see "Running the scheduler on Railway").

**What changed on 2026-11-24/25 (milestone MIP-2345):** jobs gained an opt-in "by Genos AI" mode
(MIP-2350, [genos-api #1257](https://github.com/genos-tech/genos-api/pull/1257)); AI reports may be
posted into shared chats, with the cost shown only to the owner (MIP-2351,
[genos-api #1262](https://github.com/genos-tech/genos-api/pull/1262)); the HTML-note save became a
shared service ([genos-api #1256](https://github.com/genos-tech/genos-api/pull/1256), MIP-2352); and a
new job, `ai_dashboard`, keeps one living HTML page per dashboard
([genos-api #1261](https://github.com/genos-tech/genos-api/pull/1261), MIP-2353). They are described in
"Architecture at a glance" right below. The older sections of this page are corrected where they
disagreed with the code.

## Architecture at a glance (genos-api `main`)

This section was checked against genos-api `main` at `efa9b28a` (2026-11-25); the dashboard parts, the
switches and the cron variables were checked again at `b4d6aae2` (2026-11-27). Only merged work is
described as built.
This is the API side: it does not describe the screens of genos-frontend.

### One run, end to end

```mermaid
flowchart TD
    cron["Railway cron service 'schedule-tick'<br/>every 5 minutes"] --> tick["manage.py schedule_tick<br/>sync_plan, run_due, seed_pending"]
    tick --> claim["claim each due MemberSchedule<br/>skip if over 3 h late"]
    claim --> chat_gate{"posts to a chat AND<br/>AI is on for these params?"}
    chat_gate -- yes --> audience["schedule_audience.problem<br/>(before any model call)"]
    chat_gate -- no --> job
    audience -- refused --> fail["run fails in words,<br/>nothing spent"]
    audience -- allowed --> job
    job["job.run(ctx, params)<br/>as the schedule's owner"] --> ai{"ai_sentences true?"}
    ai -- no --> report["Report (plain)"]
    ai -- yes --> gates["report_ai gates:<br/>REPORT_AI_SENTENCES, cost meter,<br/>credentials, credits, demo cap"]
    gates -- "a gate says no" --> plain["plain Report + ai_skipped code"]
    gates -- ok --> call["one metered model call<br/>surface 'schedule'"]
    call --> report
    plain --> report
    report --> note{"job.delivers_note?<br/>(ai_dashboard)"}
    note -- yes --> save["deliver_note: render page,<br/>html_notes.save_page"]
    note -- no --> deliver
    save --> deliver["schedule_delivery.deliver"]
    deliver --> where{"deliver_channel set?"}
    where -- no --> inbox["Inbox item type 10<br/>(report + cost block)"]
    where -- yes --> chatmsg["chat message (report only)<br/>+ cost-only Inbox item for the owner"]
```

Code: `origin/management/commands/schedule_tick.py` (the entry point), `origin/services/schedules.py`
(`run_due`, `_execute`), `origin/services/schedule_jobs/` (the jobs), `origin/services/report_ai/`
(the AI part), `origin/services/schedule_delivery.py` and `origin/services/schedule_dashboard_note.py`
(delivery).

Things the runner guarantees (all in `schedules._execute` and `run_due`):

- The job runs inside its own savepoint, and the delivery in a second one. A job that called a model
  has already recorded its spend when it returns, so a delivery that fails does not roll the spend
  record back. A job flagged `unwrapped` (only `run_skill`, a long model loop) has no savepoint at
  all, so the record of money already charged survives a crash.
- When a schedule posts to a chat and AI is on for its params, the audience rule is checked **before**
  the model is called, so a person added to the chat since the schedule was saved stops the run before
  anything is spent.
- A run is claimed, and a live run refreshes a heartbeat; a claim whose heartbeat stopped for 60
  seconds is taken over (`HEARTBEAT_STALE`; a claim with no heartbeat, 15 minutes: `STALE_CLAIM`,
  see [Run now](#run-now-where-it-runs-mip-2457)). A run more than 3 hours late is skipped and
  recorded (`LATE_GRACE`); three failures in a row pause the schedule
  (`MAX_FAILURES`). A scheduled run is keyed by `(schedule, run_at)`, so a repeat after a crash
  delivers once.

### The job catalog

`origin/services/schedule_jobs/__init__.py` holds the registry (`JOBS`). Each job says whether it can
use AI (`uses_ai`, `ai_when`) and who may read its report in a chat (`share_project`, `share_team`,
`share_chats`, `ai_in_private_chat`).

| Job key | AI mode (`ai_sentences: true`) | Posted into a chat read by other people |
| --- | --- | --- |
| `what_to_do_today` | one short sentence under tasks whose comments or history explain their state ("AI sentences in `what_to_do_today`", below) | never: it is about the owner (Inbox, or a chat only the owner is in) |
| `what_you_did` | none (a log) | never: about the owner |
| `what_is_left` | a 2 to 4 sentence summary of the report | never: about the owner |
| `project_updates` | a 2 to 4 sentence summary of the report | only if every reader of the chat is on that project |
| `milestone_updates` | a 2 to 4 sentence summary of the report | only if every reader is on the milestone's project |
| `team_activity` | a 2 to 4 sentence summary of the report | only if every reader is on the team (no guest, no external member) |
| `chat_catch_up` | none (it promises never to show what was said) | only if every reader is in the group chat it names (optional `channel_id`, MIP-2348) |
| `run_skill` | always AI (it runs a skill; offered only while `GENOS_SKILLS` is on) | only a chat the owner is in alone |
| `ai_dashboard` | one optional summary paragraph on the page; a page made by a skill is always AI | `kind` `project` or `milestone`: as `project_updates`; `kind` `mine`: only a chat the owner is in alone |
| `scheduled_message` | none (not a report: it posts the member's own message) | any group chat (public too) or project chat the owner is a member of; never the Inbox ("Scheduled message", below) |

The four "summary" jobs and `ai_dashboard` share `ai_sentences` (a boolean, **absent means off**) and use
`report_ai.narrative`, which reads only what the report already shows, so the prompt holds nothing the
reader could not see in the card. `what_to_do_today` has its own sentence-per-task step
(`report_ai.sentences`). Migration `0267` pinned an explicit `true` on the `what_to_do_today` schedules
that existed when AI became opt-in (MIP-1969), so they kept their behaviour.

The client shows the choice as a "Scheduled job" / "Scheduled job by Genos AI" mode
([genos-frontend #1351](https://github.com/genos-tech/genos-frontend/pull/1351), MIP-2349); the API is
unchanged by it, and the job catalog (`schedule_views`) tells the client which jobs are `usesAi`.

### AI mode: switches, credits and the cost meter

```mermaid
flowchart LR
    on["ai_sentences = true<br/>(the member's choice, per schedule)"] --> s1["1. REPORT_AI_SENTENCES<br/>operator switch, off unless true"]
    s1 --> s2["2. AI_COST_METER on<br/>no unrecorded spend, ever"]
    s2 --> s3["3. model credentials<br/>present in this process"]
    s3 --> s4["4. credit_block<br/>the member still has AI credits"]
    s4 --> s5["5. demo_block<br/>demo visitor's daily cap"]
    s5 --> go["one metered call<br/>effort = low / medium / high"]
```

Code: `origin/services/report_ai/llm.py` (`preflight`, `credit_block`, `demo_block`, `complete`),
`effort.py`, `narrative.py`, `sentences.py`, `estimate.py`.

- **Two `REPORT_AI_*` switches, both off unless set to true**, so merging code never spends.
  `REPORT_AI_SENTENCES` gates the AI part of every scheduled report, the sentence-per-task and the summary
  alike. `REPORT_AI_DASHBOARDS` ([genos-api #1267](https://github.com/genos-tech/genos-api/pull/1267),
  MIP-2355) is needed **on top of it** for the summary of a built-in dashboard; without it that page is
  filed plain (`operator_off`). A dashboard made by a skill is gated by `GENOS_SKILLS` instead, like
  `run_skill`, and not by either `REPORT_AI_*` switch.
- **No gate ever fails a run.** Each one makes the run a plain report and sets `ai_skipped` to a code:
  `operator_off`, `cost_meter_off`, `model_unavailable`, `no_model_for_level`, `call_failed`,
  `no_credits`, `demo_limit` (`report_ai.llm`), or `cached` when the same prompt was already answered.
  The card says "No AI used"; only `no_credits` is shown to the member with its reason.
- **Credits.** `surface=schedule` is in `billable_surfaces` of `apis/credit_policy.yaml` (decided
  2026-11-22, MIP-1960): a run that made the model call posts one charge, like any other AI use. At zero
  credits (when credits are the limit, `credit_ledger.credits_authoritative()`) the call is skipped and
  the plain report says so. Behaviour on an unreadable balance: see Genos.
- **The cost meter.** Every call goes through `metered_request(surface="schedule")`, so each
  `AiSpendEvent` and the `AiRequestCost` row carry the surface and the effort. A job that can use AI must
  name the request that paid (`Report.ai_request_id`) or say why it spent nothing (`ai_skipped`); if it
  names neither, `inbox_ai.require_cost` raises and **nothing is filed or posted**. The cost is stored as
  the `ai` block on the Inbox item (`item_optionals["ai"]`, never in `item_body`, which a model can read).
  Spend purposes are `report_sentences` and `report_narrative`.
- **Effort.** A schedule's `ai_effort` (`low`, `medium`, `high`, or blank for the job's default) picks
  the model rung and a thinking budget of 0, 0 or 512; it is held to the plan's ceiling. The default is
  `low` for the four summary jobs, the dashboard and `what_to_do_today`, and `medium` for `run_skill`.
  That includes a dashboard made by a skill.
  The cost estimate in the catalog is computed from prompt size and catalog prices; no model is called
  to make it (`estimate.py`). It is made from the size of a report summary, so the form shows none for
  "Run a skill" or for a dashboard made by a skill.
- **"Run now"** on a job that spends AI is limited to 3 a day per schedule (`AI_RUN_NOW_PER_DAY`).

### Delivery and who may read what

`schedule_delivery.deliver` is the one function the runner calls:

- **Inbox (default).** One Genos-report item (type 10) for the owner, with the report and, when AI was
  used, the cost block. Owner only.
- **A chat (`deliver_channel`, MIP-1420).** The report is posted as one author-less message (no push, no
  ring). The audience rule is `origin/services/schedule_audience.py`, run when the schedule is saved and
  before every run:

```mermaid
flowchart TD
    start["report for a chat"] --> basic{"chat is a group or project chat,<br/>not archived, not external,<br/>not a public group chat?"}
    basic -- no --> refuse["refused in words"]
    basic -- yes --> alone{"only the owner reads it?"}
    alone -- yes --> okay["allowed (as private as the Inbox)"]
    alone -- no --> skill{"run_skill with AI on?"}
    skill -- yes --> refuse
    skill -- no --> kind{"which kind of job?"}
    kind -- "about the owner" --> refuse
    kind -- "project / milestone / dashboard of a project" --> proj["allowed if every reader<br/>is on that project"]
    kind -- "team_activity" --> team["allowed if every reader<br/>is on the team"]
    kind -- "chat_catch_up" --> grp["allowed if every reader is<br/>in the chosen group chat"]
```

  An AI part does **not** change who may read a report: it follows the rule of its own kind (MIP-2351).
  The one exception is `run_skill` (it runs on the owner's own skills and data), which goes only to a chat
  the owner is in alone. Refusals say "not everyone", never who.
- **Cost is owner-only ([genos-api #1262](https://github.com/genos-tech/genos-api/pull/1262)).** The chat
  message never carries a cost line. After the message, in the same transaction, `_file_cost` files a
  cost-only Inbox item for the owner (text of the form `Posted in CHAT. Only you see this cost. AI usage:
  0.12 credits.`, plus the `ai` block), and the cost is kept on the schedule's `last_result["ai"]`, so Plan & usage, the
  one-click switch and the daily limit on hand-made runs see it as before. No push.
- **If the chat changed while the model ran** (someone joined it, the owner left), the report that
  already cost something is filed in the Inbox with its cost instead of being posted, so the spend is
  never lost (`deliver`).
- A quiet scheduled run files and posts nothing, unless it paid for AI (MIP-1417, below).

### The shared HTML save service and the `ai_dashboard` job

```mermaid
flowchart LR
    mcp["MCP tool save_html_note<br/>(needs HTML_NOTES)"] --> svc["services/html_notes.save_page"]
    dash["ai_dashboard delivery<br/>schedule_dashboard_note.deliver_note"] --> svc
    svc --> checks["plan limits: page size, storage quota,<br/>saves per hour, monthly note quota<br/>access, archived check"]
    checks --> scan["page scan (advice, not a boundary)"]
    scan --> store["note + NoteHtmlRevision<br/>keeps the last 20 revisions"]
    store --> push["push_note_body_now<br/>(replace only: refresh an open editor)"]
```

- **`html_notes.save_page(args, ctx)`** ([genos-api #1256](https://github.com/genos-tech/genos-api/pull/1256),
  MIP-2352) is the create-or-replace core that used to live in the MCP tool. The tool is now a thin wrapper
  that checks the `HTML_NOTES` switch and calls it. The service itself does not read that switch, so a
  caller inside the API (the dashboard delivery) is not blocked by the MCP feature flag. Order: the plan
  first (Free gets a suggestion and nothing is stored: HTML notes are Core and up), then size and title,
  then access, the monthly note quota, the storage quota, the hourly rate, and only then the scan.
  Core: 512 KB per page, 200 MB of HTML storage, 30 saves an hour; Pro and up: 1 MB, 1 GB, 60
  (`html_note_limits.HTML_NOTE_LIMITS`, the one table). The number of HTML notes is not limited. Replacing
  never converts an ordinary note.
- **The readable text** (an HTML note's body: what `get_note` returns and search indexes) leaves out text
  the page's own markup hides (MIP-2694, `services/html_hidden.py`): inline `display:none`,
  `content-visibility:hidden`, `visibility:hidden`, `font-size:0`, `opacity:0`, the `hidden` attribute, and
  the same SVG attributes. So a tab or panel hidden that way is not found by search. NOT covered: rules in a
  `<style>` block or set by a script, off-screen or clipped boxes, text in the background's colour, tiny
  non-zero sizes, closed `<details>`, `hidden="until-found"`, `aria-label` and SVG `<desc>`. It is not a
  security boundary. The page is stored and shown unchanged, and a note saved before this keeps its body
  until it is saved again.
- **HTML storage** (MIP-2453) is the `size` of every kept `NoteHtmlRevision` (20 per note) of the HTML notes
  a member **owns**: personal, task and chat, in every team (`html_note_limits.storage_used`, one query).
  A save is refused when it would take the usage past the quota; nothing is stored. A replace frees the
  revision it pushes past 20, so a save that adds nothing is always taken, also by a member already over
  the quota (after a downgrade): a daily dashboard stops growing once it has 20 revisions. A replace of
  someone else's note counts against the **owner** and is checked against the owner's quota (Core's, when
  the owner's plan no longer has HTML notes); the editor is told no numbers, and that save is counted in
  the editor's hourly limit before the check. Deleting a note frees its revisions at once. Two saves at the
  same moment can each pass the check, by at most the pages in flight. `/agent/features/` sends
  `html_notes.max_storage_bytes` and `used_bytes` for Settings → Plan & Usage, and the plans endpoint
  sends `html_pages` (renamed from `html_notes`, so a web client built for the page count drops those
  rows instead of failing).
- **`ai_dashboard`** ([genos-api #1261](https://github.com/genos-tech/genos-api/pull/1261), MIP-2353): `kind`
  `milestone`, `project` or `mine` (my progress); `period` `week`, `month`, `quarter` or `year`, which is
  a **data window** of 7, 30, 91 or 365 days and not a new recurrence; an optional `focus`; and
  `ai_sentences`. The job reads the numbers through the agent's own summary tools (`get_milestone_summary`,
  `get_project_summary`, `get_my_throughput`) and returns a normal `Report` plus a `dashboard`. The page is
  rendered by the server (`services/dashboard_page.py`): everything a person or the model wrote is
  HTML-escaped, there is no script of the page's own and no network, and the model only adds the escaped
  summary (one or two sentences are shown). What the page looks like: "Layout" below.
- **`deliver_note`** (`schedule_dashboard_note.py`) runs before `deliver`. The first run creates one
  personal HTML note for the owner; every later run **replaces** its page (20 revisions kept), so a
  dashboard is one living note. Its id lives in the server-set `MemberSchedule.output` (migration `0293`,
  never in `params`, so a member cannot point a schedule at someone else's note). The run is keyed by
  `(schedule, run_at)`: a repeated tick saves once, "Run now" replaces on each press. The Inbox item or chat
  message then carries a link to the note.
- **The Inbox item is only a pointer** ([genos-api #1293](https://github.com/genos-tech/genos-api/pull/1293),
  MIP-2419). A run that saved a page files the dashboard's name and one link, "Dashboard page":
  `text` is "Dashboard page" (what a push shows), and the single section has no heading, so the card draws
  just the link. No summary, numbers, lists or written text: the page holds them. The AI cost and the "no AI
  credits" reason stay in `item_optionals`. A chat's notice is not affected (title, one summary line, note
  chip). A dashboard run that saved no page (a skipped skill run) is filed as an ordinary report with its reason.
- **Which Notes address** (MIP-2408). A page in a team folder is linked as `/workspace/notes/team/<id>`
  (report link; chat chip `noteKind: team`; the Custom dashboards tab, by `inTeamFolder` in
  `GET /api/v2/schedules/dashboards/`), so Notes opens Team Notes at it. Elsewhere `/workspace/notes/my/<id>`
  (`shared` for a teammate).
- **Failure modes.** A note that was deleted, or that its owner can no longer open, **pauses** the
  schedule with `paused_reason = "note"`; resuming makes a new note. A plan limit or a refused save fails
  the run with the service's own sentence. A Free member cannot save the schedule at all
  (`ai_dashboard._check_params`).
- **Who reads the page** (`ai_dashboard.audience_problem`,
  [genos-api #1265](https://github.com/genos-tech/genos-api/pull/1265), MIP-2354). `save_to` (`me`,
  `personal_folder`, `team_folder`) with `folder_id` chooses where a new note lands; once the note exists
  the schedule cannot move it. The page names only what **every** reader of the note may open. A project or
  milestone page is refused when a reader is outside that project, and `mine` counts only the projects all
  readers are on. Checked when the schedule is saved and again before every run.
- **A page made by a skill** (`source = "skill"`,
  [genos-api #1286](https://github.com/genos-tech/genos-api/pull/1286), MIP-2399): params `skill_id`, the
  pinned `version_no` and an optional `input`. The skill runs as in `run_skill` (published version,
  read-only tools, the member's credit budget) and answers with **one JSON object, never markup**;
  `skill_dashboard.parse_dashboard` cleans every field and the server draws the page. Only the owner may
  read such a page (more than one reader is refused at save and before the model is called). A bad or empty
  answer, or credits running out, keeps the previous page. Every run is an AI run: no summary cache.
- **Only your own or an installed skill** (MIP-2589): a schedule that runs a skill (`run_skill`, or a page made
  by one) is saved and run only for the owner's own skill or one they installed. If it was uninstalled, the
  run fails with a sentence saying where to install it, and runs again at its next time once installed.
- **A starter skill** (MIP-2409): the official skill `dashboard-page`, tagged `template` and `dashboard`, so a
  member has one to install from the Genos Hub (or copy; it is not a default install, MIP-2589). Its runbook is `skills/genos/dashboard-page/` here; its in-app text is
  genos-api `scripts/official_inapp/dashboard-page.md`. It appears after the catalog is rebuilt from the plugin
  release and `manage.py sync_official_skills --apply` has run.
- **Layout** (MIP-2420). A page is a list of typed **blocks** the server draws in HTML and CSS (no text
  inside a drawing, so it stays readable at 390 px): `hero` (progress ring), `headline`, `numbers`,
  `status`, `meters`, `workload`, `timeline`, `attention`, `clear`, `trend`, `done`, `bars`, `table`,
  `list`, `text`. Each built-in kind has its own layout (`schedule_jobs/dashboard_blocks.py`):
  - milestone: progress and verdict, status bar, needs attention, due-date timeline, workload, done lately;
  - project: headline numbers, one meter per milestone, status, pace, workload, needs attention, done lately;
  - my progress: closed against the period before, needs you, next up, done lately.
  The page's own words and dates are in the owner's UI language (7 locales, `dashboard_strings.py`).
  Every task named in a block, and the open work's counts, passed `visible_tasks`; the totals are the
  summary tools' own, as before. The `stats` and `lists` of the job's
  data are unchanged and still make the chat notice and the Inbox item. `data_fingerprint` covers the
  blocks, so an unchanged page spends no AI. Data without `blocks` still renders.
  - **Verdict** (`dashboard_page.verdict`): "Done" when nothing is left and "Past due" after the due date
    with work left. Otherwise nothing is judged in a milestone's first 7 days. With no closes in the last 14
    days it says "No recent progress" if the due date is within 30 days; with 1 or 2 it says nothing. With 3
    or more, a finish date is worked out at that pace: on or before the due date is "On track", late by no more
    than 20% of the remaining days (at least 3) is "Tight", later is "At risk". Without a due date only the
    finish date is shown. It assumes no new tasks. A skill's page gets no verdict.
  - **A skill** chooses blocks and their order from a fixed set, data only, at most 7, each with its own
    limit (`skill_dashboard.BLOCK_LIMITS`); unknown blocks and keys are ignored.
- **Links** (MIP-2417). A row, number or title may carry `ref {kind, id}`; `services/dashboard_links.py`
  alone turns it into a `/workspace/...` path, from the database row, and only when **every** reader may
  open it. A skill's `ref` is kept only for an id that a Genos tool returned in that run. The delivery
  saves the revision with `NoteHtmlRevision.server_rendered = true` (migration `0295`); only then does the
  page route add the interactive script and serve the page under a nonce-only `script-src`. Any other save
  of the page clears it. The sandbox stays `allow-scripts` alone.
  - **A link in any HTML note** (MIP-3044). Before, only such a page had the click script, so a link in a page
    that a person or an AI app saved navigated the frame itself and the viewer's self-navigation guard
    replaced it with "This page tried to open another page". Now the first script of EVERY page catches a
    browser-made click on a link whose `href` is an `http(s)` address or a `/workspace/...` path, cancels
    the navigation and posts the `href` with the load's nonce; the frame endpoint answers `links: true` for
    every page. The viewer checks the address again (`htmlNoteOpenTarget`: its own list of app routes, `http(s)`
    only, no credentials, no whitespace, at most 2,048 characters; the app's own origin must be one of the
    routes, with no query or fragment) and opens it through the same door as a link in a note's text: an app
    route as the in-app preview, any other address in a new tab with no opener. A page's own `a.click()` is
    not a browser-made click, so it still hits the guard. `#anchor`, `mailto:` and `javascript:` links are not
    touched. The sandbox is unchanged (no popups, no top navigation).
- **Interactive parts** (MIP-2452). A reader can open a "+N more" (attention cards, due-date timeline, done
  lately), sort the timeline by due date, status or owner, filter it by status or person and the attention
  cards by person, sort a table by a column, hover, tap or arrow through chart values, and fold a section.
  Nothing is saved.
  - **One fixed script.** `services/dashboard_ui.js` is the same bytes on every page. The page route adds it,
    in its own element with the load's CSP nonce, only to a `server_rendered` revision. The saved HTML holds
    no script, so free-form HTML notes never get it. Neither the policy nor the sandbox changed.
  - **Data only through markup.** The renderer writes escaped `data-gd-*` attributes (listed in the module
    note of `dashboard_page.py`); the script only moves, hides and shows what is there. Old revisions get
    today's script, so keep those names stable.
  - **Without script** the page reads as before. Held-back rows and the controls sit in `<template>`
    elements, which are not drawn and which the note's search text does not read.
  - **Held-back rows** come from the same `visible_tasks`-filtered set as the drawn ones, capped at 12 per
    card, 22 on the timeline and 5 under done lately, and are linked after the drawn rows. They and the
    rows' `owner` are left out of `data_fingerprint`, so adding them spends no AI.
  - A page saved before this shows the controls from its next run.

```mermaid
sequenceDiagram
    participant J as ai_dashboard job
    participant N as note (server_rendered)
    participant V as HtmlNoteView
    participant F as sandboxed frame
    J->>J: link_page: path only if every reader may open it
    J->>N: save_page(..., server_rendered=True)
    V->>N: GET .../html/frame (note ACL): path, nonce, links
    V->>F: iframe src=/h/token (sandbox allow-scripts)
    F-->>V: click posts {path, nonce}
    V->>V: check frame, nonce, allowed route
    V->>V: open preview or navigate (the app's own ACL applies)
```

- **Chat notice** ([genos-api #1267](https://github.com/genos-tech/genos-api/pull/1267), MIP-2355): a
  dashboard posted to a chat is a short notice (title, one line, a link to the note), not the report.
- **Over MCP** ([genos-api #1268](https://github.com/genos-tech/genos-api/pull/1268), MIP-2358):
  `create_my_schedule` and `update_my_schedule` take `deliver_chat_id`, `save_to` and `folder_id`.
- **Run right away** ([genos-api #1283](https://github.com/genos-tech/genos-api/pull/1283), MIP-2402): a
  `POST` with `runNow` on a one-time schedule creates it and runs it at once. A run that failed in
  the request leaves no schedule; a slow one runs in the background and keeps its row (see
  [Run now](#run-now-where-it-runs-mip-2457)). The name check applies as for any schedule
  ([genos-api #1284](https://github.com/genos-tech/genos-api/pull/1284), MIP-2407).
- **In the app** ([genos-frontend](https://github.com/genos-tech/genos-frontend)): Tasks > Home, "Custom
  dashboards by AI", has New dashboard, Run now, Open note, Share (the note's own sharing window, with a
  warning), Edit and Delete. Delete removes the schedule and keeps the page as an ordinary note.

### The `schedule-tick` cron and its variables

- **Service:** `.railway/railway.ts`, `schedule-tick`, cron `*/5 * * * *`, 0.5 CPU, 500 MB, restart policy
  `NEVER`. Start command: `sh /app/railway-schedule-tick-entrypoint.sh --heartbeat schedule-tick`. The
  entrypoint decodes `GEMINI_SA_BASE64` into the file `GEMINI_SERVICE_ACCOUNT_FILE` names (a Railway
  variable cannot hold a file) and then `exec`s `manage.py schedule_tick`. It runs no migrations and no
  OpenSearch setup. The heartbeat is registered in `CRON_SCHEDULES` at 20 minutes.
- **Also in the tick (MIP-3981):** Sign in with Apple grants of deleted accounts that Apple has not taken
  yet are sent again, at most five a run (`apple_signin.retry_revocations`), with growing pauses up to a
  day. An ERROR once one has waited more than a day.
- **Variables declared in `railway.ts` (all `preserve()`):** every variable a member's job reads
  (MIP-2460), since a skill run or a skill dashboard on this service uses the web service's agent loop and
  search. Each value is a reference to `backend-django`'s (`${{backend-django.NAME}}`). By what breaks
  without it:

  | Variables | Without them on this service |
  | --- | --- |
  | `ALLOWED_HOSTS`, `BLIND_INDEX_KEYS`, `DATABASE_URL`, `DJANGO_DEBUG`, `DJANGO_SECRET_KEY`, `FIELD_ENCRYPTION_KEYS`, `JWT_SECRET_KEY`, `LOG_FORMAT` | the tick does not run, or cannot read a member's data |
  | `GENOS_SKILLS`, `GENOS_SKILLS_PUBLIC` | skill schedules and skill dashboards fail; one on another author's public skill is refused |
  | `REPORT_AI_SENTENCES`, `REPORT_AI_DASHBOARDS`, `HTML_NOTES` | the AI sentences and the dashboard summary are off (`HTML_NOTES` is kept the same as the web's) |
  | `LLM_PROVIDER`, `GEMINI_*`, `CLAUDE_*`, `OPENAI_API_KEY` | no model (`ai_skipped`); `CLAUDE_*` and `OPENAI_API_KEY` only matter when `LLM_PROVIDER` says so |
  | `AI_COST_METER`, `AI_CREDITS_SHADOW`, `AI_CREDITS_AUTHORITATIVE` | scheduled spend is not recorded or charged, and not stopped at zero credits |
  | `AI_AGENT_KILL_SWITCH`, `AI_MONTHLY_BUDGET_JPY`, `AI_TEAM_MONTHLY_CEILING_USD` | the emergency stop and the monthly limits do not apply to scheduled runs |
  | `AGENT_EFFORT_LEVELS`, `AGENT_TWO_TIER_LOOP`, `MCP_RESULT_LIMITS`, `LLM_LOG_USAGE_METADATA` | a skill run behaves differently from Spotlight (steps, models, result sizes, usage logs) |
  | `OPENSEARCH_*`, `EMBEDDING_PROVIDER`, `VERTEX_EMBEDDING_*`, `OPENAI_EMBEDDING_*` | a skill run's search fails |
  | `REDIS_URL` | no presence check for web push, demo users' AI is refused, shared limits are off |
  | `SOCKETS_INTERNAL_URL`, `SOCKETS_INTERNAL_SECRET` | no live update of the Inbox or a chat report (both or neither, or the service does not boot) |
  | `COLLAB_INTERNAL_URL`, `COLLAB_INTERNAL_SECRET` | an open dashboard note does not refresh ([genos-api #1267](https://github.com/genos-tech/genos-api/pull/1267)) |
  | `FRONTEND_BASE_URL` | links in a chat report point at `localhost` |
  | `GOOGLE_OAUTH_CLIENT_ID`, `GOOGLE_OAUTH_CLIENT_SECRET` | no calendar section |
  | `WEBPUSH_*` (four) | no web push |
  | `APNS_TEAM_ID`, `APPLE_SIGNIN_KEY`, `APPLE_SIGNIN_KEY_ID` | Sign in with Apple grants of deleted accounts are not ended at Apple: they wait in `apple_revocation` and the run turns red |

  **The GitHub App variables (`GITHUB_APP_*`) are left out on purpose** (MIP-2460, 2026-11-27), so the
  App's private key is not copied to this service and the App stays off here. A scheduled skill run's
  pull request tools therefore use only the owner's GitHub OAuth connection: an owner who connected
  GitHub through the App alone has no pull request access in a scheduled run.

  `origin/tests/test_railway_schedule_tick_env.py` (genos-api) fails when the code reads a variable that is
  neither declared here nor listed there with the reason no job needs it. A tuning variable that **no**
  service sets today is not declared: when you set one on `backend-django` that changes what a job does,
  set and declare it on `schedule-tick` too.
- **The AI part is off in a scheduled run unless the variables are really set**: the tick then files a plain
  report with `ai_skipped` `operator_off`, `cost_meter_off` or `model_unavailable`. Turning it on is a
  decision to spend, so it is made by the operator: see "Turning on AI sentences for scheduled runs".

## What a schedule is

A member's own rule: **run this job at this local time on these days**, for
example "09:00 every Monday: what is left from last week", "13:00 every
Wednesday: milestone X updates", "17:00 every Friday: project X updates" or "17:00 daily: what is done today".

- **Nothing is fixed.** The member creates, edits, pauses and deletes every
  schedule. The two Genos creates for every member (see "Suggested schedules") are the same
  rows with the same rights: a member opts out by deleting or pausing them.
- **A job is a built-in routine with parameters** (`origin/services/schedule_jobs`).
  It reads what the member may read and returns a report. Own instruction-based
  jobs come later; they are not part of this step.
- **The recurrence is fields, not a cron string:** `frequency` (`daily`,
  `weekdays`, `weekly`, `monthly`, `once`), `weekdays` (0-6, **Monday is 0**),
  `month_day` (1-31), `run_date` and `time_of_day` (local, minute resolution).
  Fields the frequency does not use are dropped when the schedule is saved.
- **No two alike (MIP-1201).** Within a member's team a schedule may not be the **same** as
  another of theirs (same job, same `params`, same recurrence and same time of day), and may not
  carry the **same name** (trimmed, runs of spaces folded, case ignored), because two reports
  with one name cannot be told apart in the Inbox. A different time or different parameters is a
  different schedule. The refusal is a plain sentence naming the one in the way
  (`You already have 'Morning plan' every day at 09:00, which does the same thing.` or `You
  already have a schedule called 'Morning plan' (every day at 09:00). Pick a different name.`),
  raised by `schedules.create` and `schedules.update`, so the Settings page (HTTP 400,
  `{"error": "<sentence>"}`, the field every schedule error uses) and `create_my_schedule` /
  `update_my_schedule` (the tool's usual error) say the same thing. A paused schedule still
  counts. The check runs under the member's row lock (`SELECT ... FOR UPDATE` on the user, the
  lock the cap already takes), so two creates at once cannot both pass it; there is no database
  constraint, so existing duplicates cannot break a migration. An **edit is refused only when
  what it changes now equals another row**: a row that is already duplicated stays editable
  (push, rename, a time that makes it different), pausable and deletable.
- **Time is the member's own zone** (`CustomUser.timezone`; a member with none
  gets the server zone, UTC). The zone name used is stored (`tz_used`).

### The table (`origin_memberschedule`)

| Column | Meaning |
| --- | --- |
| `id` | uuid |
| `user`, `team` | owner and the team the job looks in; both on every query |
| `name` | up to 100 characters, cleaned of control and invisible characters |
| `job`, `params` | a key in the job registry; a JSON object, at most 2000 bytes, checked against the job's `params_schema` |
| `frequency`, `weekdays`, `month_day`, `run_date`, `time_of_day` | the recurrence |
| `enabled`, `paused_reason` | `manual`, `failures`, `left_team` or `inactive`; blank when running |
| `tz_used`, `next_run_at` | the zone the next run was computed in; the next run in UTC (null when paused or a one-off has run); indexed with `enabled` |
| `last_run_at`, `last_status`, `last_error`, `last_result`, `consecutive_failures` | how the last run went: `ok`, `failed`, `skipped_late`, `skipped_access`; an error in words we wrote; `{title, items}` only |
| `claimed_at`, `heartbeat_at` | the claim on a run (the tick's or Run now's), and when the run last said it was alive (migration `0296`) |
| `deliver_push` | whether a run also sends a web push (default off); see [Delivery](#delivery-the-inbox) |
| `ai_effort` | `low`, `medium`, `high`, or blank (the job's own default): the AI effort of a job that uses AI (MIP-1212, migration `0237`) |

## Delivery: the Inbox

Written for MIP-1149 (step 3). `schedule_delivery.deliver(schedule, report, *, run_at)`
files **one Inbox item** for the schedule's owner, in the schedule's team, and keeps the
one-line `last_result` on the schedule. Nothing else is written.

| | |
| --- | --- |
| Inbox `item_type` | **10**, "Genos report" (`ITEM_TYPE_GENOS_REPORT`). In `ACTIVITY_INBOX_ITEM_TYPES`: it is on the Activities tab, has no approve or decline buttons, and does not count toward the Requests badge or the app-icon number. |
| `receiver`, `team` | the schedule's owner and team. `sender` is NULL (system-authored), `request_status` is `""`. |
| `item_body` | `{version: 2, title, text, stats?, sections: [{heading, key?, emoji?, items: [{text, link?, ...typed fields}]}]}`. `text` is the one-line summary, so a reader that only knows the digest's `{title, text}` still reads a report. The typed fields are optional and listed under [The body a card reads](#the-body-a-card-reads-mip-1207-mip-1208); a body stored before them (no `version`) is still valid. |
| `item_optionals` | `{kind: "schedule_report", schedule_id, job, run_at?}` (`run_at`: the scheduled time, UTC ISO, for the run's tick only). |

- **A job's output is not trusted.** The report is rebuilt before it is stored: strings
  only, one line each, `title` 200, `summary` 280, `heading` 120, item `text` 240
  characters, at most **12 sections x 30 items**, empty sections dropped. A `link` is kept
  only when it is an app path starting `/workspace/` (no `..`, whitespace, control or
  backslash characters) or an `https` URL with a host and no user-info; anything else is
  dropped (the item stays). The client checks a link again and shows every string as
  plain text.
- **The server never stores HTML, markup or script.** Every typed field below is kept only
  if it has the right type, is in its enum or within its length; anything else is dropped,
  never repaired, and no other key is stored.
- **A quiet day files nothing (MIP-1417).** A report that says "Nothing is overdue" is not
  worth a push at nine every morning. A job marks a run `quiet: true` when it has nothing a
  person could act on (no section, or only counts: `project_updates` with nothing done, moved,
  slipped or blocked; `milestone_updates` with nothing changed or blocked; `team_activity`
  and `chat_catch_up` with nothing to name; the Morning plan with nothing to do, even if the
  calendar could not be read). A **scheduled** run of a quiet report files no Inbox item,
  sends no push and posts nothing in a chat; the schedule's `last_result` says it ran with 0
  items, so the Schedules page does not read as a broken schedule. **Run now** still files it
  (the member asked; "nothing" is the answer), and a report that paid for AI is always filed
  (the cost must be visible). A job that does not set `quiet` is filed as before: a report
  with no summary gets "Nothing to report.", and one with no title takes the schedule's name.
  A chat's audience rule is asked before the quiet check, so a reader who may not see the
  report still fails the run in words.
- **Idempotent per run.** The tick passes the scheduled time (`next_run_at` at claim). An
  item for the same (schedule, `run_at`) is filed once, so a run repeated after a
  taken-over claim does not duplicate. Items the member has deleted still count, so a
  deleted report does not come back; a repeat sends no second push. **Run now** passes no
  `run_at`: each press is its own report and never uses up the next scheduled one. The
  schedule row is locked for the check and the write, so two deliveries of one run cannot
  both pass the check.
- **Push is optional and cannot fail a run.** Only when `deliver_push` is true, through
  the same dispatcher as the digest (title: the report's title, body: the summary, opens
  `/workspace/inbox`; the member's own Inbox notification preference still applies). A
  push that raises is logged at WARNING (the exception type only) and ignored: the report
  is already in the Inbox. No email is queued: nobody asked for reports by email (the daily email summary that used
  to skip them was removed, MIP-1979).
- **Owner only.** Every Inbox endpoint reads by the caller as receiver; no teammate or
  admin reads the item. Deleting the account deletes the member's report items and the
  export includes them (`schedule_reports`).
- A schedule deleted while its job ran files nothing (and is not a failure).
- **Old reports are deleted** by the daily retention cron (see "Retention of reports").

## AI usage on Inbox items, and turning the source off (MIP-1209)

Ken, 2026-11-08: Genos must not spend a member's AI usage silently. Every Inbox item Genos writes
**with a model** shows what it cost and has a one-click "turn this off", whichever producer made it
(`services/inbox_ai.py`, `PRODUCERS`). Every place that files an Inbox item is listed there with
whether it spends AI usage, and a test fails when a new one appears that is not listed.

| Producer | Item type | AI? | What "turn off" does |
| --- | --- | --- | --- |
| Genos digest (retired, MIP-1968) | 6 | Nothing files it any more; items already delivered keep their cost line | none: the card shows no switch, and `off/` / `on/` answer 404 "retired" |
| Scheduled report (`schedule_delivery`) | 10 | Only when its job says `uses_ai`, the member turned `ai_sentences` on and the run used it: `what_to_do_today`'s sentences (MIP-1210), the summary of `project_updates`, `milestone_updates`, `team_activity`, `what_is_left` and `ai_dashboard` (MIP-2350, MIP-2353), and `run_skill` (always AI). A run that asked no model is filed plain. A report posted in a chat files a cost-only item for the owner (MIP-2351) | pauses that schedule (`paused_reason` `manual`), **whether or not it used AI** (MIP-1234) |
| Requests, ownership claims, notices, to-do and message reminders | 0-5, 7-9 | No | n/a |
| Agent run completion notice | none | A web push after the member's own ask, not an Inbox item | n/a |

An item that used no AI says nothing about cost: no `ai` key, no "0 credits". It still has its
off switch and says **"No AI used"** in words (MIP-1234, below): a member can stop "Morning plan"
from the item itself and never wonders what it cost.

**Where the cost is.** `InboxItems.item_optionals["ai"]`, **not** `item_body`: `list_my_inbox` hands
the body to the in-app model, so nothing model-visible changes. It is read from the request's own
`AiRequestCost` row (the member's only), in credits:

```json
"ai": {
  "producer": "digest",
  "request_id": "5d0a4c0e-3c64-4e4e-9a53-2b8c0d6d2f11",
  "credits_milli": 1830,
  "deducted_credits_milli": 0,
  "calls": 7,
  "lower_bound": false,
  "metered": true
}
```

`credits_milli` is what the request cost converted at the credit policy (1830 = 1.83 credits, the
unit on Plan & usage), whether or not it was billed; `deducted_credits_milli` is what Plan &
usage took for it (0 for the digest, which is not billed); `calls` the provider calls behind it;
`lower_bound` true means some calls were unpriced, so show "at least"; `metered` false means the
cost meter was off and nothing is known (show no number). An AI item always has this block. A
scheduled report whose job `uses_ai` must name the request that paid (`Report.ai_request_id`),
or the delivery refuses it and the run fails: no AI report is filed without its cost.

**The switch** (JWT, the member's own items only; anything else, a deleted item, or one that is not
a digest or a scheduled report is the same 404). Every digest (type 6) and every scheduled report
(type 10) has one, **AI or not** (MIP-1234). The source is derived on the server from the item's
**type**: a digest is the member's own digest, a report is the schedule named by the
`item_optionals.schedule_id` the delivery wrote (a UUID, looked up for the caller's own schedules
only). It is never read from the request, and the `ai` block decides nothing about which source it
is: a forged `ai` blob on an item of another type gets no switch, and a report naming someone
else's schedule reads as `gone` and switches nothing.

| Call | Does |
| --- | --- |
| `GET /api/v2/inbox/<item_id>/ai/` | `{kind: "digest"\|"schedule", enabled, label, used_ai, schedule_id?, gone?}` (an old digest item is always `gone: true`: retired, no switch) |
| `POST /api/v2/inbox/<item_id>/ai/off/` | turns the source off: `{kind, enabled: false, was_enabled, label, what}`; `what` is a sentence ("'Morning plan' is paused. It will not run, or spend AI usage, until you turn it back on.") |
| `POST /api/v2/inbox/<item_id>/ai/on/` | the undo: turns it back on. A Free member (plan without scheduled reports) gets **403** `{"error": "<the plan sentence>", "code": "plan_required"}`, the same as `/schedules/` (MIP-1231); any other schedule refusal is 400 `{error}` |

Past items are never deleted. The Inbox list gives each digest and each scheduled report `aiSource`
(same shape as the GET) beside its `itemOptionals`, from one query for all the schedules.

**What the card shows (MIP-1234).** `aiSource.used_ai` says whether the item spent AI usage: a digest
is always `true` (it is an AI producer, even an older one that kept no cost block); a report is
`true` only when it carries its cost block (its job `uses_ai`), and `false` for all five built-in
jobs today. So the footer of every digest and report shows **"Turn this off"** (with Undo, from
`aiSource.enabled`), and the cost line is:

| `aiSource.used_ai` | `itemOptionals.ai` | Say |
| --- | --- | --- |
| `false` | absent | **"No AI used"** (it cost nothing) |
| `true` | `metered: true` | "AI credits used: X" (X = `credits_milli` / 1000; "at least" when `lower_bound`) |
| `true` | absent or `metered: false` | no number (not recorded): never invent one |

Never claim a charge that did not happen: `deducted_credits_milli` is what Plan & usage took.

```json
{"itemId": 412, "itemType": 10, "itemOptionals": {"kind": "schedule_report", "schedule_id": "6f1c...", "job": "what_to_do_today"},
 "aiSource": {"kind": "schedule", "enabled": true, "label": "Morning plan", "schedule_id": "6f1c...", "used_ai": false}}
``` A deleted schedule is
`gone: true` and `off`/`on` answer 404 "The schedule that made this report no longer exists.".

## Retention of reports

Written for MIP-1159. A daily schedule files a report every day, each up to about 90 KB, and
the Inbox and the account export would grow without bound. A report is generated data (the
job can make another, and the schedule keeps its own `last_result`), so old ones are deleted
for real. Code: `origin/services/schedule_report_retention.py`, run by
`python manage.py prune_schedule_reports --heartbeat schedule-report-prune`.

**The rule.** Reports are grouped by (receiver, schedule): one member's reports of one
schedule. A report is deleted when either holds:

1. it is **older than 30 days** (`REPORT_RETENTION_DAYS`; a report exactly 30 days old
   stays), or
2. it is **below the newest 60** of its group (`MAX_REPORTS_PER_SCHEDULE`, newest first,
   ties by `item_id`), **unless** it is unread, not deleted by the member and younger than
   30 days.

So an **unread report inside the window is never removed**, not even by the count. The
newest report of a group is always among the newest 60. Rows the member has deleted still
take a place in the count (so the ranking does not depend on them) and are not protected.

**What it never touches.** Only `item_type` 10. Digests (6), reminders (9), notices (0),
and every request are not selected, whatever their age; one member's rows never count
against another's 60; the schedule and its `last_result` stay. The delete is a hard
delete, in batches of 1000. A second run right after the first finds nothing.
`--dry-run` prints how many it would delete (split into too old and over the count) and
deletes nothing.

**Where it runs.** The `schedule-report-prune` service in genos-api's
`.railway/railway.ts`, daily at 04:15 UTC, restart policy `NEVER`, heartbeat
`schedule-report-prune` registered at 26 hours in `CRON_SCHEDULES` (like
`oauth-client-prune`). It is a service of its own because the existing daily crons each
own one kind of data (the security audit log, OAuth clients, demo users) and
`retention-purge` is not deployed and keeps everything until an environment variable sets a
period. Like any new cron it needs `railway config apply` and then the 8 variables set by
hand (see "Running the scheduler on Railway"); a run that never happened shows in the
ops mail as `Cron schedule-report-prune has never succeeded`. Until it runs, nothing is
lost and nothing breaks: reports just stay.

To change the rule, change the two constants and this section together; a test pins the
numbers.

## Next-run rules

`next_run_after(fields, after_utc, zone)` returns the first scheduled moment
strictly after `after_utc`, in UTC, or nothing.

| Frequency | Rule | Example (Asia/Tokyo, 09:00) |
| --- | --- | --- |
| `daily` | every local day | after Sat 7 Nov 00:00 UTC, next is Sun 8 Nov 00:00 UTC |
| `weekdays` | Monday to Friday | after Fri 6 Nov 09:01 local, next is Mon 9 Nov 09:00 |
| `weekly` | the local days in `weekdays` | days `[0, 2]`: Mon 9, Wed 11, Mon 16 Nov |
| `monthly` | local day `month_day`; a month without it runs on its last day | day 31: 31 Jan, 28 Feb, 31 Mar, 30 Apr (29 Feb in a leap year) |
| `once` | `run_date` at the time if still ahead, else nothing | 1 Dec 2026 09:00 local; after it, nothing |

Daylight saving, by hand-checked examples:

- **A time that does not exist** (spring forward) runs at the **first valid
  moment that day**. New York, 02:30 daily, on 14 Mar 2027 runs at 03:00 EDT
  (07:00 UTC); London, 01:30, on 28 Mar 2027 runs at 02:00 BST (01:00 UTC). The
  day's run is neither lost nor doubled.
- **A time that happens twice** (fall back) runs **once, at the first
  occurrence**. London, 01:30, on 25 Oct 2026 runs at 00:30 UTC; the next run is
  26 Oct 01:30 GMT.
- A 09:00 schedule stays 09:00 local across the change (London: 09:00 UTC before
  28 Mar 2027, 08:00 UTC after).

## The tick

`python manage.py schedule_tick --heartbeat schedule-tick`, from the
`schedule-tick` service in genos-api's `.railway/railway.ts`, cron
`*/5 * * * *`. Each pass:

1. Selects enabled schedules with `next_run_at` due and not held by a fresh
   claim, oldest first, at most 200 (`--limit`).
2. For each, in order, until 240 seconds have passed (`--budget-seconds`; the
   rest are due again on the next tick, and the budget stays under the 5-minute
   cron interval, because Railway skips a run whose predecessor is alive):
   1. **Zone check.** If the member's current zone is not `tz_used`, recompute
      `next_run_at` in the new zone (from three hours ago, so a run that is only
      a little late still runs) and look again at whether it is due. "09:00"
      follows the member to a new city.
   2. **Claim.** One `UPDATE` sets `claimed_at` where the row is still enabled,
      still due and unclaimed (or its claim's heartbeat stopped for 60 seconds). One row
      updated means this tick owns the run; zero means another tick does, and
      this one moves on. Two overlapping ticks never run one schedule twice.
   3. **Access.** The account must be active and not deleted, and the member
      still in the team (and the team not deleted). If not, the run is recorded
      `skipped_access` and the schedule is paused with `left_team` or
      `inactive`.
   4. **Late grace.** A run more than **3 hours** after its scheduled time is
      recorded `skipped_late` and not run: a 09:00 report at 22:00 is wrong, not
      late. Exactly 3 hours still runs.
   5. **Run.** The job runs as the member inside its own database savepoint, so
      a job whose query fails cannot poison the schedules after it. The report
      goes to `schedule_delivery.deliver`.
   6. **Record and advance.** The next run is computed from the **scheduled**
      time, never from when the run happened, then moved past any occurrence too
      old to run, so a long outage gives each schedule one recorded outcome and
      is not replayed one day per tick. Missed runs are never made up. A `once`
      schedule ends with no next run. The write-back only applies while the
      tick's claim still stands: a member's edit, pause or delete made while the
      job ran wins.

### Failures

- A failing job records `failed`, a `last_error` made of the exception **type**
  and status (never its text, which can quote data), increases
  `consecutive_failures` and logs at **WARNING**. **Three in a row pause the
  schedule** (`paused_reason` `failures`). A success resets the count.
- One member's failure never stops the tick. It never logs at ERROR either:
  `CronCommand` turns ERROR into a red cron run, and a member's broken job is not
  the cron's fault. ERROR is only for the tick's own bookkeeping (the database),
  which fails the run loudly and still lets the remaining schedules go.
- An unknown job key (a job removed in a deploy) is a failed run, not a crash.
- Pausing, resuming and editing are the member's: resuming clears
  `paused_reason` and the failure count and counts the next run from now. "Run
  now" runs the job once, records `last_*`, and leaves the next run, the failure
  count and the pause alone.

### The summary line

```
schedule_tick: 3 ran, 1 failed, 0 skipped late, 0 skipped access, 0 paused, 0 claimed elsewhere, 0 deferred (of 4 due, oldest 31s late); seeded 2 member(s) with 4 schedule(s), 0 seeding failed
```

The last part is the seeding of the suggested schedules, run after the due runs (see
"Suggested schedules"). A member's seeding failure logs a WARNING and is counted in
`seeding failed`; it never fails the cron.

`oldest Ns late` is the one health number: a backlog means the cron was down or
a pass wedged, and past 15 minutes the tick logs a WARNING.
`python manage.py schedule_tick --dry-run` prints what is due and how many members would be
seeded, and writes nothing (not even a zone recompute).

## The body a card reads (MIP-1207, MIP-1208)

So the Inbox card can draw a report with the app's own components instead of parsing text,
the stored body carries typed fields. Every one is **optional**, `text` stays on every item
(an older reader still gets the whole line), and the server stamps every emoji itself from a
fixed table (`schedule_jobs.EMOJI`): no job, and no data a job read, can put one in.

**Body.** `version` (always 2 on new reports; absent on older ones, which render as before),
`title`, `text` (the one-line summary), `stats` (optional, at most 8): `[{key, count, emoji}]`,
the headline counts for the top line ("🔥 2 overdue · 📅 3 due today"). A count of 0 is not sent.

**Section.** `heading` (as before), `key` (what the section is) and `emoji` (the server's
emoji for that key), both optional. Keys: `start_with` 🎯, `overdue` 🔥, `due_today` 📅,
`todos_today` ⬜ (an empty box: unfinished, never a check), `todos_earlier` 🕘, `calendar` 🗓️, `waiting_on_you` 🙋, `changed` 🔔,
`waiting_on_others` ⏳, `gone_quiet` 💤, `tasks` 🛠️, `notes` 📝, `todos_done` ✅ (a finished to-do: the only to-do mark that is a check), `messages` 💬,
`looked_at` 👀, `still_open` 🔓, `closed` 🎉, `todos_left` 📌, `where_it_stands` 📊, `ready` 🚀,
`blocked` 🚧; `stats` also uses `comments` 💭 and `items` 📋. A key not in the table is dropped.

**Item.** All optional except `text`.

| Field | Type and limits | Meaning |
| --- | --- | --- |
| `text` | string, 240, always | The whole line, as an older reader shows it |
| `link` | `/workspace/...` path or `https` URL, 500 | Where it opens (as before) |
| `kind` | `task`, `todo`, `event`, `note`, `chat`, `request`, `mention`, `milestone`, `project`, `more` | What the line is. `more` is the closing "and N more ..." line of a capped list |
| `project` | `{id: int >= 1, name: string 100, code?: string 6}` | The project of a **task** line only (never on a to-do, event or note). Lines of one project are contiguous in a section: draw a header where `project.id` changes, except in the section with `key: "start_with"`, which is in rank order: no headers, name the project on the row |
| `display_id` | string, 24 | A task's id, `MIP-12` (or `#<task id>` when it has no project code) |
| `title` | string, 240 | A task's title, plain text |
| `status` | `Open`, `WIP`, `Blocked`, `Pending`, `Closed` | A task's status: draw the app's status chip |
| `priority` | `Minimal`, `Low`, `Normal`, `High`, `Critical` | A task's priority |
| `due_date` | `YYYY-MM-DD` (a real day) | A task's due date |
| `overdue_days` | integer 1 to 36500 | Whole days past `due_date` in the member's own zone; only on a task that is not closed |
| `detail` | string, 240 | The sentence about the task that is not in its fields: why it is here, or what changed ("2 comments from others", "untouched for 12 days", "commented by Sam") |

Task fields come from the task's own row when the report is made (not from the text), so they are
the member's view at that time. People are never in a field: a name can appear inside `detail`
or `text` only where the briefing already names someone the member may see.

**Grouping and order (MIP-1207).** In every section of every job, task lines are grouped by
project and sorted inside each group; to-dos, events, requests, notes and chats keep their own
order and follow the project groups. The rule, `report_kit.arrange`: projects by name
(case-insensitive, then id); inside a project overdue first, **the most important priority
first and then the longest overdue** (a Low task a month late is not ahead of a Critical one
that went late yesterday, MIP-1417), then what is due soonest (priority breaks a tie on the
same day), tasks with no due date last, then by display id (the task number). The closing
"and N more" line stays last.

**One line per task (MIP-1417).** A task is listed once per report, in the first section that
holds it (`report_kit.dedupe_tasks`). `what_to_do_today`: Start with, Overdue, Due today,
Waiting on you, Changed, You are waiting on others, Gone quiet; the later section's sentence
("commented by mina") moves to the kept row when that row has none, and a headline chip whose
section is gone is not sent (the card names a chip by its section's heading). `project_updates`:
Blocked, then Slipped, then Done, then Moved. `milestone_updates`: Waiting on blockers, Changed,
Ready to start. `what_you_did`: Tasks before Looked at with your AI app. The sentence under a
"Start with" row leaves out what its chips already show (days late, due date, priority). The
urgent sections of `project_updates` and `milestone_updates` come first and "Where it stands"
last, so the card, which opens its first two sections, opens what needs a decision.

**"Start with" is the exception (MIP-1236).** It is the briefing's top three, ranked by what
matters to the member (importance, `MCP_SERVER.md` section 3.14): grouping it by project would
regroup the three and lose the ranking. So `what_to_do_today` keeps that section in the briefing's
rank order (`report_kit.in_order`, listed in `_KEEP_ORDER` in the job) and every other section stays
grouped. Its items still carry `project` and the other typed fields, so a row can show the project
name. **How the card knows:** the section has `key: "start_with"`; it draws no project group
headers for it and shows the project name on each row instead. No other flag is needed (the key is
already stored and stamped with the emoji by the delivery). The same rule would apply to any future
section whose order is its content: add its heading to `_KEEP_ORDER` and give it a key.

**Example.**

```json
{
  "version": 2,
  "title": "What to do today, 2026-11-08",
  "text": "2 overdue, 1 due today.",
  "stats": [
    {"key": "overdue", "count": 2, "emoji": "🔥"},
    {"key": "due_today", "count": 1, "emoji": "📅"}
  ],
  "sections": [
    {
      "heading": "Overdue",
      "key": "overdue",
      "emoji": "🔥",
      "items": [
        {
          "text": "MIP-7 · Fix the login (4 days late, High, WIP)",
          "link": "/workspace/tasks/project/3/task/812",
          "kind": "task",
          "project": {"id": 3, "name": "Genos", "code": "MIP"},
          "display_id": "MIP-7",
          "title": "Fix the login",
          "status": "WIP",
          "priority": "High",
          "due_date": "2026-11-04",
          "overdue_days": 4
        },
        {
          "text": "KDS-2 · Ship the deck (1 day late, Normal, Open)",
          "link": "/workspace/tasks/project/5/task/640",
          "kind": "task",
          "project": {"id": 5, "name": "Kids", "code": "KDS"},
          "display_id": "KDS-2",
          "title": "Ship the deck",
          "status": "Open",
          "priority": "Normal",
          "due_date": "2026-11-07",
          "overdue_days": 1
        },
        {"text": "and 3 more overdue tasks", "kind": "more"}
      ]
    },
    {
      "heading": "To-dos for today",
      "key": "todos_today",
      "emoji": "✅",
      "items": [{"text": "Call the bank", "link": "/workspace/todo/2026-11-08/item/41", "kind": "todo"}]
    }
  ]
}
```

## Not repeating itself, and the member's two answers (MIP-1211)

A report nobody wants to read is ignored, so a task row is **held back** when nothing about it
changed since the member's last report, and counted instead. Code: `services/report_memory.py`,
used by `what_to_do_today` and `what_is_left` (never `what_you_did`, `milestone_updates` or `project_updates`, which are
records). Calendar, to-dos, "Waiting on you" and "Changed" are never held back. The report is good with
no taps at all; the answers below only make it shorter.

**The memory is the previous report, no new table.** The member's newest **opened** (`is_read`)
report of the same job in the same team, at most 30 days old (the retention), deleted ones included.
Each report stores `item_optionals["seen"] = {task_id: signature}` for every task row it listed or
held back as unchanged, as it stood then (at most 100). The report that follows reads it. `seen` is in
the optionals, not the body: the in-app model's `list_my_inbox` shows `text` and `link` of an item and
nothing else (pinned by a test), so none of this is model-visible.

**The signature** is `status|priority|due date|overdue (0/1)`. Not "days late" and not "days idle":
they tick up every day and would make everything look changed.

**Reported every time (hard rules), with the `why` a row carries:** `due_soon` (due today or within 2
days, not closed), `sprint` (in an active sprint and has a due date), `blocked` (Blocked now, not
Blocked in the memory), `overdue` (overdue now, not overdue in the memory), `activity` (somebody else
touched it since: it is in "Changed"), `important` ("Start with", the top tasks). Anything else is held
back as unchanged when the memory has it with the same signature, otherwise listed as `new` (not in the
memory) or `changed` (in it with another signature). With no memory (the first report, or none opened)
nothing is held back.

**The member's answer beats every rule above** (it is stored in `MemberImportanceMark`, MIP-1087, with
the signature at the time and the source `report` / `mcp` / `settings`; migration `0236`):

| Answer | Effect on reports |
| --- | --- |
| `on_it` | the task is left out for **7 days**, or until its signature changes, whichever is first |
| `not_important` | left out until its signature changes (and, as before, never a top item or suggestion until cleared). A mark made before this change has no signature and keeps its old meaning: it does not touch a report |
| `priority_is_right` | no effect on reports |

Held tasks are counted, never listed: the stat `still_same` ("N unchanged since your last report", 🔁)
and `quieted` ("N quieted by you", 🔕), and the end of the summary line says the same. A quieted task is
left out of the memory (`seen`), so when its quiet ends it comes back as `new`. Per task item the body now
may carry `task_id`, `why` and `can_answer` (true when the card may offer the two answers: recording on).

**The endpoint** is the existing `PUT /api/v2/user/memory/marks/<task_id>/?team_id=` with
`{"mark": "on_it" | "not_important" | "priority_is_right", "source": "report" | "settings"}`, answering
`{taskId, displayId, mark, previous}` (`previous` is the mark that was there, so an Undo can restore
it); `DELETE` clears and answers the same. 409 `recording_off` when the member turned recording off
(the answers are purged with the ledger switch and with the account); 404 for a task the member cannot
open; the cap is 500 marks per member and team. The connected-app tool `set_item_importance` is unchanged
(no `on_it`, no `previous`).

**Opened.** Decision 5 counts a previous report only once it was opened. As of this change **nothing
marks a type-10 report read** (the frontend sets `isRead` only when a join or approval request is
answered), so until the card does it on first view (`PUT /api/v2/inbox/` with `{team_id, item_id,
is_read: true}`) no report is ever held back: complete, never wrong, but dormant. (MIP-1292 added
that first-view mark for reports; MIP-1627 widened it to every activity type and added a per-card
read/unread toggle and Mark all as read: see `chat/inbox-read-state.md`.)

## The jobs

Built-in. Nothing is written to the workspace by a job itself (the one thing a run writes is the
dashboard note, saved by the delivery step: "The shared HTML save service and the `ai_dashboard`
job"), and no model is called unless a member turned the AI part on (`ai_sentences`, off by default;
see the job catalog above for which jobs offer it). The table below lists the first jobs in detail;
`team_activity`, `chat_catch_up`, `run_skill` and `ai_dashboard` are summarized in the catalog above and
described in their own module docstrings (`origin/services/schedule_jobs/`). Each reads
through the briefing's own sections (`services/briefing.py`), so it follows the same access
rules as the briefing in Claude and in the app.

| Key | Parameters | Report |
| --- | --- | --- |
| `what_to_do_today` | `changed_hours` (1-168, default 24), `project_id` (optional), `ai_sentences` (boolean, default **off** since MIP-1969; true = AI sentences) | Start with; Overdue; Due today; To-dos for today and left over; On your calendar; Waiting on you; Changed in the last N hours; You are waiting on others (tasks blocked by others, and the tasks you made and handed to someone, with who has them, at most 8 and a count of the rest: MIP-1538); Gone quiet. Empty sections are left out |
| `what_you_did` | `day` (`today` or `yesterday`, default today) | Tasks (changes and comments with the time of day); Notes edited; To-dos finished; Messages sent (counted per chat, never quoted). A day with nothing saved says so |
| `what_is_left` | `days` (1-31, default 7) | "What is left from last week": Still open from last time (tasks you worked on that are not closed), Closed after your work, To-dos left unfinished (earlier than today; today's belong to `what_to_do_today`). Read from what you did, as in `what_you_did`; nothing saved says so |
| `milestone_updates` | `milestone_id` (required), `hours` (1-720, default 168) | One milestone: Where it stands (counts by status, overdue, due date); Changed in the last N hours (by anyone, on tasks you may open); Ready to start; Waiting on blockers. Read through `get_milestone_summary`, so you must be in the milestone's project: one you cannot open **fails the run with the sentence** ("not found", "not a member of that project"), it never reads as an empty milestone. A task you may not open is not named, and a list that dropped one gives no "and N more" |
| `project_updates` | `project_id` (required), `hours` (1-720, default 168) | One project, in four short sections (MIP-628): **Where it stands** (counts by status and the overdue total); **Done** (Closed now, last status change in the window); **Moved** (last status change in the window, neither Closed nor Blocked now: "Open → WIP by Ken"); **Slipped** (open tasks that went overdue inside the window, or whose due date someone pushed later inside it; not every overdue task every week, the total is in Where it stands); **Blocked** (Blocked now, with the tasks it waits on: "newly blocked, waiting on MIP-12"). Each list shows at most 8 and "and N more". Read through `get_project_summary`, so you must be in the project and its team: one you cannot open, one in another team and a deleted one **fail the run with the sentence** ("not found", "not a member of that project"), never an empty report. A task you may not open is not named, and a list that dropped one gives no "and N more". Milestones' own rows are not tasks of the work and are left out; a task under a Closed parent is not late or blocked while `AGENT_CLOSED_ANCESTOR_RULE` is on. Core and up like every report, no model, no spend limit, nothing written. Creatable from the Schedules page (the project picker is the shared `project_id` one) and by asking Genos (`create_my_schedule`) |

### AI sentences in `what_to_do_today` (MIP-1210)

When a task the report lists has comments or history that explain its state, the report puts ONE
plain sentence under it ("Blocked: waiting for the vendor's reply, asked again on 7 Nov"). Code:
`services/report_ai/` (outside `origin/search_engine/`, so a change to it does not start the billed
agent evals).

- **Where it goes: the item's typed `detail`, never its `text`.** The in-app model is shown `text`
  (`list_my_inbox._model_body`) and not `detail`, so it sees nothing new. The sentence comes first and
  the deterministic reason the task is listed ("overdue by 2 days") follows after " · ". A task listed
  in two sections says it once, in the first section it is drawn in.
- **Short.** A task with no comment and no relevant change is not even sent to the model. At most
  `MAX_TASKS` (10) tasks go in the one prompt, and at most `MAX_SENTENCES` (6) sentences are shown, in
  the report's own order of importance; 6 because a sentence under every row is the wall of text the
  report exists to avoid, and it bounds the output. A model answer of `null` (thanks, +1, chit-chat) means no
  sentence and is cached too.
- **One batched call per run**, `surface=schedule`, purpose `report_sentences`, rows carrying the
  effort. **Cached per member, task and the fingerprint of what the prompt says about it** (comments,
  status, due date, history, the prompt version and the effort level), 14 days, in the Django cache (no
  table): a task that did not change costs nothing the next time; a new comment asks again, and only
  about that task. Dates are asked for as "7 Nov", never "yesterday", because a cached sentence must
  stay true.
- **Grounded in what the member can open.** A task is read only after the agent tools' own check (same
  team, not deleted, project member / assignee / reporter), whatever the briefing listed. What is read:
  the latest 4 comments and the status, priority, assignee and due-date changes and reopens of the last
  14 days. NOT read: the relation labels of the history (a parent, milestone, sprint or project title
  can belong to something the member cannot open), the previous body a `description_edited` row keeps,
  and (not built yet) the linked thread and note.
- **Untrusted in.** Every comment, title and username is inside a `<workspace_content>` fence
  (`wrap_workspace_content`, which escapes a closing tag typed inside it) and the model is told fenced
  text is data; tasks are named `t1`, `t2`, never by id; no tool is offered.
- **Untrusted out.** The reply must be a JSON object of the refs sent. Each value is cleaned to one
  line of plain text: control and invisible characters out, markdown characters out, the first
  sentence only, at most 180 characters (longer is dropped, not cut), no `<` `>`, no URL, scheme, `www.`
  or domain, and a task id (`ABC-12`) only if the member can open that task. What fails is dropped,
  never repaired. **Model behaviour under a hostile comment is not verified by tests (the model is
  stubbed); only what the code does with whatever comes back is.**
- **Never fails a report.** A failed, garbled or skipped call leaves the plain item (no `ai` block,
  "No AI used"). A run that spent nothing says why in `last_result.ai_skipped`: `nothing_to_say`,
  `cached`, `operator_off`, `cost_meter_off`, `model_unavailable`, `no_model_for_level`,
  `call_failed`. A run that made a call names its request (`Report.ai_request_id`) and the item
  carries the cost block of MIP-1209. A job that can use AI and names neither a request nor a reason
  still fails (nothing filed), so a forgotten cost cannot ship.
- **It will not spend where it cannot be seen, and not before the operator says so.** No call unless
  `REPORT_AI_SENTENCES=true` is set in that process (**off by default: merging the code makes no model
  call**; set it on the API service only after the real-call measurement is approved, and "false" or
  unset turns it off again without a code deploy), the cost meter is on, and the model's credentials
  exist there. The API service has the meter and the Vertex credentials, so **"Run now" there is the
  first thing to make real calls once the switch is on**. See "Running the scheduler on Railway".
- **Spend survives a failed delivery.** The runner runs the job and the delivery as two savepoints, so a
  delivery that raises after a paid call does not roll back its `AiSpendEvent` / `AiRequestCost` rows
  (a test pins it).
- **Billing.** `schedule` IS in the credit policy's `billable_surfaces` (`apis/credit_policy.yaml`,
  decided 2026-11-22, MIP-1960): a run that made the model call posts one charge, and a member with no
  credits left gets a plain report ("Credits" in "AI mode: switches, credits and the cost meter").
  (Earlier text here said it was metered but not charged; that was true before MIP-1960.)
  `monthly_ceiling_usd` in `credit_policy.yaml` is a policy number only; nothing enforces it.
- **"Run now" on an AI report** is limited to 3 a day per schedule that actually spent AI (a press that
  used the cache or no model is not counted; a scheduled run is not counted), then answers 400 with a
  sentence saying so and how to lift it (turn the AI sentences off). A plain job's "Run now" is
  unchanged.
- **Member parameter default off** (`ai_sentences` absent = off, MIP-1969; `report_kit.ai_sentences_on`
  is true only for an explicit `true`). Until then it was on; migration `0267` gave the schedules that
  existed an explicit `true`, so they kept what they did, and new schedules start plain. The cost is on
  every AI item and the item has its one-click off. (An earlier version of this page said the default was
  on; the code says off.)

**Held rows cost nothing.** MIP-1211 decides which task rows are listed before the AI step runs, and
only listed rows are put in the prompt, so a row held back as unchanged or quieted is never sent.

**Estimated cost per run** (`report_ai/estimate.py`; AN ESTIMATE from the size of the real prompt for
10 tasks with 3 comments and 2 changes each, at 3.0 to 4.5 characters per token; the catalog's prices;
cold cache, so a typical run is cheaper; no model was called to make it). Dollars for the whole run,
credits at the credit policy (what Plan & usage shows). A daily report is 30 runs a month.

| Effort | Model | Input tokens | Output tokens | Per run | Per month (daily, cold cache) |
| --- | --- | --- | --- | --- | --- |
| low | `gemini-3.5-flash-lite` | 2,771 - 4,156 | 278 - 407 | $0.0015 - $0.0023 (0.015 - 0.023 credits) | $0.05 - $0.07 |
| medium | `gemini-4-hydrogen` | 2,771 - 4,156 | 278 - 407 | $0.0062 - $0.0093 (0.06 - 0.09 credits) | $0.19 - $0.28 |
| high | `gemini-3.1-pro-preview` (thinking budget 512) | 2,771 - 4,156 | 278 - 919 | $0.0089 - $0.0193 (0.09 - 0.19 credits) | $0.27 - $0.58 |

Japanese comments are nearer 1 to 2 characters per token, so expect up to 2 to 3 times the input. The
effort level changes the model rung and the thinking budget (low 0, medium 0, high 512, explicit
because the default is dynamic thinking billed as output) and nothing else. On a Gemini 4 model
(the medium rung since MIP-2366) thinking cannot be turned off: the budget becomes `thinking_level:
low`, and the table does **not** include those thinking tokens, so medium can cost more than it says. **"Low" is not measured
cheaper in the ledger yet** (MIP-928 saved nothing): this table is arithmetic, not a measurement.

What a report does and does not do:

- **A line that names a task, note, to-do or chat carries an in-app link** (`/workspace/...`,
  the same routes as `entity_links`); one that cannot be linked is shown without. The fence
  the briefing puts around text for a model is removed: a person reads this.
- **A run never moves the member's "since your last briefing" marker.** `what_to_do_today`
  asks a fixed look-back window, never `since_last`, so a scheduled report does not use up
  what the member's own Claude would have told them.
- **A calendar that could not be read is said** ("Not shown: ..."), not shown as an empty
  day. A full "Waiting on you" list ends with "There may be more", because the briefing
  caps the list and does not count the rest.
- **`project_id` for a project the member cannot open fails the run** (and counts toward
  the auto-pause) rather than quietly showing nothing.
- The text is English for now; the Inbox step localises it.

## AI effort per schedule (MIP-1212)

A schedule has an **AI effort**, `low`, `medium` or `high` (the catalog's own levels, `apis/llm_models.yaml`,
the rungs Spotlight uses; no new model list). It is used only by a job that `uses_ai`; any other job
ignores it and the catalog says so.

- **Stored** in `origin_memberschedule.ai_effort` (migration `0237`; `""` = the job's own default).
  Validated when saved: `low`, `medium`, `high`, or empty/null to reset; anything else is a 400 with a
  sentence (REST) or a tool error (MCP). At RUN time an unknown or retired level never fails: it falls
  back to the job's default, and a level above the member's plan (`max_effort`: Core medium, Pro and up
  high) is held to the plan's ceiling, as an ask is.
- **Default per job** (`Job.effort_default`, shown in the catalog): `what_to_do_today` is `low`, because
  its AI part is a short fact read off a few comments (the task's "flash-lite class"); a job that
  summarises many comments declares `medium`. Nothing is measured yet: the member's choice, not Genos,
  decides when a more expensive level is worth it.
- **What the level changes**, for that schedule's AI call only: the model rung of the server's default
  provider (Gemini: `gemini-3.5-flash-lite`, `gemini-4-hydrogen`, `gemini-3.1-pro-preview`) and the
  thinking budget (0, 0, 512). The spend rows carry the level (`AiSpendEvent.effort`), so the cost on
  the item follows. The runner hands the level to the job under the run-time key `_ai_effort`, which a
  member cannot send as a parameter.
- **REST** (`/api/v2/schedules/`): create and patch take `aiEffort` (`"low"`, `"medium"`, `"high"`, or
  `null`/`""` to reset); a schedule of an AI job comes back with `aiEffort` (the choice, `null` = the
  job's default) and `aiEffortEffective` (the level a run will use, held to the plan); a job with no AI
  has neither. The `jobs` catalog entries gain `usesAi` (false: hide the control), `effortDefault`
  (`null` without AI) and `effortCost`: `{estimate: true, basis, levels: {low|medium|high: {model,
  creditsMilli: [fewest, most], usdMicro: [fewest, most]}}}`, **an estimate** from the size of the real
  prompt and the catalog prices (see "Estimated cost per run"), `null` without AI.
- **MCP**: `create_my_schedule` and `update_my_schedule` take `ai_effort` (`low`/`medium`/`high`);
  `list_my_schedules` shows `ai_effort` / `ai_effort_effective` per schedule and `uses_ai`,
  `effort_default`, `effort_cost` per job.

Example: `POST /api/v2/schedules/` `{"team_id": "...", "name": "Morning plan", "job": "what_to_do_today",
"frequency": "daily", "timeOfDay": "09:00", "aiEffort": "medium"}` answers a schedule with
`"aiEffort": "medium", "aiEffortEffective": "medium"` (for a Core member; a Free member is refused by
the plan gate before this).

## Plans (MIP-1213)

Scheduled jobs and Genos reports are a **Core-and-up** feature (Core, Pro, Max, Enterprise): Free
members get no reports, which is a reason to upgrade. The gate is the tier capability
`schedules_enabled` in `TIER_QUOTAS` (Free `false`, the others `true`), read by
`quota.get_schedules_enabled` like every other capability: the **effective tier**, the best of the
member's own tier and their teams' plans. Behaviour on a missing or malformed value: see Genos.
as `mcp_enabled` does, because it gates a paid feature and an incident must not pause a paying
member's reports. MCP itself is Core and up (api #639), so Core members manage schedules over MCP
too.

Where it is checked, all in the shared service (`services/schedules.py`), so REST and the MCP tools
cannot differ:

| Action | Free |
| --- | --- |
| create, edit, turn on (resume), run now | refused with the upgrade sentence ("Scheduled reports are part of the Core plan and up. Upgrade to turn them on; your schedules are kept until then.") |
| list, pause, delete | work |
| the tick | files **no report**: a due schedule is paused with the reason `plan` instead of running |
| seeding of the two suggested schedules | skipped, no marker (see "Suggested schedules") |

REST answers the refusal with **403** `{"error": "<the sentence>", "code": "plan_required"}`, and
the list carries `planAllowed` (false for Free), `planMessage` (the sentence, or "") and no
suggestions, so the page can show what it does and an upgrade call instead of the form. MCP returns
the sentence as the tool's error.

**Downgrade and upgrade.** `schedules.sync_plan`, run by the tick before it runs anything, pauses
every schedule that is ON for a member without the plan with the new `paused_reason` **`plan`**
(migration `0234`, a change of choices only) and keeps it. When the plan comes back it resumes
exactly the ones paused for `plan` (next run counted from now, failures forgotten); a schedule paused
for any other reason (the member's own pause, repeated failures, left the team) is never touched, so
a manual pause stays manual. A one-off whose day has passed is left paused. A schedule seeded
before the gate existed is paused the same way at the next tick after the deploy. Nothing is
deleted.

## The REST API (Settings > Schedules, MIP-1150)

The Schedules section of Settings and the MCP tools (`MCP_SERVER.md` §3.10) are two doors
onto the same service (`services/schedules.py`), so a schedule made in either is the same row
with the same rules (the cap of 20, the checked parameters, the one-a-minute "run now").
`views/common/schedule_views.py`, JWT only (an API key does not manage schedules), the
member's own in the team they name:

| Call | Does |
| --- | --- |
| `GET /api/v2/schedules/?team_id=` | `{timeZone, limit, jobs: [{job, title, description, params}], schedules: [...]}` |
| `POST /api/v2/schedules/` | create (`team_id` in the body); 201 `{schedule}` |
| `PATCH /api/v2/schedules/<id>/?team_id=` | change, or pause and resume with `enabled`; `{schedule}` |
| `DELETE /api/v2/schedules/<id>/?team_id=` | delete; 204 |
| `POST /api/v2/schedules/<id>/run/?team_id=` | run now; `{status, error, title, items}`; `status` `started` (with `startedAt`) for a slow report that runs in the background; the report arrives in the Inbox |

Keys are camelCase on the wire (`timeOfDay`, `monthDay`, `runDate`, `deliverPush`, `nextRun`,
`lastRun`, `lastStatus`, `lastResult`, `pausedReason`, `jobTitle`). A schedule comes back with
`when` in words ("every Monday and Wednesday at 09:00"), `nextRun` and `lastRun` in the
member's own zone, and `problem` if its job was removed in a deploy. Every refusal is
`{"error": "<a sentence for the member>"}`: 400 for refused input (including "ran a moment ago,
try again in N seconds"), 404 for a schedule that is someone else's, in another team, or not an
id at all (the same answer for each). 120 requests a minute per member.

**Why a schedule is paused (MIP-1231).** A paused row carries `pausedReason` (the English label,
unchanged, which the page matches) and `pausedReasonCode` (the stable code: `manual`, `failures`,
`left_team`, `inactive`, `plan`). Both are absent on an enabled schedule. The page can key on the
code and keep the label as the fallback for a code it does not know. The MCP tools keep `paused_reason`
(the label) only.

**Gated by plan: Core and up** (MIP-1213, Ken 2026-11-08; this reverses the 2026-11-07 "no plan
gate"). See "Plans" below. A Core member can make up to 20 and gets the two suggested schedules;
a Free member gets none.

## Suggested schedules (MIP-1152, created for everyone by MIP-1178)

Genos makes two ordinary schedules for every member, `services/schedule_defaults.py`:
**Morning plan** (every day 09:00, `what_to_do_today`) and **Evening recap** (every day 17:00,
`what_you_did` with `day: today`). They are **created once per member, without being asked**,
and then they are the member's own rows in every way: editable, pausable, deletable, push off
(`deliver_push` false), 09:00 and 17:00 in the member's own zone. **The member opts out by
deleting or pausing them.** Names are stored in English for now; localising them is a follow-up.

**A deleted default never comes back by itself.** A marker table, `origin_memberscheduleseed`
(`MemberScheduleSeed`: user, team, `seeded_at`, unique on user and team), is written in the same
transaction as the schedules. Without it "no schedules" could not tell "never seeded" from
"seeded and deleted". A member with a marker is never seeded again, even with zero schedules,
and the check is across all their teams: one who deleted the defaults and later lost their first
team is not seeded in another. The app never deletes a marker; only deleting the account does,
and the export lists them (`schedule_defaults_seeded`: team and time).

**Which team.** Only the member's **default team**, so a member of two teams gets one morning and
one evening report, not two of each. The server stores no "current team" for a member (the web
client keeps its last choice in the browser), so the default is the **earliest live membership**
(`TeamMembers.ts_joined_at`, then row id; a left member or a deleted team does not count). A
member who works mainly in a later team still gets their reports in the earliest one and
sees the page's "Suggested for you" in the others.

**When.** Whichever comes first, and the marker makes the second a no-op (the member's user row
is locked, so a page load and the tick cannot both seed):

1. **Lazily**, on the member's first `GET /api/v2/schedules/?team_id=` (the Schedules page) for
   their default team. `list_my_schedules` over MCP is read-only and never seeds; it only offers
   them in `suggested`.
2. **By the tick**, after the due runs and inside the same time budget: at most **25 members** a
   pass, active members only (not inactive, deleted, a demo account, or without a live team) who were
   signed in within the last **30 days**. The signal is a refresh token issued in that window
   (`OutstandingToken.created_at`: sign-in and every rotation issue one), because
   `CustomUser.ts_last_login_at` and `last_seen` are `auto_now` (they mean "row last written")
   and Django's `last_login` is never set. A dormant account is never seeded by the tick (it is
   still seeded if the person comes back and opens Schedules). A backlog of members drains over a
   few passes.

**Same rules as a member's own create.** Each schedule goes through `schedules.create`: the same
validation, next run in the member's zone, the cap of 20 across teams. At the cap, what fits is
created and the marker is still set (so a full member is not retried every tick). A suggestion
the member already has (same job, same time, same frequency, under any name) is not copied, nor
one whose name they already use for something else (it would be refused as a duplicate). Only
for an active member of the team. A failure rolls the member's seeding back whole (no marker, so
it is retried) and logs a WARNING with ids and the exception type only.

**The Schedules page still offers what is missing.** `GET /api/v2/schedules/` carries
`suggestions: [{key, name, job, params, frequency, timeOfDay}]` and `list_my_schedules` returns
`suggested`: the defaults the member does not have, under "Suggested for you" with an Add button.
After a member deletes a default it shows there again: that is a passive one-click re-add by the
member, not a re-creation. A suggestion is left out when the member has the same job, time and
frequency under any name, or when its job no longer exists.

Nothing is pushed: a seeded schedule delivers to the Inbox only, like a suggestion the member
added. Seeding is for Core and up only: a Free member is not seeded and **no marker is
written**, so they are seeded once when they upgrade (the page's first list does it, or the
tick). The tick reads up to four batches of pending members and skips the ones without the plan,
so Free members never use up its pass. A suggestion is also left out when its name is already
in use (MIP-1201).

## How to add a job

1. Write `run(ctx, params) -> Report` in `origin/services/schedule_jobs/`. `ctx`
   is a `ToolContext` for the schedule's owner, built from the row. Read through
   the same rules as every agent tool (`LabelAccess`, the team on every query): a
   job must not reach anything its owner could not open. Call no model (a job that
   does sets `uses_ai=True`, and then its report names the request that paid for it or says why it
   spent nothing: see "AI sentences") and write nothing to the workspace.
2. Return a `Report`: `{title, summary, sections: [{heading, key?, items: [{text, link?}]}], stats?}`.
   Build a task line with `Links.task_item(text, task_id, detail?)` and finish every section
   with `report_kit.arrange(items, today)` before adding the "and N more" line: that groups
   by project and fills the typed fields (see [The body a card reads](#the-body-a-card-reads-mip-1207-mip-1208)).
   Name a section with a `key` from `schedule_jobs.EMOJI`; never supply an emoji.
3. Register it with `register_job(Job(key, title, description, run, params_schema))`
   and import the module from `schedule_jobs/__init__.py` so the key exists before
   any schedule or tick looks it up. `params_schema` is a small JSON Schema subset
   (`properties` with `type`, `enum`, `minimum`, `maximum`, and `required`);
   unknown parameter names are refused when a schedule is saved.
4. Test it with the member's access, not an admin's: a stranger's task must not
   appear in the report.

## Scheduled message (MIP-2482)

`scheduled_message` is not a report. The member writes a message in the chat editor and a run posts it
**as them**. No model is called and no credits are spent.

```mermaid
flowchart LR
    form["Schedule form<br/>(chat editor + chat picker)"] -->|"params.body, deliverChannelId"| save["services/schedules<br/>check_body + send_problem"]
    save --> row[("MemberSchedule")]
    tick["schedule-tick / Run now"] --> row
    tick --> post["schedule_delivery.post_as_owner<br/>send_problem + check_body again"]
    post --> send["the hand-send function<br/>_allocate_seq_and_create_message_with_activities"]
    send --> live["realtime push, activities,<br/>Web Push, webhook"]
```

| | |
| --- | --- |
| Registry | `Job.posts_as_owner` (needs a chat, `run` is not called) and `Job.max_params_bytes` |
| Body | `params.body`: the BlockNote blocks of a chat message. At most 40,000 bytes, 500 blocks, 12 levels. Images, files, video and audio are refused, because an upload belongs to one chat (`services/schedule_message.py`) |
| Targets | `schedule_audience.send_problem`: group and project chats of the team the owner is a member of. Refused: DMs, multi-person DMs, archived chats or projects, chats shared with other teams. The report audience rules do not apply: the owner wrote every word |
| Picker | REST `messageChatTargets` (public group chats included); `chatTargets` is unchanged |
| The message | sender = owner, no metadata marker, fresh block ids on every post. Mentions of chat members notify them; someone who left the chat is not told |
| Read mark | moved past the new message only when the owner had read the chat to the end |
| Once | a tick's run is keyed (`correlation_id`); "Run now" posts every time |
| Failure | as other schedules: skipped when more than 3 hours late, paused after 3 failed runs |
| Connected AI apps | not offered the job and cannot create, change or run it. They can list it (without the text), pause it or delete it |

`schedule-tick` needs `SOCKETS_INTERNAL_URL` and `SOCKETS_INTERNAL_SECRET` for the message to appear
live in open apps; without them it appears at the next sync.

## Privacy

- **Owner only.** Every function takes the caller's `(user, team)` and finds the
  schedule through both; another member's id, another team's, and a malformed id
  all answer "Schedule not found". No teammate, admin or team view reads a
  schedule.
- **Runs as the member**, with the member's own access, never wider.
- **No model unless the job's AI part is on.** The five built-in jobs read the database; only
  `what_to_do_today` can call a model (see "AI sentences"), metered, on the `schedule` surface, which
  is not in the credit policy's billable surfaces.
- **Nothing is written to the workspace.** A run's only outputs are the
  schedule's own `last_*` columns and the member's own Inbox item (step 3).
- **The report is not stored on the schedule**, only `{title, item count}`; the
  report itself is the Inbox item, which only its owner can read.
  `last_error` carries no user content.
- **The account owns it.** Deleting the account deletes the member's schedules and the
  seeding marker (the account is soft-deleted, so no foreign-key cascade fires and the purge
  is explicit), and the data export includes them.

## Run now: where it runs (MIP-2457)

A report that can be slow never runs inside the web request: gunicorn kills a worker past
`GUNICORN_TIMEOUT` (60 s), with every other request on it, and nothing is recorded. "Slow" is a job
that holds a model loop (`run_skill`, a skill dashboard), saves a page (`delivers_note`) or spends AI
usage. A plain report still runs in the request.

- The web request **claims** the schedule (any frequency) and starts `manage.py schedule_run_now` as
  a child process of the API service (`services/schedule_runner.py`), so it has that service's
  variables and outlives a gunicorn worker restart. The answer is `status: "started"`.
- The run refreshes `heartbeat_at` every 10 s. The list endpoints send `running` / `runningSince`
  from it, and the app shows "Running…" and reads again every 5 s.
- A run that dies (a deploy replaces the container, out of memory) is **not retried** (it may have
  spent AI usage). Its schedule can be run again after about a minute; the next `schedule-tick` pass
  records it as `failed` with "The run stopped before it finished".
- Limits: at most `SCHEDULE_RUN_NOW_MAX_PROCS` (2) children per API process, each stopped after
  `SCHEDULE_RUN_NOW_TIMEOUT_S` (900). A child is a second Django process: watch the service's memory.
- Rollback: `SCHEDULE_RUN_NOW_MODE=sync` runs everything in the request again.
- A run on the schedule's **set time** still runs on `schedule-tick`, below.

## Running the scheduler on Railway: the `schedule-tick` service

**Where a report runs decides what it can do.**

| Where | Which process | What it has |
| --- | --- | --- |
| **"Run now"** (the button) | the API service (`backend-django`; a slow report in a child process of it) | everything the API has: model credentials, the cost meter |
| **A scheduled run** (for example "Morning plan" at 09:00) | the `schedule-tick` cron service, every 5 minutes | only the variables it was given (listed below) |

`schedule-tick` is a small separate copy of the app, so it only knows what is set on that Railway
service. This matters in two places: a member's Google calendar (the report's "On your calendar"
section needs the Google OAuth client to refresh the member's token, MIP-1333) and the AI sentences
(needs the model's credentials, see the next section).

### What the service is and what it needs

- **Definition:** `.railway/railway.ts`, service `schedule-tick`, cron `*/5 * * * *`, start command
  `sh /app/railway-schedule-tick-entrypoint.sh --heartbeat schedule-tick` (the entrypoint decodes the
  model key, then runs `schedule_tick`), 0.5 CPU, 500 MB, restart policy
  `NEVER`. Merging the code does not create or change the service: after the change is on `main`, from
  the genos-api checkout run `railway config plan`, review it, then `railway config apply` (see
  `.railway/README.md`, "Adding a cron").
- **Variables it has:** every variable a job reads. The list, and what breaks without each, is in
  "Architecture at a glance", "The `schedule-tick` cron and its variables".
- **How to add a variable to a cron (the rules that are easy to get wrong):**
  1. **Set it on the service as a reference** to the API service's value, so no secret is copied:
     `railway variables --service schedule-tick --set 'NAME=${{backend-django.NAME}}' --skip-deploys`.
     Check it by name and length only; never print values.
  2. **List it in `.railway/railway.ts`** with `preserve()`. `preserve()` keeps a variable that already
     exists; it cannot create one, which is why step 1 comes first. A **new** service therefore starts
     with no variables at all: its build shows SUCCESS and it never runs. Give it the same variables,
     and judge it by a heartbeat row (see "Reading the heartbeat"), never by the deploy status.
  3. **Plan before you apply.** The file is "omit means delete": a variable that is on the service but
     not in the file is removed by the next `railway config apply`. Run `railway config plan` and read
     the lines; a `Delete variable ...` line means the file is missing something. Never apply a trimmed
     copy of the file.

### Turning on AI sentences for scheduled runs (optional, spends AI credits)

The AI step is off unless the operator switch `REPORT_AI_SENTENCES` is true, and a member also has to
choose AI mode on the schedule. Otherwise reports say "No AI used" and nothing is spent. A scheduled
(tick) run that would use AI but cannot is a plain report and records why in `last_result.ai_skipped`
(`operator_off`, `cost_meter_off` or `model_unavailable`); it never fails and never spends. Turning it
on is a decision to spend, so it is made on purpose, after the cost measurement is approved (MIP-1210).
Steps 1 and 2 below are already done in `.railway/railway.ts` (the model and meter variables are
declared, and the start command goes through the entrypoint); what remains per environment is that the
variables exist on the service with real values. To make the tick write AI sentences:

0. Set `REPORT_AI_SENTENCES=true` on every service that should write them: the API service (for "Run
   now") and `schedule-tick` (for scheduled runs).
1. Give `schedule-tick` the model and meter variables the (now retired) `agent-digest` service had; copy them from `backend-django`:
   `AI_COST_METER=true`, `GEMINI_USE_VERTEX`, `GEMINI_PROJECT`, `GEMINI_LOCATION`, `GEMINI_MODEL`,
   `GEMINI_SA_BASE64`, `GEMINI_SERVICE_ACCOUNT_FILE` (and `GEMINI_API_KEY` if that path is used), as
   references, following the rules above.
2. **Change its start command to decode the model key first.** A Railway variable cannot hold a file,
   so the Google (Vertex) service-account key is stored as text in `GEMINI_SA_BASE64`, while the code
   needs a real file at the path in `GEMINI_SERVICE_ACCOUNT_FILE`. The digest service starts through
   a small script (the retired `railway-agent-digest-entrypoint.sh`; see `railway-schedule-tick-entrypoint.sh` for the surviving copy), which writes the file and then starts the
   digest. `schedule-tick` starts the scheduler directly, so no file exists and the model is
   unreachable (`model_unavailable`). Give it an entrypoint that does the same decode and ends with
   `exec python /app/manage.py schedule_tick "$@"` (copy the digest's script without its own `exec`),
   or run the AI schedules in a separate service.
3. Check the first scheduled run: `last_result` has no `ai_skipped`, and the Inbox item carries the
   cost block.

## Reading the heartbeat

`schedule-tick` is registered in `CRON_SCHEDULES` at **20 minutes** (the tick is
every 5, so three misses in a row, not one). In the ops mail:

- `Cron schedule-tick failed`: the run exited non-zero, which here means a real
  fault (the database), not a member's job. Read the error in the mail or in
  `CronHeartbeat.last_error`, then `railway logs --service schedule-tick`.
- `Cron schedule-tick hasn't succeeded for ...`: the service stopped running.
  Check that it is applied and not suspended, then trigger one run.
- `Cron schedule-tick has never succeeded`: a new service with missing variables.

A member's failing job appears in none of these. Look at the schedule row
(`last_status`, `last_error`, `consecutive_failures`, `paused_reason`) or grep the
logs for `schedule_failed` and `schedule_paused` (WARNING, with ids only).

## Limits

- **Schedules per member by plan** (MIP-1960): Core 5, Pro 20, Max 20, Enterprise 20, counted across all
  their teams (`schedules_max` in `TIER_QUOTAS`; `MAX_SCHEDULES_PER_MEMBER = 20` stays only as the
  fallback when the plan cannot be read). A new one over the cap is refused (REST 429, `code: plan_limit`);
  the ones that exist keep running, also after a downgrade.
- **AI sentences cost AI credits** (MIP-1960): a run that calls the model posts one charge (surface
  `schedule`). With credits authoritative and none left, the run skips the call, the report says "AI
  notes were left out: you have no AI credits left this month", and the Inbox card shows why.
- **Resolution is the tick:** five minutes. A schedule at 09:00 runs between 09:00
  and 09:05.
- **A job has no timeout of its own.** The budget is checked between schedules,
  not inside one, so one slow job can overrun the tick. Jobs must be fast reads.
- **At-least-once after a crash.** A tick that dies mid-run leaves its claim; it
  is taken over after 15 minutes and the job may run a second time. Jobs only
  read, and the Inbox delivery, the chat delivery and the dashboard note save each tolerate a repeat
  (keyed by schedule and `run_at`).
- **No catch-up.** A missed run is never replayed; one more than 3 hours late is
  skipped and recorded.
- **Reports are kept 30 days, at most 60 per schedule** (above); a member who wants one
  longer copies it out, and the account export holds only what is still there.
- **Rate limiting of manual runs** (`run_now`): open item, tracked in Genos.
