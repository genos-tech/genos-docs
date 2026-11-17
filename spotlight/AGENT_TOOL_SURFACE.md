# Agent tool surface — what we measured and what it decided

**Status:** measured 2026-11-02 for MIP-881. Replaces the plan in
[`GENOS_CAPABILITY_ROADMAP.md`](./GENOS_CAPABILITY_ROADMAP.md) §7, which was
written in August, before there was any way to measure tool choice. Extended
for the comment, restore and sprint tools (MIP-880 and the sprint half of
MIP-882, genos-api #532 and #536): see the last subsection of §3 and §6.

Read this before adding a tool, merging tools, or touching
`RAG_TOOL_SUBSETTING`'s history.

## 1. The short version

The roadmap said tool count was the constraint: more tools would mean slower,
costlier calls and worse routing, so consolidate and turn subsetting on. We
built an eval that measures routing directly, and found otherwise.

- **Routing was 83.5%, and tool count wasn't why.** There were no misses among
  the near-duplicate tools. Three-quarters of the misses were one defect: the
  in-app tools took only a numeric task id, so the model ran a full search to
  look up `WRD-5`.
- **Fixing that took routing to 97.6%** with a smaller prefix than before, and
  to 96.7% on 60 held-out prompts the fixes were never tuned on (§3).
- **Per-query subsetting is retired.** It scored 77.4%, and it can't be made safe.
- **Merging tools is held.** It left routing unchanged, saved about 5% of an
  ask's cost, and needs a translation layer over 20 tool names. The map is in
  §5, with the trigger for using it.
- **Prefix size didn't move latency.** Between 23k and 27k tokens the median
  stayed between 0.9 and 1.2 s, and it moved with the time of the run, not the
  size of the prefix. Time goes elsewhere (§7).

## 2. The instrument

`manage.py agent_eval_routing` sends 103 intents (96 when §3 was measured), each
in English and Japanese, to the planning model with the real prompt and
declarations, and scores the first tool it reaches for. Nothing executes, so it
needs no database or fixture, costs about $0.50 for a three-repetition run, and
can compare a surface before it's built.

The behavior suite can't do this: no case in `cases.yaml` needs a calendar,
to-do, PR or "me" tool, so it stays green whatever happens to them.

**Reading it.** The model is close to deterministic for a given prefix: most
cases are 3/3 or 0/3. Any change to the prompt moves a few borderline cases
either way, so **about 2% between runs is perturbation, not signal.** Compare
by what moved, not by the headline.

**Gold rule.** A read that the tool's own description or the prompt tells the
model to do first counts as right. A read nothing asked for doesn't.

## 3. Results

All on `gemini-3.5-flash-lite`, 576 calls per row (192 prompts × 3). Input is
Gemini's own token count; the prefix was fully cached in every row.

| Surface | Right first step | English | Japanese | Input tokens | Needless searches |
| --- | --- | --- | --- | --- | --- |
| `main` | 83.5% | 83.7% | 83.3% | 26.7k | 74 |
| Keyword subsetting on | 77.4% | 80.2% | 74.7% | 21.8k | 96 |
| + display ids | 94.8% | 96.9% | 92.7% | 27.2k | 3 |
| + cheat-sheet | 93.6% | 95.8% | 91.3% | 27.4k | 3 |
| + chip text said once | 95.7% | 96.9% | 94.4% | 26.1k | 0 |
| + "a display id is an id" | 98.3% | 100% | 96.5% | 26.2k | 0 |
| The same + merges (51 tools) | 97.6% | 99.0% | 96.2% | 23.7k | 0 |
| **Shipped, real code** | **97.6%** | **99.3%** | **95.8%** | **26.5k** | **0** |

Rows from "+ display ids" down build on each other, and all but the last were
prototypes measured as data. The last is the real code, plus a sentence on
`create_todo_item` that the prototypes didn't have. The display-id change alone,
as real code, scored 93.8% (95.8% English, 91.7% Japanese) with 2 needless
searches, against 94.8% as a prototype. That gap is within the noise.

### Held-out check

The last few points above were tuned on those same prompts: the cheat-sheet
lines and the `create_todo_item` sentence came from reading their misses. The
structural gain came first, before any tuning. To check it wasn't flattered, 30
new intents with different ids and phrasing, in both languages, were run once on
`main` and once on the final code, and never used for tuning:

| | Right first step | English | Japanese |
| --- | --- | --- | --- |
| `main` | 68.3% | 73.3% | 63.3% |
| Final code | 96.7% | 100% | 93.3% |

That set leans on tasks named by id, so its 68% is not a better estimate of the
baseline than 83.5%. It shows the gain holds on prompts nobody tuned for. The
set is not in the repo: once it's used for tuning, it stops being held out.

### The full agent loop

Two workflows run the whole behavior suite, on different models, so their
numbers can't be compared with each other. `agent-eval-bakeoff` uses the server
default, `gemini-3.6-flash`. `agent-trajectory-diff` pins
`gemini-3.5-flash-lite`, and its log prints a pass or fail per case, though the
job itself never fails.

| Model | Before this work (2026-11-01) | With this work |
| --- | --- | --- |
| `gemini-3.5-flash-lite` | 75/81, 77/81 | 77/83 |
| `gemini-3.6-flash` | not run | 80/83, 79/83 |

The like-for-like row is flat, so the full loop shows no gain. The routing gain
is in the first step, which this suite barely tests (§2). Two cases that passed
on 2026-11-01 failed once in the 77/83 run:

- `read_level_task_ask_drafts_content` forbids the text "I cannot", and the
  model sometimes opens a full draft with "On this plan I cannot create tasks
  directly, but here is…". Repeated directly 50 times each, the old code tripped
  that 24 times and the final code never did. The run's log gives no reason, so
  this is the likely cause, not a confirmed one.
- `compound_blockers_overview` is not explained. It used the same tool as a
  passing run, so the failure is in its answer or citations.

`agent-evals` on a PR doesn't show any of this. It is the retrieval gate plus
one behavior case, report-only. `agent-eval-bakeoff` takes about 55 minutes for
its two runs. `agent-trajectory-diff` takes about 11 minutes, but it and the
nightlies are disabled by hand, so nothing runs the full suite automatically,
and a disabled workflow has to be enabled before it can be dispatched. It was
turned off on 2026-11-02 for cost and noise: each run is 289 model calls, it
fired on about half of API PRs, and half its runs were being cancelled by hand.

Tool sets are noisy: 18 of 81 cases differed between the two runs on 2026-11-01.
Read a trajectory diff by what moved, not by how many cases moved.

### Published MCP catalog

The same eval against the 51 published tools and the server's instructions,
with no in-app prompt: 88.4% on the intents it can serve (96.4% English, 80.3%
Japanese) at 18.1k tokens. Most Japanese misses are the model checking
`プロジェクト3` through `list_projects`, which is defensible.

After 12 more reads were published (63 tools): 89.7% (96.8% English, 82.6%
Japanese) at 19.8k tokens, on 94 of 97 intents where 83 had a direct tool
before. The 11 newly served intents got the right first tool in 62 of 66 calls
(93.9%). The catalog grew by about 1.7k tokens, 9%. The overall rate moved by
less than the roughly 2% that §2 calls perturbation, so it is flat: the change
is coverage. See §6 for the intents it can't serve, and
[`MCP_SERVER.md`](../operations/MCP_SERVER.md) §7 for what is still withheld.

### Comment, restore and sprint tools

Five tools joined the registry after the rows above: `update_comment`,
`delete_comment` and `restore_task_body` (MIP-880, genos-api #532, 67 tools to
70) and `manage_sprint` and `delete_sprint` (the sprint half of MIP-882,
genos-api #536, 70 to 72). Same instrument, `gemini-3.5-flash-lite`, first tool
chosen, prompts written by us:

| | Right first tool |
| --- | --- |
| The 3 comment and restore intents, both languages, 8 repetitions each | 48 of 48 |
| The 3 sprint intents, both languages, 8 repetitions each | 48 of 48 |
| The full eval on #536's branch (103 intents, 618 calls) | 98.2% (English 99.7%, Japanese 96.8%) |

The full eval was 97.8% one PR earlier and 97.6% before that. Going from 97.6%
to 98.2% is inside the roughly 2% that §2 calls perturbation, so read it as
flat: adding the tools didn't cost routing, and what changed is that these 6
intents now have a tool. The comment tools only got there on a later wording of
their descriptions (§6, rule 6). The prompt and declarations measured 116,940
characters on #536, under the 118,000 cap (§6, rule 3).

### Project and note tools

Ten tools joined the registry after the comment and sprint tools (MIP-882 and
MIP-883, genos-api #540 to #544, 72 tools to 82): `manage_project` and
`manage_project_members`; `manage_note_folder`, `favorite_note`, `delete_note`,
`delete_note_folder`, `list_note_access`, `manage_note_sharing`,
`fetch_note_history` and `restore_note_version`. Same instrument,
`gemini-3.5-flash-lite`, first tool chosen, prompts written by us:

| | Right first tool |
| --- | --- |
| The 3 project intents, both languages, 8 repetitions each | 48 of 48 |
| The 16 note intents (the 12 new ones and 4 neighbours), both languages, 8 repetitions each | 256 of 256 |
| The full eval at the top of the stack (118 intents, 236 calls, one run) | 98.7% (English 100%, Japanese 97.5%) |

Two lessons from getting there, both about §6, rule 6 (any description edit can
flip a borderline intent):

- The Japanese phrasing of "create a personal note" flipped from calling
  `create_note` (8 of 8) to calling `list_note_folders` first (8 of 8) **three
  times**, each time after a change to the tool list that had little to do with it: two descriptions
  that mentioned `list_note_folders`, a changed word elsewhere, a new tool. The
  model is close to deterministic per prefix, so a borderline intent holds or
  fails as a unit. Disabling either of two new tools made it pass again, so it
  was not about what they said. What held was changing the tool the intent is
  about: `create_note` now opens with "a personal note needs no lookup unless the
  user names a folder" and says the same of its `folder_id`. When one intent flips
  after a change that has nothing to do with it, fix the intent's own tool.
- A registry description must name the in-app tool (`search_knowledge_base`), not
  the published MCP name (`search_workspace`): the published name is applied on the
  way out and the app's agent has no tool by it. A routing case that names a tool
  that is not registered fails `test_gold_names_only_registered_tools`.

The prompt and declarations measured 127,860 characters at the top of that stack
(about 30.4k tokens), against 116,940 on `main` (about 27.8k), so the cap (§6,
rule 3) went from 118,000 to 130,000 in four steps, each with its routing cases.
The next section took it to 133,000.

What that means. The figure is the fixed part of an in-app agent request: the
system prompt plus every tool's name, description and parameters. It goes out on
every model call, whatever the user asks, so a longer tool description is paid
for on every request, not only when that tool is used. The 10,920 characters that
stack added are about 2,600 tokens per call, billed at the cached rate (the test's
own estimate is about a tenth of normal input) once the cache is warm. The cap is
a ceiling that `test_agent_prefix_budget` enforces, not an amount that gets used
up: nothing happens at 130,000 except that the test fails, so the next addition
has to be argued for with the routing eval and the number raised in the same PR.
MCP clients get the tool descriptions but not this system prompt, and the size of
the published catalog has not been measured since 63 tools (§8).

### Tags, labels, join requests and the project delete

Five more tools joined the registry to finish MIP-882 (genos-api #547 to #549, 82
tools to 87): `add_project_tag`, `manage_project_labels`, `approve_join_request`,
`decline_join_request` and `delete_project`. The last is in the app only, so the
MCP catalog went from 78 to 82. Same instrument, `gemini-3.5-flash-lite`, first tool
chosen, prompts written by us:

| | Right first tool |
| --- | --- |
| The 5 new intents (tag, label create and assign, approve and decline a join request, delete a project) and their neighbours, both languages, 8 repetitions, before any description edit (224 calls) | 96.4%: only the Japanese "create a personal note" missed |
| The same set after `create_note`'s wording changed (288 calls) | 99.3%: one Japanese miss that is an accepted first read |
| The 4 Japanese intents still missing after that, after `list_sprints` and `list_milestones` said a number the user gives is the id, 8 repetitions | 93.8%: only `milestone_delete_by_name` missed, 2 of 8 |
| The full eval at the top of the stack (124 intents, 248 calls, one run) | 248 of 248, English and Japanese 100% |

The prompt and declarations measured 131,894 characters at the top of the stack
(about 31.4k tokens), against 116,940 on `main` before the MIP-882 and MIP-883 work
(about 27.8k), so the cap went to 133,000. Across both stacks that is 14,954
characters, about 3,600 tokens per call, at the cached rate.

Three lessons. The first is about the prefix, the other two about names:

- **A larger prefix flips intents that no edit touched, in either direction.**
  Growing the prompt by about 3.8k characters left five Japanese intents missing on
  one full pass, two of them new against the previous stack's top (`sprints_list` and
  `milestone_delete_by_name`, both "look up the project first"), and the Japanese
  "create a personal note" going to `list_note_folders` 8 of 8, as it had three times
  before. Disabling any one of the new tools changed the note intent's result, and two
  of them restored it, so it was not what any tool said. Two small edits to the
  intents' own tools (`create_note` now says "Do NOT call list_note_folders first
  unless the user names a folder"; the `project_id` of `list_sprints` and
  `list_milestones` says a number the user gives is the id) and the full pass was 248
  of 248, including three misses that no edit touched. One pass is one sample. Compare
  by what moved, fix the intent's own tool, and don't tune further than that.
- **An argument is named for what resolves it, not only for what it is.** The
  approval card swaps ids for names by argument name, and `item_id` already means a
  to-do there. A join request's id, as `list_my_inbox` returns it, is an `item_id`
  too, so `approve_join_request` takes `inbox_item_id`. With the old name the card
  would have labelled a request that happened to share a number with one of the
  caller's to-dos with that to-do's title, on the screen where the user decides.
- **A result key that holds user text needs a fence key of its own when the same key
  holds an identifier elsewhere.** `list_project_tags` returns a tag's `name`, which
  the model passes back as an identifier and so stays bare (`EXEMPT_TOOL_KEYS`), and
  now the team's project labels, which are display text addressed by id. The labels
  use `label_name`, which the result fence wraps. The requester's name in the
  join-request results is `username`, wrapped for the same reason.

## 4. Why subsetting is retired

`RAG_TOOL_SUBSETTING` dropped peripheral tool families when the query had no
keyword for them. It was never on in production.

**The recorded bug was the wrong diagnosis.** The docs say it regressed
`fetch_pm_chat` by dropping a needed tool. That tool, `fetch_chat_thread`, was
never droppable, and "Show me" even matches the `me` keywords. That A/B looks
like noise.

**The real bugs are structural.**

| Prompt | What it lost |
| --- | --- |
| `今日の予定を教えて` | All 24 peripheral tools, including the calendar |
| `remind me Friday to follow up with Sam` | `create_todo_item`, the only tool that can do it |
| `find the chat with Alice` | `list_my_chats`, the only tool that can do it |
| `prep for next week` | The calendar |

The keywords are English and the decision is made once, from the raw query.
Replayed against production, it would have removed a tool the run really used
in **4 of 52 runs**. Better keywords wouldn't fix that: about 20% of production
queries are Japanese, and there are seven locales.

**Its reasons no longer hold either.** It promised better routing, and there was
no confusion to remove. And each distinct tool list is its own entry in the
Gemini explicit cache (`gemini_cache._digest` covers the tools), so varying the
list per query spends the 10x cached discount
([`AGENT_COST_OPTIMIZATION.md`](../operations/AGENT_COST_OPTIMIZATION.md)).

**What to do instead:** a stable list per surface. Digest already has one
(`_digest_disabled_tools`). One cached prefix per surface can't drop a tool by
mistake.

MIP-881 originally required subsetting to be on in production. That came from
the roadmap, which predates this data.

## 5. Merging is held, and this is the map

Tool count isn't a problem in itself. The cost is the characters, so merging is
worth doing only when the prefix needs it.

| Would become | Replaces | Tools saved |
| --- | --- | --- |
| `get_task_stats(metric)` | `get_my_task_summary`, `get_my_throughput`, `get_team_task_summary`, `get_task_throughput_stats`, `get_top_task_closers`, `get_workload_distribution`, `get_stale_tasks`, `get_project_activity_ranking`, `get_milestone_assignee_counts` | 8 |
| `fetch_pr(view)` | `fetch_pr`, `list_pr_comments`, `list_pr_files`, `list_pr_reviews`, `list_pr_commits` | 4 |
| `get_blockers(task_id?)` | `get_my_blockers`, `get_task_blockers` | 1 |
| `list_todos(scope)` | `list_today_todos`, `list_uncompleted_todos` | 1 |
| `list_milestones(mine)` | `list_milestones`, `list_my_milestones` | 1 |
| `manage_task_delivery(action)` | `add_task_delivery`, `remove_task_delivery` | 1 |

That is 67 → 51 declared tools (the registry as measured, before the comment
and sprint tools), with no capability lost, and it saved 2.5k tokens.

If it's ever done, do it at the declaration: translate the merged call back to
the existing tool as it arrives, the way display ids are resolved. Registry
names, approval cards, telemetry and the 68 published MCP names then stay as
they are.

**Trigger:** the prefix budget (§6) is reached, and no cheaper trim is left.

## 6. Rules for adding a tool

1. **Prefer a parameter on an existing tool** where one fits naturally. This
   still saves characters, and matches how people ask.
2. **A new tool is fine when it's a distinct job.** The model tells similar
   tools apart well. Don't merge just to lower a count.
3. **`test_agent_prefix_budget` holds the prompt and declarations to 133,000
   characters** (115,000, about 27k tokens, when this was first written). They
   measured 116,940 on genos-api #536, 127,860 on #544 and 131,894 on #549. Going over is a decision: show with the
   routing eval that the addition earns its place, and raise the number in the
   same PR. One day's new tools added about 3.6k tokens before anything noticed.
4. **Add a prompt to `routing_cases.yaml` in both languages.** A test fails
   until every registered tool is reachable from a case.
5. **Guidance that must hold goes in the tool's own description.** A cheat-sheet
   line can be flipped by unrelated prompt edits; the description is read at the
   moment of choosing.
6. **Lead a description with the read it needs first, and re-run the routing
   eval for the intents near it after any edit.** The model is close to
   deterministic for a given prefix, so any edit to a description can flip a
   borderline intent. The first wording of the comment tools' descriptions
   scored well on edit and restore but 3 of 5 on the Japanese delete intent.
   Adding a `get_current_user` hint then flipped English edit from 10/10 to 0/8.
   Leading each description with the read it needs first (`fetch_task`,
   `get_task_history`) fixed all three intents.
7. **A tool that requires approval also decides whether a person can edit it
   and whether it can be undone.** Add it to `EDITABLE_FIELDS` and to
   `UNDO_SUPPORT`; a test fails until you do. See
   [`AGENT_APPROVAL_EDIT_UNDO.md`](./AGENT_APPROVAL_EDIT_UNDO.md) §4.
8. **Before exposing something the app only has in its UI, read
   [`MCP_SERVER.md`](../operations/MCP_SERVER.md) §7.1.** If the reason recorded
   there still holds, the answer is already written; if it no longer does, say
   which part changed, build it, and update that table in the same PR.

### Shipped dark, waiting for its eval: `comment_on_note` (MIP-1671)

The MCP tool `comment_on_note` (MIP-1644: a comment thread on a passage of a note) has an in-app twin, filed with
`register_flagged_tool` under **`AGENT_INAPP_NOTE_COMMENT_TOOL`, default off**, the way `get_timeline` is. With the
flag off the tool is neither declared nor runnable and the prompt and declarations are byte-identical (the
fingerprint golden holds); MCP's own tool is untouched either way. It is a **write**: the member answers an approval
card before a comment is posted under their name; nothing on the card is editable (the comment's limits are the
tool's own and no field type enforces the line limit) and it cannot be undone (the note's readers are told; removing
a thread is not built). It has no `block_id` (`fetch_note` lists none), and its description leads with the read it
needs (`fetch_note`) and says what its neighbours are for (a comment on a **task** is `add_comment`; the note's own
text is `update_note`), because those are the intents it could take.

**What is pinned without an eval** (`test_inapp_note_comment_tool.py` and the contract tests that cover flagged
writes): dark while off; declared, approval-gated and a single write a read-only member does not get while on; takes
no block id; the run is the MCP tool's work (collab asked as the caller, a refusal is a sentence, a block id the
model invents never reaches collab, the people the comment reaches are told).

