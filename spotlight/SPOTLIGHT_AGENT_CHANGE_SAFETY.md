# Agent change safety — shipping new tools & logic to prod

How we make sure a **new agent capability** (a new tool, a new controller
behavior, a new event on the wire) actually works — and is safe — in production.

- **The existing gate** ([`SPOTLIGHT_EVALS_CI.md`](SPOTLIGHT_EVALS_CI.md),
  `.github/workflows/agent-evals.yml`) answers **"is the model + retrieval still
  good?"** — *regression* safety on a fixed capability set.
- **This doc** answers a different question: **"is this new capability correct,
  safe, wired end-to-end, and observable?"** — *change* safety. It's the
  release-engineering complement to the eval gate.

They're different risk classes with different failure modes, and the current
CI/CD covers the first much better than the second.

---

## 1. Two questions, two risk classes

| | Regression safety (already covered) | Change safety (this doc) |
|---|---|---|
| Question | Did we break the current agent? | Is the *new* thing correct + safe? |
| Trigger | Any change (model swap, retrieval tune) | Adding/altering a tool or controller logic |
| Guard today | Retrieval hard gate + judge + F2 sampling | Mostly reviewer diligence |
| Blast radius of a miss | Quality dips | Wrong data, **data corruption** (writes), a broken client, a silent no-op |

The retrieval gate is deterministic and enforced; the behavior/judge suite is
non-deterministic and report-only (one case per PR). Neither is designed to
answer "does *this specific new tool* return the right rows, refuse cross-team
access, and require approval before it writes?"

---

## 2. Failure modes a new capability can ship today

Concrete ways a change passes the current gate and still breaks (or endangers)
production:

| Failure mode | Why the current gate misses it | Guard (see §4/§5/§6) |
|---|---|---|
| New **write** tool mis-flagged `requires_approval=False` | Retrieval evals never call it; the 1-case behavior smoke won't hit it | **NOW**: deterministic `requires_approval` REGISTRY test |
| New tool leaks another team's data (ACL from LLM args, not `ctx`) | No per-tool ACL assertion; behavior evals judge answers, not authz | **NOW**: ACL test in the new-tool DoD |
| New **read** tool returns user text **unwrapped** by `wrap_workspace_content` | Reopens the prompt-injection hole; invisible to every retrieval/behavior eval | **NOW**: injection-boundary item in the DoD |
| New NDJSON event type / renamed field breaks the frontend stream client | Backend evals never load `genos-frontend`; the `AgentEvent` union is matched by hand | **NOW**: cross-repo event-name contract test |
| Malformed tool schema (bad JSON Schema, non-identifier name) | Only surfaces at request time against the live model | **NOW**: generic structural REGISTRY test |
| New logic changes *which* tools fire on real queries the fixture doesn't cover | Fixed seeded fixture ≠ real query distribution | **SOON**: tolerant trajectory diff; **LATER**: prod-run replay |
| New external/expensive tool bypasses quota/tier accounting | Quota is wired per-feature, not auto-derived | **NOW**: quota-wiring item in the DoD |
| A bad capability reaches every user with no quick off-switch | Disabling = code change = full redeploy | **NOW**: fail-open per-tool dark-launch flag |
| New deploy boots but the new path 500s on a real query | Cloud Run health check only proves the process booted | **SOON**: post-deploy real-query smoke |

---

## 3. TL;DR — if you do only three things

Do these now; they're each roughly a day and they close the highest-blast-radius,
already-experienced holes:

1. **§4.1 Structural + `requires_approval` REGISTRY tests** — two generic,
   parametrized, *deterministic* gates that auto-cover every current and future
   tool. Turns "we hope the new write tool is flagged" into a red build.
2. **§4.2 New-tool Definition of Done** — a short checklist (ACL, injection wrap,
   approval, quota, ship-with-an-eval-case) so every future tool is safe *by
   construction*, not by reviewer memory.
3. **§4.3 Cross-repo NDJSON event-name contract** — the one break that is purely
   a coordination problem across two repos (it already needed hand-coordination
   when `tool_call_pending_approval` landed) and reaches prod as a dead UI.

Everything else in §4–§6 is real but lower-leverage or higher-cost; §7 says
explicitly what to defer and why.

> **Implementation status (2026-07-05):** §4.1+§4.2 → genos-api#19 ·
> §4.3 → genos-api#20 + genos-frontend#16 · §4.4 → genos-api#21 (env var
> `AGENT_DISABLED_TOOLS`) · §4.5 → genos-api#22 · §5.1 → genos-api#23
> (baseline bootstrap pending — run the `agent-trajectory-diff` workflow
> with `write_baseline=true` and commit the artifact) · §5.3 →
> genos-api#24 + [`../operations/ROLLBACK.md`](../operations/ROLLBACK.md).

