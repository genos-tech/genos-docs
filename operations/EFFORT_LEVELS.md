# Effort levels — provider + Low/Medium/High instead of model picking

**Status:** **LIVE in production** (`AGENT_EFFORT_LEVELS=true` since 2026-07-27; `AI_CREDIT_MODEL_AS_BUILT.md` is the flag-state tiebreaker). Since the UX tier model flip (2026-07-31) `resolve_user_effort` also clamps to the tier's `max_effort` ceiling (free=low / core=medium / pro+=high) — clamp, never 403. DEFAULT_EFFORT moved medium→low for preference-less users (api #204, 2026-07-28), superseding the MEDIUM INVARIANT's no-preference story below.
genos-api #155/#156/#157/#158, genos-frontend #259/#260. **Do not flip
the flag in prod until the eval gates in §5 have run.**

Users pick a **provider** (Gemini / Claude / GPT) and an **effort**
(Low / Medium / High) in Settings. The backend maps that to a synthesis
model plus loop parameters, and pins the mechanical sub-process LLM
calls to the provider's cheapest rung. Users never see model names.

---

## 1. The contract, in one table

Everything below derives from `genos-api/apis/llm_models.yaml`
(`efforts:` + `subprocesses:` sections; loader `apis/llm_catalog.py`).

| | Low | Medium | High |
| --- | --- | --- | --- |
| synthesis model | provider **rung 0** | **rung 1** | **rung 2** |
| `max_steps` | 6 | 10 | 10 |
| rewrite variants | 1 | 3 | 3 |
| reranker | on (pinned rung 0) | on (pinned rung 0) | on (pinned rung 0) |
| critique budget¹ | 1 | 2 | 2 |
| output cap | 4096 | provider default | provider default |
| `thinking_budget`² | 0 | null (model default) | null |
| `loop_rung`³ | null (single-model) | 0 (plan on rung 0) | null |

¹ Only consulted when `RAG_AGENT_SELF_CRITIQUE` is on (off by default).
² Gemini-only; inert until `AGENT_THINKING_BUDGETS` is on. Medium's
value is decided by A/B, and **0 was rejected** (abstention halved
despite a −45% latency win) — see
`AGENT_COST_OPTIMIZATION.md`.
³ The two-tier loop (B3 split steered per effort): planning steps on
`loop_rung`, synthesis on the effort's own rung. Inert until
`AGENT_TWO_TIER_LOOP` is on; `RAG_PLANNING_MODEL` env wins over it.

**`rung` is a LIST INDEX** into the provider's cheapest-first model
list, clamped to the list end — NOT the `class` cost bucket (gemini is
class light/light/middle; a class-keyed mapping has no gemini "high").
The boot-time price-order assert is what keeps list position meaningful
as a quality ladder.

## 2. The medium invariant — why the flip is safe for default users

**Medium is byte-identical to today's default experience**: rung 1 is
the `GEMINI_MODEL` server default, and every medium parameter equals
its env default. This is machine-checked —
`test_llm_catalog_yaml.test_MEDIUM_INVARIANT_*` ties the YAML's medium
profile to the live settings defaults and fails CI if either side moves
without the other. Users with no saved preference default to medium, so
the flag flip provably changes nothing for them **except** the
sub-process pins (§3), which is what the eval gate exists for.

Consequences of the invariant:

- Editing the **medium** profile = changing the default experience →
  re-run the eval gates. Low/high are tunable freely (opt-in modes).
- A new default model in settings.py must move medium's rung mapping
  with it (usually automatic — rung 1 IS the default — but CI checks).

## 3. Sub-process pins

One ask fires several LLM calls beyond the loop (LLM_SPEND_MAP.md §2).
Under the flag, the mechanical ones stop inheriting the user's
synthesis model:

| call | today (flag off) | flag on |
| --- | --- | --- |
| query rewrite | inherits the user's model — Opus users pay Opus for keyword variants | user's provider **rung 0** |
| rerank | inherits | user's provider **rung 0** |
| thread/note/rolling summaries (ask path) | **server default, by accident** (they run before `set_llm_choice`) | user's provider **rung 0**, deliberate |
| summaries (standalone views) | user's model | user's model (unchanged — that's what those views charge quota against) |

Precedence, highest first: `RAG_REWRITE_MODEL` / `RAG_RERANKER_MODEL`
env (the **per-subprocess rollback lever** — no deploy needed) → the
rung pin (flag on) → inherit (flag off). Pins are same-provider by
construction, so no cross-provider adapter hazard.

## 4. What each layer reads

- `resolve_user_effort` (`llm/choice.py`): provider (validated) +
  effort (explicit ∥ **derived from the legacy saved model's rung** ∥
  medium) → `LlmChoice(provider, model, effort)`. The legacy
  `preferred_llm_model` is never written by the effort path — it is the
  rollback substrate; flag off reads it exactly as before.
- `active_effort_profile()` — None ⇒ legacy env values. Every consumer
  (loop max_steps, critique budget, rewrite variants, reranker gate,
  output cap) treats None as today's behavior.
- `/agent/models/` — emits `current.effort` + `efforts[]` **only when
  the flag is on**; the payload's shape is the frontend's render switch
  (effort picker vs legacy model picker). No FE flag; deploy skew is
  safe in both directions.
- Quota — **unchanged**: still keyed on concrete model ids; an effort's
  usage row is the mapped model's counter. `MODEL_QUOTA_FALLBACK`'s
  cheaper-model walk now reads as effort demotion.

## 5. Flip runbook (staging → prod)

1. **Eval gate 1 — sub-process pins** (affects everyone): run the
   spotlight evals (cases.yaml + retrieval + summary cases) inside the
   api container, flag-off vs flag-on at medium. Gates: judge score and
   `tool_recall` within noise; rewrite/rerank latency (AgentLlmCall
   `purpose` rows) improved or equal. Regression → point
   `RAG_REWRITE_MODEL`/`RAG_RERANKER_MODEL` at the old inherit behavior
   per-subprocess and investigate.
2. **Eval gate 2 — the low profile**: same cases forced low. Bar:
   "acceptable opt-in fast mode", NOT parity — hard-gate only
   catastrophics (tool_recall floor / judge floor). Record the delta.
3. Set `AGENT_EFFORT_LEVELS=true` in staging
   (`genos-platform/docker/.env` locally + compose passthrough;
   Terraform env for GCP). Smoke: Settings shows the effort picker;
   PATCH round-trips; one ask per provider × effort; per-effort usage
   rows move; 429 copy names efforts; quota fallback demotes.
4. Prod flip. Watch for a week: `AgentLlmCall` model mix by `purpose`
   (rewrite/rerank should be all rung-0 models), p50/p95 latency by
   effort, 429 rates by category.
5. Rollback = flag off. Nothing is migrated destructively; saved
   efforts simply stop being read.

## 6. Known non-goals / deferred

- **Dynamic per-query tool subsetting stays OFF.** Already built
  (`RAG_TOOL_SUBSETTING`), already A/B'd, regressed `fetch_pm_chat` on
  the pro model (SPOTLIGHT_Q0_Q2_PROGRESS.md:151) — and varying the
  declarations breaks the cached prompt prefix. Tool grouping ships as
  registry metadata + generated prompt sections instead (api PR-A5).
- Claude prompt caching (`cache_control` on the tools block) is a
  separate PR (A6); implements LLM_TIER_COST_OPTIMIZATION.md §8.2.
- Per-effort thinking budgets / temperature: the `GenerationParams`
  dataclass is the extension point; nothing set today.
- `RAG_PLANNING_MODEL` (B3 split) is orthogonal and still inert; its
  openai guard bug was fixed in #155.

## 7. Model-swap interplay

`MODEL_SWITCHING.md` §B5 still applies unchanged — swap models by
editing the provider lists. Effort mappings follow automatically
(rung = position). Only remember: **rung 1 of the default provider IS
the default experience** (medium invariant), so swapping that slot =
changing the default model = the usual eval bar for a default change.