**What is NOT done, and is the paid step.** Nothing here has measured whether the model uses it well or whether it
takes an intent from `add_comment` or `update_note`. The cost of turning it on is **1,382 characters of declaration
(about 329 tokens at 4.2 characters per token, on every call)**; production is at 146,457 of `BUDGET_CHARS` 146,500,
so the flip raises `BUDGET_CHARS` and `ALL_ON_BUDGET_CHARS` (rule 3), on the evidence of that run. Why no arm file
yet: an arm adds the flag to the "all flags on" union, whose budget has 88 characters of headroom, so the arm, the
cases and the new budget go in the same PR as the run. The plan, for that PR:

1. An arm `group/arms/t1671.yaml` (the flag on) and cases `group/t1671.yaml` with `requires_arm: t1671` (skipped on
   arm0, in the style of `t1281`): "comment on this sentence" (English and Japanese) chooses the tool after
   `fetch_note`; a passage that is not in the note and one that is in it twice are relayed to the member, not papered
   over; "add a comment to this task" still goes to `add_comment`, and "change this paragraph" to `update_note`.
2. `agent_eval_routing` with the env var set, against the same run without it: **no case taken** from `add_comment`,
   `update_note` or `fetch_note` that they should keep (about $0.50 for three repetitions, §2).
3. The behaviour cases through `agent_eval_group` with `--cost-cap-usd` (`group/RUNBOOK.md`; the session cap is
   Ken's US$65), only the new cases.
4. Flip only if (1) and (2) hold: the default in `apis/settings.py` to `true`, `SHIPPED_ON` and
   `AGENT_FLAGS_ON_IN_PRODUCTION` updated, the budgets raised, and `AGENT_TOOL_SURFACE.md` §3 told the result.

### What is still not reachable

- **In the app:** all 103 intents have a tool: the 97 the eval had before, and
  the 6 added for the comment, restore and sprint tools. Those tools closed
  MIP-880 (edit or delete a comment, restore a body) and the sprint half of
  MIP-882 (genos-api #532, #536). MIP-882's projects, members, tags, labels and
  join requests, and all of MIP-883 (notes), were built after that (§3, genos-api
  #540 to #544 and #547 to #549).
- **By decision, in the app only** (MIP-578, the 2026-11-14 parity audit of the
  app against the tools): a project's custom-field definitions, field rules, task
  templates, sprint cadence and saved filters; renaming or deleting a tag;
  milestone favorites; and uploading and downloading a task's files. Each has its
  reason and where it was decided in
  [`MCP_SERVER.md`](../operations/MCP_SERVER.md) §7.1, which also lists what the
  audit built behind `AGENT_PARITY_TOOLS` (on by default since 2026-11-15; rollback
  `AGENT_PARITY_TOOLS=false`). Two more
  are in that section: the "On it" mark, a fourth value of `set_item_importance`
  (`on_it`, MIP-1588), offered over MCP while `AGENT_PARITY_TOOLS` is on, which it
  is by default (the tool is MCP-only, so the in-app agent never sees it), and an
  the follow-up on project field rules and templates (MIP-1589): decided on 2026-11-15 to enforce them, built behind
  a second flag `AGENT_PARITY_FOLLOWUPS`, on by default since 2026-11-15 after two grouped runs (rollback `false`; MCP_SERVER.md §3.2). Duplicating a
  task, watching or following one, pinning one and selecting several rows in the
  table are not in the app at all, so they are no gap.
- **Over MCP:** at 63 tools, 94 of the 97 intents had a direct tool, up from 83.
  The five tools added since are published too, so the 6 intents added for them
  have a direct tool as well; that was not re-measured over MCP (§8). The 12
  reads published with genos-api #528 cover ten of the 11 that needed
  publishing: the inbox, "what's blocking me", my throughput, project ranking,
  stale tasks, team throughput, top closers, workload, workspace state and
  milestone owners. The eleventh, my milestones, is `list_milestones` with your
  own id from `get_current_user` as `assignee_id`, not a tool of its own. That
  leaves three intents with no tool of their own: past conversations and web
  search, which stay that way since a client has its own, and my milestones,
  which `list_milestones` answers (all 6 calls in the eval start with
  `get_current_user`, as intended). Four registry tools stay
  unpublished: `list_my_milestones`, `get_my_schedule`, `search_web` and
  `search_past_conversations`
  ([`MCP_SERVER.md`](../operations/MCP_SERVER.md) §7).

## 7. Where the time really goes

Production medians, last 30 to 90 days. The samples are small: 59 asks in 90
days.

| Step | Median |
| --- | --- |
| Planning call (flash-lite) | 1.5 s |
| `search_knowledge_base` | **5.4 s** |
| Synthesis call (3.6-flash) | **5.5 s** |
| Most other tools | under 50 ms |

So a typical searched answer takes about 12 s, and the prefix isn't why. Removing
the needless search saves about 7 s on a request that names a task. Beyond that,
the levers are search itself and synthesis, not the tool list.

**Cost:** the biggest agent spend is digest, not asks: $4.20 against about $0.18
over 30 days. Each digest makes 7.3 calls, all on the expensive model, because a
cron binds no effort profile and the two-tier loop never fires. Tracked as
MIP-928.

## 8. Not measured

- First step only, on the planning model. It says nothing about arguments or
  about whether the tool then did the right thing. The behavior suite covers
  that.
- MCP was measured with `gemini-3.5-flash-lite`, but real clients are mostly
  other models with their own system prompts.
- The published MCP catalog was measured at 51 and 63 tools. No measurement of
  the 68-tool catalog is recorded here.
- Latency here is a side reading, not an experiment. Two runs in one window, at
  23.7k and 26.5k tokens, both had a p90 near 7.6 s, while earlier runs at
  every size had about 1.1 s. So Vertex's own variation outweighs anything the
  prefix does across this 4k-token range. It says nothing about a much larger
  prefix.
- The prompts were written by us. Real questions may be phrased differently.
