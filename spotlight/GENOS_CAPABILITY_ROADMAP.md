# Genos capability roadmap — from "ask anything" to "do anything"

**Status:** written 2026-08-02. **Verified against code the same day.**
**Updated 2026-08-13: all five Tier-0 items (§3) shipped** — api #335/#336/#337,
frontend #464/#465/#466.
**Updated 2026-11-03 (MIP-578, MIP-891, MIP-892): the tables now describe `main`; the
analysis around them is still August's.** The agent has **87 tools (50 read, 37
write), 82 of them over MCP**, and can change tasks, milestones, sprints,
projects, comments, notes, to-dos and the calendar. Still open: initiative (§5),
files (§4.3), meeting prep (§4.2) and entry points (§6.2) (the reason on
reject, open here on 2026-11-03, is built: §6.5). The memory UI shipped (MIP-891, §6.6). Chat stays read-only by
decision (§4.4).
**Updated 2026-11-04 (MIP-889): edit-before-approve and undo shipped** (genos-api
#570–#572, genos-frontend #652–#653; §6.5, and
[`AGENT_APPROVAL_EDIT_UNDO.md`](./AGENT_APPROVAL_EDIT_UNDO.md) for the contracts and the
limits). Undo covers 7 of the 37 write tools.
**Updated 2026-11-14 (MIP-889 closes): a reason on reject and telling the model about an
undo are built and on** (genos-api #757, on by default since #772 after the grouped eval
of MIP-1089; genos-frontend #964 sends the reason from the card). Telling the model what
an edit applied was dropped by decision on 2026-11-13: the write tool's result already
carries it.
Each open item has a task under MIP-578 on the Genos board.
**Question this answers:** _"Genos can already answer almost anything about
your workspace. What can't it **do** — and which of those actually matter?"_

This is the **product** counterpart to
[`SPOTLIGHT_FUTURE_ARCHITECTURE.md`](./SPOTLIGHT_FUTURE_ARCHITECTURE.md), which
is the **technical** roadmap (A1–G8: retrieval, reasoning, cost). That doc asks
"how do we make the agent better at what it does". This one asks "what should it
be able to do at all". Where they overlap, this doc links rather than restates.

## Decisions this doc records (2026-08-02)

Three product decisions were taken when this roadmap was commissioned. Two of
them change rules stated elsewhere in genos-docs, so they are recorded here
before anything else.

1. **The audience is broader than "tech teams."** Stated directly: _"Genos is
   not only people working in Tech companies, but everyone who uses chat apps,
   writes docs, manages tasks."_ There is no persona or positioning doc in this
   repo, and the implied audience everywhere else (Show HN and Zenn launch
   drafts, a `/developers` page, a user-facing model picker and effort levels)
   is technical. **This is new territory, not a contradiction** — but it should
   be argued for on purpose rather than drifted into.

2. **⚠️ "NO fixed UI buttons for agent capabilities — conversational only" is
   REVERSED.** That rule came from Wave-1 feedback on 2026-07-10
   ([`../mvp_roadmap/23_agent_bau_work_agent_implementation.md`](../mvp_roadmap/23_agent_bau_work_agent_implementation.md))
   and is cited as a standing constraint in several docs. It is now superseded:
   discovery affordances are wanted — example prompts, "Ask Genos" entry points
   on tasks / messages / calendar, and post-answer actions. **Conversation stays
   the primary interface; buttons become on-ramps to it, not a menu of
   features.** §6 is what that decision buys.

3. **Proactive Genos is in scope. Autonomous writes are not.** Scheduled and
   event-triggered work ("remind me Friday", "tell me when this gets blocked")
   is wanted. Every write **in the app** still pauses for approval —
   pre-authorizing writes was offered and explicitly declined. §5 covers this;
   §9 records the refusal, and the one documented exception: the MCP surface,
   where no user is present to answer a card and the `write` key scope is the
   authorization instead.

**Theme weighting given:** _Organize my stuff_, _Meetings & time_, _Files &
images_. **"Act in chat" was offered and not selected** — it is kept in §4.4
with the disagreement stated, because it is objectively the largest single gap.

## Decisions recorded since (2026-11-02, MIP-578)

1. **Genos must be able to do anything a user asks, in the app and over MCP, and
   managing tasks and milestones comes first.** That goes further than this
   roadmap, which stays the source for everything else. MIP-578 holds the plan.
2. **Chat is read-only for now** (MIP-885). The agent and MCP read chats and
   threads and there are no chat-write tools; none are planned. §4.4 keeps the
   disagreement above on record.
3. **Voice input is dropped** (MIP-570, closed as not needed).
4. **Starter prompts stay demo-only** (MIP-837), with no replacement for real
   users (§6.1).
5. **Skills** (MIP-762) are part of the plan: a way for users to define how Genos
   manages their work, with templates. There is no design yet.

---

## 0. The thesis, in one paragraph

**In August, Genos was an excellent analyst and a weak doer.** Fifty-seven tools,
and forty-four of them only read. All thirteen write tools lived in four domains
— tasks, notes, todos, calendar — against roughly 214 REST endpoints the product
already exposes to its own UI. (By November: 87 tools and 37 writes, across
projects, sprints, milestones, comments and more; §2.) The distance between "ask
anything" and "do anything" was therefore not intelligence, retrieval quality, or
model choice, all of which have had real investment. It was three much more
ordinary things: **reach** (how much of the product the agent can touch),
**memory of intent** (it cannot hold onto something you asked for and come back
to it later), and **discoverability** (users cannot find the powers it already
has). Everything below is one of those three. November's work closed most of the
**reach** gap; **memory of intent** (§5) and **discoverability** (§6) are still
open.

---

## 1. The ranked answer

If you read one section, read this one. Size is engineering effort: **S** =
days, **M** = one to two weeks, **L** = three weeks or more.

**Items 1–5 shipped 2026-08-13** (§3) — struck below, kept in place rather than
renumbered because later sections cite these numbers. The live queue starts at
**#6**. Since then (MIP-578, 2026-11): **#8 shipped**, the reminder half of
**#10** shipped, **#11** is mostly done, **#15** was decided read-only, **#7** was
built and then made demo-only, **#14** shipped (MIP-889, including the reason on reject since 2026-11-14),
**#18** shipped (MIP-891), and **#19** was measured
and its plan changed (§7). Each row that is still open names its task.

| # | Item | Tier | Size | Why a user cares |
| --- | --- | --- | --- | --- |
| 1 | ~~[Tell the agent what day it is](#31-the-agent-does-not-know-what-day-it-is)~~ **✅ SHIPPED (api #335)** | 0 | **S** | "What's due this week?" was answered against a guessed date — and it failed silently |
| 2 | ~~[Friendly names in the UI](#33-users-are-reading-function-signatures)~~ **✅ SHIPPED (frontend #464)** | 0 | **S** | People saw `Approval required: update_tasks_bulk` and `create_task(title="…")` |
| 3 | ~~[Answer in the user's language](#34-seven-localized-locales-zero-language-signal)~~ **✅ SHIPPED (api #336, frontend #465)** | 0 | **S** | A fully-Japanese UI could return an English answer |
| 4 | ~~[Fix or remove `list_my_mentions`](#32-a-tool-that-is-advertised-and-returns-nothing)~~ **✅ SHIPPED (api #337)** | 0 | **S** | "Who mentioned me?" routed to a stub that always returned empty |
| 5 | ~~[Stop selling what doesn't exist](#35-a-capability-on-the-pricing-page-with-no-product)~~ **✅ SHIPPED (frontend #466 — reworded, not removed)** | 0 | **S** | The pricing row implied a manageable memory store; the capability is real (recall scope) and had no UI then (MIP-891 added one) — see §3.5. (Upload limits were on this row too — wrongly; see §3.5) |
| 6 | [A deferred-action primitive](#5-tier-2--initiative-genos-that-comes-back) **(open: MIP-598)** | 2 | **M** | The keystone. Nothing below it exists without it: reminders, recurring briefs, triggers |
| 7 | [Example prompts on the empty state](#61-discovery-the-cheapest-item-in-this-document) **BUILT, THEN MADE DEMO-ONLY (MIP-837); no replacement** | 3 | **S** | A new user gets a blank box and no idea Genos can build a whole project plan |
| 8 | ~~[Organize, not just create](#41-organize-my-stuff)~~ **✅ SHIPPED (MIP-877–883, 899)** | 1 | **M** | Genos could make a task but could not make a project, a folder, or delete anything |
| 9 | ["Ask Genos" where the work is](#62-entry-points-where-the-work-already-is) **TASKS, MILESTONES, SAVE-AS SHIPPED (MIP-890 steps 5, 6); per-object sessions for a task or milestone (step 7: MIP-1057), calendar, chat message and selected text are on the server behind `AGENT_PARITY_TOOLS`, on by default since 2026-11-15 after the grouped run (steps 8, 9: MIP-1058, MIP-1059); the app's side is the frontend's flip PR** | 3 | **M** | Tasks and calendar — the richest write targets — had no entry point at all |
| 10 | [Reminders and time](#42-meetings--time) **REMINDERS SHIPPED (MIP-884); deadline nudges wait on #6** | 1 | **M** | "Remind me Friday" was the single most-expected assistant behaviour, and it was absent |
| 11 | [Show what was just done](#64-close-the-loop-after-a-write) **SHIPPED (MIP-890 step 2)**: every write tool has a chip or a stated reason; calendar events behind `AGENT_PARITY_TOOLS` (MIP-1059), on by default since 2026-11-15 after the grouped run | 3 | **S** | After building 8 tasks the user got prose and a ✓ — no link to the tasks |
| 12 | [Attach a file to an ask](#43-files--images) **(open: MIP-888)** | 1 | **M** | "Read this PDF" / "here's a screenshot of the error" is impossible today |
| 13 | [Meeting prep and follow-up](#42-meetings--time) **(open: MIP-887)** | 1 | **M** | Calendar tools exist; nothing connects a meeting to the work around it |
| 14 | ~~[Undo and edit-before-approve](#65-make-approval-feel-safe-not-heavy)~~ **✅ SHIPPED (MIP-889: api #570–#572, frontend #652–#653)** — edit covers 9 tools, undo covers 7 of 37; a reason on reject and telling the model about an undo since 2026-11-14 (api #757/#772, frontend #964) | 3 | **M** | Approve was one-way; the only options were yes and no |
| 15 | [Act in chat](#44-act-in-chat--the-gap-we-chose-not-to-close-yet) **DECIDED: read-only for now (MIP-885)** | 1 | **L** | Genos cannot send, reply or react — in a chat product. It can now read chats and threads |
| 16 | [Event triggers](#52-event-triggers) **(open: MIP-886)** | 2 | **M** | "Tell me when this is blocked" — needs #6 first |
| 17 | [Custom digests](#53-digests-people-actually-want) **(open: MIP-598, MIP-628)** | 2 | **S**\* | One fixed 8am prompt today; \*small once #6 exists |
| 18 | ~~[Memory UI](#66-let-people-see-and-forget)~~ **✅ SHIPPED (MIP-891: api #553/#554, frontend PR)** — see what is shared, stop sharing, erase conversations; no editing | 3 | **M** | Memory was sold per-tier and could not be viewed or cleared |
| 19 | [Consolidate the tool surface](#7-the-constraint-nobody-sees-the-tool-count-ceiling) **MEASURED, PLAN CHANGED (MIP-881): subsetting retired, merging held** | — | **M** | Not a feature. The fear was that everything above would make every ask slower and dumber; measured, tool count did not (see [`AGENT_TOOL_SURFACE.md`](./AGENT_TOOL_SURFACE.md)) |
| 20 | [The bigger bets](#8-tier-4--bigger-bets) | 4 | **L** | Multimodal, generative UI, MCP, semantic layer, time-travel |

**Two structural items are not features and are easy to skip. Don't.** #19 (the
tool-count ceiling, §7) bounds how much of #8–#17 can ship at all. And §6's
prerequisite — Spotlight and `agentQA` are two divergent renderers, so **every
UI affordance in Tier 3 is built twice** until they converge.

---

## 2. What Genos can already do — verified

Read this before §3, or the gap list reads as "we're nowhere", which is wrong.
Source of truth: `origin/search_engine/agent/tools/__init__.py` and
`categories.py`, whose two-way completeness test fails CI if they disagree.

**87 tools: 50 read, 37 write** (2026-11-03; it was 57, 44 and 13 on 2026-08-02).
82 are published over MCP. The five that are not: `delete_project` (app only, by
decision), `search_web` and `search_past_conversations` (a connected client has
its own), and `list_my_milestones` and `get_my_schedule` (answered by
`list_milestones` and by `list_tasks` with the calendar).

| Domain | Read | Write |
| --- | --- | --- |
| Search & memory | `search_knowledge_base`, `search_past_conversations`, `search_web` | — |
| Fetch one thing | `fetch_task`, `fetch_note`, `fetch_chat_thread` | — |
| Tasks | `list_tasks`, `list_task_dependencies`, `get_task_blockers`, `get_stale_tasks`, `get_task_throughput_stats`, `get_task_history`, `find_task_by_delivery` | `create_task`, `create_task_plan`, `update_task`, `update_tasks_bulk`, `assign_task`, `add_comment`, `update_comment`, `delete_comment`, `restore_task_body`, `update_task_dependencies`, `add_task_delivery`, `remove_task_delivery` |
| Projects | `list_projects`, `list_project_tags`, `get_project_summary`, `get_project_activity_ranking` | `manage_project`, `manage_project_members`, `add_project_tag`, `manage_project_labels`, `approve_join_request`, `decline_join_request`, `delete_project` (app only) |
| Milestones & sprints | `list_milestones`, `get_milestone_summary`, `get_milestone_assignee_counts`, `list_sprints`, `get_sprint_summary` | `manage_milestone`, `delete_milestone`, `manage_sprint`, `delete_sprint` |
| People & team | `get_team_members`, `list_project_members`, `list_channel_members`, `get_workload_distribution`, `get_top_task_closers`, `get_team_task_summary` | — |
| "Me" | `get_current_user`, `get_my_task_summary`, `get_my_focus_tasks`, `get_my_schedule`, `get_my_throughput`, `get_my_blockers`, `list_my_milestones`, `list_my_inbox`, `list_my_mentions`†, `list_my_chats` | — |
| Notes | `list_note_folders`, `list_note_access`, `fetch_note_history` | `create_note`, `update_note`, `manage_note_folder`, `favorite_note`, `delete_note`, `delete_note_folder`, `manage_note_sharing`, `restore_note_version` |
| Todos | `list_today_todos`, `list_uncompleted_todos` | `create_todo_item`, `update_todo_item`, `delete_todo_item` |
| Calendar | `list_calendars`, `list_calendar_events` | `create_calendar_event`, `update_calendar_event`, `delete_calendar_event` |
| GitHub | `fetch_pr`, `list_pr_comments`, `list_pr_files`, `list_pr_reviews`, `list_pr_commits` | — |
| **Chat** | `fetch_chat_thread`, `list_channel_members`, `list_my_chats`, `list_my_mentions` | **none, by decision (§4.4)** |

† `list_my_mentions` was a stub; wired to `MessageMention` (api #337) — see §3.2.

The table is generated from the registry (`agent/tools/__init__.py` and
`categories.py`), not typed, so re-run that rather than editing it by hand.

**Three facts worth stating plainly, because they shape everything below:**

- **Every write tool is approval-gated _in the app_.** The model proposes
  arguments; the controller pauses; the user confirms. This is a design
  principle, not an implementation detail, and §9 keeps it. The gate lives in
  the **controller**, not in the tools — so the MCP surface, which does not go
  through it, has no card and uses the API key's `write` scope as the standing
  authorization (§9, [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md)
  §3.3). 36 of the 37 writes are published there, all but `delete_project`; the
  ones that cannot be undone, and the ones that change who can see something,
  need an opt-in on the key.
- **Deletes exist, each as a tool of its own** because the MCP opt-in is per
  tool: `delete_calendar_event`, `delete_comment`, `delete_milestone`,
  `delete_sprint`, `delete_todo_item`, `delete_note`, `delete_note_folder` and
  `delete_project`. (In August `delete_calendar_event` was the only one.) A task
  is deleted by setting its status to `Deleted`.
- **The free tier has `agent_tool_level: read`** — no write tools are declared
  at all (`apis/settings.py`, tier table). So write-capability work does nothing
  for free users by design; it is a paid-tier investment. See
  [`../operations/UX_TIER_MODEL_PLAN.md`](../operations/UX_TIER_MODEL_PLAN.md).

**Also already true, and easy to forget:** hybrid retrieval with GraphRAG
expansion, natural-prose inline citations that resolve to clickable entities,
composite planning tools that build a milestone + task tree + dependency graph
in one approval, a resumable full-page conversation surface, and a working
morning digest. The agent is not thin. It is _narrow_.

---

## 3. Tier 0 — Broken promises

> **✅ All five shipped 2026-08-13.** api #335 date grounding · api #337
> `list_my_mentions` · frontend #464 friendly names · api #336 + frontend #465
> answer language · frontend #466 pricing wording. Each subsection below opens
> with a shipped note; **the analysis under it is preserved as written on
> 2026-08-02**, present tense and all, rather than retro-edited — so the note
> records what changed and the prose stays a snapshot of why it mattered.

These were **defects, not bets.** They needed no user research to justify, and
all five were days of work or less. Everything in this tier was a case where
Genos looked less capable than it is.

### 3.1 The agent does not know what day it is

> **✅ Shipped 2026-08-13 (api #335).** `_drive_loop` — the funnel every agent
> surface passes through (fresh run, write-approval resume, and the
> retrieval-capable critique, which re-enters the loop) — now appends the asking
> user's current calendar date to the system instruction, gated on
> `AGENT_INJECT_CURRENT_DATE` (default on). The one path it does **not** reach is
> the precision-only critique rewrite, a direct call under
> `AGENT_SELF_CRITIQUE_SYSTEM` that carries no `ctx`; it rewrites an existing
> draft rather than reasoning about dates, so that is by omission, not by design.
> Two deliberate refinements over the naive scope below: the date is resolved in
> the **asking user's timezone** (`origin.services.user_time`), not the server's
> UTC day, so it matches what the date-taking tools already return; and it
> injects the **date only, never the wall-clock time**, so the per-run string
> stays stable for the whole day and the Gemini/OpenAI prefix caches still hit
> within a run. Fail-open — a malformed user id or DB blip degrades to the
> server day rather than breaking generation. Covered by
> `origin/tests/test_agent_current_date.py`.

`controller.py` builds `system_instruction = base_prompt` (+ an optional tier
extra) and nothing in `origin/search_engine/agent/` ever resolves the current
date. Tools compute the asking user's calendar day server-side — that part
shipped with the timezone work (api #213/#214) — but **the model itself has no
anchored "today"**, so any relative phrasing it reasons about ("this week",
"overdue", "in three days") is computed against a date it invented.

The failure mode is the bad kind: **silent and confident.** It has been scoped
already in
[`SPOTLIGHT_TEMPORAL_REASONING.md`](./SPOTLIGHT_TEMPORAL_REASONING.md) (gap 1,
~5 lines) and is still unbuilt. Ship it.

### 3.2 A tool that is advertised and returns nothing

> **✅ Shipped 2026-08-13 (api #337).** Wired to `MessageMention` (outcome
> one). The deferral reason below — "waits on an indexer rewrite" — turned out
> to be a **false blocker**: reading a user's mentions is a plain indexed ORM
> lookup, and the v3 `MessageMention` table is already populated on the live
> message send/edit path and ships a purpose-built `(mentioned_user,
> ts_created_at)` index ("all mentions of me, newest first"), independent of the
> semantic-search chunker. `_run` now returns real rows newest-first, each
> carrying the `chat_type_label` / `chat_id` / `thread_id` / `is_thread` keys the
> controller already reads to build clickable chat chips — so wiring it needed
> **zero controller / registry / cheat-sheet change**, only the tool body.
> Security is preserved end-to-end: tenant guard on `ctx.team_id`, me-scoped to
> `mentioned_user_id == ctx.user_id` (the LLM cannot request another user's
> mentions), and a **live-membership ACL applied in-SQL** (the
> `list_my_milestones` pattern — `ChannelMember` for DM/GM/MDM, `ProjectMembers`
> for PM, mirroring `chat_acl_user_ids`) so a mention in a channel the user has
> since **left** is not surfaced; soft-deleted messages/channels are excluded and
> the message body is `wrap_workspace_content`-wrapped. Adds `since` / `limit`
> params. Covered by `origin/tests/test_agent_list_my_mentions.py` (14 tests).
>
> **Deliberately scoped (follow-up):** this covers **direct @user mentions on
> chat messages** only. Group @-mentions (e.g. `@engineering`) are not expanded
> into `MessageMention` rows yet (deferred at `message_views.py:445-451` pending
> the `via_group_id` schema fix), and task/note-comment mentions live on the
> Activity feed (`ActivityType.MENTION`), not `MessageMention` — a broader
> "tagged anywhere" surface is tracked rather than folded in here, and the tool
> description says so explicitly so the model doesn't over-claim.

`tools/list_my_mentions.py` always returns `{"since": None, "mentions": []}` —
the legacy `MentionFact` table was dropped and the v3 `MessageMention`
replacement waits on an indexer rewrite. The tool's own description says it is
disabled, so the model is not _lied_ to. But the system prompt's cheat-sheet
still routes _"who @mentioned me / am I tagged anywhere"_ straight to it, and
mentions are among the most natural things to ask a workspace assistant.

Two acceptable outcomes; pick one. **Wire it to `MessageMention`**, or **remove
it from the registry and the cheat-sheet.** A prompt-advertised path that
returns nothing is worse than an absent one, because the user concludes the
answer is "nobody mentioned you" rather than "this doesn't work yet."

### 3.3 Users are reading function signatures

> **✅ Shipped 2026-08-13 (frontend #464).** All three leaks closed. An
> i18n-keyed `tool_name` → friendly-label map (all 57 registered tools; parity
> with the backend registry checked **by hand, not pinned by a test** — unlike
> the registry↔categories map in §2, so a 58th backend tool would quietly fall
> back to its raw name) drives both the tool-progress strip and the
> approval-card title on every surface (Spotlight, thread-ask, note-ask); the
> arg-dump fallback (`humanReadableCall`) is gone. `create_task`, `update_task`,
> and `add_comment` now have structured previews alongside the existing three.
> That raw-name fallback is safe by construction, so a new backend tool can't
> crash the strip. The strings themselves are **English only for now** — the
> keys live in the shared i18n structure and the other six locales
> deep-merge-fall-back to English, so translating them is a clean follow-up.

Three places leak engineering identifiers onto a non-technical user's screen:

- The approval header renders `pending.tool_name` raw:
  **"Approval required: update_tasks_bulk"**.
- The tool-progress strip falls back to literal call syntax:
  **`create_task(title="…", project_id=3)`**, with `JSON.stringify`'d arguments.
- The approval card itself has good custom previews for `create_task_plan`,
  `update_tasks_bulk`, and note writes — but **`create_task`, `update_task`,
  and `add_comment` fall through to a monospace `key: value` dump**. Those three
  are the writes an ordinary user hits most.

Fix: a tool-name → friendly-label map, and previews for the three common
singles. This is the cheapest high-impact change in the entire document and the
one most directly implied by decision 1.

### 3.4 Seven localized locales, zero language signal

> **✅ Shipped 2026-08-13 (api #336, frontend #465).** The frontend now
> forwards the active UI locale on every `/agent/ask/` call (from the shared
> `resolveInitialLocale()`, so an in-session language switch is reflected
> immediately). The ask view resolves it — request body → falling back to the
> stored `User.language` — normalises it against the seven UI locales, threads
> it through `ToolContext`, and **persists it on `AgentRun`** so a leg resumed
> via `/decide/` (which carries no body locale) keeps answering in the same
> language. `_drive_loop` appends a "reply in {language}" directive as a
> trailing line, after the §3.1 date line. One asymmetry worth knowing: the
> kill switch is read as `SEARCH_ENGINE.get("AGENT_INJECT_LANGUAGE", True)`
> — a **code-level default only**, not env-wired the way
> `AGENT_INJECT_CURRENT_DATE` is in `apis/settings.py` — so rolling this one
> back is a deploy, not an environment variable. The self-critique rewrite is
> pinned to the draft's language at the prompt level (`prompts.py`) so a
> revision can't drift. English/unknown/empty → no directive, so the
> majority path stays byte-identical and the cacheable prefix is unperturbed.
> Single source of truth for the locale→language map is the new
> `origin/search_engine/agent/languages.py` (the digest command's private copy
> was folded into it). Covered by `origin/tests/test_agent_language.py`.
>
> **Deliberately out of scope (follow-up):** the abstention / cost-ceiling /
> credits-exhausted messages are hardcoded English system strings that _replace_
> the model's answer on those paths, so a Japanese user hitting an empty
> workspace still sees an English line. This section scopes to model-generated
> prose; localizing those three canned strings across seven locales is a
> separate i18n task (real translations, not model-inferred) and is tracked
> rather than folded in here.

The UI ships in `en, ja, es, fr, zh, ar, hi`, RTL included. The ask request
sends `query, team_id, mentions, session_id, thread_context, note_context,
new_conversation, resume` — **no locale, no `Accept-Language`.** The locale
never leaves the browser (it is persisted to `localStorage` only), so the
backend could not honour it even if it wanted to.

Answer language is therefore whatever the model infers from the query text. A
Japanese user asking a short question containing English task titles can get an
English answer inside a fully Japanese interface. Send the locale; instruct the
model to answer in it.

### 3.5 A capability on the pricing page with no product

> **✅ Resolved 2026-08-13 (frontend #466) — by rewording, not removing.**
> A pre-flight audit found this had quietly _regressed_: the UX-tier
> ladder work had since added `agent_memory` as an advertised per-tier
> row (header "What it remembers": none / own / team) on both the public
> `/plans` and the in-app plan comparison — while no view/edit/clear UI
> was ever built. But reaching the enforcement code (the lesson below)
> showed `agent_memory` is **not** decorative: it is search **recall
> scope**, enforced at two seams. `get_agent_memory()` drives
> `memory_exclude_lanes()`, applied unconditionally at the **`/search/`
> (Spotlight typeahead) entry point** (`search_engine/views.py`), and
> `memory_disabled_tools()` (`agent/tool_tiers.py`), which simply does not
> declare `search_past_conversations` at `none`. **Be precise about the
> scope, because it is a billing claim:** the agent's own grounding pins
> both memory lanes out for _every_ tier (`agent/tools/search_kb.py` —
> "grounding guard, tier-independent"), so `own`-vs-`team` differentiates
> **Spotlight search results, not the agent's answers**. (`none`-vs-`own`
> is a different step and **does** change the agent's answers:
> `search_past_conversations` is only declared from `own` up, so the model
> can recall earlier conversations. The 2026-08-13 wording of
> `SUBSCRIPTION_TIERS.md` §1.1 blurred the two; it was corrected on
> 2026-11-03.) Either way it is
> a real, tested entitlement (`test_memory_lanes.py`), so "stop listing
> it" would have hidden a _working_ differentiator, and "build §6.6" is a
> separate M-sized item. The zero-cost honest fix was to **reword**: the
> row header "What it remembers" (which implied a manageable memory store)
> became **"What it draws on"** across all seven locales — truthful to the
> recall-scope behaviour that is actually enforced, and tone-matched to
> its siblings ("What Genos does", "How deeply it thinks"). The per-tier
> cells ("This conversation" / "Your history" / "Your team's knowledge")
> were already accurate and are unchanged; the six non-English strings are
> machine-reworded and want a native-speaker pass. If a genuinely
> manageable memory store is ever wanted, that remains §6.6 (item #18);
> the orphaned `capMemory*` i18n strings (dead keys still carrying the old
> wording) are a tracked cleanup.

> **Corrected 2026-08-03.** This section originally named **two**:
> `upload_max_mb` and `agent_memory`. `upload_max_mb` did not belong —
> and the error was expensive, because it read as "the field is
> decorative" and that is why the limit was believed unbuilt. It is a
> live, backend-enforced entitlement: `check_upload_size` was already
> wired into every attachment endpoint with its own test file.
>
> What was true is narrower and was the real bug: the **client** never
> read the value. It used a flat 5 MB — the free tier's number — so the
> browser rather than the plan was the binding constraint, and a Max
> subscriber's 100 MB entitlement was unreachable through the UI.
> Nothing errored; the entitlement was simply absent while looking
> present. Fixed in fe #371 / api #293 (which also closed four avatar
> endpoints that had no size check at all).
>
> The lesson generalises past this row: **"sold but not built" and "built
> but unreachable" look identical from the pricing page.** They have
> different fixes, so the audit has to reach the enforcement code, not
> just the render site.

`AgentFeatures.agent_memory` is fetched by the frontend and rendered **only in
billing** — the plan comparison sells a memory scope with no UI to view, edit,
or clear what Genos remembers (§6.6).

This is a trust problem, not a feature gap, and it has a zero-cost resolution:
either build it or stop listing it. Note the ordering implication — if §6.6 is
scheduled, this resolves itself and no billing change is needed.

**Update 2026-11-03 (MIP-891).** §6.6 was built: the view-and-clear UI the two
paragraphs above say is missing now exists (see §6.6 for what it does and does not
do). `agent_memory` itself is unchanged and is still a read gate, not a store.

---

## 4. Tier 1 — Reach

Ordered by the weighting given on 2026-08-02.

### 4.1 Organize my stuff

The August asymmetry was stark: **Genos could create work but barely curate
it.** The table is each row against `main` on 2026-11-03.

| A user asks… | Today |
| --- | --- |
| "Make a project for the website rebuild" | ✓ `manage_project` (genos-api #540), with `add_project_tag`, `manage_project_labels`, `manage_project_members` and the join-request answers; `delete_project` in the app only; was ✗ no project tool at all |
| "Create a milestone for Q4" | ✓ `manage_milestone` (MIP-879); was ✗ only inside `create_task_plan` |
| "Set up a sprint" | ✓ `manage_sprint` (genos-api #536); was ✗ read-only |
| "Delete that duplicate task" | ✓ `update_task` with status `Deleted` (it always worked; this table said otherwise); milestones have `delete_milestone` |
| "Put this note in my Recipes folder" | ✓ `manage_note_folder` creates the folder (genos-api #541); moving was already ✓ |
| "Share this note with the design team" | ✓ per person with `manage_note_sharing` (genos-api #543); a team or group is not |
| "Make task A block task B" | ✓ `update_task_dependencies`; was ✗ unless both are being created right now |
| "Set the Customer field to Acme" | ✓ `update_task` takes custom fields and `list_project_tags` lists them (MIP-877, MIP-878); was ✗ invisible to the agent |

All of these exist in the REST API; the tool layer simply never covered them,
and now it does, as a few parameterized `manage_*` tools and not one per row.
**Custom fields were the one that mattered most**: teams that configure them
have told the product what matters to them, and in August the agent could not
read or set a single one.

⚠️ Do not build this as one tool per row — see §7.

### 4.2 Meetings & time

Calendar read _and_ write tools already exist. What is missing is anything that
**connects a meeting to the work around it**, plus, until November, the
most-expected assistant behaviour of all:

- **"Remind me on Friday to follow up with Sam."** Shipped as a to-do with a
  reminder (MIP-884): `create_todo_item` and `update_todo_item` take `remind_at`
  or `remind_in_minutes`, and the reminder reaches the Inbox with a web push.
  (The August text said no reminder model existed; one did, for people.) What
  still does not exist is a **deferred action**: the agent cannot come back later
  and _do_ something (§5.1).
- **Meeting prep**: "what should I know before the 2pm?" — attendees, the tasks
  and threads that mention them, what changed since last time.
- **Meeting follow-up**: "turn my notes from that call into tasks" — half of
  this works today (`create_task_plan` from a note), and nobody knows it does
  (§6.1).
- **Deadline nudges**: "tell me when something I own goes overdue."

Everything except meeting prep and plain reminders depends on **§5**, which is
why §5 outranks this section in §1 despite being a lower tier in this document's
ordering.

### 4.3 Files & images

Deliberately split, because the two halves differ by roughly an order of
magnitude in cost:

**(a) Attach a file to an ask — Tier 1, M.** "Read this PDF and make tasks from
it." "Here's a screenshot of the error." One request, one document, in the
context window. No indexing, no storage design, no retrieval change. This is
the high-delight half. Note it needs no new limit: `upload_max_mb` is already
enforced everywhere a file enters the product (§3.5), so an agent attachment
inherits the tier ceiling by using the same guard.

**(b) Index every attachment in the workspace — Tier 4, L.** That is
[G1 multimodal retrieval](./SPOTLIGHT_FUTURE_ARCHITECTURE.md) — 4–6 weeks, and
the only query class the text index structurally cannot answer. Real, but not
now.

Shipping (a) without (b) is coherent and worth saying out loud: the agent can
read a file you hand it, and cannot yet find one you didn't.

### 4.4 Act in chat — the gap we chose not to close yet

**Decided 2026-11-02 (MIP-885): read only, for now.** The agent and MCP read
chats and threads (`list_my_chats`, `fetch_chat_thread`, `list_channel_members`,
`list_my_mentions`) and there are no chat-write tools; none are planned. The
disagreement below stays on record. This is the answer to it at the moment, and
it can be reopened.

**Recorded disagreement.** This was offered as a theme and not selected. On the
evidence it is the largest single capability gap in the product, and the one
most aligned with decision 1 ("everyone who uses chat apps"):

Against roughly fifteen v3 chat endpoints, **Genos has zero chat-write tools.**
It cannot send a message, reply in a thread, react, pin, flag, mark a channel
read, or @mention anyone. It can _read_ chats and threads and _list_ members,
which is as far as the decision goes. In a
product whose first noun is chat, the assistant is a spectator.

The things users would ask for, in rough order of obviousness:
**"catch me up on `#general`"** (read-heavy, mostly already possible, badly
discoverable), **"reply to Sam that I'll have it by Thursday"**, **"share this
task in the project channel"**, **"mark everything read"**.

This section exists so the next review re-decides on purpose rather than by
omission.

---

## 5. Tier 2 — Initiative: Genos that comes back

**One primitive unlocks this whole tier**, which is why it is #6 in §1.

Today the agent is purely reactive with exactly one exception: `agent_digest`,
a Railway cron that ticks hourly, selects users whose _local_ clock reads 8am,
runs a fixed prompt read-only, and delivers an inbox item plus a push. It is
pro-tier and above, it cannot be customized, and it cannot propose an action.

### 5.1 The missing piece: a deferred-action primitive

A `ScheduledAgentAction` model (owner, trigger, prompt, next-run, last-run
stamp) plus a tick command. **The infrastructure objection is weaker than it
looks**:
[`SPOTLIGHT_FUTURE_ARCHITECTURE.md`](./SPOTLIGHT_FUTURE_ARCHITECTURE.md) G7
notes there is no async/queue infra — true — but `agent_digest` already proves
the entire pattern that matters here: hourly cron, local-hour targeting,
idempotency stamps with DST-safe re-send guards, non-billable surface binding,
and a forced read-only tool set. The cheap version reuses all of it.

That gets you, in one build: **"remind me Friday"**, **"every Monday, summarize
what moved"**, and the substrate for §5.2 and §5.3.

### 5.2 Event triggers

"Tell me when this task gets blocked." "Let me know if the milestone slips."
"Ping me when that PR merges." The events already exist as model state and
activity rows; what's missing is a subscription and a tick that evaluates it.

### 5.3 Digests people actually want

Once §5.1 exists, the fixed 8am digest becomes one preset among many:
user-authored prompts, user-chosen cadence and hour, and — the obvious
extension — **team digests delivered to a channel** rather than personal-only.

### 5.4 The design question this tier forces

**What happens when a scheduled run proposes a write and nobody is watching?**
Writes pause for approval (§9 keeps that), but a cron has no user attached to
approve. Answer it explicitly rather than discovering it in production.

**Recommendation: the run persists as an inbox item with the approval card
attached**, so the proposal waits for the user instead of being silently
dropped. This reuses the digest's existing delivery path and keeps the approval
rule intact — the human still decides, just later.

---

## 6. Tier 3 — Discovery & trust

This is decision 2 cashed in. It has a **prerequisite that is not optional**.

> **Prerequisite: converge the two answer renderers.** `SpotlightContent` and
> `agentQA/AgentQAConversation` are independent implementations of the same
> surface — `agentQA/types.ts` says so in a comment, describing the Spotlight
> migration as a stretch goal that never happened. They have already drifted
> (source-chip truncation exists in one; feedback-thumb labels fall back to
> English in the other). **Every affordance below costs double until this is
> done.** Do it first, or accept paying twice for §6.1–§6.6.

### 6.1 Discovery: the cheapest item in this document

There is **no onboarding, no example prompts, no capability list, and no docs
link on any agent surface.** A new user sees "Ask Genos anything" and a blank
box. The most valuable things Genos does — building a milestone with a task
tree and dependency graph from a chat thread, bulk-reprioritizing thirty tasks
with a written rationale per change — are discoverable only by guessing the
right sentence.

Starter chips on the Genos page hero, ideally drawn from what the user actually
has (their projects, their overdue work). Small, and probably the highest
ratio of user-visible value to effort in the entire roadmap.

**Status (2026-11-03): shipped, then made demo-only (MIP-837), which stands.**
There is no replacement for real users (decision of 2026-11-02).

### 6.2 Entry points where the work already is

**Tasks and milestones: shipped (MIP-890 step 5).** The task preview's and the
milestone preview's "…" menus have "Ask Genos about this task / milestone". It opens
the Genos ask (the Cmd-K overlay, or the Genos page's input when that page is on
screen) with the task as a `#` mention already in the draft; the person types the
question and presses Ask, and nothing is sent before that. The task rides the
ordinary structured-mention path, ACL-checked on the server, so **nothing the model
sees changed**. A milestone is its backing task. The item is offered on pages only,
not inside the link-preview modal (a Joy Modal traps focus, so the overlay opening
above it would not get the keyboard), and not for a task still being created;
offering it inside the modal needs a way to close the host modal first.

**Per-object sessions (step 7, MIP-1057) are on the server behind `AGENT_PARITY_TOOLS`, on by default since 2026-11-15 (the grouped run measured them: 13 of 14 cases, the miss a faulty check):** the ask takes
`task_context: {task_id}` (a milestone is its backing task), the session is bound to the task
(`AgentSession.task_id`, one per person and task, restored by `GET /agent/task-session/`), the block of the task's
facts reaches the model, and a leg resumed after an approve or a reject reads the task again with the asker's
access. A task the asker may not read reads exactly like one that does not exist. The app's side (the menu item
opening the task's own Ask, restoring it on reopen) is the frontend's, in the frontend flip PR that follows the API flip.

Still absent in the app: an **individual chat message** (only the thread _header_ has one) and
**selected text**. **On the server behind `AGENT_PARITY_TOOLS`, on by default since 2026-11-15 (MIP-1058,
step 8; 12 of 12 cases in the grouped run):** a `message` mention the server reads with the chat ACL (the text fenced as workspace
content, in a block of its own), and `selected_text`, client-supplied and so cleaned, capped at
4,000 characters and fenced, never trusted. A message the asker cannot read is dropped exactly as
one that does not exist, and a run that carries a selection is never collected into the shared
"Previous answer" lane. The app's side (an "Ask Genos" item on the message menu and on a text
selection, through the same hand-off as a task) is the frontend's, in the frontend flip PR that
follows the API flip; the grouped run decided the model-visible part (MIP-890 steps 8 and 9). **Calendar events (step 9) are on the server, behind
`AGENT_PARITY_TOOLS`, on by default since 2026-11-15 (12 of 12 cases in the grouped run, after the account hint)** (MIP-1059): the calendar tools take an `account` (any
connected Google account), a `get_calendar_event` tool reads one event, an event is a source
type (a chip, and `[prose](calendar_event:<account_id>:<event_id>)` as its citation), the three
writes have a real approval card, and the server accepts a `calendar_event` mention, so the
"Ask Genos about this event" hand-off rides the same structured-mention path as a task. The app's
side (the chip's label and open path, the card, the calendar's refresh after an approved write and
the menu item) is the frontend's, in the frontend flip PR that follows the API flip.

Tasks were the richest write-tool target in the product and had zero invocation
point. That was the clearest single consequence of the old conversational-only
rule, and decision 2 removed the objection.

### 6.3 Let people do something with an answer

**Save as note and Save as task: shipped (MIP-890 step 6).** Every finished answer,
on all four hosts (the overlay, the Genos page, the thread and note Ask modals),
has "Save as note" and "Save as task" in its action bar. Both are written by the
app from the full stored answer: no model call and no approval card, because the
click is the authorization, so the model sees nothing different. A note goes to
My Notes (top level) with the question as its title; a task goes through the same
dialog as "create a task from a to-do", with the answer as its body. The result
(saved, with an Open link; or what went wrong, with Try again) stays on screen
under the answer. Answers larger than the API accepts from Genos itself (262,144
UTF-8 bytes) are refused with a sentence rather than sent.

Still absent: a **share link**, and saving **part** of an answer. Thread-ask's
"Save as chat note" (the whole conversation) remains a separate action.

### 6.4 Close the loop after a write

**Shipped, calendar events too: they are behind `AGENT_PARITY_TOOLS`, on by default since 2026-11-15 after the grouped run (MIP-1059).**
Every approval-gated write tool either
hands back a clickable chip for what it created or changed, or is listed with
the reason it has none (`NO_CHIP_WRITE_TOOLS`, held to the registry by a test).
The chip is the task, note, milestone, to-do or project the write touched; a
delete chips the container that is still there, never the thing that is gone.
Plans, bulk updates and dependency edits chip every row the tool applied (20, 30
and 30 edges at most) and the row folds the rest into "+N more". What has no chip
and why: gone objects (`delete_note`, `delete_todo_item`, `delete_project`) and folders. The
three calendar writes and `favorite_note` / `delete_sprint` left that list in MIP-1059, behind
`AGENT_PARITY_TOOLS` (on by default since 2026-11-15): a calendar event is a source type now (`calendar_event`), `favorite_note`'s
result names the note's `note_type` and `delete_sprint`'s its `project_id`, so each chips as the
others do (the flag off, the rollback: results as they were, and no chip).
(August's text: after approving a plan that created eight tasks, the user got a
✓ in the progress strip and some prose, with no link to the tasks.)

### 6.5 Make approval feel safe, not heavy

**Shipped (MIP-889): genos-api #570, #571, #572, #757 and #772, genos-frontend #652,
#653 and #964.** Contracts, the per-tool table, how to add a tool and the limits are in
[`AGENT_APPROVAL_EDIT_UNDO.md`](./AGENT_APPROVAL_EDIT_UNDO.md). In short:

- **Edit before approving** shipped for 9 of the 37 write tools: plain values only (text,
  a choice, a date, a reminder, tag names), never an id or a person. The server checks
  the edit before the approval is spent, so a typo is a 422 on a card that still works.
- **Undo** shipped for 5 tools fully and 2 partly (`create_task`, `update_task`,
  `restore_task_body`, `add_comment`, `create_note`, `update_note`,
  `restore_note_version`), for 7 days and only while nothing has changed since. The other
  30 say "Can't be undone" on the card before the person approves. **App only:** a write
  over MCP keeps no pre-image.
- **A reason on reject** shipped on 2026-11-14: "Reject with a reason" beside Reject on the
  card, and the model gets `{"error": "user_rejected", "reason": ...}` and may propose one
  corrected call (`AGENT_REJECT_REASON`, on by default after the MIP-1089 grouped eval).
- **The model is told about an undo** (`AGENT_TELL_MODEL_UNDO`, on by default the same
  day): a replayed result carries `undone_by_user`, and the earlier answer ends with a
  short factual note. An edit is not reported separately (dropped by decision on
  2026-11-13: the write tool's own result echoes what ran).
- **Not built:** undo for bulk updates, plans and everything marked `not_yet` in that
  doc's table.

The text below is August's problem statement, kept as written.

Approve is one-way. There is **no undo, no edit-before-approve, and no reason
field on reject** (so the model can't self-correct). For write-heavy workflows —
exactly the ones decision 1's audience wants — this is the friction that
matters. Edit-before-approve is the most valuable of the three: it converts a
near-miss proposal from a rejection into a success.

### 6.6 Let people see and forget

**Shipped (MIP-891): genos-api #553 and #554 and a genos-frontend "What Genos
remembers" page in Genos settings.** People can now:

- **see** which of their answers are shared with their team (anonymous "Previous
  answer" cards in typeahead; the list carries each answer's audience size);
- **stop sharing**: everything (a preference, on by default), or one answer at a time;
- **erase** a conversation, or all of their conversations in one team, including the
  rows their plan's history window hides. The index documents go with them.

What did **not** ship, on purpose or by consequence: **editing** (a memory here is a
conversation or a derived index document, so deleting the conversation is the edit);
"share this one again" for a single withdrawn answer; an erase across all teams
(account deletion is the whole-account erase); and any view of the rolling summary
(no endpoint returns it). Behaviour, the API contract and the known gaps are in
[`GENOS_MEMORY.md`](./GENOS_MEMORY.md). The text below is August's problem
statement, kept as written.

`agent_memory` is a per-tier capability (`none` / `own` / `team`) sold on the
pricing page with **no UI to view, edit, or clear what Genos remembers**. For a
general audience, "what does it know about me and how do I make it forget" is a
trust question, not a settings question.

(The billing copy was reworded from "What it remembers" to "What it draws on" in
frontend #466 — see §3.5 — so this is now a **missing-feature** item, not a
truthfulness one. The entitlement is real; the way to inspect it is what's
missing.)

Also worth fixing while in there: the settings dialog is titled **"Spotlight
settings"** in a product branded Genos everywhere else the user looks. (Still so
on `main` on 2026-11-03: `src/i18n/locales/en/spotlight.ts`, `title`. The frontend
branch for MIP-891 renames the dialog title and the Settings tab to "Genos"; confirm
that after it merges.)

---

## 7. The constraint nobody sees: the tool-count ceiling

> **Superseded by measurement, 2026-11-02:** see
> [`AGENT_TOOL_SURFACE.md`](./AGENT_TOOL_SURFACE.md). Tool count wasn't hurting
> routing, per-query subsetting is retired, and merging is held behind a prefix
> budget. This section is kept as the reasoning of the time.

**The most important architectural point in this document, and the least
obvious. Read it before scheduling §4.**

Tool declarations are re-sent on **every single turn**. Today's fixed per-turn
overhead is roughly **18k tokens — about 13k of it the 57 tool declarations**
(measured in
[`SPOTLIGHT_QUALITY_ASSESSMENT_2026_07.md`](./SPOTLIGHT_QUALITY_ASSESSMENT_2026_07.md),
F6). Every ask pays it, forever.

So the naive reading of §4 — "add a tool per missing endpoint", which would be
twenty-plus new tools — is actively harmful. It would push per-turn overhead
well past 18k, raise the cost of every request including the ones that don't use
any new tool, and **degrade routing**: more near-identical tool descriptions
make it harder for the model to pick correctly, which shows up as wrong-tool
errors, not as a cost line.

Two levers, and they compose:

1. **Prefer fewer, richer, parameterized tools.** One `manage_note` with an
   action parameter beats create / update / delete / share / favorite as five
   declarations. Applied across §4.1 this turns roughly twenty-five endpoint
   shaped tools into **eight or so well-shaped ones**. It also happens to match
   how a person describes the request.
2. **Make subsetting work.** The machinery already exists — `categories.py`,
   `PERIPHERAL_FAMILIES`, `controller._tool_family`, behind
   `RAG_TOOL_SUBSETTING`. It is **OFF** because it once dropped a tool a pro
   model needed. That is a fixable bug in a built lever, and its value rises
   with every tool added.

**Recommendation: treat "consolidate the tool surface" as a scheduled item
(#19), not as something that happens on its own.** It is the difference between
§4 making Genos more capable and §4 making Genos slower and less accurate.

### 7.1 This ceiling is the in-app prompt's, not MCP's

Worth separating, because the same sentence was read as a reason to withhold
already-built tools from the MCP catalog — and the numbers do not support that.

The cost above is paid by **Genos's own agent**, on every turn, out of one
shared budget it does not control. An MCP client's budget is its own: the
connected agent's operator chose to connect, pays its own context, and can
disable tools client-side. Measured on the published catalog:

| Catalog | Tools | Tool declarations |
| --- | --- | --- |
| MCP at launch | 14 | ~2.5k tokens |
| MCP today (#356) | 27 | ~6.8k tokens |
| Genos's in-app agent | 57 | ~13k tokens |

Publishing the ten remaining **write** tools cost ~3.9k tokens on an MCP
request — plus ~0.4k for the three reads their descriptions refer to — and
nothing at all in the app, because the two prompts are separate. Withholding
them bought no measurable context back from the budget that is actually
constrained; it only meant a connected agent could read a milestone and not
reorder it.

So the lever applies asymmetrically: **consolidate before adding NEW tools to
the registry** (§4, where every tool lands in the in-app prompt), but a
registry write already built and already paid for is close to free to publish.
The remaining 30 unpublished tools are all reads, and those still earn their
way in — see [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §7.

---

## 8. Tier 4 — Bigger bets

Named, not planned. Each already has a technical write-up; this section exists
so they aren't reinvented under new names.

| Bet | Existing item | Why it's Tier 4 |
| --- | --- | --- |
| Index all attachments, images, diffs | G1 multimodal retrieval | 4–6 weeks; the one query class text search structurally cannot answer |
| Structured / generative responses (task cards, charts, editable results) | G5 | Every answer is prose + chips today, even after creating eight tasks |
| ~~Expose the workspace to external agents~~ **SHIPPED** | G4 MCP server | Was the cheapest big surface, and proved to be: the tools + ACL already were an agent API. See [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) |
| Natural language → structured query | G2 semantic layer | Collapses tool sprawl (see §7), but ACL safety is a research problem |
| Time-travel over history | G8 temporal retrieval | "What did this milestone look like in June?" — `TaskActivity` already records it |

All five are in
[`SPOTLIGHT_FUTURE_ARCHITECTURE.md`](./SPOTLIGHT_FUTURE_ARCHITECTURE.md) §7d.

---

## 9. Deliberately left out

Recorded so they don't get re-proposed — the convention borrowed from
[`../operations/PRODUCT_READINESS_PLAN.md`](../operations/PRODUCT_READINESS_PLAN.md) §7.

- **Autonomous writes without approval — _in the app_.** Offered on 2026-08-02
  and explicitly declined. The approval rule is identical on every tier, by
  rule; a "trust this tool" preference would be the first exception. Revisit
  only with a real reason and a real undo (§6.5) already shipped. Undo has since
  shipped for 7 of the 37 write tools (§6.5); deletes and writes that notify people
  have none.

  **The MCP surface is the one exception, and it is deliberate** (genos-api
  #356, [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §3.3).
  Nothing in the MCP layer consults `requires_approval`. The rule above assumes
  a user is present to answer the card; on an MCP connection nobody is, so a
  pause is a hang rather than a safeguard. The authorization moves one step
  earlier instead — to minting a `write`-scoped API key, which is an explicit,
  revocable, per-integration grant the user makes once in Settings → Developer.
  A read-scoped key is the gate for anyone who wants one.

  This is not the declined proposal wearing a different hat. What was declined
  was dropping the card **where there is a user to show it to**; this is a
  surface that has no card to drop. Keep the two apart when either is revisited:
  §6.5's undo (shipped 2026-11-04) changed the in-app answer only. It is **not
  there over MCP**: a tool captures a pre-image only on the in-app approve path
  (`capture_undo`), so an MCP write keeps none. And it does not make
  `delete_calendar_event` recoverable anywhere: that tool is `none` in the undo map,
  as `irreversible_delete` (the calendar deletes the event for good).
- **Multi-agent orchestration.** The docs argue repeatedly for a well-tuned
  single agent over a swarm, citing Anthropic and Cognition. Nothing here needs
  it.
- **More first-party integrations.** `PRODUCT_READINESS_PLAN` §7 has already
  moved on this: the public API shipped, so the argument is no longer "do the
  API first" but **"the API is there, let people use it."**
- **Making the model picker and effort levels more prominent.** They are
  developer-shaped controls. Decision 1 argues for burying them further, not
  surfacing them.
- **Rebuilding retrieval quality.** Several proposed levers (hierarchical
  retrieval, plan-then-execute, cross-encoder rerank alone) were measured to
  move nothing and **closed on measurement**. Don't reopen without a new
  measurement.

---

## 10. The two arguments this roadmap has to answer

Both come from documents in this repo that are worth taking seriously.

### 10.1 "AI features — Genos is _ahead_ here"

[`PRODUCT_READINESS_PLAN.md`](../operations/PRODUCT_READINESS_PLAN.md) §7 lists
AI features under _deliberately left out_: _"Genos is **ahead** here. The gap
list is deliberately all non-AI, because the differentiator isn't what's
stopping adoption."_

**That was right, and it answers a different question.** That document ranks
**adoption blockers** — "if there is no X, most users don't want to use it" —
and by that test AI was never the blocker. This document asks what makes users
_happy_ once they're in, which is a retention question, not an acquisition one.

Where it needs qualifying: **"ahead" is true of answering and not of doing.**
Thirteen write tools against ~214 REST endpoints is not ahead of anything; it is
an assistant that can describe your workspace far better than it can help you
run it. And the audience premise moved on 2026-08-02 (decision 1) — a general
audience wants a doer more than an analyst.

### 10.2 "Measure before you build"

The documented culture, and a good one: several proposals were **closed on
measurement** rather than built. Applied honestly here:

- **Tier 0 needed no evidence.** These were defects. A silently wrong date and a
  stub that returned nothing were not hypotheses — all five shipped 2026-08-13
  without a single measurement being taken.
- **Tier 1 is a judgment call about audience**, not a measurable question — no
  amount of data from thirteen users settles "should the assistant be able to
  make a project."
- **Tiers 2 and 3 are exactly where evidence should decide** — and **there
  isn't any.** The 👍/👎 feedback surface has shipped with **zero production
  data**. Thirteen users, one team, nobody paying, no organic traffic.

The uncomfortable conclusion, which this repo's own cost docs already reach in
almost these words: **getting user evidence is itself the missing work item.**
Ship Tier 0 because it's free, pick one Tier-1 theme because someone has to
choose, and **treat "get ten people using Genos and watch what they ask for" as
a scheduled item** — not as something that will happen on its own.

The single cheapest step toward that: the feedback signal already exists and
collects nothing. Make sure it's actually reaching a dashboard someone reads.

---

## 11. Suggested order

1. ~~**Tier 0, all five** (§3)~~ **✅ SHIPPED 2026-08-13** — api #335/#336/#337,
   frontend #464/#465/#466. #3.3 alone changed how the product reads to a
   non-technical user.
2. ~~**Example prompts on the empty state** (§6.1)~~ **Built, then made
   demo-only (MIP-837); no replacement for now.**
3. **The deferred-action primitive** (§5.1) — **still the keystone, still not
   built (MIP-598).** Reminders for people shipped without it (MIP-884);
   recurring briefs, triggers and deadline nudges still wait on it.
4. **Converge the two renderers** (§6 prerequisite), then **entry points**
   (§6.2, MIP-890): the renderers are converged, and the entry points on tasks and milestones, Save as note / task and the write chips have shipped; calendar, chat messages and selected text (MIP-890 steps 8, 9) are on the server behind `AGENT_PARITY_TOOLS`, on by default since 2026-11-15 after the grouped run, with the app's side in the frontend flip PR; per-object sessions (step 7, MIP-1057) are on the same flag, in the same state. **Close the loop after a write** (§6.4) is done, calendar events included.
5. ~~**Organize my stuff** (§4.1)~~ **✅ Shipped (MIP-877–883, 899)** as
   consolidated `manage_*` tools. The subsetting flag was not fixed but retired
   (MIP-881, §7).
6. **Attach a file to an ask** (§4.3a, MIP-888).
7. ~~**Re-decide "act in chat"** (§4.4)~~ **Re-decided 2026-11-02 (MIP-885):
   read-only for now.**
8. **Skills** (MIP-762), and the rest of the open queue in §1.

Items 1 and 5 shipped. The order of the rest is MIP-578's to keep.

---

## Further reading

- [`SPOTLIGHT_ARCHITECTURE.md`](./SPOTLIGHT_ARCHITECTURE.md) — current state
  (known stale in places: it says "~25 tools"; the number is **87** on
  2026-11-03).
- [`SPOTLIGHT_FUTURE_ARCHITECTURE.md`](./SPOTLIGHT_FUTURE_ARCHITECTURE.md) —
  the technical roadmap (A1–G8) this doc links to for Tier 4.
- [`SPOTLIGHT_AGENT_LIMITATIONS.md`](./SPOTLIGHT_AGENT_LIMITATIONS.md) — the
  honest limits list; §3 here is the subset worth fixing first.
- [`SPOTLIGHT_TEMPORAL_REASONING.md`](./SPOTLIGHT_TEMPORAL_REASONING.md) —
  §3.1 is gap 1 of that document — **shipped (api #335)**; gaps 2 and 3 remain.
- [`../operations/PRODUCT_READINESS_PLAN.md`](../operations/PRODUCT_READINESS_PLAN.md)
  — the adoption-blocker counterpart; §10.1 engages its §7 directly.
- [`../operations/UX_TIER_MODEL_PLAN.md`](../operations/UX_TIER_MODEL_PLAN.md),
  [`../operations/SUBSCRIPTION_TIERS.md`](../operations/SUBSCRIPTION_TIERS.md)
  — the tier ladder behind "free is read-only".

**A note on numbers.** Tool counts and step caps drift across docs (25 / 50 /
57 / 87; `AGENT_MAX_STEPS` 5 / 8 / 10). Verified against code on 2026-11-03:
**87 tools (50 read, 37 write; 82 on MCP)** and **`AGENT_MAX_STEPS = 10`**
(`apis/settings.py`).
