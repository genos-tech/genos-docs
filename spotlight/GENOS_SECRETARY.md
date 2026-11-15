# Genos as each member's secretary

**Status:** the design as it stands after Ken's review on 2026-11-06, and
what is built of it. **Phase 1 is shipped** (the briefing, the
registry for MCP-only tools, and the prompts, genos-api #624; the worklog it also
shipped was removed again, MIP-1170). **Everything else is
planned**, and §3 says which is which.
Board: milestone MIP-1068. History: the plan and its review comments are
[task note 111 on MIP-625](https://genosai.dev/workspace/notes/task/project/1/task/1334/note/111);
this document replaces it as the thing to read.

The product reasoning is in
[`GENOS_CAPABILITY_ROADMAP.md`](GENOS_CAPABILITY_ROADMAP.md); the surface it
is delivered over is [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md).

## 1. What it is

People don't keep tasks, milestones and notes current by hand. The secretary
does it for them, tailored to each person: it follows what the member does,
works out what matters to them, and keeps the picture straight so they don't
have to. It is used from **Claude and ChatGPT as a connector**, and later from
Genos itself, so a member who doesn't use either still gets it ("all you need
is Genos").

What a member gets today, from Claude over an API key:

- **Catch me up.** One call (`get_my_briefing`) returns what *other people*
  did on the member's own tasks, threads and notes since they last asked,
  what waits on them, what they wait on, today's agenda, what the member
  did (read from what is already saved) and three suggestions with reasons.
- **Nothing to type.** Genos never asks the member to report what they did
  or will do. What they want kept they write in a task note, a team note or
  a task comment, and Genos reads those (§2, MIP-1153). The private worklog
  that once existed (MIP-1071) is gone (MIP-1170).
- **A short summary, only if the member says yes (MIP-1622, 2026-11-16).** The
  model may offer, once at a natural end, to keep a short summary of an AI-app
  conversation (never the conversation); the member can also ask for it with
  `save_summary`. The summary is an ordinary **private note** in the member's My Notes
  folder "AI chat summaries": **not a worklog**, no table, nothing new for Genos to
  read or ask. See `operations/MCP_SERVER.md` §3.21.
- **Commands** (`catch_me_up`, `plan_my_day`, `save_summary`) that run those in a fixed,
  short shape. genos-api #624, merged; `save_summary` is MIP-1622.

The principle behind every choice below, from Ken: **the member should not
have to read or type much, or manage tasks.** And since 2026-11-07
(MIP-1153): **Genos never expects input from the member.** What is not
written down is not known, and that is fine.

## 2. Decisions, and why

These are settled. The reasons matter more than the rules: they are what to
check a new idea against.

| Decision | Why |
| --- | --- |
| **What Genos records about a member is visible only to that member.** Never in a team dashboard, a manager view or another person's answer. | A record of what someone did is the one thing that turns a helper into surveillance. The ledger will follow this. |
| **Genos never expects input from the member (Ken, 2026-11-07, MIP-1153, MIP-1170).** Whatever a member wants to keep, they write in a task note, a team note or a task comment, and Genos reads those; what is not written is not known. So the private worklog (MIP-1071) is **gone**: first every offer of it was removed (the server's `instructions`, the `plan_my_day` prompt, the briefing's `worklog` section and `waiting_on_others.worklog_waiting`), then, with no decommission period, the four tools, the two tables, and their parts of account deletion and the data export. Production held no entry, so nothing was copied. | A member who has to report to their assistant has taken on a chore, and an assistant that leans on that report fails the member who skips it. The work itself is already in tasks, notes and comments. |
| **Genos notes which items a member's AI app opened or changed over MCP: opt-out, on by default (Ken, 2026-11-07, MIP-1143, first slice of MIP-1082).** One table, `MemberEvent` (`origin_memberevent`): item type and id, read or write, when, the app's name. References only, never text. Visible only to the member, kept 180 days, purged with the account, batched to one row per item, kind and app per ten minutes. The member can turn it off in Settings > Genos > What Genos remembers > "What Genos notes about your work"; off stops it and deletes everything noted, on again starts fresh. **Scope: only what is saved nowhere else.** What the member does in Genos itself stays in task history, comments, messages, note versions and to-dos, which the briefing reads live, and is never copied here. **Extended 2026-11-08 (MIP-1085):** the same table and the same switch also hold the few changes the member makes that nothing saves: collaborators added or removed, dependencies added or removed, to-dos edited or deleted, notes shared or unshared (ids only, never a title; none of it in `TaskActivity`, so `get_task_history` is unchanged). | Most members use Genos through Claude or ChatGPT and tell it nothing, and a read over MCP left no trace, so the secretary could not see what they work on. Because it is about the person, it is theirs to see, to stop and to wipe. |
| **A short summary of an AI conversation is kept only when the member says yes, and it is an ordinary private note (Ken, 2026-11-15 and 16, MIP-1622).** The model offers once at a natural end (never every turn); the member can also run `save_summary`. It goes into a My Notes folder "AI chat summaries" that the server finds or makes. A second save of the same conversation by the same author within 12 hours replaces the first. Never the conversation, never calendar contents. | Ken wanted a short summary, not a transcript and not on every turn. The worklog stays gone (the 2026-11-07 decision): a note needs no table, no migration and no new rule for export, deletion or search, and the member can read, edit, move and delete it like any note. |
| **No time tracking, and no "effort" metric.** | Time in an app says little (an hour with a note open may be an hour spent elsewhere) and a task's own effort field is rarely right. |
| **What matters comes from the amount and kind of activity, from everyone, read as lines in time order.** Priority, due date and status are weak hints. | Those fields go stale. A non-urgent task that gets five comments (replies included), a note and some chat in a day is probably important, whatever it says. One metric is never enough, so it must be tunable by the member. |
| **Genos learns what a member does, has done and will do, over weeks.** An about-me or a role is optional. | Most people never fill those in. The signal is the work. |
| **A summary of the day and the week is saved per member** and used the next day. | So tomorrow's answer is more personal. Planned (MIP-680). |
| **Calendar events are never stored.** | A hard rule. Read live from Google each time. A stored summary may say "4 meetings", never a title, time or attendee. |
| **Chat stays read-only for Genos.** As an opt-in, it may *draft* a reply that the member sends. | A Genos that replies by itself is dangerous. A draft is fine. Planned (MIP-1092). |
| **Thin slice first, OAuth in parallel.** | The slice over today's API keys shows which signals matter before the ledger records any. |
| **One OAuth connection per person**, covering the teams they choose at consent, with a default team. The authorization server is **built in Django**, no vendor. | Someone in two departments shouldn't need two connectors (claude.ai reportedly refuses a second connector at the same URL). The accounts, teams and consent screen are ours anyway. **Built** (MIP-1077 to MIP-1079, [`../operations/MCP_OAUTH.md`](../operations/MCP_OAUTH.md)). |
| **Nothing is changed without a yes.** The prompts (and the server's instructions) tell the model to propose and wait (#624). | Over MCP there is no approval card, so the model is told to ask. |

Defaults still open for Ken to overrule: MCP is Core and above (Ken, 2026-11-07, MIP-1138; it was Pro and above); raw
events are kept 180 days and rollups a year; testing the connection in
ChatGPT's developer mode. A *published* daily update that subscribers can
read (MIP-1093) is undecided, and if built must be something the member
publishes, never the record itself.

## 3. What exists, and what does not

State on 2026-11-06.

| Phase | What | State |
| --- | --- | --- |
| 1 | MCP-only tool registry (MIP-1070) | **Shipped**, genos-api #619 |
| 1 | The worklog: store and four tools (MIP-1071) | Shipped (#620), then **removed 2026-11-07** (MIP-1153 stopped offering it, MIP-1170 deleted tools and tables). Not coming back |
| 1 | `get_my_briefing` (MIP-1072) | **Shipped**, #622 |
| 1 | Prompts `catch_me_up`, `plan_my_day` (MIP-1073) | Built, #624 merged |
| 1 | Comments of a note in `get_note` (MIP-1064) | Shipped, #618 and genos-collab #27, #28 |
| 1 | A week of using it on real work (MIP-1074) | Not started. Decides what Phase 3 records |
| 1 | Developers page, this doc (MIP-1096, MIP-1097) | In progress |
| 2 | Connect from claude.ai and ChatGPT: a probe of what clients send (MIP-1076), the OAuth 2.1 server in Django (MIP-1077), one credential layer for keys and tokens (MIP-1078), consent page and Connected apps (MIP-1079), real-client checks (MIP-1080) | **Built** (updated 2026-11-15; this row said "not built" on 2026-11-06): the server, the credential layer (`McpOAuthAuthentication`: the MCP endpoint takes an OAuth token as well as an API key), the consent page and Connected apps, all behind `MCP_OAUTH_ENABLED` (off unless set; [`../operations/MCP_OAUTH.md`](../operations/MCP_OAUTH.md)). Verified live: claude.ai against production on 2026-11-07. Not verified against the real server: ChatGPT (probe only; MIP-1116 waits for the listing), Claude on mobile ([`../operations/MCP_OAUTH_CLIENTS.md`](../operations/MCP_OAUTH_CLIENTS.md)). Members connect from Settings > Developer > Connected apps (genos-frontend #960) and the Developers page (#961) |
| 3 | First slice, shipped: markers of what a member's AI app opened or changed over MCP (MIP-1143, `MemberEvent`, §5, §7) | **Built.** It holds only what no other table does |
| 3 | Lines: one item's events from every source in time order, joined across parent, milestone, dependencies and people, **computed on read** from the existing tables plus `MemberEvent` (MIP-1083, `get_item_line`, §6.1) | **Built** (genos-api #659) |
| 3 | Daily and weekly rollups per item (`MemberItemDay`, counts by kind per member, task and day, rising or cooling) and seen markers (a time only, derived from the AI-app markers), MIP-1084, §5, MCP_SERVER.md §3.13 | **Built** (genos-api, migration `0233`). No web-app seen marker: needs a frontend request, Ken to decide |
| 3 | The events nobody records today (collaborator and dependency changes, to-do edits, note sharing, MIP-1085, into `MemberEvent`). The derived copy of the saved history (MIP-1082) is **held**: lines read it live | **Built** (genos-api #658) |
| 3 | The ledger: a per-member record derived from existing tables, events linked into lines, daily and weekly rollups, seen markers, events nobody records today (MIP-1081 to MIP-1085) | **Built** except the held copy of saved history: the events nobody records today (MIP-1085, `MemberEvent`), lines (MIP-1083) and the per-day table with seen markers (MIP-1084) are in. The briefing computes its sections live, stores one stamp, and reads the per-day table for `activity` |
| 4 | What matters to you, learned over time: a small explainable score from the per-day activity, tunable, with "not important" that sticks and suggestions where activity and the fields disagree (MIP-1087, MCP_SERVER.md §3.14) | **Built** (genos-api, migration `0235`), three MCP-only tools and the briefing's top three |
| 4 | "What Genos remembers" to see, correct, pause and delete (MIP-1088, MCP_SERVER.md §3.15) | **API built** (genos-api: REST under `/api/v2/user/memory/` and the MCP tools `get_my_memory` and `forget_my_memory`, no migration). The Settings page is not built |
| 4 | Saved summaries (MIP-680) | Not built |
| 5 | The in-app secretary: quick capture, chat drafts, the December eval (MIP-1089 to MIP-1092) | Not built. Waits for December |
| Rhythm | A scheduler (MIP-598), Routines (MIP-1067), scheduled routines (MIP-1065), Inbox check-ins (MIP-1066, superseded by the member scheduler, §9) | Scheduler built (MIP-1147); the rest are drafts, §9 |

## 4. Architecture: one brain, two mouths

The member's data, understanding and rules are built **once, in genos-api**,
and served two ways:

1. **Over MCP to Claude and ChatGPT.** Their model does the reasoning, so
   Genos pays nothing for it, and nothing about the in-app prompt changes, so
   no eval is needed. This is what exists, reached today with an API key.
2. **In-app Genos.** The in-app model would see the same understanding. That
   changes what it sees, so it goes through the December eval (§8).

### 4.1 MCP-only tools live in their own registry

A tool the in-app agent must never see is registered with
`Tool(mcp_only=True)` through `register_tool`, which files it in
`MCP_ONLY_REGISTRY` (`origin/search_engine/agent/tools/base.py`,
`__init__.py`) instead of `REGISTRY`. MCP finds a tool through
`get_mcp_tool`, which looks in both.

**Why a second registry and not a flag on shared entries.** The in-app agent
reads `REGISTRY` in two ways, and both must stay blind to these tools:

- to **build** what the model sees: the tool declarations, the
  registry-generated cheatsheet and tool directory (and the tool *count* it
  states), the agency and reach tiers;
- to **run** what the model asks for: the controller looks a call up with
  `REGISTRY.get(call.name)`, by the name the model *sent*, not by what was
  declared. A tool that is merely undeclared but still in `REGISTRY` would
  run if a model named it.

A tool that isn't in `REGISTRY` can do neither, however a future reader is
written. A flag would need every current and future reader to filter.
`register_tool` also refuses a name taken in either registry.

The code is under `origin/views/public/mcp/secretary/`, one tool per module,
deliberately **outside** `origin/search_engine/`: that tree triggers the
billed `agent-evals` run,
and these tools change nothing the in-app model sees. The billed run is
explained in [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §6.2
and how to add a tool in its §8.

## 5. The data that exists

All in genos-api, migration `0222_briefing_state`. (The worklog tables of
MIP-1071, `WorklogEntry` and `WorklogItem`, were created by `0220_worklog` and
dropped by `0229_delete_worklog`, MIP-1170; they are not described here any
more.)

**`MemberBriefingState`** (`origin/models/common/briefing_models.py`): per
`(user, team)`, unique, `last_briefing_at` and `previous_briefing_at`. Not
workspace content, so it is purged with the account but not exported.

**`MemberEvent`** (`origin/models/common/member_event_models.py`, migrations `0231_member_events` and `0232_member_event_activity`, MIP-1143, MIP-1085): per `(user, team)` one row per item, kind, other end, app and ten-minute bucket: `object_type`, `object_id`, `source` (`mcp` for the AI-app markers; `app`, `agent`, `api_key`, ... for the member's own changes), `client` (the app's short name or `api_key`; empty for the member's own changes), `other_id`, `ts`, `count`. `kind` is `read` or `write` (what the AI app opened or changed) or one of eight activity kinds (`collaborator_add`, `collaborator_remove`, `dependency_add`, `dependency_remove`, `todo_edit`, `todo_delete`, `note_share`, `note_unshare`: the changes nothing else saves; `other_id` is the person, or for a dependency the blocking task, on the blocked task's row). References only. Read by the briefing's `looked_at` and the "What you did" report, always filtered to the member; purged with the account and when the member turns the notice off; exported with the account (`mcp_use` for the AI-app markers, `activity` for the member's own changes). The switch is `CustomUser.member_events_enabled`. Details: [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §3.11.

**Decision, 2026-11-08 (MIP-1082, MIP-1083): no copy of saved history.** The ledger
is no longer a second table filled by a job from task history, comments, messages
and note versions. `MemberEvent` holds only what nothing else saves (what the
member's AI app read or changed, and the few events nobody records today:
collaborator and dependency changes, to-do edits, note sharing, MIP-1085), and
**lines** (§6.1) are computed on read from the source tables plus `MemberEvent`.
Reason: everything a copy would hold is already saved, a read-time line costs a
constant number of queries, and a copy would add storage, a sync job
and a backfill that has to match the live job. A stored table is justified for
the **rollups** (MIP-1084), and for a line rule that turns out too slow (see
§6.1). There is deliberately **no** profile table that a member must fill in.
**Built, MIP-1084 (the stored table the decision above allowed).** `MemberItemDay`
(`origin/models/common/item_activity_models.py`, migration `0233_member_item_days`): per
member, team, task and local day, five counts (`mine`, `others`, `notes`, `chat`, `prs`)
made from the source tables and the member's own `MemberEvent` rows by the **same rules as a
line**, so a rebuild reproduces it. Counts only: no text, no title, no duration, and the
member's AI-app reads are not counted at all (counting them per bucket would add up to time
spent, which Ken ruled out). Why store it at all: the raw ledger is kept 180 days and this is
kept a year, and the briefing reads a week of it without re-reading every source. Weekly
totals and rising or cooling are computed on read, never stored. Written lazily by the
briefing (the closed days since the last fill, at most seven; no cron), rebuilt by
`rebuild_item_activity`; deleted when the member turns the notice off, with the account, and
shown in their export. **Seen markers** are derived, no table: the latest AI-app read or write
of the task, one time. Details: [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §3.13.
**Not built, Ken's call:** a "seen" time for the web app needs one request when a task
opens; without it a member who works only in the app has none. There is deliberately **no**
profile table that a member must fill in.

## 6. How the briefing works

`origin/services/briefing.py`; the tool is
`origin/views/public/mcp/secretary/get_my_briefing.py`.

**Sections:** `changed_for_me` (with `chat_answers`), `waiting_on_me`, `waiting_on_others`
(with `delegated`), `agenda`, `stale_mine`, `what_you_did`, `suggested_next`. The
`catch_me_up` and `plan_my_day` prompts name both new keys.

**Access.** Where an existing tool already answers a part (mentions, the
inbox, blockers, to-dos, the calendar), the briefing **calls that tool**
(`LIST_MY_MENTIONS`, `LIST_MY_INBOX`, `GET_MY_BLOCKERS`, `LIST_TODAY_TODOS`,
`LIST_UNCOMPLETED_TODOS`, `LIST_CALENDAR_EVENTS`), so there is one access
rule and it cannot drift. The part that is new, what others changed on the
member's things, reads only what the member may open: tasks through
`LabelAccess` (collaborating on a task does not open its project), chat
through `readable_chats_qs` (live membership), notes if they own them, plus the
task notes of tasks they hold (assignee, reporter, collaborator) when the note
rule lets them open the note. A task comment is one item event: the project-chat
mirror of a comment is skipped. The person who started the chat thread a task was
made from hears that task's status changes (the close above all) when they can open
the task, and only those: they hold no role on it, so the work stays with the people
who do (MIP-1283; a requester who cannot open the task is not reached by the
briefing).
People are named once, at the end, through the rule `get_team_members`
applies; someone the member may not see is "someone".

**Lines, not dots.** Events are grouped *by item* and read in time order, so a
comment, a reply, a status change and a merged PR on one task are one story.
Items are ranked by heat, a sum of weights per event (`HEAT` in the module):
a comment or reply 3, being assigned the task 5, a status, due-date,
assignee, PR or note change 2, anything else 1. The busiest 5 items tell
their story in up to 6 events, the next up to 10 in 2, and 15 items at most
are shown, with `total` and `events_total` saying how much was left out. A
repeat of the same event type counts again; this is a first version to tune
from use (MIP-1074).

**Suggestions** are ranked by what is going on, not by the fields: overdue
30 plus up to 10 for the days, due today 25, due tomorrow 8, activity from
others up to 40 (heat times 4), "Blocked" minus 10, and the priority only as
a hint (Critical 6, High 4, Normal 2) **on something that already scores for
another reason**. A task with nothing going on and a high priority is not
suggested. Every reason shown is a signal that fired, so the member can
disagree with it.

**"Since my last briefing" never comes back empty.** `window` is `since_last`
(the default), `today` or `week`; `since` looks back to a time (up to 31
days) and `project_id` limits it to one project's tasks. For `since_last`:

- the first call looks back 24 hours;
- a call within **2 hours** of the last one repeats its window
  (`previous_briefing_at` to now) and moves nothing, so a retry or a second
  ask in the same conversation sees the same changes;
- otherwise the window starts at `last_briefing_at` and the stamp moves, only
  after the briefing is built, so a call that fails doesn't use up the
  window; a concurrent call that already moved it isn't overwritten;
- `today`, `week` and `since` never move the stamp.

Rows with no actor (automation, imports) are not news: "created it" with no
actor is dropped, a GitHub event reads "GitHub" and other actor-less changes
"system". The whole answer is shaped to about 8k tokens, a test pins it under
32,000 characters for a deliberately heavy workspace, and comment and reply
text is its own `text` field because MCP only unwraps a value that is wholly
a fence.

### 6.1 Lines (MIP-1083)

`origin/services/item_lines.py`; the tool is `get_item_line`
(`origin/views/public/mcp/secretary/get_item_line.py`, MCP only, read only). A **line** is
one task's events from every source in time order; `related` joins it to the lines of the
parent task, the milestone and its other work, and the dependency neighbours, and `people`
names who is on the line. Full reference, with every linking rule:
[`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §3.12.

**How an event gets onto an item.** Only through ids Genos already has: the task id, a task
note's task, the task linked to a chat thread, a `#` task chip (by `taskId`) in a message,
comment or note version, a merged PR delivery, and the member's own AI-app marker by item
id. `@` mentions say who an event involved; they do not attach it to an item. **An event
that cannot be linked stays unattached**: it is counted (`unattached`, the member's own
events only) and never guessed. A `#` chip with only a display id is not followed, because
display ids are renumbered when a task moves project; a to-do's title is plain text and has
no id.

**Access, the part that matters.** Another person's events are shown only when the member can
open both the item and the event's own container now (`LabelAccess`, `readable_chats_qs`, the
note rule, the task a referencing comment sits on); a neighbour the member cannot open is
left out and never counted, and a milestone's work is a neighbour only when the milestone
itself opens (the `get_milestone_summary` rule), so no number gives away what they cannot
see. Other members' `MemberEvent` rows are never read.

**Cost.** One query per source for the whole set (a line plus its related lines): 25 queries
for a lone line, 30 with related lines, the same for 5 events on 1 item as for 50 events on
11 items. The one rule to watch at scale is the `#` chip scan (a JSON path over the window's
messages, comments and note versions, no index): if it is ever slow, that rule, and only
that rule, is where a stored reference table would pay off.

### 6.2 Timelines (MIP-1281)

`origin/services/timeline.py`; the tool is `get_timeline`
(`origin/views/public/mcp/secretary/get_timeline.py`, MCP only, read only). Where a line (§6.1)
is one task with its neighbours, a **timeline** is the plain ordered history of any **anchor**: a
task, a chat thread or a window of a chat (note, milestone and project follow). One contract for
all of them: oldest first, UTC seconds, one event shape, keyset paging with a signed one-hour
cursor, a hard budget (24,000 characters, `limit` shrinks to fit), `kinds` and `omitted`.
`origin` and `links` point to the other anchors and are shown only when the member can open both
ends. Full reference:
[`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §3.19.

**Why it exists.** A task is usually made from a conversation, and that conversation is not on the
task: the thread root is already its origin, and what was said before it in the same chat is one
`lead_in` away. A client who asked for the work may be only in the chat; the **audience rule**
lets the thread tell her that the task was made and that it moved to Closed, with no title, no
person and nothing else, unless she may open the task.

**Cost.** One keyset read per source for a page, the same number of queries for 5 events as for
450; no table, no migration, nothing stored. `get_item_line` is unchanged.

## 7. Privacy rules

| Rule | Reason |
| --- | --- |
| The briefing shows other people's activity only on items the member can open, and names only people they may see. | The same visibility as the rest of Genos. |
| Calendar events are read live and never stored. | Ken's rule; the briefing itself is not stored either. |
| The briefing stamp is erased with the account. | Erasure. |
| The markers of what a member's AI app opened (`MemberEvent`) hold references and never text, are read only for that member, are kept 180 days, are off at one switch that also deletes them, and are erased with the account. They never copy what the member did in Genos itself. | A record of what someone did is theirs. Anything already saved elsewhere is read live from there. |
| The per-day table (`MemberItemDay`) holds counts only, is read only for that member and only for tasks they can open now, is kept 365 days, is off at the same switch (which deletes it), is erased with the account and is in their export. A seen time is one time, never a duration, and AI-app reads are not counted. | A count of someone's activity is theirs. Nothing here may add up to time spent. |
| What a member marked or tuned for importance (`MemberImportanceMark`, `MemberImportanceTuning`) is a task id and a word per signal, read only for that member, kept until they clear it, is deleted at the same switch and with the account, and is in their export. The score itself is never stored, uses no time or effort, and shows other people only as a count. | Their own corrections are theirs; a score that is not stored cannot go stale or be read by anyone else. |
| A line (`get_item_line`) shows another person's events only on items the member can open now, and only from containers they can open; counts and neighbours the member cannot open are left out, never counted. It reads the member's own markers only. | The same visibility as the rest of Genos; a number is a leak too. |
| A timeline (`get_timeline`) opens its anchor first and answers a thing that is missing, in another team, not the member's to open or malformed with the **same sentence**, never echoing what was sent; every count is over what the member may open; a member of a chat who cannot open its task is told only that it was created and its status, never a title or a person; a note is told only by `get_note`'s rule; only the member's own markers, and only on a task. | The same visibility as the rest of Genos; no existence oracle; a number is a leak too. |
| A member can see what is stored about them (counts and dates), correct it, and delete the ledger, the per-day table, their marks and tuning, or all of it, in every team, from Settings or from Claude (`forget_my_memory`, behind the destructive opt-in). A delete leaves the workspace, the recording switch and other members alone, and is not undone by the next briefing. Turning recording off is the one "pause", and it deletes all of this. | "Delete" has to be a real purge the member can check: the page shows the counts before and after. |
| Anything a person wrote in a task, comment, note or message is data, and tool results say so. | Prompt injection: text read by the agent has the authority of the key that read it. |
| Prompt arguments are flattened and quoted, and prompts read nothing from the workspace (#624). | The member's typed words must not become an instruction. |

## 8. The December eval gate

Anything that changes what the **in-app** model sees (its prompt, its tool
list or what a tool returns to it) waits for the December eval, which is
quoted before it runs. Phase 1 changes none of that, by construction (§4.1).

Held back today: the comment threads in `get_note` are MCP only, through
`mcp_only_args` and `augment` on the catalog entry
(`origin/views/public/mcp/tools.py`), so the registry tool the in-app agent
shares is untouched.

Planned items that would reach the in-app model, and how each is to be held
back until then:

- the secretary tools and a learned-profile block in the in-app agent
  (Phase 5);
- the team in `get_current_user`: add it on MCP only;
- the client's name in `get_task_history` (a new kind of `via`): store it,
  but show the in-app tool `api_key`;
- new task-history rows for collaborator and dependency changes: capture them
  in the ledger only, never in `TaskActivity` (done, MIP-1085).

## 9. Drafts, not decisions

Ken asked for these on 2026-11-06 and will reconsider each when he starts it.

- **Routines** (MIP-1067). A member saves a named instruction and runs it
  from a page, Spotlight or MCP: "Friday update: summarize my week from what
  I did and post it to my project note". Not called a "skill", which is a
  Claude word. The playbook of rules in the original plan becomes the first
  templates.
- **Scheduled routines** (MIP-1065). "Run it at 10:00 on weekdays", on the
  scheduler of MIP-598. Writes never run unattended: a run that wants to
  change something waits in the Inbox for approval. The digest is no longer
  the model for this (Ken finds it not useful).
- **Inbox check-ins** (MIP-1066). *Superseded, not pending.* The idea was
  that Genos talks to the member through the Inbox about their day, with items
  that wait for an answer. Ken's decision of 2026-11-07 (§2) is that Genos never
  expects input, so that shape is dropped. What replaces it is the **member
  scheduler** (MIP-1147, [`../operations/SCHEDULER.md`](../operations/SCHEDULER.md); MCP tools in
  [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §3.10): the
  member sets when a job runs, and its report arrives in the Inbox, generated
  from data Genos already has. MIP-1066 is closed.

## 10. Traps found building Phase 1

- A **second registry, not a flag**, because the dispatcher looks tools up by
  the name the model sent (§4.1).
- Adding the first MCP-only tool failed ten existing contract tests that
  looked each published tool up in `REGISTRY`; they now use `get_mcp_tool`
  ([`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §8).
- Comment text inside a longer string kept its fence tags over MCP: give it
  its own field.
- Two PRs each added a migration numbered `0220`; merged one after the other
  they stopped the API deploying. Check the number against `main` and open
  PRs, and prefer a merge migration to renaming ([`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §6.3).
