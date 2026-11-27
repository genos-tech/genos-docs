# Where the LLM / Vertex money actually goes

Companion to [`LLM_TIER_COST_OPTIMIZATION.md`](./LLM_TIER_COST_OPTIMIZATION.md).
That doc sets **tier limits** from a per-ask cost estimate. This one answers the
prior question it assumes: **which code paths spend money, when they fire, and
what a single ask is actually made of.**

**Status:** written 2026-07-23 from a live investigation of a "why am I paying
¥1,000–1,500/day?" question. Conclusions about *volume* are grounded in code;
conclusions about *cost* carry the accuracy caveats in §6 — per-call token
telemetry was **off** until this investigation turned it on.

---

## 0. TL;DR

1. **One Spotlight ask is not one API call.** With current defaults it's
   **~6–10 LLM calls + ~4 embedding calls** (§2). That multiplier — not the
   per-token price — is the main reason a "cheap Flash" ask isn't ¥0.1.
2. **The two biggest multipliers are both ON by default and both invisible:**
   query rewrite (`RAG_USE_QUERY_REWRITE`, +3 retrieval passes) and the LLM
   reranker (`RAG_USE_RERANKER`, +1 LLM call per retrieval). Neither is
   user-visible; both are the first cost levers to reach for (§7).
3. **"Flash" does not mean cheap — check the actual rate every time.**
   `gemini-3.5-flash` (the server default until 2026-07-25) was **$1.50 in /
   $9.00 out per 1M**, i.e. 5×/3.6× `gemini-2.5-flash`, and output is billed
   **including thinking tokens** (§3). The 2026-07-25 catalog refresh split
   that: the light rung is now `gemini-3.5-flash-lite` ($0.30/$2.50) and the
   default became `gemini-3.6-flash` ($1.50/$7.50), replaced in MIP-2366
   (2026-11-27) by `gemini-4-hydrogen` ($1.50/$7.50, cache reads $0.075). (`gemini-3.8-flash`, same price, was tried in the 2026-11 MIP-859 refresh and not adopted: it timed out on Vertex.) Two rungs, one word.
4. **Embeddings are financially irrelevant.** `gemini-embedding-001` at
   $0.15/1M made **¥212 of a ~¥55k month** (§4). Do not spend optimization
   effort here.
5. **Spotlight is not the only LLM spender.** Thread summaries, note summaries,
   multi-turn rolling summaries, the `judge_sampler` cron, and the eval/CI
   suites all bill to the same Vertex account (§5).
6. **The fixed infra floor (~¥1,600/day) dwarfs all of it.** Cloud Run + Redis +
   Cloud SQL + the OpenSearch VM + disk + network run 24/7 regardless of asks.
   At current volume, **LLM spend is the smaller problem** (§6).
7. **Since 2026-07-25 there are THREE billable LLM services, not two** — GPT
   goes direct to OpenAI, outside GCP, so the GCP cost console is no longer a
   complete picture of LLM spend (§1).

---

## 1. The three billable external services

Two bill to GCP project `amplified-album-496413-t2` under **Vertex AI**, not
the public Gemini API — prod sets `GEMINI_USE_VERTEX=true`
(`genos-platform/infra/gcp/cloudrun.tf`). **The third does not touch GCP at
all.**

| Service | Billing line | Used for |
| --- | --- | --- |
| Vertex Gemini | *Gemini on Agent Platform* | `gemini-*` LLM calls in §2 and §5 |
| Vertex Embeddings | *Vertex Embeddings API* | query vectors + indexing vectors |
| **Anthropic API (direct)** | **the Anthropic account's own invoice — NOT in GCP billing** | **`claude-*` LLM calls** |
| **OpenAI API (direct)** | **the OpenAI account's own invoice — NOT in GCP billing** | **`gpt-5.6-*` LLM calls (added 2026-07-25)** |

