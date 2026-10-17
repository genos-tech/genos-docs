# 23 — Genos BAU Work Agent (Waves 1–2)

**Status (2026-07):** Wave 1 and Wave 2 shipped — merged to `main` across
`genos-api` and `genos-frontend`. Wave 3 is scoped but not started.

This is the implementation history for turning Genos (the Spotlight AI agent)
from a question-answerer into a **BAU work agent** that organizes work: the
agent proposes, the human approves once, everything happens.

---

## Why

The pain this targets is everyday project churn — too many tickets, no
prioritization, information scattered across chats/tasks/notes. Genos could
already answer questions and do single writes (it had ~56 tools and an approval
flow), but it could not *organize*:

- `create_task` couldn't set a milestone or a parent; there was **no milestone
  tool and no dependency tool** — the agent literally could not build a plan.
- **One approval per write tool** → "a milestone + 10 tasks" = 11 approval
  clicks. Unusable.
- The approval card rendered a raw `key: value` dump — useless for a batch.
- Note writes existed but were stricter than the UI, skipped version history,
  produced no clickable citations, and — critically — a server-side note edit
  was **silently lost** on any note a teammate had open in the collaborative
  editor.

## Core design move

**Composite write tools.** One tool call carries the *whole* plan (a milestone +
every task + sub-task nesting + blocker dependencies), so the existing
pause → approve → resume protocol yields exactly **one approval per plan**, with
a structured preview. No event-contract changes were needed; the approval
protocol was already there.

Two standing rules came out of this work and now govern every new agent feature:

- **Conversational-only.** No per-capability UI buttons. Users invoke a
  capability by asking; the only new UI is the approval preview. (An early
  iteration added menu items; they were removed — see genos-frontend #68.)
- **The demo mirrors real usage.** The demo seeder reflects how the feature is
  actually used (chat thread → milestone; task comments → sub-tasks;
  note → refine), so the demo isn't misleading.

---

## Wave 1 — Composite task planning (shipped)

| PR | What |
|---|---|
| genos-api **#49** | `create_task_plan`: a milestone + task tree (one nesting level via `parent_index`) + blocker deps (`blocked_by_indexes`) in ONE approval. Milestone-create logic extracted to `origin/services/milestone_service.py`. Transactional, parents-first. Eval runner gained the `pending_tools_contains` expectation (a paused write emits only `tool_call_pending_approval`, so it's invisible to `tools_used`). |
| genos-api **#50** | `update_tasks_bulk` (1–30 field diffs; validate-all-then-apply-all in one transaction; a required per-task rationale) + `list_task_dependencies` read tool. |
| genos-api **#51** | Demo-seeder surfaces so the new flows can be exercised on demo data. |
| genos-api **#52** | `create_task_plan` `parent_task_id` mode — "break this task into sub-tasks from its comments": the batch nests under the task and inherits its milestone/sprint. House body templates (`###` emoji sections, so agent-written bodies match UI-authored entities). Demo rework. |
| genos-frontend **#66** | Approval preview registry (`features/agentQA/approval/approvalRenderers.tsx`): `TaskPlanPreview` (milestone header + indented task tree + "blocked by" sublines) and `BulkUpdatePreview` (old→new diff table). Tools without a renderer keep the key:value fallback — zero regression. |
| genos-frontend **#67** | `genos:tasks-bulk-changed` refresh bus (`features/tasks/services/taskEvents.ts`): an approved write refreshes the task table / diagram / milestone list without a reload. |
| genos-frontend **#68** | Removed the agent menu entries — conversational-only. |
| genos-frontend **#69** | Fixed milestone chips closing instantly + dead relation-clicks inside a modal-hosted preview. |

**Key machinery.** `_friendly_arguments(args, tool_name)` (in
`origin/search_engine/agent/controller.py`) with per-tool nested enrichers
(`_FRIENDLY_NESTED_ENRICHERS`) rewrites raw ids → human labels for the approval
card (project name, usernames, a `current` snapshot per bulk-update row) while
the persisted `arguments_json` stays raw so the resume path re-runs the tool
correctly. The frontend renders every preview from those friendly-ized args
already flowing through `tool_call_pending_approval` — no new event types.

---

## Wave 2 — Note-centric agent (shipped)

Three conversational capabilities: **research → a personal note**, **plan for a
task/milestone → a task note**, and **refine an existing note** (collaboration-
safe).

| PR | What |
|---|---|
| genos-api **#53** | Note write hardening: `update_note` ACL now matches the note UI (`get_effective_role` — task-note **project members can edit**; an explicit Viewer still blocks). Title/body changes write a version snapshot (folder-only moves don't). `create_note` gets REST-create parity (v1 snapshot + task-mode owner row). Results carry `title`/`parent_context` → the controller emits a clickable **note chip**; the resume `tool_call_result` event gains an additive `note` ref. |
| genos-api **#54** | Prompt routing + note house templates + section-N evals (research / plan / refine). `list_milestones` now exposes each milestone's backing `task_id` (so a plan note can attach to a milestone). Explicit routing contrast: a plan DOCUMENT → `create_note`; "break into tasks" → `create_task_plan`. |
| genos-api **#55** | Citation tokens in note bodies become working in-app links (`origin/search_engine/agent/tools/entity_links.py` + `markdown_to_blocks(..., entity_link_resolver=)`). |
| genos-frontend **#70** | `NoteWritePreview` approval card + the Yjs-safe body apply. |
| genos-frontend **#71** | Approval preview renders token-target links as text (they only become real hrefs at save time). |

### The load-bearing problem — the two-store note body

A note's body lives in **two disconnected stores**: the Django `body` JSON (what
REST and the agent tools write) and a binary Yjs CRDT doc in genos-collab's
`yjs_documents` table (the live collaborative state). The only bridges are
client-side, and the editor seeds from the REST body **only while the Yjs doc is
empty**. Consequences:

- **New notes are safe** — an empty Yjs doc seeds from the REST body the agent
  wrote (research → note, plan → note).
- **Refining an ever-opened note via REST alone was silently lost** — stale Yjs
  wins on the next open, and the next autosave overwrites the REST row with the
  old content.

**The fix** (`genos-frontend/src/features/notes/common/services/applyNoteBodyToYjs.ts`):
after an approved `update_note`, the client opens a short **headless**
collaborative session — a bare `Y.Doc` + `HocuspocusProvider` (no IndexedDB,
`awareness: null`) — applies the new body with `blocksToYXmlFragment` (a
**diffed, in-place** fragment update, the same routine a mounted editor's binding
uses for local edits — *not* a doc rehydration), waits for the server ack, and
disconnects. One path covers every state: note open locally (server echoes to
the open editor), open by a teammate (broadcast), closed (persisted for the next
open), never opened (fragment populated; the REST seed then correctly skips).
**genos-collab needed zero changes** — the headless client is just another
authenticated client.

**Task bodies had the same gap and no bridge at all** (MIP-694): the agent /
MCP `update_task` rewrote `TaskMaster.content`, but the editor renders the Yjs
doc `task-body:<id>`, so any task that had ever been opened kept its old body
on screen, and the next keystroke autosaved the old body back. A client-side
fix like the note one can't cover an MCP write, because there's no browser
in that loop. So this one is **server-side**:
after the row commits, genos-api (`origin/services/collab_push.py`) posts the
stored blocks to genos-collab's `POST /internal/documents/replace-blocks`
(`bodyReplace.js`), which applies them through a Hocuspocus direct connection
with the same diffed `blocksToYXmlFragment`. Open editors get a broadcast,
stale IndexedDB replicas converge on their next sync, and the doc's comment
threads are untouched. Auth is a 60-second HS256 JWT signed with the shared
JWT secret and carrying `aud: "genos-collab-internal"`, which a user token
can't satisfy. It's best-effort: with collab down or `COLLAB_INTERNAL_URL`
unset, the body still saves and that one write stays stale on screen.
Re-sending a body pushes again (the block ids are fresh), which is the repair
for docs that went stale before this shipped. MCP `update_note` still has
the old gap, because its only bridge is the browser (filed separately).

### Note-body entity links (#55 / #71)

The agent already cites entities everywhere with a token grammar (`task:12`,
`project:5`, `milestone:7`, `note:personal:50`, `chat:pm:<id>:thread:<id>`).
`entity_links.resolve_note_entity_link(token, team_id=)` maps those to the
canonical `/workspace/...` routes; `markdown_to_blocks` resolves both
`[prose](task:12)` and bare `[task:12]` into real links at save time
(team-scoped; unresolvable or foreign tokens degrade to prose — never a dead
link). The links work in-app because every note editor already routes anchor
clicks through the URL-link modal. Plan notes now open their Goal section with a
link back to the task they plan.

---

## Testing discipline

- **Container unit tests** (run inside the local docker stack, any service):
  `python manage.py test origin` — full suite green at each PR (1229 tests at
  last count). Frontend `vitest` (1095+ tests).
- **Live-LLM behavior evals** in the genos-api container:
  `python manage.py agent_eval --case <id>`. Write proposals are asserted with
  `pending_tools_contains` (a paused write emits no `tool_call_start`). New eval
  sections: **W** (task planning) and **N** (note flows). Every change re-runs
  the prior sections to catch routing regressions.
- **Rollout** is dark-launchable via the `AGENT_DISABLED_TOOLS` env kill-switch.
  Prompt-routing changes revert independently — prefer reverting the prompt PR
  over disabling a tool (disabling `update_note` would also kill folder moves).

See `../spotlight/SPOTLIGHT_EVALS_CI.md` for the eval framework and CI deploy
gate.

---

## Wave 3 — Remaining (not started)

The note-writing machinery (research / plan / refine, and the Yjs-safe apply)
unlocks two more roadmap items:

1. **Docs freshness.** The agent finds stale notes/docs related to a topic and
   *proposes updates*, built on the same version-snapshot + Yjs-safe apply the
   refine flow already uses. The hard parts (safe in-place note edits, approval
   previews) are done — this is mostly retrieval ("what's stale / related to
   X?") + prompting + evals.
2. **External connectors (Slack first).** Bring outside sources into the same
   propose → approve loop. A separate project — the current agent is
   deliberately scoped to the Genos workspace + Tavily web search.

---

## Related docs

- `../spotlight/SPOTLIGHT_ARCHITECTURE.md` — the agent's tool registry,
  pause/resume approval protocol, and controller.
- `../spotlight/SPOTLIGHT_AGENT_CHANGE_SAFETY.md` — the write-tool approval model.
- `../spotlight/SPOTLIGHT_EVALS_CI.md` — the eval suite + CI deploy gate.
- `../spotlight/SPOTLIGHT_DEMO_VIDEO_SCRIPT.md` — demo prompts for these
  features (Acts VII–IX).
- `12_agent_phase10_implementation.md` … `14_agent_phase13_14_implementation.md`
  — the preceding agent-phase build-out (tools, approval flow, evals) this wave
  builds on.