---

## 4. Do now (cheap, high-leverage, mostly deterministic)

### 4.1 Generic REGISTRY contract tests

One test file, parametrized over `REGISTRY` (`origin/search_engine/agent/tools/`,
genos-api). Two deterministic assertions — both **gate-able** (they can block CI
without flapping, unlike anything model-driven):

- **Structural**: for every tool — `parameters_schema` is valid JSON Schema,
  `name` is a valid identifier, `description` is non-empty, `requires_approval`
  is a bool. This auto-covers every future tool with **zero per-tool authoring**.
- **Write-flag** (the silent-corruption guard): every write-shaped tool —
  name prefix `create_` / `update_` / `delete_` / `assign_` / `add_` — must have
  `requires_approval=True`. The controller already refuses to auto-execute
  approval-required tools (`controller.py` ~L1651/L2046), so this flag is the
  load-bearing safety property; assert it rather than trusting the author to set
  it. (The *behavioral* "model shouldn't fire a write on a read-only query"
  check is inherently flappy — it belongs in the report-only trend, §5.1, not
  as a gate.)

Cost: ~half a day. Value: closes the two worst silent failures for all 53 tools
at once.

### 4.2 New-tool Definition of Done

A checklist in the tools README / PR template. Every new tool ships with:

- [ ] **ACL test** — call with a foreign `team_id`/`user_id` in `ctx`; assert no
  cross-team rows leak. (Tools take authz from `ToolContext`, *never* from LLM
  args — `tools/base.py` — so the test pins that invariant per tool.)
- [ ] **Injection boundary** — if it returns user-authored free text, it wraps it
  in `wrap_workspace_content(...)`. Assert the wrap. Forgetting it silently
  reopens the prompt-injection hole. Text fetched from the internet uses
  `wrap_web_content(...)` instead (MIP-723). The same holds for a *per-ask block*
  (not a tool result) that puts someone's words in the prompt, such as a chat
  message, a selected passage or the task a conversation is about (MIP-1058, `agent/ask_refs.py`;
  MIP-1057, `agent/task_context.py`): clean the text,
  cut it, then fence it with `fence.wrap`, in that order; put what the server says
  (ids, enums, a "cut" notice) outside the fence; keep it out of the
  `USER-PROVIDED REFERENCES` block, which a resumed run replays as sent with no
  access check; and test that a message the asker cannot read reads exactly like
  one that does not exist (same prompt, same stream, same queries, same log lines).
  A block that is rebuilt for the leg after an approval (the task's, the message's) keeps an
  ID on the run row and reads the object again as the asker may read it then; a test
  compares the whole prompt of a leg whose object was deleted with one whose access was lost.
- [ ] **Egress** — if any argument leaves Genos (a third-party query, a URL
  fetched), it goes through the `agent/egress.py` check the way `search_web`
  does. Retrieved text can steer the model into putting private data in
  that argument, so the check has to run before the call goes out.
- [ ] **Can't be undone (MCP)** — if it destroys something that can't be recovered, mark it
  `destructive=True` in `views/public/mcp/tools.py`. On MCP, a key must then be
  opted in with `allow_destructive` to call it (MIP-723). This is the MCP opt-in
  only: whether the in-app card offers **Undo** is a separate map, in the item
  after next.
- [ ] **Edit before approving** — a tool that requires approval gets an entry in
  `EDITABLE_FIELDS` (`origin/search_engine/agent/approval_edits.py`): the plain
  values a person may fix on the card (a title, a date, a body), or an explicit
  `_NONE`. Never a target id, a person or a pick from a list. A listed field's
  rule must be at least as strict as the tool's own. `test_agent_approval_edits`
  fails until the decision is made, and runs one value through the allow-list and
  through the real tool (MIP-889).
- [ ] **Undo (in the app)** — a tool that requires approval gets an entry in
  `UNDO_SUPPORT` (`origin/search_engine/agent/undo.py`): `full`, `partial` or
  `none`, with a reason code in `UNDO_REASONS` unless it is `full` (the card shows
  it before the person approves). A tool that can be undone returns its pre-image
  under `__undo__` only when `ctx.capture_undo`, and needs a handler in
  `undo_apply.HANDLERS`. `test_agent_undo_map` fails until the decision is made
  (MIP-889). The web client has three copies no test binds:
  [`AGENT_APPROVAL_EDIT_UNDO.md`](AGENT_APPROVAL_EDIT_UNDO.md) §4.
- [ ] **`requires_approval=True` for any write** (enforced generically by §4.1,
  but call it out so the author sets it deliberately).
- [ ] **Quota/tier wiring** — external or expensive tools (web, LLM-heavy) are
  added to the quota/tier accounting (`MODEL_DAILY_QUOTAS` / tier config), not
  left uncounted.