> **Correction (2026-07-25).** This table previously listed Claude as *"via
> Model Garden"*, billing to GCP. **It does not.**
> [`llm/claude_client.py`](../../genos-api/origin/search_engine/llm/claude_client.py)
> builds `anthropic.Anthropic(api_key=CLAUDE_API_KEY)` — a first-party
> `sk-ant-…` key, direct to api.anthropic.com. There is no Vertex branch in
> the file. Verified by reading the client and calling it.
>
> Consequences worth propagating:
>
> - **Two** of the three LLM services are outside GCP, not one. The GCP cost
>   console shows Gemini + embeddings only.
> - The §5 historical note about a ¥24,771 *Model Garden* line being "a Claude
>   problem" is at best mis-attributed — whatever produced that line, it was
>   not this code path.
> - **Model Garden availability is not a constraint on adding a Claude model.**
>   Anything the Anthropic API serves works. (This is why `claude-opus-5` and
>   `claude-sonnet-5` were added to the catalog in 2026-07, and the 5.5 family replaced them in 2026-11: they were previously withheld on
>   the mistaken belief that Model Garden had to serve them first.)

> ⚠️ **GPT *and Claude* spend are invisible in the GCP cost console.**
> `openai_client.py` calls api.openai.com with `OPENAI_API_KEY` and
> `claude_client.py` calls api.anthropic.com with `CLAUDE_API_KEY`. Anyone
> re-running the §1 baseline in
> `LLM_TIER_COST_OPTIMIZATION.md` from GCP billing alone will **under-report
> total LLM spend** by however much Claude + GPT usage there is. Add the
> Anthropic and OpenAI invoices by hand.

Provider selection is per-request, not global: `origin/search_engine/llm/__init__.py`
`get_model_client()` picks the adapter from the user's saved `LlmChoice` first,
falling back to `SEARCH_ENGINE["LLM_PROVIDER"]`. **A user who picks Claude or
GPT moves their asks off GCP entirely** — only Gemini and embeddings land on
the GCP bill.

---

## 2. Anatomy of one Spotlight ask

Entry point: `POST /api/v2/agent/ask/` → `AgentAskView` → `agent/controller.py`.

Walking one ask, marking each billable call. **Two corrections
(2026-07-27) to how this table used to read** — both verified against the
call sites and the per-request ledger during the cost-anatomy work:

1. **Rewrite / retrieval / rerank are not one-time pre-loop stages.** They
   fire **per search-tool call, inside the loop**: `search_knowledge_base`
   AND `search_past_conversations` each invoke `search(...)`, which runs the
   rewrite LLM call, the per-variant embeds, and the rerank LLM call every
   time. An ask whose loop searches three times pays three rewrites, three
   reranks and 3×(1+V) embeds.
2. **Judge sampling is a cron (`agent_judge_sample`), not an in-request
   stage.** It never fires from `AgentAskView`; amortize it as out-of-request
   spend (~0.1 judge calls per ask equivalent).

| # | Stage | Code | Billable | Fires when |
| --- | --- | --- | --- | --- |
| 1 | **Agent loop** | `controller.py` | **1 LLM call per step** | up to `AGENT_MAX_STEPS` / the effort profile's `max_steps`; each tool call costs a round trip |
| 2 | **Query rewrite** | `query_rewriter.py` | **1 LLM call per search-tool call** | `RAG_USE_QUERY_REWRITE` (default **true**) / profile `rewrite_variants > 0`; never typeahead |
| 3 | **Retrieval ×(1+V)** | `search.py` | **1+V embedding calls per search-tool call** | V = rewrite variants (profile: 1 at low, 3 at medium/high) |
| 4 | **Rerank** | `reranker.py` | **1 LLM call per search-tool call** | `RAG_USE_RERANKER` (default **true**); hard-blocked in typeahead mode |
| 5 | **Synthesis** | `controller.py` | included in the loop's final step | always |
| 6 | **Critique** | `controller.py` | **up to 2 LLM calls** | `RAG_AGENT_SELF_CRITIQUE` (default **false**) |

With effort levels live, the rewrite/rerank/summary calls run on the
provider's **rung-0 model** (the `subprocesses` pins), which is why the
measured anatomy (see `AGENT_COST_OPTIMIZATION.md`) has the whole
rewrite+rerank+embed slice at **0.4% of request cost** — the loop is 99%+.

### What makes each call expensive

The controller declares **57 tools** to the model on every turn
(`_build_tool_declarations`, `controller.py:126`) — full name + description +
JSON parameter schema each. That block is re-sent on every loop step, and it
dominates input tokens far more than the user's actual question does.

