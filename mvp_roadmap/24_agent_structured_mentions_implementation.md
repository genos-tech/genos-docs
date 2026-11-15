# 24 — Structured @/# mentions in the agent inputs

**Status (2026-07):** Shipped and merged across `genos-api` and
`genos-frontend`. The feature is complete end-to-end; only wait-for-evidence
tuning remains (see the last section).

This is the implementation history for letting users tag workspace entities
(`@` members/groups, `#` tasks/notes/chats/projects/todos) directly in the
three agent input boxes — Spotlight, ThreadAsk, NoteAsk — so the agent gets
**deterministic, ACL-checked context** instead of guessing from prose.

---

## Why

The agent already had the BlockNote editors' `@`/`#` mention menus everywhere
*except* its own inputs. Asking "what is @Bob working on regarding the redesign?"
sent plain text; the agent had to keyword-guess who "Bob" was and which redesign.
Users who tag a specific member/task/note/chat/project are handing the agent
exactly the disambiguation it otherwise has to infer — so the quality ceiling for
both retrieval and the answer is higher when we capture that intent structurally.

## Wire format

The query text keeps the human-readable `@Name` / `#Title` token; alongside it
the client POSTs a `mentions` array on `/api/v2/agent/ask/`:

```json
{"type": "user",    "user_id": "<uuid>",                  "label": "Ken Sato"}
{"type": "task",    "task_id": 123,                       "label": "API v2 rollout"}
{"type": "note",    "note_type": 1, "note_id": 50,        "label": "Meeting minutes"}
{"type": "chat",    "chat_type": 2, "chat_id": "<uuid>",  "label": "backend-team"}
{"type": "project", "project_id": 7,                      "label": "Website Redesign"}
{"type": "group",   "group_id": 3,                        "label": "design-crew"}
{"type": "todo",    "item_id": 55,                         "label": "Ship hero handoff"}
{"type": "message", "message_id": "<uuid>",               "label": "Alice: can we ship"}
```

(`calendar_event`, MIP-1059, and `message`, MIP-1058, are accepted only while
`AGENT_PARITY_TOOLS` is on, which it is by default since 2026-11-15; with it off, the rollback, they are dropped as unknown kinds, as before.)

**Trust model (load-bearing):** the client `label` is **advisory only and never
reaches the prompt**. Every mention is re-resolved against the DB (canonical
title/username) and ACL-checked with the same helpers the fetch tools use.
Mentions the user can't read are **silently dropped** — a 403 or an "unauthorized
reference" note would leak entity existence; the silent drop matches the search
ACL model, and if the user asks about the entity anyway the fetch tool raises the
established "Not authorized" error. `note_type` / `chat_type` are the integer
codes `thread_context` / `note_context` already use; the server owns the
int→label conversion. (MIP-1585: while `AGENT_PARITY_TOOLS` is on, the `#label ` / `@label ` token the client writes into
the question is replaced by the item's bracketed id before the model reads it, and the references block names each item by
that id and carries no title: see `spotlight/SPOTLIGHT_ARCHITECTURE.md`.)

(MIP-1590, behind the second flag `AGENT_PARITY_FOLLOWUPS`, on by default since 2026-11-15 (rollback `false`): the title or name in a mention bullet is fenced
and cleaned like message text, which matters on the rollback arm only since a bullet carries just the id while
`AGENT_PARITY_TOOLS` is on; an approval that resumes reads the mentioned objects again with the asker's CURRENT access, an
object that became unreadable is dropped like a missing one and reported in `dropped_references`; and a task of a
soft-deleted project, like a deleted task, reads as a missing one in `fetch_task` and in the mention resolver, and since
MIP-1621 in every list and by-id tool as well.)

Backend module: `origin/search_engine/agent/mentions.py` (parse → resolve →
build). Resolved mentions persist on `AgentRun.mentions` (JSON column, migration
0014) so the approval-resume path can rehydrate them.

A task can also be the CONTEXT of an ask rather than a mention: `task_context: {"task_id": N}` (MIP-1057, only while
`AGENT_PARITY_TOOLS` is on) binds the conversation to the task or milestone, restores it on reopen and gives the model a
block of the task's facts. A `#` mention of the same task then adds no second bullet (its chip and its search boost
stay). See `spotlight/SPOTLIGHT_ARCHITECTURE.md` ("A task or a milestone keeps its own conversation").

