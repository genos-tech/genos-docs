# Genos as each member's secretary

**Status:** the design as it stands after Ken's review on 2026-11-06, and
what is built of it. **Phase 1 is shipped** (the worklog, the briefing, the
registry for MCP-only tools, and the prompts, genos-api #624). **Everything else is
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
  (`capture_worklog` and its three siblings) is no longer offered as an
  input.
- **Commands** (`catch_me_up`, `plan_my_day`) that run those in a fixed,
  short shape. genos-api #624, merged.

The principle behind every choice below, from Ken: **the member should not
have to read or type much, or manage tasks.** And since 2026-11-07
(MIP-1153): **Genos never expects input from the member.** What is not
written down is not known, and that is fine.

## 2. Decisions, and why

These are settled. The reasons matter more than the rules: they are what to
check a new idea against.

| Decision | Why |
| --- | --- |
| **What Genos records about a member is visible only to that member.** Never in a team dashboard, a manager view or another person's answer. | A record of what someone did is the one thing that turns a helper into surveillance. The worklog already follows this; the ledger will. |
| **Genos never expects input from the member (Ken, 2026-11-07, MIP-1153).** Whatever a member wants to keep, they write in a task note, a team note or a task comment, and Genos reads those; what is not written is not known. So the private worklog is **no longer an input**: the server's `instructions`, the `plan_my_day` prompt and the descriptions of the four worklog tools no longer tell the model to offer to save anything, the briefing has no `worklog` section and no `waiting_on_others.worklog_waiting`, and Genos does not write into it either. The tools and the tables stay for now, so an entry a member already saved can still be read and deleted (production holds none); removing them is a later, separate change. | A member who has to report to their assistant has taken on a chore, and an assistant that leans on that report fails the member who skips it. The work itself is already in tasks, notes and comments. |
| **No time tracking, and no "effort" metric.** | Time in an app says little (an hour with a note open may be an hour spent elsewhere) and a task's own effort field is rarely right. |
| **What matters comes from the amount and kind of activity, from everyone, read as lines in time order.** Priority, due date and status are weak hints. | Those fields go stale. A non-urgent task that gets five comments (replies included), a note and some chat in a day is probably important, whatever it says. One metric is never enough, so it must be tunable by the member. |
| **Genos learns what a member does, has done and will do, over weeks.** An about-me or a role is optional. | Most people never fill those in. The signal is the work. |
| **A summary of the day and the week is saved per member** and used the next day. | So tomorrow's answer is more personal. Planned (MIP-680). |
| **Calendar events are never stored.** | A hard rule. Read live from Google each time. A stored summary may say "4 meetings", never a title, time or attendee. |
| **Chat stays read-only for Genos.** As an opt-in, it may *draft* a reply that the member sends. | A Genos that replies by itself is dangerous. A draft is fine. Planned (MIP-1092). |
| **Thin slice first, OAuth in parallel.** | The slice over today's API keys shows which signals matter before the ledger records any. |
| **One OAuth connection per person**, covering the teams they choose at consent, with a default team. The authorization server is **built in Django**, no vendor. | Someone in two departments shouldn't need two connectors (claude.ai reportedly refuses a second connector at the same URL). The accounts, teams and consent screen are ours anyway. Planned (MIP-1075). |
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
| 1 | The worklog: store and four tools (MIP-1071) | **Shipped**, #620. **Retired as an input 2026-11-07 (MIP-1153):** no offer, no briefing section; tools and tables remain until a later removal |
| 1 | `get_my_briefing` (MIP-1072) | **Shipped**, #622 |
| 1 | Prompts `catch_me_up`, `plan_my_day` (MIP-1073) | Built, #624 merged |
| 1 | Comments of a note in `get_note` (MIP-1064) | Shipped, #618 and genos-collab #27, #28 |
| 1 | A week of using it on real work (MIP-1074) | Not started. Decides what Phase 3 records |
| 1 | Developers page, this doc (MIP-1096, MIP-1097) | In progress |
| 2 | Connect from claude.ai and ChatGPT: a probe of what clients send (MIP-1076), the OAuth 2.1 server in Django (MIP-1077), one credential layer for keys and tokens (MIP-1078), consent page and Connected apps (MIP-1079), real-client checks (MIP-1080) | **Not built.** There is no OAuth anywhere; the MCP endpoint takes an API key only |
| 3 | The ledger: a per-member record derived from existing tables, events linked into lines, daily and weekly rollups, seen markers, events nobody records today (MIP-1081 to MIP-1085) | **Not built.** The briefing computes everything live, and stores one stamp |
| 4 | What matters to you, learned over time (MIP-1087), saved summaries (MIP-680), "What Genos remembers" to see, correct, pause and delete (MIP-1088) | Not built |
| 5 | The in-app secretary: quick capture, chat drafts, the December eval (MIP-1089 to MIP-1092) | Not built. Waits for December |
| Rhythm | A scheduler (MIP-598), Routines (MIP-1067), scheduled routines (MIP-1065), Inbox check-ins (MIP-1066) | Not built. Drafts, §9 |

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

All in genos-api, migrations `0220_worklog` and `0222_briefing_state`
(`0221_merge_…` joins `0220_worklog` to a task-recents migration that was
also numbered `0220`).

**The worklog tables are retired as an input (MIP-1153).** Nothing offers
them, the briefing does not read them and Genos does not write to them; they
stay only so what a member already saved can still be read and deleted, and
production holds no entry. They are described here until they are removed.

**`WorklogEntry`** (`origin/models/common/worklog_models.py`): what the
member jotted, kept exactly as written. Fields: `team`, `author`, `raw_text`,
`occurred_at` (when it happened, not when it was jotted), `source` (`app`,
`mcp` or `agent`), `client_name` (blank until a connection names itself).
Index on `(author, team, -occurred_at)`.

**`WorklogItem`**: one thing pulled out of an entry. `kind` (`done`, `next`,
`waiting`, `decision`, `note`), `summary` (up to 280 characters),
`evidence_text` and `evidence_matched` (whether those words really are in the
entry), `review_state` (`suggested`, `accepted`, `rejected`), `status`
(`open`, `resolved`) with `resolved_at`, `due_hint` and `person_hint` (the
member's words, not parsed), `refs` (`[{type, id, display}]` for the task,
milestone, note or project it is about) and `position`. `team` and `author`
are repeated from the entry so "my open waiting items" is one indexed query
and so no item can be reached without the owner being checked. Index on
`(author, team, status, kind)`.

**`MemberBriefingState`** (`origin/models/common/briefing_models.py`): per
`(user, team)`, unique, `last_briefing_at` and `previous_briefing_at`. Not
workspace content, so it is purged with the account but not exported.

Limits (constants in `origin/services/worklog.py`): a note up to 4,000
characters; at most 20 items per entry and 5 links per item; an entry can be
dated back a year and never into the future; the same text twice within 2
minutes saves once; 200 entries in 24 hours per member and team.

**Planned, names provisional.** A ledger of events (who, what, which item,
when, by what route), derived from the tables that already hold activity
(task history, comments, messages, note versions, to-dos) plus the few
things nobody records today (collaborator and dependency changes, to-do
edits, who shared a note). It stores references, never message or note text.
It is filled by an incremental job, backfilled only when a member turns it
on, and carries per-item seen markers (a time, never a duration). Rollups per
member, item and day sit on top. There is deliberately **no** profile table
that a member must fill in.

## 6. How the briefing works

`origin/services/briefing.py`; the tool is
`origin/views/public/mcp/secretary/get_my_briefing.py`.

**Sections:** `changed_for_me`, `waiting_on_me`, `waiting_on_others`,
`agenda`, `stale_mine`, `what_you_did`, `suggested_next`. (There was a
`worklog` section, and a `worklog_waiting` list inside `waiting_on_others`;
both were removed by MIP-1153, since Genos no longer expects the member to
write a worklog.)

**Access.** Where an existing tool already answers a part (mentions, the
inbox, blockers, to-dos, the calendar), the briefing **calls that tool**
(`LIST_MY_MENTIONS`, `LIST_MY_INBOX`, `GET_MY_BLOCKERS`, `LIST_TODAY_TODOS`,
`LIST_UNCOMPLETED_TODOS`, `LIST_CALENDAR_EVENTS`), so there is one access
rule and it cannot drift. The part that is new, what others changed on the
member's things, reads only what the member may open: tasks through
`LabelAccess` (collaborating on a task does not open its project), chat
through `readable_chats_qs` (live membership), notes only if they own them.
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

## 7. Privacy rules

| Rule | Reason |
| --- | --- |
| Every worklog query is by **author and team**; there is no other path to a row. | No teammate, admin or team owner can reach it. |
| A row that isn't yours reads **"not found"**, the same words as one that doesn't exist. | An id can't be used to learn whether someone else wrote something. |
| A link from the worklog to a task, milestone, note or project is made **only if the member can open it**, and one not made is reported with the same reason whether the thing is missing or not theirs. | A worklog must not become a way to learn that something exists or what it is called. |
| The briefing shows other people's activity only on items the member can open, and names only people they may see. | The same visibility as the rest of Genos. |
| Calendar events are read live and never stored. | Ken's rule; the briefing itself is not stored either. |
| The worklog and the briefing stamp are erased with the account; the worklog is in the data export. | Erasure and portability. |
| A refused capture saves nothing; the same text within 2 minutes saves once; entries are capped per day. | A retrying or looping model must not fill someone's worklog. |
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
  in the ledger only, never in `TaskActivity`.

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
- **Inbox check-ins** (MIP-1066). Genos talks to the member through the Inbox
  about their day. An item is not always a question: it depends on how well
  Genos understands what the member did (a recap, a confirmation, a question
  or a suggestion), and when, what and how much are the member's to set. The
  member answers with a tap, a short reply or a reaction. *To revisit:* the
  2026-11-07 decision (§2) is that Genos never expects input, so an item that
  waits for an answer needs rethinking before this is built.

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