**Implicit caching helps less than assumed.** Gemini 3.x bills a cached
prompt prefix at **$0.15/1M instead of $1.50/1M — a 10× discount** — but the
cache is best-effort, and the 2026-07-26 per-call ledger reads found it
missing on **~half of medium's loop calls with no pattern** (three consecutive
full-price misses inside one request; a first call of a request hitting at
83%). The measured cached share of loop input at medium was 38%. That
unreliability is why explicit `CachedContent` is lever #1 in
`AGENT_COST_OPTIMIZATION.md`.

### Cheap by construction

- **Typeahead (Cmd-K) makes zero LLM calls.** `_MODE_CONFIG["typeahead"]` in
  `search.py` blocks both the reranker and the rewriter on a sub-100 ms budget.
  It costs **one embedding call**. Typeahead volume is not a cost concern.
- `/api/v2/search/` (plain search) likewise: embeddings only.
- `/agent/usage/`, `/agent/features/`, `/agent/models/`, `/agent/sessions/`,
  `/agent/runs/<id>/feedback/` are pure DB reads/writes — **no LLM**.

---

## 3. Per-token prices (verify before trusting)

Public list prices, 2026-07. **Vertex rates for the same model normally match
the public Gemini API sheet, but confirm against the Vertex price list** —
these came from the public sheet.

**Since 2026-07-25 the catalog is [`genos-api/apis/llm_models.yaml`](../../genos-api/apis/llm_models.yaml)**,
and each entry carries its own `price:` block. That file is the source of
truth; the tables below are a reading copy and go stale the moment someone
swaps a model. **Check the YAML before quoting a number.**

Three rungs per provider — light / middle / highend:

| Class | Gemini (Vertex) | Claude (direct, api.anthropic.com) | OpenAI (direct) |
| --- | --- | --- | --- |
| **light** | `gemini-3.5-flash-lite` $0.30 / $2.50 | `claude-haiku-5-5` $0.10 / $0.50 (over 100K prompt tokens: $0.50 / $2.50) | `gpt-5.6-luna` $0.20 / $1.20 |
| **middle** | `gemini-4-hydrogen` $1.50 / $7.50 ← **server default** | `claude-sonnet-5-5` $2 / $10 | `gpt-5.6-terra` $2 / $12 |
| **highend** | `gemini-3.1-pro-preview` $2 / $12 | `claude-opus-5-5` $4 / $20 | `gpt-5.6-sol` $5 / $30 (above OpenAI's promotional price, see below) |

Cached input: `gemini-4-hydrogen` $0.075, `claude-sonnet-5-5` $0.10 and `claude-opus-5-5` $0.20 (5% of input; earlier Claude models read at 10%), GPT $0.02 / $0.20 / $0.50 — a **10×**
discount or more in each case (20x for `gemini-4-hydrogen`), which matters more here than the headline rate (§2).
`gemini-embedding-001` is $0.15/1M (§4 — irrelevant).

**OpenAI** ([pricing page](https://developers.openai.com/api/docs/pricing),
Standard tier, read 2026-11-27, MIP-2372): a cache write bills at 1.25x input
($0.25 / $2.50 / $6.25), and a request over 272K prompt tokens bills wholly at
2x input and cache rates and 1.5x output.

**Sol is priced above OpenAI's list on purpose** (Ken, 2026-11-27). The page
lists a promotional $4 / $20 until 2026-11-30 and gives no price for after, so
the catalog keeps the pre-promotion $5 / $30 (cached $0.50, 30-minute write
$6.25; over 272K: $10 / $45, cached $1.00, write $12.50). Genos is therefore
never under-charged. Re-price Sol when OpenAI publishes its new price.

Retired 2026-07-25: `gemini-3.5-flash` ($1.50/$9.00), `gemini-2.5-flash`
($0.30/$2.50), `claude-sonnet-4-6`, `claude-opus-4-7`, `claude-opus-4-8`.
Retired 2026-11-27 (MIP-2366): `gemini-3.6-flash` (Google's Vertex lifecycle page gives
it a retirement date of 2026-11-19). `gemini-4-neon` was chosen for the highend rung and is
not listed yet (access is limited to verified customers).
Retired 2026-11 (MIP-859): `claude-haiku-4-5`,
`claude-sonnet-5`, `claude-opus-5`.

**Two caveats on that table:**

- **`gemini-3.1-pro-preview` steps to $4.00 / $18.00 above 200K context.**
  Genos re-sends 57 tool schemas on every call, so ordinary asks reach long
  contexts and the *effective* rate is often the higher one. It is also the
  weakest highend rung — the newer Flash line reportedly beats it on coding at
  lower cost, so "highend" here means thinking depth, not dominance.
- **The Sonnet 5 intro price became permanent.** The catalog carried $3/$15
  (the expected post-intro rate) until MIP-859 corrected it to $2/$10, so
  Sonnet 5 was over-costed 50% in the ledger. Prod's ledger holds no Claude
  events, so no recorded number was wrong. The caps were sized against
  $3/$15, so the real worst case is lower than they assume.

**Claude Fable 5 ($10/$50) is deliberately not in the catalog** — 2× Opus for
a workload that is agentic tool-calling and RAG synthesis, not the long-form
creative work it is actually best at.

Note GPT's cached-input discount is **10×** (same shape as Gemini's implicit
cache), and `openai_client.py` already reports
`prompt_tokens_details.cached_tokens` into the neutral usage sink — so the
offline aggregator can see it without further work. GPT reasoning tokens are a
**subset** of `completion_tokens`, not an extra line; summing them would
over-count the priciest term.

**Three traps:**

1. **Output is ~6× input on 3.5-flash**, and **includes thinking tokens**. A
   verbose or heavily-reasoning answer costs far more than a long prompt. Output
   length is a bigger lever than context trimming.
2. **The server default was raised to `gemini-3.5-flash`** (`settings.py:561`).
   Cost intuition from the 2.5-flash era is ~5× low.
3. **Cached input is 10× cheaper than fresh input** — so a stable prompt prefix
   is a genuine cost design decision, not just a latency one.

---

## 4. Embeddings: stop optimizing this

Real billing, Jul 1–18 2026 (`LLM_TIER_COST_OPTIMIZATION.md` §1): **Vertex
Embeddings API = ¥212** of a ~¥55,332 month. Roughly **0.4%**.

The hourly reindexer looks alarming — 24 runs/day — but `ingestion.py` embeds
**only new and changed chunks** (content-hash diffed against `RagChunk`), so an
idle hour embeds nothing. Even the 4-embeddings-per-ask multiplier from §2 is
financially invisible at $0.15/1M.

> Treat any proposal to "reduce embedding calls to save money" as misdirected
> effort. The reason to reduce them is **latency**, not cost.

---

## 5. LLM spend outside Spotlight ask

These bill to the same Vertex account and are easy to forget:

| Surface | Trigger | Cost shape |
| --- | --- | --- |
| **Thread summary** (`agent/thread_summary.py`) | user clicks "Ask about this thread"; `POST /agent/thread-summary/` | 1 LLM call, **cached** on a `(max_msg_id, count, max_ts)` fingerprint — regenerates only when the thread changes |
| **Note summary** (`agent/note_summary.py`) | "Ask about this note"; `POST /agent/note-summary/` | 1 LLM call, cached on `(ts_updated, body_length, title)` |
| **Multi-turn rolling summary** (`agent/multi_turn.py`) | follow-up turn once history exceeds `max_verbatim` | 1 LLM call **per turn** — deliberately **not persisted**, so turn N and N+1 each pay for near-identical summaries. Known accepted waste; the module docstring flags it |
| **`judge_sampler` cron** (`genos-judge-sampler`) | daily 04:00 UTC | judges up to `--limit 50` real `AgentRun`s at `RAG_JUDGE_SAMPLE_RATE=0.1`. Was hourly until 2026-07-07 (cut for cost) |
| **`reindexer` cron** (`genos-reindexer`) | hourly | embeddings only — see §4 |
| **Eval / CI suites** | see below | historically the **largest single line** |

### CI eval spend

Four workflows in genos-api call Vertex:

| Workflow | Trigger | Notes |
| --- | --- | --- |
| `agent-evals-nightly` | **deleted 2026-11-14** (MIP-1537, api #858; it was disabled by hand from 2026-07-23) | 155-case suite, ~57 LLM-judged, ~55 min/run. **Runs with `RAG_USE_RERANKER` deliberately left ON** for prod parity, unlike the PR gate — so it is the most call-dense eval we run. Disabled 2026-07-23 pending the §6 measurement |
| `agent-evals` | push to main + eval-relevant PRs | the deploy gate; forces the reranker off for determinism |
| `agent-trajectory-diff` | **deleted 2026-11-14** (MIP-1537, api #858; disabled by hand) | |
| `agent-eval-bakeoff` | manual only | `--judge` doubles spend by design |

> **Historical note.** In Jul 2026 the *Model Garden (Claude)* line was ¥24,771
> MTD versus ¥1,011 for Gemini — **~24× more** — and it came from one developer
> running evals against Claude, not from users. When eval spend is a problem it
> has usually been a *Claude* problem. Keep eval runs on Flash unless the run's
> purpose is specifically to measure a premium model.

---

## 6. Accuracy caveats — read before quoting any number

**Per-call token telemetry was off until 2026-07-23.** `_log_usage()` in both
`llm/gemini_client.py` and `llm/claude_client.py` is gated on
`LLM_LOG_USAGE_METADATA`, default **false**. It was flipped to `true` on the
genos-api Cloud Run service (genos-platform PR #27) specifically to close this
gap, and is **intended to be reverted ~2026-07-30**.

Until a week of that data is aggregated, **every per-ask yen figure in this doc
and in `LLM_TIER_COST_OPTIMIZATION.md` §3 is an estimate**, and the honest
uncertainty is roughly an order of magnitude. Two independent estimation methods
disagreed sharply during the investigation that produced this doc:

- **Bottom-up** (calls × assumed tokens × list price) → high, because it can't
  model the implicit-cache discount on the 57-tool prefix.
- **Top-down** (divide the actual Vertex billing line by runs) → low, because it
  can't isolate one consumer from everything else on the same line.

Neither is authoritative. **The `usage_metadata` logs are.** When aggregating,
compute cost as `(prompt − cached) × $1.50 + cached × $0.15 + (candidates +
thoughts) × $9.00`, all per 1M — the cached and thoughts terms are exactly what
the estimates were guessing at.

### The finding that reframes all of the above

The daily bill that started this investigation (~¥1,000–1,500/day) was **not
primarily LLM spend**. Per `LLM_TIER_COST_OPTIMIZATION.md` §1, fixed infra —
Cloud Run, Redis, Cloud SQL, the OpenSearch Compute Engine VM, persistent disk,
network — is **~¥29,085 per 18 days ≈ ¥1,600/day**, and it accrues on
wall-clock time whether or not anyone asks anything.

**At current usage, LLM optimization cannot fix the bill.** Right-sizing or
shutting down idle infra can. Revisit LLM cost seriously when either (a) real
user ask volume grows, or (b) premium models (Claude Sonnet/Opus) become
common — those are the regimes where §7 starts to matter.

---

## 7. Cost levers, cheapest-first

Ordered by yen saved per unit of effort/risk. Each names the flag; none require
code changes.

1. **`RAG_REWRITE_NUM_VARIANTS: 3 → 1`, or `RAG_USE_QUERY_REWRITE=false`.**
   Removes 1 LLM call and 2–3 retrieval passes per ask. Directly cuts the §2
   multiplier. Measure recall impact with the eval suite first.
2. **DONE when `AGENT_EFFORT_LEVELS` flips** — the rewrite/rerank/summary calls pin to the user's provider's cheapest rung ([EFFORT_LEVELS.md](./EFFORT_LEVELS.md) §3); the env var below remains the per-subprocess override/rollback. Until the flip: **`RAG_RERANKER_MODEL=gemini-3.5-flash-lite`.** The reranker inherits the
   main synthesis model today. Pinning it to the light rung is a **5×/3×
   price cut on one of the most frequent calls**, and the reranker docstring
   already notes a flash-class model is ~3× faster at equivalent rerank
   quality. **Best effort-to-saving ratio on this list.** (Was written for
   `gemini-2.5-flash`; `3.5-flash-lite` is the same price, current, and in
   the catalog.)
3. **`RAG_REWRITE_MODEL=gemini-3.5-flash-lite`.** Same argument, same
   rationale — a rewrite is a mechanical task that does not need the premium
   model.
4. **`RAG_CRITIQUE_MAX_STEPS: 2 → 1 or 0.** Removes up to 2 calls per ask.
5. **Cap output tokens.** Output is 6× input and includes thinking; a max-tokens
   ceiling attacks the dominant term directly.
6. **`AGENT_MAX_STEPS: 10 → 6`.** Bounds the pathological tail rather than the
   median ask.
7. **Persist the multi-turn rolling summary.** Removes a known per-turn
   recompute (§5). Requires a schema change — the only non-flag item here.
8. **Nightly evals → weekly**, or pin them to 2.5-flash. **The pin is DONE
   (2026-07-25)** — `agent-evals`, `agent-trajectory-diff` and
   `agent-evals-nightly` now set `GEMINI_MODEL: gemini-2.5-flash` in their job
   env instead of inheriting the 3.5-flash server default, so every CI eval
   call is ~5×/3.6× cheaper. `agent-eval-bakeoff` is deliberately excluded: it
   exists to compare named models, and pinning its base env would redefine its
   run-A baseline. The remaining lever is cadence (nightly → weekly), which is
   only worth doing if §6's measurement shows the nightly is material — it is a
   **quality signal**, and disabling it to save a few hundred yen is a bad trade.

   > One-time effect: judge scores may step when the pin lands. That is the
   > cheaper judge model, not a quality regression — re-baseline the trend
   > rather than investigating it as a defect.

> **Do not** start with embeddings (§4) or with disabling evals outright. The
> first saves nothing; the second trades away regression detection for noise.

---

## 8. Open follow-ups

- [x] **SUPERSEDED (2026-07-26) — "aggregate a week of `usage_metadata`".**
      Replaced by the internal cost meter: a persisted ledger
      (`AiSpendEvent` / `AiRequestCost`) covering **every** paid call on
      **every** surface, priced at write time from a versioned rate card,
      read via `python manage.py ai_cost_report`. See
      [`AI_COST_METER.md`](./AI_COST_METER.md).

      Aggregating log lines was never going to be enough for what §6 asks
      for. `LLM_LOG_USAGE_METADATA` emits per-call tokens with **no
      user_id, no run_id and no team**, so a rewriter or judge call could
      not be attributed to a request even in principle — and it covered
      only the paths that reach an adapter with logging on, not
      embeddings, Tavily or Cohere.

      ⚠️ The ledger is flag-gated `AI_COST_METER`, **default off**. Until
      it is flipped in `cloudrun.tf` *and* `jobs.tf`, it collects nothing
      and every yen figure in this doc remains an estimate.

      **2026-07-26 (Phase 1):** the remaining coverage and pricing gaps
      are closed — plain `/search/`, both summary endpoints, the judge
      cron, the `/decide/` resume leg and the post-run conversation embed
      all attribute now, and web search + rerank are priced from
      `unit_prices:` rather than filed `unpriced`. So a per-ask figure
      from `ai_cost_report` is no longer a lower bound on the paths this
      doc estimates. **Replace the §3/§5 estimates with measured numbers
      once a week of metered traffic exists** — that is the remaining
      work here, and `ai_credit_benchmark` produces the same shape
      without waiting for traffic. See
      [`ai_usage_metering/AI_CREDIT_ENGINE.md`](./ai_usage_metering/AI_CREDIT_ENGINE.md).
- [ ] **Revert `LLM_LOG_USAGE_METADATA` to `false`** (~2026-07-30, genos-platform
      PR #27). Now genuinely redundant rather than merely noisy — the
      ledger records the same numbers and can attribute them.
- [ ] **Decide `agent-evals-nightly`** — re-enable, or re-enable cheaper (§7.8).
      Disabled 2026-07-23.
- [ ] **Right-size the ~¥1,600/day fixed floor** — per §6 this is the larger
      lever at current volume, and it is out of scope for this doc.
- [ ] **Terraform drift**: 4 Cloud Run cron jobs are image-pinned live by CI but
      show as `:latest` in tfstate, so an untargeted `terraform apply` in
      genos-platform will silently revert the pinning. Always `terraform plan`
      first there.