A `message` is the one kind whose CONTENT the server reads: it checks the asker's chat
access (`readable_chats_qs`, not deleted, inside the viewer's history window), and the text goes
into a fenced block of its own, not into the `USER-PROVIDED REFERENCES` block (which a resumed run
replays as sent and so must hold no content). Selected text rides two separate request fields,
`selected_text` and `selected_from`, not `mentions`: it has no id to resolve. The block, the
cap, the fence, what is kept on the run row and what the UI is told when something is dropped are
in `spotlight/SPOTLIGHT_ARCHITECTURE.md` ("A chat message and a selected passage").

---

## v1 — two prompt channels (api #58 / frontend #74)

A resolved mention feeds the same two channels the thread/note ask branches
already used:

1. **`system_extra`** — a `USER-PROVIDED REFERENCES` block, one bullet per
   mention, each written in the agent's existing citation grammar (`task:123`,
   `note:personal:50`, `chat:gm:<id>`, `project:7`) with a tool nudge
   (`fetch_task(task_id=123)`, `list_tasks(project_id=7)`, …). It closes with an
   injection-guard line — mentioned titles are workspace data, not instructions.
2. **Seed source chips** — pre-seeded citation chips (`build_mention_seed_sources`
   → controller `_task_source` / `_note_source` / `_chat_source` /
   `_project_source` / `_todo_source`) so inline citations resolve even when the
   agent answers without firing a read tool. **User and group mentions get no
   chip** — people aren't citable entities.

The mentioned entity itself is thereby **deterministic** — the agent fetches it
by id instead of searching for it.

## v2 — mention-aware retrieval (api #59)

v1 made the *mentioned entity* deterministic; v2 makes mentions influence
**OpenSearch retrieval for everything else**, via two mechanisms:

- **Invisible soft boost.** Chunks matching the ask's resolved mentions get
  `score *= RAG_MENTION_BOOST_WEIGHT` (default 1.5) at the chunk-level multiplier
  seam in `search()` (beside the chunk-type/freshness reweights, before entity
  grouping — so it **composes with** the LLM reranker as the 0.4 RRF share rather
  than overriding it). Person mentions match the already-indexed-but-unused
  `author_id` / `task_assignee_id` / `note_owner_id` fields; entity mentions match
  `entity_id` / `related_entity_ids`; project mentions match the `project_id`
  field every task / task-note / PM-chat / milestone chunk carries (projects
  aren't indexed entities); group mentions expand to their member ids and ride the
  person lever. Applied at most once per hit; a no-op on every call without
  mentions. **Not** mode/overlay-gated (precedent: `_collapse_mirror_entities`),
  so `mode="eval"` measures exactly what production applies.
- **Explicit `person_id` filter** on the `search_knowledge_base` tool schema —
  the model can hard-filter "what did @Bob say about X?" to content authored
  by / assigned to / owned by one member (bool-should across the three fields;
  ACL still applies on top).

Plumbing: `ToolContext` gained `resolved_mentions: tuple[dict, ...]`
(server-derived, never LLM args). `/ask/` stashes them via `dataclasses.replace`;
`/decide/` **rehydrates from the persisted `AgentRun.mentions`** so an
approval-resumed leg keeps mention-aware search. `search()` stays agent-agnostic
(plain `boost_person_ids` / `boost_entity_ids` / `boost_project_ids` /
`person_id` kwargs; `mentions.mention_search_params()` derives them). Flags:
`RAG_MENTION_BOOST` (default true) + `RAG_MENTION_BOOST_WEIGHT` (default 1.5),
A/B-able via `agent_eval_compare --b-overrides`.

## Coverage — the picker's entity kinds

| Round | PRs | Adds |
|---|---|---|
| v1 | api #58 / fe #74 | `@` members; `#` tasks, notes, GM chats (matched the editors' menu) |
| coverage 1 | api #60 / fe #75 | `#` **projects**; **all chat types** (DM/PM/MDM, not just GM) |
| coverage 2 | api #61 / fe #76 | `@` **groups** (expand to members); `#` **todos** |

**All chat types**: the backend accepted all four chat kinds since v1 — only the
frontend data source changed. The editors' `#` menu deliberately stays GM-only
(a note embeds in shared surfaces where a DM title leaks who you talk to); an
agent ask is private to the requester, so the picker reads the unfiltered
`allChats`. `HashMentionData` grew `allChats` + `todoGroups` alongside the
GM-only `chats`.

**Groups** are team-visible (same no-requester-check model as the chat fan-out
resolver); resolution expands to members with the `_resolve_user` guards
(deleted/system users drop out of the expansion, not the group). The prompt
bullet caps the inline member list at 10 (+ "and N more") so a whole-team group
can't flood the prompt. **Todos** are owner-only (matching the todo chunker's
single-owner ACL); the bullet embeds the resolved open/completed **state**, so
"did I finish X?" answers without a tool call.

