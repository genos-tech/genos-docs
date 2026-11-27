# The internal AI cost meter

**Status:** built 2026-07-25/26, ships flag-off. Phase 0 of the plan in
[`AI_USAGE_METERING_STRATEGY_REVIEW_EN.md`](./AI_USAGE_METERING_STRATEGY_REVIEW_EN.md).

This is the accounting layer: what every AI request actually cost us, in
a form that reconciles against a provider invoice months later. It is
**not** a billing system and there are no customer-facing credits — the
strategy defers every commercial number until measured cost exists.

---

## 0. What it replaces

Before this, exactly **one** code path recorded tokens: the agent loop,
into `AgentLlmCall`. Nine other `generate_step` callers — query rewrite,
rerank, three summary paths, two judge paths, the eval runner — spent
real money invisibly, as did every embedding, every Tavily search and
every Cohere rerank.

There was also **no request correlation id anywhere in the repo**, so
even the spend that *was* recorded could not be grouped into "what did
this one question cost".

Every per-ask yen figure in [`LLM_SPEND_MAP.md`](./LLM_SPEND_MAP.md) and
[`LLM_TIER_COST_OPTIMIZATION.md`](./LLM_TIER_COST_OPTIMIZATION.md) is an
estimate with roughly an order of magnitude of uncertainty. Replacing
those with measurement is the entire point of this work.

---

## 1. Two layers, deliberately separate

| Layer | Table | Holds |
| --- | --- | --- |
| Internal cost meter — **accounting** | `AiSpendEvent` (one row per provider call) | tokens/units, **cost only, never credits** |
| Customer credit policy — **commercial** | `AiRequestCost` (one row per logical request) | rollup cost **and** the shadow credit charge |

The split is what makes the customer-protection rules *expressible*
rather than merely asserted:

- *"charge one logical request, not every provider call"* → the rollup
  **is** the unit;
- *"a failed request is not charged"* → a constraint on one row
  (`result != success ⇒ charged = 0`);
- *"retries and fallbacks cannot inflate the charge"* → credit derives
  from the capped rollup, never from summing events;
- *"a request cannot exceed the maximum quoted before it starts"* →
  `quoted_max_jpy_milli` is written at request **start**, and the excess
  lands in `absorbed_jpy_milli`.

With one table each of those would be re-derived in every query forever.

### Relationship to `AgentLlmCall`

**They overlap and neither supersedes the other. Never sum both.**

| | `AgentLlmCall` | `AiSpendEvent` |
| --- | --- | --- |
| Purpose | ask-path **latency** telemetry | **cost** source of truth |
| Covers | the agent loop only, runs only | every paid call on every surface |
| Report | `agent_run_metrics` | `ai_cost_report` |

---

## 2. How recording works

### At the adapter, in a `finally`

Recording happens inside the three LLM adapters, not at the ten call
sites. Threading a kwarg through the call sites would have fixed today's
nine and none of tomorrow's — and it would have broken the four test
fakes that enumerate `generate_step`'s keyword-only parameters.

**The `finally` is load-bearing, not stylistic.** `generate_step`
implementations are *generators*. A tail call is skipped by a mid-stream
raise **and** by `GeneratorExit` — precisely the cases that cost money,
because the provider bills whatever it already streamed. Recording at
the tail would have relocated the blind spot rather than closed it.

Gemini gets partial capture nearly free: it already stashes
`usage_metadata` per chunk, so the last totals seen are in hand when the
`finally` runs. Claude and OpenAI read usage only from a final message,
so an aborted call there records a zero-token `incomplete` row —
honest, and better than the silence it replaced. Sizing those needs
incremental `message_start`/`message_delta` parsing and is **deferred**.

### The layering rule

`origin/search_engine/llm/spend.py` holds the ContextVar and the neutral
record and **imports no Django**. `origin/search_engine/spend_recorder.py`
owns pricing and persistence and registers itself at app-ready
(`search_engine/apps.py`). This keeps the adapters importable and
testable with no database — the same reason `llm/types.py` exists.

### `request_id`, not `run_id`

`request_id` is minted by the entry point before anything happens, and
is the primary attribution key. `run_id` is a nullable reference bound
later, if at all.

This is not a preference. `AgentRun` is created part-way into the ask
view — `build_prior_context` has already made an LLM call by then — and
half the paid surfaces (plain search, both summary endpoints, crons,
evals) never create one at all. Keying attribution on the run is exactly
what makes `AgentLlmCall` blind to the entire eval suite.

### Threads

