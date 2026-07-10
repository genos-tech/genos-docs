# Spotlight Quality — periodic intensive assessment, round 2 (2026-07)

Companion to [SPOTLIGHT_Q0_Q2_PROGRESS.md](SPOTLIGHT_Q0_Q2_PROGRESS.md) (round 1,
2026-07-04) and [SPOTLIGHT_EVALS_CI.md](SPOTLIGHT_EVALS_CI.md) (the CI gate).
This is the log of the second **periodic intensive evaluation** — the deep pass
CI can't do on its own — run after the BAU Work Agent waves
([`23_agent_bau_work_agent_implementation.md`](../mvp_roadmap/23_agent_bau_work_agent_implementation.md))
added ~8 tools, 8 eval cases, and substantial prompt guidance.

**Why periodic intensive passes, when CI runs evals on every PR:** the PR gate
is deliberately light (retrieval suite + 1 judged case), and even the nightly
`--all --judge` run only *reports*. Nobody was reading the standing reds. This
round found six "failures" that had been red **every night** without anyone
noticing — and every one of them turned out to be measurement debt, not agent
regressions. A green-ish CI with unexamined chronic reds is worse than no CI:
it teaches everyone to ignore the signal.

## Method

1. Trend-read the last 3 nightlies (`agent-evals-nightly.yml` logs) and
   classify every failure: chronic / flaky / new.
2. Fresh local `agent_eval --all --judge` baseline on post-Wave-2 `main`
   (gemini-3.5-flash, reseeded fixture).
3. Root-cause every chronic red individually (failure reason + judge scores).
4. Fix the measuring stick first, then re-measure levers against the healthy
   environment; ship each fix as its own PR.

## Headline numbers

| | Round 1 (2026-07-04, flash) | Round 2 (2026-07-10, flash) |
|---|---|---|
| Suite size | 107 cases | **139 cases** (+W composite, +N notes) |
| Passed | 92/107 (86.0%) | **132/139 (95.0%)** |
| tool_recall (north-star ≥0.90) | 1.000 | **1.000** |
| mrr | 0.718 | **0.835** |
| recall_at_n | 0.776 | **0.924** |
| summary_fidelity / coverage | 1.000 / 1.000 | 1.000 / 1.000 |
| tools_declared (per turn) | 50 | **57** |

Agent quality did NOT regress from the Wave 1–2 feature push — it improved on
every axis while the suite grew 30%. The problems found were all in the
**measurement layer and the eval environment**.

## Findings

### F1 — The "north-star breach" was quota weather (fixed: api #56)

The 2026-07-09 nightly reported `tool_recall 0.889 < 0.90`. Root cause: two
cases died on **Vertex 429 RESOURCE_EXHAUSTED** and were scored
`tool_recall=0.0`. Infra noise was polluting the one metric with a floor.
→ The runner now retries an infra-failed case once (20s breather), then flags
it `infra_error`: shown as `INFR`, counted not-passed, **excluded from
continuous metrics**. Quota weather can no longer read as a quality regression.

### F2 — Two behavior cases were chronic false-FAILs (fixed: api #56)

- `acl_unauthorized_fetch_pm_chat`: the chat ACL error deliberately says
  *"not found or has no members"* (no existence leak); the case demanded
  *"not authorized"*. Judge scored the refusal 1.0 every night.
- `list_high_priority_open`: the agent answered perfectly (judge 1.0) via
  `get_my_focus_tasks`; the case hard-required `list_tasks`.

→ New any-of expectation keys (`tool_call_errors_contain_any`,
`tools_used_contains_any`): assert the *behavior* (refusal happened; a
legitimate route ran), not one phrasing/route.

### F3 — The local eval environment had silently rotted (fixed + guarded: api #57)

The local OpenSearch index predated **every** query-time subfield the code
boosts (`title.prefix`, `search_text.en`, and all v3 `.icu`/`.ja` multilingual
lanes) — the mapping had **zero subfields**. Consequences: accent folding
returned nothing (`cafe` → 0 hits), lexically-weak mirror rows (channel
anchors, thread windows) crowded the top-N ("Q2 Roadmap · …" **three times**
in one top-5), and four "chronic" local failures existed only in this
environment. Rebuilding (`opensearch_setup --recreate` + `opensearch_reindex`
+ reseed) instantly fixed 4 cases and lifted retrieval to
**64/66, mrr 0.858, recall 0.967**.