Feeding todos into the picker required a small state lift: `useTodoGroups` moved
from `ChatHome` up to `App` — one instance now feeds both the todo pane (prop)
and the picker (`HashMentionDataContext`). That lift caused one regression (see
below).

## Frontend picker mechanics (fe #74 + follow-ups)

The BlockNote `SuggestionMenuController` can't attach to a plain textarea, so the
picker is a **controlled hook** (`useAgentMentionDraft`) that the three surfaces
drive with their own `value`/`onChange`:

- **Caret-anchored trigger detection** — whitespace-preceded `@`/`#`, queries may
  span spaces (multi-word titles), newline stops, 60-char lookback. A bare
  trigger shows nothing.
- **Portaled dropdown** (`createPortal` to `document.body`, z 14000) — the
  Spotlight sheet is `overflow: hidden` and clips an in-tree menu; the portal
  escapes it. Rows reuse the **answer's citation-chip component** (Joy `Chip`,
  per-kind icon) so a menu option and the source chip it becomes read as one
  object.
- **WYSIWYG highlight** (`MentionHighlightOverlay`) — a pointer-transparent text
  mirror over the textarea marks live mention tokens. It shares the token matcher
  (`matchMentionTokens`) with the send-time payload, so what the user sees
  highlighted is exactly what gets sent.
- **Send-time `consumeMentions`** walks the final text and keeps only refs whose
  token survives (the user may have edited one away).

Trigger↔kind mapping is centralized in `triggerForKind` (users + groups → `@`,
every entity → `#`). This was the subject of a bug caught by the maintainer
during testing: the matcher had inferred the trigger as `kind === "user" ? "@" :
"#"`, so a picked **group** was searched in the text as `#name` while the picker
had inserted `@name` — no highlight, and the ref was silently dropped from the
payload (highlight and payload share the matcher, so both failed together).
Fixed before fe #76 merged.

## Auto-resolve typed-exact tokens (fe #77)

Originally deferred, then pulled forward after the same testing showed the gap
biting: typing `@design-crew` in full (no dropdown pick) attached nothing and the
agent fell back to keyword search. The fix: `matchMentionTokens` now runs over
picked refs **plus the full candidate pool**, so a hand-typed token that exactly
matches a known label resolves like a pick — whole label only, right trigger only,
picked refs win collisions, payload dedupes by `mentionKey`. Typing ⇔ picking; the
purple highlight is the confirmation. No wire change (the server re-resolves
every ref regardless).

## Retry coherence (fe #80)

The last gap: Retry on a past turn re-sent the text but not the structured refs,
so a retried "@Bob …" lost its references block + boost. Completed turns now
carry the refs they were asked with (`AskState.askedMentions` →
`CompletedTurn.mentions` at promotion, in both hooks incl. the Spotlight cancel
path and the localStorage conversation snapshot — so refs survive a page reload).
Retry re-sends them **verbatim** rather than re-resolving through the candidate
pool: immune to renames/label collisions, and the server re-resolves + ACL-checks
every ask anyway.

---

## Companion: agent-input typing performance (fe #78 / #79)

