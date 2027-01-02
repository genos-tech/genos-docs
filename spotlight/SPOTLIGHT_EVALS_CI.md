# Evals in CI — the agent quality gate

How genos-api gates every deploy on Spotlight agent quality
(`.github/workflows/agent-evals.yml`), and how we grow the evals to keep
improving the agent.

- **The workflow**: `.github/workflows/agent-evals.yml` (genos-api).
- **The methodology it enforces**:
  [`SPOTLIGHT_QUALITY_ARCHITECTURE.md`](SPOTLIGHT_QUALITY_ARCHITECTURE.md) (the
  plan) and [`SPOTLIGHT_Q0_Q2_PROGRESS.md`](SPOTLIGHT_Q0_Q2_PROGRESS.md) (what's
  been measured).
- **One-liner**: every PR runs the eval harness against a deterministic seeded
  fixture; a merge to `main` deploys to Cloud Run **only if the quality gate
  passes**.

> **Status as of 2026-11-14 (MIP-1527 with genos-api #803, and MIP-1537 with #857 and #858): this
> page describes the original design; four things changed.** Read the sections below with these in mind.
>
> 1. **No deploy job, no push trigger** (#803 removed the push trigger and the smoke; #857 the deploy
>    job). The Cloud Run `deploy` job described in section 3 is gone (the GCP environment was destroyed on 2026-07-30; production deploys from Railway, from the branch `release`), and
>    the workflow no longer runs on a push to `main`: it runs on a PR that changes a retrieval
>    file or the workflow, weekly on `main`, by hand, or on a PR labelled `run-evals`
>    (`skip-evals` forces the skip). The one-case behaviour-and-judge smoke of section 3 step 4
>    is gone too: nothing in CI runs a live behaviour eval.
> 2. **A file-list gate, not a model-surface hash.** The `surface` job and its hash are
>    removed. The job `gate (which files changed)` reads the merge commit's changed files
>    (`scripts/agent_eval_gate.py`, stdlib only, no secrets, fails open) and skips the billed
>    steps unless a retrieval file changed; a PR that only edits the workflow itself skips
>    them for free. What the model reads (prompts, tool declarations) is guarded instead by
>    `origin.tests.test_agent_fingerprint_golden` in the normal required test run. Not covered
>    by a free test any more: numeric `SEARCH_ENGINE` knobs (`AGENT_MAX_STEPS`,
>    `GEMINI_MODEL`, `RAG_RERANK_INPUT_K`).
> 3. **`documented_red`.** A case in `retrieval_cases.yaml` can carry `documented_red:
>    "<evidence>"`: it still runs and shows `RED` (or `GRN!` when it passes, with a note to
>    remove the mark) but cannot fail the run. Five carry it, each red in 88 to 99 of the 99
>    successful runs of 2026-11-02..14: `graph_native_crosslingual_vector_entry`,
>    `gibberish_returns_few_or_nothing`, `scope_website_redesign_top`, `mention_todo_boost`,
>    `mention_entity_boost_control`. The summary prints `Gated (documented-red cases excluded)`
>    lines, and `scripts/retrieval_gate.py` reads only those, refuses to pass when they are
>    missing (an older harness), and fails when fewer than 70 cases are gated. **The floors are
>    now 58 of 70 passed, mrr 0.78, recall 0.84**, not the `45 / 0.65 / 0.65` of section 3 and
>    section 6; the margin over the observed minimum (62 passed) is still four cases, which a
>    Vertex 429 burst on the rewriter or embeddings can eat.
> 4. **No nightly or trajectory run.** `agent-evals-nightly.yml` and `agent-trajectory-diff.yml` (both disabled by
>    hand for months) and the nightly trend script are deleted; the "trended on a schedule" parts
>    of this page are a plan, not something that runs (the one schedule left is the weekly
>    retrieval run on `main`). `trajectory_baseline.json` and the
>    `agent_eval_trajectory` command stay as code. Which checks block a merge: see
>    [`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §4 (the branch ruleset is
>    active; `agent-evals` is not a required check).

---

## 1. Why it exists

The agent's quality (does it retrieve the right thing, pick the right tool, cite
faithfully?) can't be checked by unit tests — the outputs are model-generated and
semantic. So the project's discipline is **eval-first**: build the eval that
would show a change is good *before* building the change, and never ship a
retrieval/quality change without a measured delta. `agent-evals.yml` is where
that discipline becomes a **hard gate on deploys** — the "continuously improve
the AI" loop wired into CI/CD, so a regression can't silently reach production.

---

## 2. The two-track model (the key idea)

Agent evals split into two populations with very different reliability, and CI
treats them differently:

| Track | What runs | Deterministic? | In CI |
|---|---|---|---|
| **Hard gate** | The **retrieval** suite (`agent_eval --retrieval`) — BM25 + vector + RRF against the fixture. **Not LLM-free**: each case's `search()` also runs the query rewriter (one small Gemini call, `RAG_USE_QUERY_REWRITE`, default on) unless the case pins `rewrite: false` | Mostly: the index, fixture and scoring are fixed, the rewrite is not | **Blocks the deploy** on regression |
| **Report-only** | The **behavior** suite + **LLM judge** (real Gemini via Vertex — tool selection, generated answers, faith/cite/completeness scores) | No (model + tool choices vary run-to-run) | Surfaced/trended, **never blocks** |

The reason for the split: a hard gate must be **stable**. Retrieval scoring is
*mostly* deterministic (see the box below), so a large drop is a real
regression. Behavior/judge scores flap ±a few
points run-to-run (the model picks a different-but-valid tool, the judge grades
slightly differently) — gating on them would turn CI red on noise. So behavior +
judge are *observed*, not *enforced*, and the enforcement lives on the
retrieval core.

> **The retrieval gate is not LLM-free (MIP-860).** `run_retrieval_case` passes
> `rewrite=RAG_USE_QUERY_REWRITE` to `search()`, the flag defaults to `true`
> and no workflow sets it, so every case without `rewrite: false` asks the
> rewrite model for query variants first. The variants differ run to run, and
> that is why the gate's numbers move on identical code (`passed` 62-69, mrr
> 0.79-0.85 across `main` runs on 2026-11-01). A case whose verdict must not
> depend on an LLM sets `rewrite: false` in `retrieval_cases.yaml` (it can only
> turn the rewrite off, never force it on). `mention_project_boost` (and its
> `_control`) was the first: its query "analytics" never occurs in the target
> task, so the target was reachable only through a variant, and the case flipped
> with the LLM. Whether the whole gate should go rewrite-off is an open
> decision: it would make the gate deterministic but needs a new baseline and
> drops rewrite from what the gate covers.

---

## 3. How the workflow runs

**Triggers**: every `pull_request`, and every `push` to `main`. Concurrency-capped
per ref (a new push cancels the in-flight run).

**Auth — keyless, prod-parity.** It authenticates to GCP via **Workload Identity
Federation** (`google-github-actions/auth`) impersonating the deploy service
account (`roles/aiplatform.user`) — **no API keys stored in GitHub**. This means
CI calls the *same* Vertex AI (embeddings + Gemini) that production uses, so eval
numbers reflect prod behavior, not a stand-in.

**The `agent-evals` job:**

1. **Backing services** — spins up a Postgres 15 service container and runs the
   **production multilingual OpenSearch image** (pulled from Artifact Registry).
   The prod image matters: it carries the ICU + Kuromoji analyzers, so
   multilingual retrieval cases behave as they will in prod.
2. **Setup** — `migrate`, then `opensearch_setup` (creates the `knowledge_chunks_*`
   index with the correct `knn_vector` mapping — skipping this silently breaks
   vector search → `mrr=0`), then `agent_eval_setup --reseed` to load the
   deterministic fixture (a fixed-UUID demo team; see
   [`SPOTLIGHT_Q0_Q2_PROGRESS.md`](SPOTLIGHT_Q0_Q2_PROGRESS.md)).
3. **HARD GATE** — `agent_eval --retrieval`, then a small inline Python step
   parses the output and enforces three floors:

   | Floor (env var) | Value | Catches |
   |---|---|---|
   | `EVAL_MIN_PASS` | `45` | Fewer cases passing than baseline |
   | `EVAL_MIN_MRR` | `0.65` | Rank quality dropping (e.g. a dead vector lane → mrr 0) |
   | `EVAL_MIN_RECALL` | `0.65` | Gold entities falling out of the top-N |

   Below any floor → the step exits non-zero → the job fails → **no deploy**.
   The gate runs with `RAG_USE_RERANKER=false` on purpose: the LLM reranker adds
   a Gemini call per query (slow, non-deterministic, Vertex-quota-bound), so the
   gate measures the **retrieval core** (BM25 + vector + RRF, with the query
   rewrite still on; see the box in section 2). The floors sit
   *conservatively below* the reranked prod numbers (which add ~+0.12 recall) —
   they're tuned to catch a real break without flapping, not to enforce the
   production ceiling.
4. **REPORT-ONLY smoke** — `agent_eval --case simple_rag_wip_tasks --judge` runs
   **one** representative behavior case through the full loop (Gemini generation +
   tool use + judge) with `continue-on-error: true`. It proves the end-to-end
   agent path works on every PR without hammering Vertex with the whole behavior
   suite. The full behavior suite is meant to be trended on a schedule, not
   per-PR (see §6).

**The `deploy` job** runs only on `push` to `main` **and** only if `agent-evals`
passed (`needs: agent-evals`). It builds the `amd64` API image and
`gcloud run deploy`s it to Cloud Run. So: **a merge to main ships to production
iff the retrieval gate is green.**

---

## 4. What it protects / what it helps

- **No silent quality regression reaches prod.** A change that breaks retrieval
  (a bad analyzer edit, a dead vector lane, a fixture drift) fails the gate before
  merge/deploy.
- **Prod parity.** Same Vertex embeddings + Gemini, same OpenSearch analyzer
  image — CI measures what prod will do, not an approximation.
- **Deploy is quality-coupled.** Deploy is a *consequence* of a green gate, not a
  separate manual step — the "measure, then ship" loop is automated.
- **No secrets to leak.** Keyless WIF; no API keys in the repo or CI.
- **Every PR gets a live smoke.** The one judged behavior case catches
  gross breakage of the whole agent loop (generation, tool use, judging) cheaply.

---

## 5. The eval system it plugs into

CI is one consumer of a larger eval harness (`origin/search_engine/agent/evals/`,
management commands `agent_eval*`):

- **Offline suites** (`agent_eval`): **retrieval** (`retrieval_cases.yaml` — rank
  quality: `mrr`, `recall_at_n`, `precision_at_k`), **behavior**
  (`cases.yaml` — tool selection + answer assertions, judged on
  faithfulness / citation-precision / completeness / prose-faithfulness), and
  **summary** (`summary_cases.yaml` — thread/note summariser fidelity). Continuous
  metrics are averaged only over the cases that can move them.
- **A/B comparison** (`agent_eval_compare --b-overrides '{...}'`): run the suite
  twice under two configs and diff — this is how every flag-gated lever
  (reranker fusion, planning-model split, parallel tools, graph hops) was decided
  on evidence, and how the graph 1→2-hop default flip was justified (see
  [`../search/GRAPH_RAG.md`](../search/GRAPH_RAG.md)).
- **Online sampling — F2** (`agent_judge_sample`): a cron (hourly in GCP +
  Railway) samples ~10% of *real production* runs, scores them with the same
  judge, and persists the trend + drift alerts. This is the production complement
  to offline CI — it catches drift on the queries real users actually ask, which
  the fixed fixture can't.

The same commands run locally against the docker stack
(`docker exec genos-api python manage.py agent_eval …`) — CI just runs them in a
prod-parity environment and enforces the floors.

---

## 6. How we refine the evals to keep improving the agent

The gate is only as good as the eval suite behind it. The refinement path, in
leverage order:

### 6.1 Grow the suite — eval-first, always

Every new lever ships with the case that proves it. This is already the working
pattern: the GraphRAG multi-hop case, the A2 context-boundary cases, the D5
prose-citation cases, and the membership cases all landed *with* their feature.
Keep authoring cases for the **standing red targets** (documented, deliberate
gaps): the title-exact / synonym / stemming retrieval misses, the cross-lingual
vector-entry gap ([`../search/GRAPH_RAG.md`](../search/GRAPH_RAG.md) §8.1), and the
post-Vertex `gibberish_returns_few_or_nothing` noise-band re-sweep. A red case is
a quantified target; closing it is a measurable win.

### 6.2 Promote behavior + judge from a smoke to a scheduled trend

Today CI judges **one** behavior case per PR (cost + flappiness). The full
behavior/judge suite should run on a **schedule** (nightly cron), persisting the
trend so quality drift is visible without gating PRs on noise. The harness
already writes per-run metrics; the missing piece is a scheduled workflow +
a dashboard.

### 6.3 Tighten the gate as the baseline firms up

The floors (`45 / 0.65 / 0.65`) are deliberately loose — conservative, so they
don't flap before the no-reranker raw baseline is confirmed by consecutive green
runs. Once it's stable, raise them toward the true baseline so the gate catches
*smaller* regressions. (The raw suite currently sits well above these floors.)

### 6.4 Turn on the tool-selection north-star gate

`agent_eval --metric-gate` enforces the Q0.4 north-star
(`tool_recall` / `tool_excl_ok` ≥ `RAG_TOOL_SELECTION_NORTH_STAR` = 0.90) — it's
**observe-only** today because the multi-tool gold is still being validated. Once
that gold is trusted, add `--metric-gate` to the CI step so tool-selection
regressions block too, not just retrieval.

### 6.5 Wire F2 drift alerting to paging

`agent_judge_sample --report --alert` already exits non-zero when a judged axis
drifts past `RAG_JUDGE_DRIFT_THRESHOLD` over the sampling window. Point a
cron/alert at it so a *production* quality drop pages someone — the online
analogue of the offline gate.

### 6.6 Re-baseline the judge under a stricter grader

All current judge numbers are **relative** — with Claude out of credits the judge
runs Gemini-on-Gemini (same-family self-evaluation, which inflates absolutes; the
negative-control cases prove it still *discriminates*, but the scale is soft).
Re-run `agent_eval --all --judge` under `LLM_PROVIDER=claude` once credits exist
to get ground-truth absolutes; keep Gemini for fast iteration.

### 6.7 Per-query-class routing (F3) once F1 + F2 data accrues

Several levers help one query population and hurt another (critique-with-retrieval,
tool-subsetting, per-class fusion weights). The eval suite can show *no
regression* but can't pick the per-class winner — that needs the F1 👍/👎 signal
(now collected on the main Spotlight surface) plus F2 production sampling.
Once both accrue, a bandit/router (F3) chooses the best config per query class,
validated against these evals.

### 6.8 Add the new quality axes to the trend

D5 shipped a deterministic `prose_citation_rate` metric and a nullable
`prose_faithfulness` judge axis (now written by the F2 sampler). Surface both in
the scheduled trend so citation *adoption* and *honesty* are tracked over time,
not just faith/cite/completeness.

---

## 7. Operational notes / gotchas

- **The retrieval suite exits 1 on documented-red cases**, so the CI step
  captures its output (`|| true`) and lets the floor-check decide — the exit code
  isn't the gate, the floors are.
- **`opensearch_setup` must precede any write** — otherwise the first reindex
  auto-creates the index without the `knn_vector` mapping and vector search
  silently 400s (keyword-only fallback → `mrr=0`, a confusing "regression").
- **Reranker is off in the gate** by design — the gate is the retrieval core
  (the query rewrite is still on, so it is not fully deterministic);
  the reranked ceiling is measured separately (locally / in the A/B path).
- **Required secrets**: `GCP_WIF_PROVIDER`, `GCP_DEPLOY_SA` (from
  `terraform output` in `genos-platform/infra/gcp`).
- **Model/provider config** for CI mirrors prod-Vertex; see
  [`../operations/MODEL_SWITCHING.md`](../operations/MODEL_SWITCHING.md) for the
  provider/region knobs.

---

## References

- Workflow: `.github/workflows/agent-evals.yml` (genos-api).
- Harness + commands: `origin/search_engine/agent/evals/`, `agent_eval`,
  `agent_eval_compare`, `agent_eval_setup`, `agent_judge_sample`.
- Methodology + measurements:
  [`SPOTLIGHT_QUALITY_ARCHITECTURE.md`](SPOTLIGHT_QUALITY_ARCHITECTURE.md),
  [`SPOTLIGHT_Q0_Q2_PROGRESS.md`](SPOTLIGHT_Q0_Q2_PROGRESS.md).
- Shipping *new* agent capabilities (new tools / controller logic) safely — the
  change-safety complement to this regression gate:
  [`SPOTLIGHT_AGENT_CHANGE_SAFETY.md`](SPOTLIGHT_AGENT_CHANGE_SAFETY.md).
- A retrieval feature evaluated through this loop end-to-end:
  [`../search/GRAPH_RAG.md`](../search/GRAPH_RAG.md).