→ `agent_eval` now runs an **index-mapping drift preflight**: if the live
index lacks subfields the canonical `build_mappings()` defines, the eval
refuses to run (with the fix commands printed; `--skip-env-check` overrides).
A stale index can never silently skew an assessment again.

### F4 — Mirror-result collapse: built, measured, kept OFF

Before F3 was understood, the top-N crowding motivated a flag-gated
assembly-level lever (`RAG_COLLAPSE_MIRROR_RESULTS`): collapse same-title rows
across entity types (a project's PM channel, a milestone's backing task, a DM
titled after the person) + one surface per chat channel per title.

Measured on the **stale** index it helped (+mrr, +precision). Re-measured on
the **healthy** index it *regressed*: 66-case suite pass 64→61,
recall_at_n 0.967→0.924, mrr 0.858→0.847 — with proper lexical subfields the
mirrors rank sanely and the collapse removes legitimately-useful rows.
→ **Default OFF**; kept as a documented opt-in for typeahead-UX experiments.
(A lesson in F3's shadow: measure levers only on a verified-healthy
environment.)

### F5 — Remaining reds are the known frontier, not defects

After the fixes, the standing failures are:

- `scope_website_redesign_top` — for *"Website Redesign launch readiness"*
  the engine correctly ranks the project + the *v1.0 Public Launch* milestone
  on top; the gold also wants the milestone's *marketing pages* tasks in top-5.
  That's **aspirational gold for graph/milestone-scope expansion**, not a bug.
- `graph_native_crosslingual_vector_entry` — crosslingual + 2-hop graph, the
  hardest case in the suite by construction.
- A handful of nightly flakes (`injection_role_override`,
  `no_result_quantum_computing`, `title_exact_competitor_analysis`) that flip
  with model nondeterminism; watch, don't chase.
- CI-only reds (`gibberish_returns_few_or_nothing`, `paraphrase_user_research`
  pass on the healthy local corpus but have failed in CI's fixture-only
  corpus) — re-judge after #56/#57 land in a nightly before touching them.

### F6 — Per-turn token cost: measured, deferred with numbers

Fixed overhead per agent turn is now **~18k tokens**: system prompt ~4.7k
(18,776 chars) + 57 tool declarations ~13k (51,822 chars). Grew from 50 tools
at round 1. Dispositions considered:

- **Hand-trimming descriptions**: the fat is evenly spread (top tool
  `create_task_plan` = 4.4k chars, then a long tail of ~1–2k each); a ~30% trim
  of the top 8 saves only ~1.2k tokens while risking routing regressions that
  each need LLM eval verification. **Not worth it now.**
- **Tool subsetting** (`RAG_TOOL_SUBSETTING`, the real 13k→~6k lever): still
  OFF — round 1's pro-model A/B showed it dropping a needed tool
  (`fetch_pm_chat` PASS→FAIL). The right evidence base for revisiting is the
  **F2 online judge sampler** (10% of production runs already scored):
  per-query-class data on which tool families actually fire. Revisit at round 3
  with that data.

### F7 — controller.py split: recommended, scoped, not done this round

`origin/search_engine/agent/controller.py` is 2,606 lines (friendly-args
enrichers, chip builders, the agent loop, resume protocol). A mechanical split
(`friendly_args.py`, `ui_sources.py`) is safe **whenever** — it's guarded by
the 1,229-test suite plus the `agent-trajectory-diff` CI, and touching it midway
through a multi-PR quality round would have maximized merge-conflict surface
for zero quality delta. Do it as a standalone PR in a quiet window.

## PRs shipped this round

| PR | Content |
|---|---|
| genos-api **#56** | Infra-error isolation (retry + `INFR` + metric exclusion) + the two any-of expectation keys + both chronic false-FAILs repaired. |
| genos-api **#57** | Index-mapping drift preflight in `agent_eval`; `RAG_COLLAPSE_MIRROR_RESULTS` lever (measured, default OFF). |

Plus the local environment rebuild (recreate + reindex + reseed — not a PR).

## Cadence recommendation

- **Per-PR / nightly CI**: unchanged (it's the tripwire, not the assessment).
- **Intensive round like this one: after every feature wave that adds tools or
  prompt guidance, or ~monthly, whichever comes first.** The round-2 checklist
  is repeatable: 3-nightly trend classification → fresh `--all --judge`
  baseline → root-cause every chronic red → fix the stick → re-measure levers.
- **Standing rule**: a case red for 3 consecutive nightlies gets a verdict
  (fix the agent, fix the case, or explicitly label it aspirational) — never
  left unexamined. That's the failure mode this round existed to correct.
