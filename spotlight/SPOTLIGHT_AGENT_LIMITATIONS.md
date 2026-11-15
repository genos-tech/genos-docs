# Agent limitations & tunables — what Genos can't (yet) do, and the knobs

A single reference for the **known limits** of the Spotlight / Genos agent:
the hard caps, the missing capabilities, and — for each — **where it's
configured** so it can be raised or filled in later. This is a living doc:
update it whenever a cap moves or a capability lands.

Companion reads: [`SPOTLIGHT_ARCHITECTURE.md`](SPOTLIGHT_ARCHITECTURE.md)
(how it works today) and
[`SPOTLIGHT_FUTURE_ARCHITECTURE.md`](SPOTLIGHT_FUTURE_ARCHITECTURE.md) (the
roadmap). Values below are the **code defaults**; most `SEARCH_ENGINE[...]`
keys can be overridden per-environment via env var (Railway `backend-django`
is the prod source of truth) without a code change. **Caveat:** "most", not
"every" — a key is only an operator lever if `apis/settings.py` actually reads
it from the environment. `AGENT_INJECT_LANGUAGE` is read via
`SEARCH_ENGINE.get(..., True)` but has no `os.environ` binding, so it is a
code-level default only. Check `settings.py` before promising a rollback.

> Scope note: everything here was read out of `genos-api` source. File/line
> references drift — treat them as pointers, re-grep before relying on them.

---

## 1. Reasoning loop