- [ ] **Ships with at least one eval case** — a behavior case exercising it
  (eval-first is already the house rule; [`SPOTLIGHT_EVALS_CI.md`](SPOTLIGHT_EVALS_CI.md) §6.1).

Backfilling ACL/mutation tests for the existing 53 tools is **not** part of NOW —
it's opportunistic (§5.2). The DoD only binds tools going forward, which is where
the risk is.

> Write-tool mutation tests are straightforward: run under Django's transactional
> `TestCase`, execute the tool's `run(...)`, assert the row changed, and let the
> per-test rollback undo it. No fixture cleanup needed.

### 4.3 Cross-repo NDJSON event-name contract

The backend emits event `type`s ad-hoc in `controller.py` (`sources`,
`answer_delta`, `done`, `error`, `tool_call_start/result/error`,
`tool_call_pending_approval`); the frontend hand-mirrors them in the `AgentEvent`
union and the `dispatchLine` switch (`genos-frontend/src/services/agentApi.ts`).
Nothing binds the two.

Fix: a **checked-in canonical event-name list** (one file), plus a test in *each*
repo asserting its set matches — genos-api asserts every emitted `type` is in the
list; genos-frontend asserts every `AgentEvent` type is in the list. A new
terminal event added on one side without the other fails a build instead of
shipping a stream the client silently mishandles (the `streamClosedCleanly`
invariant in `runNdjsonStream` depends on knowing every terminal event).

> **Known limit:** a name-level check catches new/removed/renamed *events* — the
> highest-value case. It does **not** catch a field rename *within* an event
> (`dispatchLine` reads `evt.step`, `evt.approval_token`, …). The fields MIP-889
> added (`editable`, `undoable`, `undo_reason` on the pending approval; `edited`,
> `edited_arguments`, `undo` on the result) are exactly that kind, and so is the
> undo route, so nothing cross-checks them. Treat it as a
> tripwire for the event vocabulary, not a full schema contract. (Fields the server adds to `done` without a new
> event: `session_id`, `run_id`, `elapsed_ms`, `model_fallback`, and `dropped_references`, MIP-1058: the kinds an ask pointed
> at that were not used, only while `AGENT_PARITY_TOOLS` is on; MIP-1585 adds the same field to a `tool_call_pending_approval`
> event.) A shared typed
> schema (JSON Schema / codegen) is the LATER version (§7).

### 4.4 Per-tool dark-launch flag — **fail-open**

An env allowlist that can disable a single tool without a code change, so a risky
new capability has an instant off-switch (and can be shipped "dark" — registered
but off — then turned on deliberately). Aligns with the existing flag-gated
lever discipline.

> ⚠️ **Design it fail-open, or it becomes the footgun we just debugged.** A
> per-tool flag is env-and-service-scoped config — the *same shape* as the
> `CLAUDE_API_KEY`-set-on-one-service-not-the-other problem (see
> [`../operations/RAILWAY_DEPLOY.md`](../operations/RAILWAY_DEPLOY.md); env vars
> are per-service on Railway, and prod spans several services + GCP). If the flag
> means "disabled unless the var is set," a new tool silently vanishes on
> whichever env/service missed the var. So: **default ON when unset**, and **log
> the disabled set at startup** (`"agent tools disabled by flag: [...]"`) so the
> state is visible, not mysterious.

### 4.5 Nightly behavior + judge trend (report-only)

Today CI judges **one** behavior case per PR (cost + flappiness — right call for
a gate). But the full behavior/judge suite is the most direct "does the new logic
still produce good trajectories + answers" signal, and running it is *cheap*: a
scheduled cron invoking existing commands (`agent_eval --all --judge`), persisting
the trend. No new harness. This is the NOW slice of
[`SPOTLIGHT_EVALS_CI.md`](SPOTLIGHT_EVALS_CI.md) §6.2 — promote the trend now;
leave gating for later.

---

## 5. Do soon (moderate cost; when tool-add cadence or an incident justifies)

### 5.1 Tolerant trajectory snapshot in CI (report-only)

Diff *which tools fire* per fixture case so a PR reviewer sees the behavioral
delta of a logic/tool change. **Design the diff to tolerate model variance** — a
naive exact-sequence snapshot goes perpetually red (the whole reason behavior is
report-only) and gets rubber-stamped. Use a **set-of-tools-called** diff, or an
N-run distribution, and surface it as a PR comment, never a gate. If you can't
make the diff tolerant, don't build it — a flapping snapshot is worse than none.
(This is also where the report-only *false-write* behavioral check lives.)

### 5.2 Backfill contract/ACL tests for existing high-blast-radius tools

Opportunistically, writes first (the `create_/update_/delete_/assign_/add_`
set), then read tools that return workspace text. Not a big-bang backfill — pay
it down as you touch each tool.