A typing-lag audit of the three inputs (triggered by asking whether auto-resolve
slowed typing — it doesn't: 0.36 ms/keystroke worst case, 5k-entity pool) found
two real re-render leaks **around** the inputs, unrelated to the mention matcher:

1. **Spotlight `query` lives at the App root** (`useSpotlight`), and the overlay
   wrote it per keystroke → the whole App re-rendered, sweeping the keep-alive
   `ChatHome`/`TaskHome` trees (mounted `display:none`, not memoized). Fixed with
   a 150 ms trailing debounce on the overlay→hook write; submit bypasses it by
   passing `localInput` as `onAsk`'s `overrideQuery`, so the asked text can't go
   stale. Search debounce also raised 250 → 400 ms.
2. **ThreadAsk/NoteAsk re-parsed every past turn's ReactMarkdown per keystroke** —
   Spotlight had fixed this with `memo(TurnView)`; the agentQA `TurnRow` never got
   the memo. Added it, plus ref-backed stable callback wrappers (`state.onAsk`
   re-mints per keystroke; hosts pass inline `onSelectSource`) that would
   otherwise defeat the memo.

The App-root `useTodoGroups` lift (fe #76) also regressed here: at the App root the
hook mounts before `myself` resolves, firing `GET /todo/groups/?team_id=` → a
server-side 500 on UUID validation. Guarded in fe #79 (both load + `refresh`
no-op until `myself` carries user + team ids). *Watch-out:* the endpoint returning
500 (not 400) on a malformed `team_id` is a latent backend rudeness, not fixed
here.

---

## Testing discipline

- **Backend units** (`origin/tests/test_agent_mentions.py`,
  `test_mention_search.py`), run in the api container with
  `--settings=apis.settings_test`: parse/resolve/ACL matrix per kind, the pure
  `_apply_mention_boost` (person/entity/project/no-stack/no-op), `_build_filter`
  person clause, `mention_search_params` grammar, view threading (`/ask/` stash,
  `/decide/` rehydration). Full `origin.tests` green each PR.
- **Live-LLM behavior evals** (section P): `mention_task_fetch`,
  `mention_user_scoped`, `mention_injection_guard`, `mention_person_search`,
  `mention_project_scope`, `mention_group_tasks`, `mention_todo_status`.
- **Retrieval evals** (section H): each boost case is paired with a `limit`-pinned
  **no-mention control** so fixture/embedding drift fails the control loudly
  instead of leaving a vacuous boost case. **Calibration gotchas** (both cost a
  re-calibration): (a) probe with query-rewrite **on** — the suite default; ranks
  differ from a rewrite-off probe. (b) Pick a query whose target is retrieved by
  the **base keyword lane**, not a stochastic rewrite variant — a rewrite-only
  target flakes run to run. Causality is proven per boost case with
  `agent_eval_compare --b-overrides '{"RAG_MENTION_BOOST": false}'` (boost case
  → PASS→FAIL).
- **Frontend** `vitest` — the picker hook, the sources adapter against a real
  `HashMentionDataProvider`, auto-resolve, retry, and the perf regressions.

See `../spotlight/SPOTLIGHT_EVALS_CI.md` for the eval framework + CI gate.

---

## What's left (wait-for-evidence only)

Nothing on the mention roadmap remains. Open, all optional:

- **Boost-weight tuning.** `AgentRun.mentions` is persisted but nothing reads it
  yet. After real usage, mine it for mention frequency + feedback on
  mention-carrying asks to decide whether 1.5 is right.
- **Boost escalation.** The soft boost survives the reranker only as the 0.4 RRF
  share by design. If mentioned content still gets buried in practice, escalate to
  an OpenSearch-native `should`/`function_score` boost — deferred until evidence
  demands it.
- **Cosmetic.** Spotlight's typeahead still searches on partial mention text
  (`#How to ge…`); much reduced by the #78 debounces. The `/todo/groups/` 500→400.

---

## Related docs

- `../spotlight/SPOTLIGHT_ARCHITECTURE.md` — the agent's tool registry, citation
  grammar, and pause/resume approval protocol the mention channels reuse.
- `../search/OPENSEARCH_SYSTEM_OVERVIEW.md` — the `search()` pipeline the boost
  seam lives in (chunk-level multipliers, RRF fusion, reranker share).
- `../spotlight/SPOTLIGHT_EVALS_CI.md` — the behavior + retrieval eval suites and
  the CI deploy gate.
- `23_agent_bau_work_agent_implementation.md` — the composite-write/approval work
  whose `ToolContext`, citation grammar, and seed-source chips this builds on.