| Limit | Default | Knob | Where |
|---|---|---|---|
| Max tool calls per request | **10** (per-effort under `AGENT_EFFORT_LEVELS` — see [EFFORT_LEVELS.md](../operations/EFFORT_LEVELS.md)) | `AGENT_MAX_STEPS` | `apis/settings.py` |
| Grounding chunks per entity | **3** × the per-tool entity limit | `max_chunks_per_entity` (code) | `search.py` — the old `AGENT_CONTEXT_CHUNKS` setting was dead code and was removed (api #155) |
| Inject the asking user's current date | **on** | `AGENT_INJECT_CURRENT_DATE` | `apis/settings.py` (env-wired) — api #335, see §4b |
| Inject an answer-language directive | **on** | `AGENT_INJECT_LANGUAGE` | `agent/controller.py` only — **not** env-wired (see the caveat above), so rollback is a deploy. api #336 |

- When a run hits `AGENT_MAX_STEPS` without a final answer, the controller
  stops and emits an error — a complex "do X, then Y, then Z" request can
  run out of steps mid-way.
- Only the top ~12 retrieved chunks become grounding context, so a question
  that needs evidence spread across many documents can miss the long tail.

## 2. Conversation memory (session)

| Limit | Default | Knob | Where |
|---|---|---|---|
| Prior turns carried **verbatim** | **10** (was 3; raised for the Genos page) | `SESSION_MAX_PRIOR_TURNS` | `apis/settings.py` |
| Per-answer size kept in history | **12000 chars** | `SESSION_PRIOR_ANSWER_MAX_CHARS` | `agent_views.py` |
| Session lifetime | **30 min** | `SESSION_TTL_MINUTES` | `apis/settings.py` |
| Rolling summary of older turns | **on** (was off) | `RAG_SESSION_ROLLING_SUMMARY` | `apis/settings.py` |

- A follow-up that refers to something **more than 10 turns back** sees it only
  through the rolling summary, which is on by default: a short summary, not the
  original answer. The summary is stored on the session and is never shown to the
  user.
- Across sessions, the agent can recall earlier conversations only through the
  `search_past_conversations` tool, which is declared on the `own` and `team` plans
  and not on Free. A person can erase a conversation, and with it this memory. See
  [`GENOS_MEMORY.md`](./GENOS_MEMORY.md).
- The per-answer cap was **400 chars** until it broke "save that answer to my
  note" — the model only had the first paragraph in context. Raised to 12000
  so a whole answer survives (still a cap; a ~20k-char answer would clip).
- After the 30-minute TTL, a new ask starts a fresh session with no memory of
  the earlier conversation (thread- and note-scoped sessions are exempt from
  the TTL).

## 3. Model output

| Limit | Default | Knob | Where |
|---|---|---|---|
| Max output tokens per turn (Claude) | **4096** | `CLAUDE_MAX_TOKENS` | `apis/settings.py` |

- Gemini uses its own server-side default. Either way, a very long answer can
  be cut off mid-stream — and, combined with §2, a truncated answer is also
  what later turns inherit.

## 4. Retrieval / search

- **Typeahead (Cmd-K search) is deliberately lighter than the agent's
  retrieval.** It never runs the LLM reranker, GraphRAG dependency expansion,
  or query rewriting — those cost seconds and would blow the sub-100 ms
  as-you-type budget. Only the agent's `search_knowledge_base` tool
  (`ai_search` mode) gets the full stack. Net: typeahead is lower-recall by
  design. (`search_engine/search.py` mode config.)
- Retrieval is **relevance-thresholded**: results below `RAG_MIN_SCORE` /
  `RAG_MIN_SCORE_RATIO` of the top hit are dropped. Tuning these trades recall
  for precision.

## 4b. Time & event order

The agent **still cannot reconstruct the order in which things happened** —
but it now knows what day it is. One cause remains, and it is a missing input
rather than a model limit:

- ~~**No current date is injected into the system prompt.**~~ **✅ Fixed (api
  #335).** `_drive_loop` appends `Today's date is YYYY-MM-DD (Weekday) in the
  <zone> timezone.`, resolved in the **asking user's** timezone
  (`origin.services.user_time.zone_for_user_id`) — date only, never the
  wall-clock time, so the value is stable for a whole day and the prompt-prefix
  caches still hit. Fail-open to the server day; rollback lever
  `AGENT_INJECT_CURRENT_DATE` (default on). Relative phrasing ("last week", "is
  this overdue") is now resolved against a real anchor rather than the model's
  training cutoff.
- **No tool returns a single task's event history.** `TaskActivity` is a
  complete per-task audit log and three tools already read it
  (`get_my_throughput`, `get_task_throughput_stats`, `get_top_task_closers`) —
  but all three reduce it to counts. "What was the sequence of events that got
  task-A closed?" has no grounding source; `fetch_task` returns current state
  plus comments only.

Full analysis, fix sizes, and suggested sequencing:
[`SPOTLIGHT_TEMPORAL_REASONING.md`](SPOTLIGHT_TEMPORAL_REASONING.md).

## 5. Write capabilities — the biggest gaps

The agent has broad **read/analytics** coverage (tasks, projects, milestones,
sprints, todos, PRs, calendar, inbox, mentions, blockers, throughput, team).
Its **write** surface is much narrower. Missing tools (they simply don't exist
in `search_engine/agent/tools/`):

| Can do | Cannot do |
|---|---|
| create / update **task** | **delete** task |
| create / update **note** (personal, team, task, chat; update also shared) | **delete** note; notes in a folder shared from **another team** |
| create / update **todo** | **delete** todo |
| add **comment** (plain text) | comment with **@mentions** or rich formatting |
| assign task | — |
| create / update / **delete** calendar event (any connected Google account: `account`, while `AGENT_PARITY_TOOLS` is on, the default since 2026-11-15, MIP-1059; with it off, the first account only) | — |
| — | create **project / milestone / sprint** (the containers) |
| — | **post a chat message** (no send-to-chat tool at all) |

- `create_note` / `update_note` write wherever the note UI lets the user
  write (MIP-749): My Notes, Team Notes folders (Editor or stronger),
  shared notes (update only, with an editor grant), task notes (project
  members) and chat / thread notes (chat members). `team` and `shared` are
  aliases of `personal`: they are personal-table notes. Not across teams:
  the tools refuse a note whose team isn't the caller's, so a folder shared
  from another team is read-only here (`create_note.py`, `update_note.py`).
- `add_comment` parses markdown (headings, lists, code, tables, links) like
  `update_task`, but can't @-mention: it has no way to resolve a user id
  (`add_comment.py`, MIP-696).
- Calendar is the only entity the agent can **delete**.

## 6. Quotas, metering & gating

- **Per-tier daily quotas** (`TIER_QUOTAS`, `apis/settings.py`), resolved from
  `CustomUser.tier`. Free ≈ **20 asks/day, 10 web searches/day**, plus
  per-model daily caps; Pro/Max higher. Exhausting a quota returns a hard
  **429** with a `category` the client renders.
- **Web search has three independent gates**: the per-user opt-in toggle
  (persisted per-account), the metered Tavily key, and the per-tier
  `web_search_daily` quota. All three must pass.
- **Ops kill-switch**: any tool can be hidden per-environment via
  `AGENT_DISABLED_TOOLS` (comma-separated names; currently empty in prod).
  Fail-open — unset disables nothing.

## 7. Safety & access model

- **All write tools require explicit user approval.** The model *proposes*
  args; the user sees them and confirms (`requires_approval=True`). The agent
  never writes autonomously.
- **A person can fix a proposal before approving it, and undo some writes
  afterwards.** Edit before approving covers plain values on 9 of the 37 write
  tools; Undo covers 7 of them (5 fully, 2 partly), for 7 days and only while
  nothing has changed since. Every other write says "Can't be undone" on the
  card before it is approved. A reject can carry the person's **reason**, which the
  model is given (`AGENT_REJECT_REASON`), and the model is **told about an undo**
  (`AGENT_TELL_MODEL_UNDO`); both on by default since 2026-11-14. An edit is not
  reported to the model beyond the write tool's own result
  ([`AGENT_APPROVAL_EDIT_UNDO.md`](./AGENT_APPROVAL_EDIT_UNDO.md) §2.5, §3.6, §6).
- **Everything is ACL-filtered to the requesting user.** The agent can only
  read or write what that user can access — a task in a project they're not a
  member of is invisible to it, even when another entity references it. Graph
  / blocker tools drop and count entities the user can't see rather than
  leaking them.

---

## Most likely next raises

1. ~~**`SESSION_MAX_PRIOR_TURNS` (3)**~~ — **done**: it is 10 and the rolling
   summary is on. It was the biggest driver of "it forgot what we were talking
   about"; what is left is cross-session recall, which is plan-gated
   ([`GENOS_MEMORY.md`](./GENOS_MEMORY.md) §3).
2. **Missing write tools** — `delete_task` / `delete_note`, `create_project` /
   `create_milestone`, and a **send-chat-message** tool are the notable holes.
   Each is a self-contained tool addition; see
   [`SPOTLIGHT_AGENT_CHANGE_SAFETY.md`](SPOTLIGHT_AGENT_CHANGE_SAFETY.md) for
   the checklist to ship one safely.
3. **`AGENT_MAX_STEPS` (10)** — raise if multi-step "do X then Y then Z"
   requests start hitting the ceiling.