### 5.3 Post-deploy real-query smoke + rollback runbook

The `deploy` job just `gcloud run deploy`s. Cloud Run's health check proves the
process **booted**; it does not prove `/api/v2/agent/ask` answers a real query.
Add a post-deploy step that POSTs one canned query against the new revision and
asserts a `done` event. On failure, a documented one-step rollback (§6).

### 5.4 Blocking tool-selection gate — once the gold is trusted

`agent_eval --metric-gate` (the Q0.4 tool-selection north-star) is observe-only
today because the multi-tool gold is still being validated
([`SPOTLIGHT_EVALS_CI.md`](SPOTLIGHT_EVALS_CI.md) §6.4). When that gold is
trusted, wiring it into CI makes *tool-selection* regressions block deploys, not
just retrieval — directly relevant to logic changes that shift tool choice. Kept
here (not NOW) because it depends on data we don't yet trust.

---

## 6. Rollback levers (know these before you need them)

| Change type | Fastest safe rollback |
|---|---|
| A risky **tool** | Flip its §4.4 dark-launch flag off — instant, no rebuild |
| **Logic** on GCP | Re-route Cloud Run traffic to the previous revision — instant, no rebuild |
| **Logic** on Railway | Redeploy the prior deployment from the dashboard |
| Anything | Revert the PR → the eval gate re-runs → auto-redeploy |

Exact commands for each lever:
[`../operations/ROLLBACK.md`](../operations/ROLLBACK.md). The GCP deploy
pipeline also auto-reverts traffic itself when the §5.3 post-deploy
smoke fails.

---

## 7. Deliberately deferred (and why) — the "not now" answer

These are real and worth doing eventually. They are **not** now, on purpose —
each has a prerequisite or a cost that outweighs the current risk at this stage
(MVP, small team, one maintainer merging PRs). Listing them here makes the
deferral a decision, not an oversight.

- **Pre-deploy shadow / replay of real prod runs.** Sample N recent `AgentRun`s
  and re-run them against the new controller/tools, diff trajectory + answer.
  This is the *highest-confidence* answer to "does new logic work on the queries
  users actually ask" — the fixed fixture can't cover that distribution. Deferred
  because it needs a replay harness, care with prod data / PII, and a write-tool
  **dry-run** mode (you can't replay a real `create_task` for real). Revisit when
  tool-add cadence is high or after the first "passed evals, broke in prod"
  incident — that incident is the signal this has paid for itself.
- **Per-tool production SLOs + paging.** Extend F2 online sampling
  ([`SPOTLIGHT_EVALS_CI.md`](SPOTLIGHT_EVALS_CI.md) §6.5) to per-tool call rate,
  error rate, latency, and approval-reject rate, with alerting. Deferred until
  there are enough tool calls per tool for a rate to be meaningful; the §4.5
  aggregate trend + §4.4 kill-switch cover the interim.
- **Progressive delivery (canary cohorts).** Cloud Run revision traffic-split +
  per-cohort tool enablement (dogfood → beta tier → all). Deferred: the §4.4
  fail-open flag gives most of the safety (dark-launch + instant off) at a
  fraction of the cost; full cohort routing is worth it only once a change is too
  risky for all-or-nothing even behind evals.
- **Shared typed event schema (codegen).** The airtight version of §4.3 —
  generate the `AgentEvent` types + backend validators from one schema so field
  renames are caught too. Deferred: the name-level tripwire (§4.3) catches the
  common break for near-zero cost; codegen is only worth it if field-shape drift
  starts biting.

---

## 8. References

- Regression gate + eval refinement roadmap:
  [`SPOTLIGHT_EVALS_CI.md`](SPOTLIGHT_EVALS_CI.md),
  [`SPOTLIGHT_QUALITY_ARCHITECTURE.md`](SPOTLIGHT_QUALITY_ARCHITECTURE.md).
- Tool contract: `origin/search_engine/agent/tools/base.py` (genos-api) —
  `Tool`, `ToolContext`, `ToolError`, `requires_approval`,
  `wrap_workspace_content`.
- Controller (event emission, subsetting, approval): `origin/search_engine/agent/controller.py`.
- Editing a write before approving it, and undoing an approved one:
  [`AGENT_APPROVAL_EDIT_UNDO.md`](AGENT_APPROVAL_EDIT_UNDO.md).
- Wire protocol (frontend): `genos-frontend/src/services/agentApi.ts` —
  `AgentEvent`, `runNdjsonStream`, `dispatchLine`.
- Deploy + per-service env pitfalls:
  [`../operations/RAILWAY_DEPLOY.md`](../operations/RAILWAY_DEPLOY.md),
  [`../operations/GCP_MIGRATION.md`](../operations/GCP_MIGRATION.md).