Bare threads and `ThreadPoolExecutor` do **not** inherit ContextVars.
The agent worker thread re-binds explicitly; the parallel-tools executor
snapshots one `Context` **per call** on the parent thread (a `Context`
cannot be entered by two threads at once, and copying inside the task
would capture the worker's empty context).

> ⚠️ Gunicorn runs threaded and reuses worker threads across requests, so
> a leaked context would bill user B's tokens to user A. For an
> accounting ledger that is worse than a missing row — silently wrong
> rather than visibly incomplete. There is a test asserting the var is
> `None` after every entry point returns; keep it.

### Cache layers

Instrument at the **wire**, never at an API surface that has a cache in
front of it. `embed_one` sits on an L1 `lru_cache` wrapping an L2 Redis
lookup, so recording there would manufacture spend for calls that never
left the process. The embedders record inside `_embed_with_retry`.

---

## 3. Pricing

One rate card, in [`llm_models.yaml`](../../genos-api/apis/llm_models.yaml),
looked up by **exact model id**.

Every model declares all four rates — `input`, `output`, `cached_input`,
`cache_write`. An absent cache rate has no safe default (assume `input`
and the cached path over-bills ~10×; assume 0 and it under-bills), and
neither error is visible in the output, so `0` must be written
deliberately for providers that bill no such line.

Current conventions — **re-derive on a swap rather than copying**:

- `cached_input` = 10% of `input`, all three providers
- Anthropic `cache_write` = 125% of `input` (5-minute TTL)
- Gemini implicit cache and OpenAI automatic cache have **no** write
  charge: their `cache_write` is a real 0

### The rate card is fingerprinted

`rate_card` carries a human `label` and a pinned `fx_jpy_per_usd`. The
grouping key stored on rows is a **fingerprint the loader computes** from
every price plus the FX rate.

Two different price regimes must never share one identifier, and relying
on an editor to remember a version bump is exactly how that happens.
Edit any price and the fingerprint moves on its own; edit a label or a
note and it doesn't.

FX is **pinned, never looked up live**: a ledger whose historical totals
drift with today's exchange rate cannot be reconciled against an invoice.

### Money is integer

`BigIntegerField` micros/millis, never float. Float summation over a
growing ledger drifts unboundedly and unauditably, and the whole
justification for this table is reconciling against invoices.

Both currencies are stored: **reconcile in USD** (what invoices are in,
no FX assumption), **report in JPY** (the normalized internal view).

### Three cost bases

| `cost_basis` | Meaning |
| --- | --- |
| `priced` | a rate existed; cost is real |
| `unpriced` | no rate for this model or unit. Cost is 0 **and meaningless** — never fold it into a total |
| `incomplete` | the call died before the provider reported usage. Billed, but we cannot size it |

Web search and rerank are `unpriced` **by design**: they bill per unit
against their own invoices, and putting an invented per-unit estimate
into a table whose entire value proposition is that it contains no
estimates would defeat the purpose. They carry exact `units`.

**Embeddings are priced** (since genos-api #172). They were originally
in that list on the stated grounds that "there is no token count to
price here" — which was simply wrong. Both providers return one on every
response, and the code was discarding it:

| Provider | Field | For a 9-token input |
| --- | --- | --- |
| OpenAI | `resp.usage` | `Usage(prompt_tokens=9, total_tokens=9)` |
| Vertex | `emb.statistics` | `token_count=9.0` (**per embedding** — sum them) |
| Vertex | `resp.metadata` | `billable_character_count=35` |

`units` still counts **texts** — what the call *did*. `prompt_tokens` is
what it *cost*. Merging the two makes "how many things did we embed"
permanently unanswerable.

Rates live in their own `embeddings:` section of `llm_models.yaml`,
never under `providers:` — that section drives the Settings picker and
the per-tier daily caps, so an embedding model listed there would appear
as something a user can pick to chat with. The loader refuses to boot if
a model appears in both, or if the section is missing entirely.

They **do** join the rate-card fingerprint, so changing an embedding
rate separates old rows from new ones on its own.

> ⚠️ **The Vertex rate is a starting rate, not a verified one.**
> $0.15/1M input tokens is the published *Gemini Developer API* figure;
> production runs Vertex, which bills through GCP on a page it has not
> been confirmed against. Confirm it against the first GCP invoice
> (§ Reconciliation) and correct it in the YAML if it differs. Three
> things make that cheap rather than a rewrite: embeddings are ~0.4% of
> spend, every row carries its `rate_card_version`, and `--rebuild`
> re-derives the rollups. The events also store `billable_units` —
> Vertex's own `billable_character_count` — so even a change of *billing
> unit* is recoverable from data already captured.

An embedding model on the `unpriced` line therefore no longer means
"by design"; it means that model has **no entry** under `embeddings:`.

---

## 4. Reading it

```
python manage.py ai_cost_report                 # last 7 days
python manage.py ai_cost_report --month --by-user
python manage.py ai_cost_report --alert         # exit non-zero over budget
python manage.py ai_cost_report --rebuild       # re-derive rollups from events
```

Four sections: **Providers** (the reconciliation table, in USD),
**Purposes** (what one request is made of), **Surfaces** (where the money
goes), and **Coverage**.

**Coverage is the section that matters.** It names the three ways its own
total can mislead rather than folding them in:

- **unattributed** — calls with no request context, listed with the
  purposes that produced them. This is the tripwire for the next
  uninstrumented entry point. When clean it says so explicitly, so
  silence is never ambiguous.
- **unpriced** — excluded from the yen total, listed separately with real
  unit counts.
- **multiple rate cards in one window** — flagged, because such a total
  is two price regimes added together.

`--rebuild` re-derives `AiRequestCost` from `AiSpendEvent`. Events are
ground truth; the rollup is derived — which is what makes a pricing bug
fixable after the fact instead of baked in.

### The dashboard

```
python manage.py ai_cost_dashboard                        # last 7 days
python manage.py ai_cost_dashboard --days 30 --by-user
python manage.py ai_cost_dashboard --month -o /tmp/ai.html
python manage.py ai_cost_dashboard --stdout > ai.html
```

`--by-user` lists user ids, so it is for `--out` / `--stdout` only: the command
refuses it together with `--archive-dir`, and the scheduled archive pages are
totals only (MIP-1791). Account deletion sweeps `AiSpendEvent` but cannot reach
pages already archived; pages written before MIP-1791 carried per-user spend
and are removed by the bucket's one-time purge rule.

The same ledger as an HTML page: KPIs, a daily spend chart, provider /
purpose / surface / model breakdowns, and the last 25 logical requests
with their result and shadow credits. **Use the report when you want an
exit code** — it is the budget alarm. **Use the dashboard when you want
to see the shape of the spend.**

Output is one self-contained file — no CDN, no external font, no script,
hand-rolled SVG — so it renders from a laptop, an SSH session or a
ticket attachment. The default filename is gitignored: a real dashboard
carries user ids and spend.

Two things about it are load-bearing rather than cosmetic:

- **A bucket whose calls are all unsized renders as "N unsized", never
  as ¥0.00.** Same reason the report lists `unpriced` separately: a
  provider that is entirely unpriced sitting at ¥0.00 next to providers
  that genuinely cost that is how a whole billing line disappears from a
  figure that still looks about right.
- **The empty page names which empty state it is** — meter off, or meter
  on with nothing in the window — and points at `cloudrun.tf` *and*
  `jobs.tf`. The flag ships off, so the empty page is the first thing
  most people will ever see.

It is a deliberate second reader of the ledger, not a refactor of the
report: `ai_cost_report` is a `CronCommand` whose exit code is the alarm,
and a rendering change must not be able to fire it. They are held to the
same arithmetic by `test_ai_cost_dashboard.py` instead.

### Reconciliation procedure

1. `ai_cost_report --month`
2. Compare the **Providers** USD column against each invoice:
   Anthropic, OpenAI, and GCP (Gemini + Vertex Embeddings).
3. ⚠️ **Anthropic and OpenAI bill outside GCP entirely.** The GCP cost
   console is not a complete picture of LLM spend, and anyone reconciling
   from it alone will under-report.
4. Expected residuals, in order of likely size: `unpriced` units (not in
   the total at all), `incomplete` calls, and streamed-then-died Claude
   or OpenAI calls that recorded zero tokens (§2).

---

## 5. Safety controls

Each at a deliberate strength. All ship **off**; all fail **open**
— a check that cannot run must never block a paying user.

| Setting | Strength | Default |
| --- | --- | --- |
| `AI_REQUEST_MAX_JPY_MILLI` | **blocks** the run | `0` (off) |
| `AI_USER_DAILY_ALERT_JPY` | logs a WARNING | `0` (off) |
| `AI_AGENT_KILL_SWITCH` | 503s new asks | `false` |
| `AI_MONTHLY_BUDGET_JPY` | reds the daily cron, and **soft stop** of AI features once the month reaches it | `0` (off) |
| `AI_TEAM_MONTHLY_CEILING_USD` | **soft stop** for that team | `0` (off) |

The asymmetry is the design. A runaway single request is a bug to stop
mid-flight; an expensive user is *information we want*, and the strategy
is explicit that blocking an early user costs more than their spend does.

**Per-request ceiling.** Checked between agent loop steps, before the
model call — so an in-flight call finishes and real spend can exceed the
ceiling by at most one call. That excess is ours, and is what
`absorbed_jpy_milli` records. It bounds the case a daily cap structurally
cannot: one pathological request looping to the step cap on the priciest
model can burn a day's budget faster than any daily check runs. Its
user-facing message deliberately says nothing about money — the user
never chose a budget and cannot act on a yen figure.

**Monthly soft stop (MIP-2363).** The two monthly limits also make AI features
run plain, the way zero credits does:
[AI_CREDIT_ENGINE.md §5](AI_CREDIT_ENGINE.md).

**Why the budget alarm is ledger-derived and not a GCP billing budget.**
Anthropic and OpenAI bill outside GCP, so a `google_billing_budget` is
structurally blind to two of three providers however it is configured.
The `CronCommand` red-run is not the lean compromise here; it is the
only correct cross-provider alarm available.

Thresholds ship at 0 on purpose: a number guessed before the meter has
produced real data would either cry wolf on day one or never fire.

---

## 6. Benchmark cost

The eval suite reports cost per case and per suite.

**Tokens are the primary metric; yen is parenthetical.** Yen moves
whenever the rate card or the FX pin moves, which would make a *price*
change read as an *engineering* regression — the exact confusion the
metric exists to detect. Tokens move only when the agent's behaviour
does. The rate card is printed alongside, and a run spanning two cards
is flagged.

---

## 7. Rollout

1. Merge everything (all flag-off, no behaviour change).
2. **Flip `AI_COST_METER=true`** in `cloudrun.tf` *and* `jobs.tf` — the
   crons run the same code, and the nightly judge sampler makes real LLM
   calls, so a job recording nothing would silently under-report.
3. Watch the first `ai_cost_report`. **Coverage → unattributed should be
   zero.** If it isn't, an entry point is missing a `spend_context()`
   bind — that is what the line is for.
4. After a week, reconcile against the invoices (§4).
5. **Only then** set `AI_MONTHLY_BUDGET_JPY` and
   `AI_REQUEST_MAX_JPY_MILLI` from measured data.

Rollback is `AI_COST_METER=false`. The tables stay; nothing is written.

---

## 8. Known gaps, named

- **Claude/OpenAI aborted streams record zero tokens.** They read usage
  only from a final message. Gemini — the default provider — captures
  partial usage. Deferred, not forgotten.
- **A 5xx arriving after prompt processing** is billed but unrecorded.
  Provider retries fire on 429 and rejected requests are not billed, so
  `attempt_no` exists to keep that invariant demonstrable rather than
  assumed.

### Closed since, in Phase 1

- ~~`unpriced` units are outside the yen total.~~ Web search and rerank
  are priced from `unit_prices:` in `llm_models.yaml` (published list
  rates, joined to the rate-card fingerprint). An `unpriced` line now
  always means a **missing entry**, never a policy — see §3.
- ~~No retention policy.~~ `ai_cost_prune` (see
  [`AI_CREDIT_ENGINE.md`](./AI_CREDIT_ENGINE.md) §7) deletes events
  only, and refuses three things structurally: the reconciliation
  window, events with no rollup, and events belonging to a request with
  a posted credit charge.
- ~~Percentiles are not reported.~~ `ai_credit_report` reports
  P50/75/90/95/max per request, and `ai_credit_benchmark` reports them
  per provider × effort cell.
- ~~Coverage gaps.~~ Plain `/search/`, both summary endpoints, the judge
  cron, the `/decide/` resume leg and the post-run conversation embed
  all bind a spend context now; `unattributed` should read clean.

---

**Related:** [`AI_CREDIT_ENGINE.md`](./AI_CREDIT_ENGINE.md)
· [`AI_USAGE_METERING_STRATEGY_REVIEW_EN.md`](./AI_USAGE_METERING_STRATEGY_REVIEW_EN.md)
· [`AI_PRICING_STRATEGY_V1.md`](./AI_PRICING_STRATEGY_V1.md)
· [`LLM_SPEND_MAP.md`](./LLM_SPEND_MAP.md)
· [`LLM_TIER_COST_OPTIMIZATION.md`](./LLM_TIER_COST_OPTIMIZATION.md)
· [`MODEL_SWITCHING.md`](./MODEL_SWITCHING.md)
