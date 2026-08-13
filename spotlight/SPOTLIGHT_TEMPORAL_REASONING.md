# Temporal reasoning — can Genos answer "what happened, in what order?"

**Investigation, 2026-07-21.** Question asked: can the Spotlight / thread /
note agent take advantage of *time* information — specifically, can it answer
"what was the sequence of events that got task-A closed?"

**Short answer: no, and there are three separable reasons why.** None of them
is a model-capability problem; all three are missing inputs. Two are cheap to
fix, one is a deliberate product judgement.

> Scope note: everything below was read out of `genos-api` source on
> 2026-07-21. File/line pointers drift — re-grep before relying on them.

Companion reads: [`SPOTLIGHT_AGENT_LIMITATIONS.md`](SPOTLIGHT_AGENT_LIMITATIONS.md)
(the caps and knobs), [`SPOTLIGHT_ARCHITECTURE.md`](SPOTLIGHT_ARCHITECTURE.md)
(how the loop works).

---

## TL;DR

| # | Gap | Severity | Fix size |
|---|---|---|---|
| 1 | ~~The agent is never told what "now" is~~ **✅ SHIPPED (api #335)** | **High** — silently wrong answers | ~5 lines (shipped larger — see below) |
| 2 | No tool returns a single task's event history | **High** — the asked question is unanswerable | new tool, ~150 lines |
| 3 | Summary prompts never ask for chronology | Medium — output shape only | prompt edit |

Gap 2 is the direct answer to "how did we finally close task-A". Gap 1 is the
one that quietly corrupts answers *today*, on questions nobody thinks of as
temporal.

---

## Gap 1 — the agent has no idea what day it is

> **✅ Shipped 2026-08-13 (api #335).** Built at the `_drive_loop` funnel (not
> just `run_agent`), so a fresh run, a write-approval resume and the
> retrieval-capable critique (which re-enters the loop) are all grounded. The
> precision-only critique rewrite is the exception — a direct call under
> `AGENT_SELF_CRITIQUE_SYSTEM` carrying no `ctx`, so it gets no date line; it
> only rewrites an existing draft. See the **Fix** section below for how the
> shipped version refined the naive scope (per-user timezone; date-only for
> prompt-cache safety; fail-open; flag-gated on `AGENT_INJECT_CURRENT_DATE`).
> The analysis below is preserved as written on 2026-07-21.

`run_agent` builds the system instruction like this
(`origin/search_engine/agent/controller.py`, ~L1711):

```python
system_instruction = AGENT_SYSTEM_PROMPT
if system_extra:
    system_instruction = f"{AGENT_SYSTEM_PROMPT}\n\n{system_extra}"
```

`AGENT_SYSTEM_PROMPT` is a frozen string constant. **No current date or time
is injected anywhere in the agent path** — grepping the whole `agent/` package
(excluding `tools/`) for `timezone.now`, `today`, or `utcnow` returns nothing.

### Why this matters more than it looks

The model's only sense of "now" is its training cutoff. So:

- **Relative-date questions are unanchored.** "What did we close last week?",
  "is this overdue?", "how long has this been sitting?" — the model has to
  guess the current date to reason about any of them.
- **It fails silently.** There is no error, no abstention. The model produces a
  confident answer computed against the wrong "now". This is the worst failure
  mode: an answer that looks right.
- **Tool output makes it *look* grounded.** Several tools return real ISO
  timestamps — `fetch_task` stamps every comment with `ts`, `get_my_throughput`
  returns `closed_at`, `get_my_schedule` computes a real window server-side.
  The model gets true dates and then does arithmetic against a hallucinated
  present.

The date-taking tools work correctly precisely *because* they resolve
`timezone.now()` themselves, server-side (`get_my_schedule.py` L68–69). That's
the pattern to generalise.

### Fix

Inject the current date (and the user's timezone, if resolvable) into
`system_instruction` at run time — the one place all three surfaces funnel
through:

```python
today = timezone.localdate()
system_instruction = f"{AGENT_SYSTEM_PROMPT}\n\nToday's date is {today:%Y-%m-%d (%A)}."
```

Cheap, additive, no schema change, benefits every query on every surface.
Worth doing regardless of whether gaps 2 and 3 get built.

**Shipped as (api #335), with three refinements over the sketch above:**

1. **Per-user timezone, not server `localdate()`.** Agent context is personal
   scope, so `timezone.localdate()` (server zone) would give a Tokyo user the
   wrong "today" near the date boundary. The shipped `_current_date_line`
   resolves the asking user's zone via `origin.services.user_time`
   (`zone_for_user_id`) — the same personal-scope rule the date-taking tools
   already follow — and names it: `Today's date is 2026-07-31 (Friday) in the
   Asia/Tokyo timezone.`
2. **Date only, never the wall-clock time.** The line is part of the model
   prefix that the Gemini explicit cache and the OpenAI prefix cache key on; a
   per-second value would turn a guaranteed prefix hit into a guaranteed miss on
   every loop step. A date is stable for the whole day, and it is appended after
   the base prompt and any per-run `system_extra` so the cached head still hits.
   (It is no longer *last*: api #336 appends the answer-language directive after
   it. Both are per-user, low-cardinality tail lines, so the rationale holds.)
3. **Fail-open and flag-gated.** A malformed user id or unavailable DB degrades
   to the server day rather than 500-ing the ask (grounding is an enhancement,
   never a reason to break generation). Gated on `AGENT_INJECT_CURRENT_DATE`
   (default on) as a rollback lever. Tests: `origin/tests/test_agent_current_date.py`.

---

## Gap 2 — no tool exposes a task's event history

This is the literal blocker for the question that prompted this investigation.

### The data already exists, and it's good

`TaskActivity` (`origin/models/task/task_activity_models.py`) is a complete
per-task audit log, written automatically by signals in
`origin/signals/task_signals.py`. Every row carries
`action_type`, `field_name`, `old_value`, `new_value`, `metadata`, `actor`,
and `ts_created_at`, and there's a covering index on
`(task, -ts_created_at)` — the exact "this task's events, newest first" query.

The action vocabulary is genuinely rich enough to reconstruct a narrative:

```
created            status_changed     priority_changed    effort_changed
assignee_changed   reporter_changed   due_date_changed    description_edited
tags_changed       parent_changed     milestone_changed   sprint_changed
closed             reopened           deleted
comment_added      comment_edited     comment_deleted
attachment_added   attachment_removed
pr_linked          pr_comment_added
```

`closed` / `reopened` as first-class events, plus `pr_linked`, means the log
can answer "it was closed, reopened when QA failed, then closed again after
PR #214" — which is exactly the shape of question asked.

### What the agent can actually see today

| Tool | Temporal content |
|---|---|
| `fetch_task` | Current state + last 20 comments (each with `ts`). **No activity log, and not even the task's own `created_at`.** |
| `list_tasks` | `due_date` only — no created/closed/updated |
| `get_task_blockers` | Dependency graph, no timestamps at all |
| `search_knowledge_base` | `updated_at` per chunk |
| `get_my_throughput` | Reads `TaskActivity` — but **aggregates only**, and scoped to the caller |
| `get_task_throughput_stats`, `get_top_task_closers` | Same: `TaskActivity` reduced to counts |

So `TaskActivity` is *already wired into the agent* — three tools query it.
But every one of them collapses it to a number. **Nothing returns the
sequence.** Ask "how did we close task-A" and the best available grounding is
the current status plus 20 comments, from which the model will confabulate a
plausible-sounding narrative.

### Fix: a `get_task_timeline` tool

The read path is already built and can be copied nearly verbatim:

- **Query + ACL:** mirror `fetch_task` — tenant guard on `team_id`, then
  `task_acl_user_ids(project_id, assignee_id, reporter_id)`.
- **Serialisation:** `_serialize_activity` in
  `origin/views/task/task_activity_views.py` already produces a clean per-row
  dict. Drop the avatar field; the LLM wants `actor_name`, not `avatarImgPath`.
- **Noise control:** reuse `_collapse_description_edits` from that same view —
  it merges a run of consecutive `description_edited` rows by one actor into a
  single row with `grouped_count` + `grouped_first_ts`. Without it, one editing
  session floods the window with near-identical rows.
- **Suggested args:** `task_id` (required), `action_types` (optional filter —
  `["status_changed", "closed", "reopened"]` answers the status-history
  question in one call), `limit` (default ~40, chronological order).

Design notes worth deciding up front:

- **Order chronologically, not newest-first.** The existing view returns
  newest-first for a feed UI; a narrative reads better forward, and the model
  shouldn't have to reverse it.
- **Resolve actor ids to names** in the tool, the way `thread_summary.py`
  batch-resolves senders (L162–167). A timeline of UUIDs is unusable prose.
- **Prompt routing.** Add a cheat-sheet line to `AGENT_SYSTEM_PROMPT` —
  "how did X get done" / "what happened to X" / "why is X still open"
  → `get_task_timeline`. Per the prompt's own header comment, that
  routing section is the load-bearing part for tool-selection accuracy.

### Known coverage caveats

Worth stating in the tool description so the model doesn't over-claim:

- `TaskActivity` was added in migration `0088` — tasks that predate it have no
  history, and the tool should say "no recorded activity" rather than imply
  nothing happened.
- `actor` is `SET_NULL` and `PR_COMMENT_ADDED` / `PR_LINKED` rows have no actor
  by design (GitHub users aren't Genos users; the login lives in `metadata`).
- Bulk operations can be suppressed — `origin/services/activity_suppression.py`
  exists precisely to stop signal-created rows during teardown. Gaps are
  possible.

---

## Gap 3 — summaries have the timestamps but never use them

Interesting case: the input is already time-stamped, the prompt just doesn't
ask for it.

`_format_messages_for_prompt` in `origin/search_engine/agent/thread_summary.py`
(~L219) renders every message as:

```
[2026-07-18 14:32] Alice: we should roll back the migration
```

So the LLM **does** receive a fully-ordered, timestamped transcript. But
`_SUMMARY_SYSTEM_PROMPT` asks for exactly four things:

> Participants · Key topics · Decisions / blockers · Open questions

...and explicitly instructs "in order of **importance**". Nothing asks for
what happened *when*. The note variant is the same shape ("Key points: the
main ideas, in order of importance"), though notes have no per-block
timestamps to work with, so only the thread summary has an unused input here.

### Fix

Add a conditional chronology dimension to the thread summary prompt — e.g.
"**Sequence**: for threads that track work over time, a brief ordered account
of what happened, with dates." Conditional wording matters: a 6-message
design debate doesn't need a timeline, and forcing one produces padding.

**This is the riskiest of the three.** Thread summaries are cached and shared
across everyone with thread access (that's the whole point of the fingerprint
design), so a prompt change alters output for every user, and cached rows will
be inconsistent with fresh ones until they age out. Ship it separately from
gaps 1 and 2, and validate with `summary_cases.yaml` first.

---

## Suggested sequencing

1. **Gap 1 (date injection)** — smallest, highest silent-error reduction,
   independently useful. Land first. **✅ Done (api #335).**
2. **Gap 2 (`get_task_timeline`)** — the actual feature. Additive: a new tool
   can't regress existing routing except by competing for selection, which the
   trajectory evals will catch.
3. **Gap 3 (summary chronology)** — last, separately, behind eval review.

## How to validate

Per the eval-first convention, all three are testable before shipping:

- `origin/search_engine/agent/evals/cases.yaml` — add temporal cases
  ("what happened to TASK-N", "when was it closed", "how long was it blocked").
- `evals/trajectory.py` + `trajectory_baseline.json` — confirms
  `get_task_timeline` is actually *selected* for those phrasings, and that the
  new tool doesn't steal calls from `fetch_task` / `get_task_blockers`.
- `evals/summary_cases.yaml` — gate the gap-3 prompt change.

Run inside the api container.

---

## One thing that is NOT a gap

Worth recording so it doesn't get re-investigated: the retrieval layer isn't
the problem. `search_knowledge_base` carries `updated_at` per chunk, and the
per-entity fetch tools reach live ORM rows, not stale index copies. The agent
can *get* to current data. What it can't do is place that data on a timeline —
because nothing tells it where "now" is (gap 1) and nothing hands it the
ordered event list (gap 2).
