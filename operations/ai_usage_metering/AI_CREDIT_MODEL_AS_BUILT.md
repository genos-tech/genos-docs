# The AI credit model, as built

**Status: LIVE in production.** `AI_CREDITS_AUTHORITATIVE=true` on
`backend-django` — the monthly credit balance is the limit customers are
actually subject to. Daily ask counts no longer limit anyone.

*Last verified against production: 2026-07-28.*

---

## What this document is

The other documents here are **plans**. `..._STRATEGY_AND_STAGE_ROADMAP_V2`
is what we decided to build, `AI_PRICING_STRATEGY_V1` is the commercial
argument, `AI_CREDIT_ENGINE.md` is the design of the engine.

This one is **as-built**: what actually exists, how a real request
becomes a real charge, which numbers are measured versus assumed, and
what is not true yet. Where a plan and this document disagree, this
document is right and the plan is out of date.

It exists because the roadmap is deliberately **paused** here. The next
stage needs production data that has only just started to arrive — the
first real charges posted on 2026-07-28, and what they say is in
[§7.1](#71-the-first-real-charges--2026-07-28) and [§9](#9-why-the-roadmap-is-paused).

| Want | Read |
| --- | --- |
| How the machinery is designed and why | [`AI_CREDIT_ENGINE.md`](./AI_CREDIT_ENGINE.md) |
| The cost meter underneath it (Phase 0) | [`AI_COST_METER.md`](./AI_COST_METER.md) |
| Where we were going | [`..._ROADMAP_V2_EN.md`](./AI_USAGE_METERING_STRATEGY_AND_STAGE_ROADMAP_V2_EN.md) |
| Flags, deploys, the flip | [`RAILWAY_DEPLOY.md`](../RAILWAY_DEPLOY.md) §4.13–4.14 |
| Plan tiers and their other limits | [`SUBSCRIPTION_TIERS.md`](../SUBSCRIPTION_TIERS.md) |
| Selling in another currency | [`CURRENCY.md`](../CURRENCY.md) |

---

## 1. The model in one page

A customer's plan grants **AI credits** each calendar month. Every AI
request they make consumes credits in proportion to what it actually
cost us to serve.

```
   1 credit  =  $0.10 of eligible direct AI cost
```

| Plan | Credits / month | Measured requests* | Internal cost ceiling |
| --- | ---: | ---: | ---: |
| Free | 10 | ~17 | $1 |
| Core | 40 | ~67 | $4 |
| Pro | 100 | ~168 | $10 |
| Max | 200 | ~336 | $20 |
| Enterprise | unlimited | — | none |

\* At the benchmark mean of **~0.60 credits per request** ([§7](#7-the-numbers)).
Not a promise — a heavy user gets fewer, a light user more. That is the
point of charging by cost rather than by request count. The first real
charges came in at **0.19cr**, i.e. ~3× more requests, but on internal
testing only — see [§7.1](#71-the-first-real-charges--2026-07-28) for why
that does not yet move these numbers.

Three properties follow from "credits track cost", and each one is a
decision that could have gone the other way:

- **A cheap question costs less than an expensive one.** The old model
  charged one "ask" for both. A one-line lookup can cost 0.08 credits
  and a deep multi-tool research request 2.28 — a 28× spread that the
  ask counter flattened to 1:1.
- **The unit is cost, not tokens or calls.** Which means a provider
  price change moves what a credit buys, and the rate card is
  fingerprinted so that movement is visible rather than silent.
- **Nobody is billed for our failures.** A request that fails, is
  cancelled, or is refused on safety grounds charges **zero**,
  structurally — not by remembering to check.

### What a credit is *not*

It is not money, and is never shown as money. `$0.10` is an internal
conversion parameter. Customer-facing copy says credits and only
credits — a currency figure is something the customer never agreed to
and cannot act on. There is a test asserting the refusal message
contains no `¥`.

**Denominated in USD, and carrying no exchange rate at all.** It used to
be ¥15, computed `usd → (×150) jpy → (÷15) credits`, which baked the FX
rate into every posted charge and made what a credit *meant* drift with
the yen. ¥15 at the pinned ¥150/$ is exactly $0.10, so the
re-denomination moved no number and no balance. See
[`CURRENCY.md`](../CURRENCY.md).

---

## 2. How a request becomes a charge

Six layers, each a separate concern, in the order they run.

```
  1. RAW SPEND      every provider call        AiSpendEvent
         |                                     (never rewritten)
  2. ACTUAL COST    priced, summed per request AiRequestCost
         |                                     (derived, rebuildable)
  3. ELIGIBLE COST  what a customer may carry  AiRequestCost.eligible_usd_micro
         |
  4. CREDITS        eligible $ -> credits      AiRequestCost.shadow_credits_milli
         |
  5. RESERVATION    checked while it runs      SpendContext.credit_budget_usd_micro
         |
  6. THE CHARGE     posted once, immutable     AiCreditEntry
```

### Layer 1 — raw spend

Every paid call writes an `AiSpendEvent`: provider, model, token
counts, unit counts (web search, rerank), the priced cost in both USD
micro-units and milli-yen, the rate-card version that priced it, and
the `request_id` it belongs to.

**Attribution is by `request_id`, never by `run_id`.** The logical
request id is minted at the entry point before anything happens;
`AgentRun` is created part-way into an ask, after an LLM call has
already fired. Keying on the run is what made the older `AgentLlmCall`
telemetry blind to the entire eval suite.

A `surface="unattributed"` row is a **tripwire**: it means some paid
call ran outside a request context. Production currently shows none
newer than the fix that closed the last four gaps (plain `/search/`,
both summary endpoints, the judge cron).

### Layer 2 — actual cost

At the end of a request, its events are aggregated onto one
`AiRequestCost` row. **Derived from the stored events, not from an
in-memory running total** — the agent worker runs on a different thread
with its own context object, and the database is the only thing both
wrote to.

This row is *re-derivable*: `ai_cost_report --rebuild` recomputes it.

### Layer 3 — eligible cost

Actual cost narrowed to what a customer may be asked to carry, in this
order:

1. **Non-billable surface → 0.** Only `ask`, `thread_summary` and
   `note_summary` bill. Search, indexing, evals, the judge cron and
   anything unattributed never do. An *unknown* surface excludes
   itself, so forgetting to classify a new one fails in the customer's
   favour.
2. **Non-billable result → 0.** See [§4](#4-what-is-and-is-not-billable).
3. **Cap at the per-request maximum** (5 credits = $0.50). Anything above
   is `absorbed` — ours.

When a request also made *unpriced* calls, its computed cost is a lower
bound and the customer is billed the lower bound. Deliberate: a
metering gap must never overcharge.

### Layer 4 — credits

`eligible_micro_usd / 0.10`, kept in **milli-credits**. Fractional
throughout: a request can genuinely cost 0.11 credits, and rounding at
storage time is how drift becomes permanent.

Layers 3 and 4 are **pure functions** in
`origin/search_engine/credits.py` — policy in, numbers out, no
settings read, no ORM, no clock. That purity is what makes
`ai_credit_report --compare-policy` possible: replaying last month's
requests under a candidate policy is a function call, not a deploy. A
function that peeked at `settings.CREDIT_POLICY` could only answer
"what would this cost *now*", never "what did we say it cost *then*".

### Layer 5 — the reservation

See [§3](#3-enforcement-where-the-limit-actually-bites) — this is where
the customer experience lives.

### Layer 6 — the charge

One `AiCreditEntry`, posted once, **append-only**. `save()` refuses
updates, `delete()` refuses outright. Corrections are new `reversal`
rows referencing the original.

Exactly-once is a **constraint, not a lock**: a partial unique index
allows one `charge` per `request_id` and one `monthly` grant per
(user, period, plan). Credit entries have natural unique keys, so
`IntegrityError` *is* the idempotency mechanism.

Posting rides on `finish_request`, never on `close_request`, because
`--rebuild` replays the latter. A rebuild is therefore structurally
incapable of restating history. `RebuildGuardTests` fails the moment
anyone moves it.

**A balance is a view over the ledger**, not a counter:

```
balance = SUM(credits_milli) for (user, period)     # 60s cached
```

Grants are positive, charges negative. Consistent by construction, and
the audit trail comes free.

---

## 3. Enforcement: where the limit actually bites

This is the part most recently rebuilt, and the part worth
understanding, because the obvious design is wrong.

### The obvious design, and why it failed

A request's cost is **not knowable before it runs**. So the first
implementation gated on the *quote* — the most a request could be
charged (5 credits) — and refused anyone whose balance was smaller.

That is defensible in the abstract and bad in practice: it made the
last 5 credits of every plan unspendable. On Free, with 10 credits,
**half the allowance was dead**, and a user who had spent 6 of 10 was
told they were out of credits — while their balance said 4.

### What it does now

```
   ENTRY          balance > 0 ?              -> yes: run it
                                             -> no:  429, "out of AI credits"

   DURING         between every agent step:
                  cost so far >= the remaining balance ?
                                             -> yes: stop, explain, KEEP the
                                                     partial answer on screen
```

The budget is **the balance, and only the balance**. Not
`min(balance, per-request cap)` — the cap governs what a request may be
*charged*, never how far it may *run*. Cost above it lands in
`absorbed_jpy_milli`, which is the system stating out loud that we
carry the excess. Clipping the run to the cap as well would truncate a
long request from a Max user with 195 credits in hand and tell them
they had run out. Bounding request *length* is what
`AI_REQUEST_MAX_JPY_MILLI` is for, and it is a separate decision with
its own message.

So the stop fires on exactly one condition: **the user has genuinely
spent everything they have.** That is what keeps the message true
whenever it appears.

The stop is **cooperative and bounded**, exactly like the cancellation
and cost-ceiling checks it sits beside: it is checked *before* the next
model call, so an in-flight call always finishes and a run can end
slightly over budget. That overshoot is **ours** — the charge stays
capped at the per-request maximum.

The budget travels in `spend_kwargs`, not on a context object, because
the agent loop runs on a worker thread that rebuilds its context from
that dict. Anywhere else it reads 0 and the loop never stops — which
would leave a permissive gate with nothing behind it, strictly worse
than the strict gate it replaced.

### The rule that makes the permissive gate safe

**A run stopped for credits is charged.** `credits_exhausted` is a
billable result. If it were free, the cheapest way to use Genos would
be to spend down to zero and keep asking — every request stopping early
and costing nothing.

### The Free-tier circuit breaker

Free keeps a **daily** ask counter. It is not a plan limit and is never
presented as one: the monthly credit cap already bounds what a free
account can cost us; this bounds how fast it burns, which is what makes
scripted signup farms unattractive. Its copy mentions neither credits
nor upgrading — the user's balance is fine, and telling them to upgrade
would be wrong advice.

### What stopped applying at the flip

- **Per-model daily caps.** Cost-shaping devices that credits subsume.
  Enforcing both would refuse a request the customer has the credits to
  pay for.
- **The web-search daily cap.** Same argument, plus web search is now
  priced into the request, so enforcing it would charge twice.

Both counters still *increment* — Free's breaker reads one, and older
clients still read the payload keys — they simply no longer limit
anyone. Removing them is a later stage and would remove the rollback
path.

---

## 4. What is and is not billable

| Dimension | Billable | Not billable |
| --- | --- | --- |
| **Surface** | `ask`, `thread_summary`, `note_summary` | `search`, `index`, `eval`, `judge`, `unattributed` |
| **Result** | `success`, `credits_exhausted` | `provider_failure`, `application_failure`, `user_cancellation`, `safety_refusal` |
| **Purpose** | all | *(none excluded — see below)* |

The result column is the one with a subtle rule. The discriminator is
**not** "did the user get what they wanted" — it is **did the provider
perform the work**:

- A run the provider never performed (a 400, an infra error, zero
  tokens) is an **absent** request, not a cheap one. It bills zero and
  is excluded from cost averages entirely. This rule was learned the
  hard way: twelve dead OpenAI benchmark cells were once averaged in as
  successful free requests, reporting 0.40 credits per request instead
  of 0.60 and inflating every proposed allowance by half.
- Work that really happened is **not free merely because the request
  ended badly**. Hence `credits_exhausted`.

`excluded_purposes` is empty, and that is a statement rather than an
omission — see [§8](#8-known-gaps-stated-plainly) on multi-turn waste.

---

## 5. Versioning: two fingerprints, and why they are separate

Every ledger row and every rollup stores **both**:

| Stamp | Derived from | Moving it means |
| --- | --- | --- |
| `credit_policy_version` | `policy:` — the conversion rules | "what a request costs in credits changed" |
| `plan_entitlement_version` | `entitlements:` — the plan grants | "what a plan includes changed" |

These are different commercial acts, so they are different
identifiers. Both are **derived** (a SHA-256 of the parsed values, not
a string someone types), because the failure this prevents is two
regimes silently sharing one identifier after an editor forgot to bump
a label.

### The rule that generalises

> **Any versioned dimension needs a don't-sum-across-regimes guard —
> not just the one you thought of first.**

The *cost* report already refused to sum across rate cards. The
*conversion* policy did not, and on live production data it summed a
legacy `shadow-v0` row (¥2/credit) with `cp-v1` rows (¥15) and printed
"eligible ¥0.00, credited ¥12.68" — true of no single regime. Both
reports now flag a window that spans policies instead of adding it up.

**Practical consequence:** changing an entitlement *after* users have
accumulated history splits the data into two regimes you cannot
compare. If the allowances are wrong, change them **before** the next
measurement window, not after.

---

## 6. Where things live

| Concern | File |
| --- | --- |
| Commercial numbers (the file to edit) | `genos-api/apis/credit_policy.yaml` |
| Policy loader, fingerprints, boot validation | `genos-api/apis/credit_policy.py` |
| Provider prices + rate card | `genos-api/apis/llm_models.yaml` |
| Credit arithmetic (pure) | `origin/search_engine/credits.py` |
| Currency: base unit, conversion, formatting | `origin/search_engine/money.py` |
| Ledger, balances, grants | `origin/search_engine/credit_ledger.py` |
| Event recording, rollups, settlement | `origin/search_engine/spend_recorder.py` |
| Request lifecycle for non-streaming surfaces | `origin/search_engine/metered.py` |
| Gate, budget, `credits` payload | `origin/search_engine/agent_views.py` |
| The mid-run stop | `origin/search_engine/agent/controller.py` |
| Customer-facing meter | `genos-frontend/.../settings/CreditBalance.tsx` |

### The commercial file

`credit_policy.yaml` is kept apart from `llm_models.yaml` on purpose:
that file answers *what does a call cost us* (technical,
provider-driven), this one answers *what do we ask the customer to
carry* (commercial, our decision). They change for different reasons on
different schedules, and a provider price edit must never look like a
pricing decision in review.

### The frontend switch is the payload, not a flag

`/agent/features/` and `/agent/models/` include a `credits` block
**only when the server enforces credits**. Its presence is the client's
render switch — the same convention the effort picker uses.

This means the frontend can ship before the server flips, and needs no
deploy at the flip. A client that showed a credit balance while the
server still enforced ask counts would be telling the user about a
limit that was not limiting them.

The credit meter **replaces** the daily rows rather than joining them.
Two limits on screen when only one applies is worse than the old UI.

Two details in the meter that are deliberate:

- The bar fills with what has been **used**, matching the task and note
  quota bars in the same modal. One Settings modal must not contain two
  meters filling in opposite directions.
- The low-balance warning fires at **"a request may not complete"**, not
  at a percentage. On a 10-credit plan a 10% threshold would stay silent
  through every stop.

---

## 7. The numbers

### What was measured

First real benchmark, 2026-07-26 — 36 live cells, 4 request classes ×
3 providers × 3 effort levels, run against real providers with real
money:

| Cell | Mean credits |
| --- | ---: |
| gemini low / medium / high | 0.08 / 0.56 / 0.51 |
| claude low / medium / high | 0.20 / 0.75 / 1.47 |
| openai (all rungs) | **not measured** — every cell 400'd |

- **Mean ~0.60 credits per request** across working providers.
- **Max observed 2.28** (claude / high) — so the 5-credit per-request
  cap sits at roughly 2× the worst real request and has never bound.
- Spread from cheapest to dearest cell: **28×**. This is the number
  that justifies the whole model.

### ⚠️ That mean is already out of date

OpenAI was excluded because every cell failed. It has since been fixed,
and a re-run on 2026-07-26 completed **9/9 OpenAI cells** at a mean of
**0.31 credits** — roughly half the blended figure, because the fix
turns OpenAI's reasoning off ([§8.3](#83-openai-effort-rungs-no-longer-reason)).

So the ~0.60 blended mean was computed across two providers out of
three, and adding the cheapest one **pulls it down**. Every
requests-per-month number below inherits that, and is therefore a
*floor*, not an estimate. The blended mean needs re-deriving from a
full-matrix run — and preferably from real traffic rather than a
benchmark.

### 7.1 The first real charges — 2026-07-28

The ledger now holds **75 charges totalling 14.275 credits**, all under
one policy (`cp-v1+0523544bdfe3`), so these figures are single-regime and
comparable ([§5](#5-versioning-two-fingerprints-and-why-they-are-separate)).
This is the first cost-per-request number that came from requests
somebody actually made rather than from a benchmark:

| | Benchmark assumption | Measured on posted charges |
| --- | ---: | ---: |
| Mean credits / request | 0.60cr | **0.1903cr** |
| Requests per 100 credits | ~168 | **525** |
| low / medium credits / request | — | 0.049 / 0.360 |
| p50 / p75 / p90 / p95 / max | — | 0.09 / 0.21 / 0.62 / 0.76 / **1.05** |

Two things follow immediately:

- **The 0.60cr basis is ~3.15× conservative.** On this mean, Free's 10
  credits buy ~53 requests rather than ~17.
- **The per-request cap still has never bound.** Max observed is 1.05cr
  against a 5-credit cap — consistent with the benchmark's 2.28cr max.

Utilisation, which is the [§9](#9-why-the-roadmap-is-paused) question:
3 Free users, 13.50cr charged of 30cr granted, **2 users past 50%, none
past 80%, and `would_have_blocked` is zero.** Nobody has been refused
entry or stopped mid-run. Divergence is healthy too — actual cost $1.44,
eligible $1.43, credited ≈$1.51, absorption ratio 0.95×.

#### Why this does *not* re-size the plans

It is tempting to read 525 requests per 100 credits as licence to keep
the allowances (or to cut them). It is not, and the reason is the same
one that governs [§4](#4-what-is-and-is-not-billable)'s averaging rule:

> **n=75 across ~4 internal accounts is a fact about how we tested this
> week, not about cost per customer request.**

The mean is dominated by the low/medium *count* split, and that split is
ours. It is also about to move on its own: the default effort for
users with no stored preference became **low**, which is exactly why the
measured mean sits so far under the benchmark's medium-weighted one.

There is also no deadline pressuring the decision. [§5](#5-versioning-two-fingerprints-and-why-they-are-separate)
warns against changing entitlements *mid-measurement-window*, and with
zero paying customers there is no window worth preserving — the
regime-split cost of changing them today is nil. Changing now on
self-test data and again when real traffic arrives is **two** splits, not
one. So: record the 3×, keep the pause.

The two fingerprints behaved exactly as [§5](#5-versioning-two-fingerprints-and-why-they-are-separate)
intends, which is worth recording because it is the first time they have
been read against real rows:

| Stamp | Distinct values in July | Meaning |
| --- | --- | --- |
| `plan_entitlement_version` | **one** (`cp-v1+a295647ac7b3`) | Plan grants never changed — the entitlement record is unbroken. |
| `credit_policy_version` | **two** on grants (`+0523544bdfe3`, `+64e2e99ba018`) | The conversion rules were edited mid-month. |

So the thing that moved was *what a request costs in credits*, not *what
a plan includes* — two different commercial acts, which is the whole
reason they are separate identifiers. All **75 charges carry the single
`+0523544bdfe3` conversion**, which is what makes the figures above
comparable; the second hash appears only on two grants, where the
conversion stamp does not affect the amount.

*(The grants reconcile cleanly: 5 monthly grants totalling 240cr — 4 Free
at 10cr and 1 Max at 200cr — against 4 charged users, i.e. one Free user
granted but never charged.)*

### What that implies

| Plan | Credits | ≈ req/mo at 0.60cr | ≈ req/mo at 0.19cr | Old daily cap, monthly |
| --- | ---: | ---: | ---: | ---: |
| Free | 10 | ~17 | ~53 | 600 |
| Core | 40 | ~67 | ~210 | 3,000 |
| Pro | 100 | ~168 | ~525 | 7,500 |
| Max | 200 | ~336 | ~1,051 | 15,000 |

Both middle columns are shown because **neither is customer traffic**:
0.60cr is a two-provider benchmark ([§7](#7-the-numbers)), 0.19cr is 75
requests of internal testing ([§7.1](#71-the-first-real-charges--2026-07-28)).
The true figure is very likely between them, and the honest reading is
that the felt limit is *at least* the left column and possibly 3× that.

The right-hand column is not a like-for-like comparison — nobody made
600 asks a month — but it does show that the *felt* limit changes a
lot, most sharply on Free. Bounding free-tier exposure to $1/month is
the stated goal and this achieves it on either mean.

### How much of this is trustworthy

| Number | Confidence | Why |
| --- | --- | --- |
| Relative cost between request classes | **High** | Directly measured, consistent across providers |
| Absolute yen per request | **Medium** | Depends on the rate card; three rates are provisional, and explicit-cache writes are priced at zero ([§8.2](#82-explicit-cache-writes-are-priced-at-zero)) |
| $0.10 per credit | **Low** | A round number chosen before measurement, never reconciled against an invoice |
| Requests-per-month figures | **Low–medium** | 36 synthetic cells plus 75 internal-testing requests; no real user mix either way |

---

## 8. Known gaps, stated plainly

Ordered by how much they could change a decision.

### 8.1 Invoice reconciliation has never happened — **the big one**

The credit unit rests on a benchmark and on **three provider rates that
have never been checked against a bill** (Vertex embeddings, Tavily
search, Cohere rerank). This is the roadmap's own gate 2 (reconcile
within 5–10%), and it is open.

It matters more than its ~0.4% share of spend suggests, because of a
structural blind spot: **the yen safety ceiling cannot detect an
under-priced rate card.** The ceiling and the cost it checks both read
the same `cost_jpy_milli`. If a rate is too low, the ceiling's own
input is too low and it cannot trip. Invoice reconciliation is the
*only* control for that failure.

**It is now cheap to do, and worth doing on Gemini first.** Gemini runs
through Vertex in production, so it lands on the GCP bill alongside the
embeddings — and it is **93% of spend** (¥199.11 of ¥213.15 on
2026-07-28). One day's Vertex AI figure against one day's `ai_cost_report`
closes gate 2 for the provider that actually carries the volume, and it
is the only way to settle [§8.2](#82-explicit-cache-writes-are-priced-at-zero).

There is no programmatic path to actual spend today: GCP exposes cost
data through a **BigQuery billing export**, and none is configured on
either project. Enabling it turns this check from a console read into a
query, which is the difference between doing it once and doing it
monthly.

### 8.2 Explicit-cache writes are priced at zero

A rate that was correct became incorrect when a flag flipped, which is
the failure mode [§8.1](#81-invoice-reconciliation-has-never-happened--the-big-one)
cannot see.

`apis/llm_models.yaml` gives every Gemini model `cache_write: 0`, and the
comment explains why:

> Gemini's implicit cache and OpenAI's automatic cache have no separate
> write charge, so their `cache_write` is 0.

That was true when only *implicit* caching existed. `GEMINI_EXPLICIT_CACHE`
now creates real `CachedContent` resources, and
`origin/search_engine/llm/gemini_cache.py` books each creation's tokens
into `cache_write_tokens` — the bucket the rate card multiplies by **zero**.
The same file also states that per-hour cache *storage* is deliberately
not modelled.

Production, 24h to 2026-07-28: **11 create calls, 185,558 `cache_write`
tokens, priced at ¥0.**

**The magnitude is unknown, and no percentage should be quoted for it.**
Three things are unresolved: how those creates split between
`gemini-3.6-flash` ($1.50/1M in) and `gemini-3.5-flash-lite` ($0.30/1M in);
whether Gemini bills explicit-cache *creation* at the input rate at all,
rather than charging only per-hour storage; and the storage line itself.

Evidence it is probably not large: reconstructing the `gemini-3.6-flash`
row from the priced rates lands within ~1.6% of the observed ¥161.52,
with observed slightly *above* predicted. Had 185K tokens been riding
free inside that row, the prediction would have come in materially low.

Creation volume is bounded by design, which is what keeps this a
metering question rather than a cost problem: the cache key digests only
the model, system instruction and tool declarations, so it scales with
worker count and TTL (3600s, refreshed at 80%), not with traffic.

The invoice is the only instrument. See
[§8.1](#81-invoice-reconciliation-has-never-happened--the-big-one).

### 8.3 OpenAI effort rungs no longer reason

**The outage is fixed.** Every OpenAI ask on every rung used to return
HTTP 400:

> Function tools with reasoning_effort are not supported for
> `gpt-5.6-luna` in `/v1/chat/completions`. To use function tools, use
> `/v1/responses` or set `reasoning_effort` to `'none'`.

We never sent `reasoning_effort` — OpenAI applies a server-side default
that Chat Completions refuses to combine with function tools, so
*omitting* the parameter was the bug. Since the agent always carries
tools, that was 100% of OpenAI asks while the provider stayed
selectable in Settings. The adapter now sends `reasoning_effort:
"none"` on tool-carrying calls only.

**What remains a gap** is the shape of that fix. OpenAI rungs now run
with reasoning **off**, so `luna / terra / sol` differ by model tier
alone, while Claude and Gemini still scale reasoning with effort. "High
effort" therefore means something materially different depending on the
provider — and the cheaper 0.31 credits per request is partly *because*
of it, not a free win.

The fix that keeps both is porting the adapter to `/v1/responses`,
which supports reasoning and tools together. That is a much larger
change and has to be judged against the eval suite rather than a smoke
test.

### 8.4 Multi-turn summary regeneration — **fixed and now verified in production**

This section used to describe an open gap. Both halves of it have since
resolved, and in the right order, so it is kept as a record rather than
a warning.

**The gap as it was:** each turn re-summarised the whole earlier
conversation from scratch — turn N paying for a summary of turns 1..N-3,
turn N+1 paying again for turns 1..N-2, quadratic in session length. The
waste was the *regeneration pattern*, not any single call, so it could
never be excluded per-row in `excluded_purposes`; only an efficiency
change could fix it.

**The fix** folds only newly-aged-out turns into the carried summary,
with state on `AgentSession.rolling_summary_text` / `_through`. The
`through` marker is load-bearing: a summary of unknown span cannot be
extended without double-counting. Measured at the time: 63% fewer prompt
characters over 25 turns, and **flat** (~320) rather than growing
(~1,540).

**`RAG_SESSION_ROLLING_SUMMARY` is now `true` in production** — the fix
shipped before the flag was turned on, which is the order this section
asked for.

**And production traffic now confirms it.** The fix had only ever been
checked by tests and simulation. In the 24h to 2026-07-28 the `summary`
purpose ran 5 calls at **25–30 input tokens each — flat — and 0.7% of
spend**. Flatness is the whole signature: under the old from-scratch
path, per-call input would climb with session length. Nothing here needs
doing.

### 8.5 The quote is flat

`request_max_credits` is one number for every request. The roadmap
wants a per-class typical/max range ("this usually costs X–Y"), which
needs per-request-class distributions that 36 cells cannot supply.
Anything narrower today would be guesswork wearing a decimal point.

### 8.6 Periods are UTC calendar months, not billing anchors

⚠️ **Fix this before the first paid subscription, not after.** It is
filed among the "wait for the numbers" items in [§10](#10-what-is-left-to-build)
and does not belong there: no amount of usage data makes it clearer, and
its trigger is a specific event rather than a threshold.

`ensure_monthly_grant` (`origin/search_engine/credit_ledger.py`) posts the
**full** month's entitlement for a (user, plan, period). There is no
pro-rating by signup date. So someone who subscribes to Pro on the 20th
receives 100 credits for eleven days of paid service, and another 100 on
the 1st — roughly a month and a half of allowance inside one billing
cycle.

The error runs in the *customer's* favour, which is why it is a revenue
leak and not a complaint. That also makes it much cheaper to fix while
nobody is affected: tightening an allowance people have already received
is a support conversation, and doing it to the first cohort of paying
customers is the worst possible time.

Nothing local stores a billing anchor (`current_period_end` is fetched
live from Stripe per call), so anchor-relative periods need either a
Stripe call per balance read or a new persisted field plus a webhook.
**No current number depends on it** — with zero subscribers the leak is
theoretical, which is exactly the window in which to close it.

### 8.7 Credit strings are English-only

`CreditBalance`'s copy exists only in the `en` dictionary. The other
six locales fall back to English at runtime, so a Japanese user sees
English credit copy in an otherwise translated modal.

### 8.8 Smaller, but real

- **Charges are per user**, with `team_id` recorded — team pooling
  becomes a query change rather than a migration, whenever it is wanted.
- **Two deliberate under-counts in the mid-run check**: it reads only
  the worker thread's running total (missing pre-worker summary calls),
  and it is checked between steps. Both err toward letting the user
  finish, which is the right direction to be wrong in.
- **Rollback does not unwind charges.** Unsetting the flag stops
  enforcement immediately, but the ledger is append-only. Make a user
  whole with `ai_credit_grant`, never by erasing.

---

## 9. Why the roadmap is paused

The engine is complete and enforcing. What is missing is **evidence**,
and no amount of further building produces it:

1. **Charging works, but on our own traffic.** As of 2026-07-28 the ledger
   holds 5 grants and **75 charges** — so the posting path is proven
   end-to-end on real requests, which it was not before
   ([§7.1](#71-the-first-real-charges--2026-07-28)). But those 75
   requests came from ~4 internal accounts. **No paying customer has been
   charged.** The mean they produce (0.19cr) is a fact about how we test,
   not about customer behaviour.
2. **The rate card has not met an invoice** ([§8.1](#81-invoice-reconciliation-has-never-happened--the-big-one)),
   and explicit caching has since added a line priced at zero
   ([§8.2](#82-explicit-cache-writes-are-priced-at-zero)).
3. **Entitlements are fingerprinted**, so changing them after data
   accumulates splits the record into two regimes that cannot be
   compared ([§5](#5-versioning-two-fingerprints-and-why-they-are-separate)).

Point 1 has moved from "unknown" to "known, on the wrong population",
which retires a *risk* (does posting even work?) without answering the
*question* (what does a customer request cost?). Point 2 has not moved
and is now the binding constraint — it is the one item on this list that
does not require waiting for customers.

So the sequence is unchanged: **accumulate real usage → reconcile against
the first invoices → decide whether $0.10 and 10/40/100/200 survive →
only then build further.** With the invoice step promoted, because it can
start today.

> **2026-07-31 update:** the allowance decision landed early as part of
> the UX tier model flip (`../UX_TIER_MODEL_PLAN.md`): entitlements are
> now **5/30/70/150** — credits became the invisible fair-use backstop,
> not the product. That is the "regime split on internal data" the
> warning below anticipated; accepted deliberately, and it moved
> `plan_entitlement_version` as designed. `$0.10/credit` and the
> ceilings are unchanged.

⚠️ **Point 3 is not a deadline.** Fingerprinting makes entitlement
changes costly *once there is history worth comparing*; with zero paying
customers there is not. Do not read the month boundary as a window
closing — changing the allowances now on internal data and again when
real traffic lands is two regime splits instead of one.

### What to watch, and what would change a decision

Run `ai_credit_report` once real traffic has accumulated:

| Signal | Reading | Action |
| --- | --- | --- |
| Users at 100% of allowance | Allowances too small | Raise entitlements **before** the next window |
| `would_have_blocked` counts | Users being refused entry | Same |
| Day-of-month exhaustion | *When* people run out | Early = allowance too small; late = fine |
| Requests per 100 credits | Real-world cost per request | Compare against 0.60 (benchmark) and 525 (internal, [§7.1](#71-the-first-real-charges--2026-07-28)) |
| Credit-vs-yen divergence | Rate card drifting from policy | Re-derive ¥/credit |

Baseline readings as of 2026-07-28, all from internal traffic: 0 users at
100%, 2 of 3 Free users past 50%, `would_have_blocked` = 0, 525 requests
per 100 credits, absorption 0.95×. These are the numbers a real-customer
reading should be compared *against* — not evidence about customers.

`--compare-policy <file>` replays stored requests under a candidate
policy without writing anything, which is how a proposed change gets
tested before it becomes a change.

---

## 10. What is left to build

Nothing here is started. Most of it should wait for
[§9](#9-why-the-roadmap-is-paused) to resolve — but "the roadmap is
paused" is not the same as "nothing is actionable", and the groups below
are separated by **what would actually unblock each one**, because
filing them all under one gate hid two items that need doing sooner.

**Blocked on production data**

- Re-deriving ¥/credit and the entitlements from real usage.
- Per-class quotes (§8.5) — needs many more measured cells.

**Blocked on having customers — which is not the same gate**

These are often filed as "waiting for the numbers". They are not: what
they lack is *someone to serve*. No amount of measurement unblocks them,
and the numbers barely change the design.

- ~~**Top-up purchases.**~~ **BUILT** (2026-08-03, genos-api #288/#289,
  frontend #369 — dark until Stripe prices are configured; see
  [§10.1](#101-credit-packs-as-built)). The note that used to sit here
  claimed this was "checkout and webhook work, not ledger work" because
  `kind = purchased` existed. **That claim was wrong**, and is worth
  recording because it is exactly what the next person would believe:
  the ledger's `period` column IS the expiry model, so a purchased
  grant died at month end; a charge row cannot say which bucket it drew
  from (`uq_credit_charge_per_request` + no `kind` on `post_charge`);
  and the webhook layer's idempotency is *convergence* — fine for
  setting a tier, double-granting for an additive credit. What shipped
  derives the split instead of recording it: monthly-first falls out of
  `max(0, charges − allowance)` per period, and non-expiry falls out of
  summing purchased grants across all periods.
- **Team credit pooling.** One shared balance instead of per-seat. The
  ledger records `team_id` on every entry for exactly this.
- **Rollover.** Unused credits carrying into the next month. Needs an
  expiry model — `AiCreditEntry.kind` already separates monthly from
  promotional and purchased because their expiry rules will diverge.

**Do before the first paid subscription**

- **Stripe-anchored periods** ([§8.6](#86-periods-are-utc-calendar-months-not-billing-anchors)).
  Grants are not pro-rated, so a mid-month subscriber gets a full month's
  credits for a partial month. Waiting for data does not sharpen this one,
  and the fix gets more expensive the moment it has affected somebody.

**Deferred on purpose**

- **Removing the ask-count machinery.** Counters, per-model caps, the
  web-search cap and the legacy payload keys. It is the rollback path,
  so it goes last rather than when the numbers settle.

**Independent of the pause**

- **Invoice reconciliation (§8.1) — do this one first.** It is the
  unblocker, not a task waiting on one, and it is the only control for
  §8.2. Start with Gemini: 93% of spend, and it bills through GCP.
- Enabling a **BigQuery billing export** (§8.1), so reconciliation is a
  query rather than a console read.

### 10.1 Credit packs, as built

**Model.** Two buckets, one ledger. The monthly allowance is spent
first; purchased credits never expire. No charge row records a bucket —
the split is derived, which is what makes it safe against the
constraint that allows one charge per request:

```text
monthly_remaining(P) = max(0, pool_grants(P) − charges(P))
purchased_remaining  = Σ purchased grants (all periods)
                       − Σ over P ≥ first purchase of overspend(P)
```

The first-purchase bound matters: shadow-mode history is full of
"overspend" that was never anyone's debt, and without the bound a
customer's first pack would be consumed to zero on arrival. At purchase
time, any overshoot already carried *this* month is absorbed by a
system grant so buying 100 always yields 100 — bounded by the
per-request cap, and only bringing forward a forgiveness the month-end
rollover already performs.

**Packs.** `credit_packs:` in `credit_policy.yaml` (amounts only,
outside both fingerprints — a pack changes neither what a request costs
nor what a plan includes). Prices per currency in
`STRIPE_CREDIT_PACK_PRICES` — a separate env var from the subscription
map so `tier_for_price` can never resolve a pack price to a tier.

**Exactly-once.** `AiCreditEntry.external_ref` holds the Checkout
Session id under a partial unique index; a redelivered webhook is an
`IntegrityError`, not a second grant. **Checkout is card-only** (owner
decision 2026-08-03, genos-api #290) — konbini/bank transfer settle
days after the session completes, all downside for an instantly
delivered good, so they are not offered. The `payment_status` guard and
the `async_payment_succeeded` branch remain as defense in depth for the
day the method list is widened. A lost webhook self-heals via
`reconcile_credit_packs` on `/billing/refresh/`, which the client
already calls on every return from Stripe.

**Refunds:** manual, by decision — `ai_credit_grant` / `reverse_entry`
with reason + actor. Reversing a purchased grant lands on the purchased
side (the partition is by `kind`).

**Go-live** (it ships dark): create one-off Prices in Stripe —
100cr $30/¥4,500 · 50cr $20/¥3,000 · 10cr $5/¥750 — then set
`STRIPE_CREDIT_PACK_PRICES='{"usd":{"pack_100":"price_…","pack_50":"price_…","pack_10":"price_…"},"jpy":{…}}'`
on backend-django. `purchasable_credit_packs()` derives availability
from that config, so an unset var sells nothing and an unpriced
currency is simply not offered. Buying requires `credits_authoritative()`
(already true in prod) and a non-unlimited effective tier.

No webhook-endpoint changes: `checkout.session.completed` — already
subscribed for subscriptions — is sufficient, since checkout is
card-only. **Local testing has one extra step the first time**: the
compose file forwards env vars by explicit list, so the variable also
needs its line in `genos-platform/docker/docker-compose.yml`
(platform #39) — set in `.env` alone it silently never reaches Django
and the catalogue stays empty. Railway has no such list; the service
variable is enough.
- Fixing OpenAI (§8.3).
- Localising the credit strings (§8.7).

Multi-turn waste is no longer on this list — it shipped and is verified
in production (§8.4).

---

## 11. Operating it

### Flags

| Flag | Prod | Effect |
| --- | --- | --- |
| `AI_COST_METER` | on | Records spend. Everything else needs it. |
| `AI_CREDITS_SHADOW` | on | Computes and posts credits. |
| `AI_CREDITS_AUTHORITATIVE` | **on** | Credits are the customer's limit. |
| `AI_CEILING_ROUTE_CHEAPEST` | on | Ceiling degrades to a cheaper model. |
| `AI_CEILING_PAUSE` | on | Ceiling can pause an account. |

`AI_CREDITS_AUTHORITATIVE` **refuses to act without
`AI_CREDITS_SHADOW`**: with no ledger being written, every balance
would read full forever, and enforcing on that would look like it works
while gating nobody.

Set flags on **every** service that runs AI work — the web service *and*
the crons. Ceiling values live in `credit_policy.yaml`, not in the
environment.

These other flags are not part of the credit engine but **change what a
request costs**, so a credits figure cannot be interpreted without
knowing their state (all verified on `backend-django`, 2026-07-28):

| Flag | Prod | Why it matters here |
| --- | --- | --- |
| `AGENT_EFFORT_LEVELS` | on | Effort rungs pick the model; cost differs ~7× low vs medium. |
| `GEMINI_EXPLICIT_CACHE` | on | Cut medium's cost 57%. Introduces §8.2's unpriced line. |
| `AGENT_TWO_TIER_LOOP` | on (since 06:26 UTC 2026-07-28) | Planning steps on the cheap rung. No settled data yet. |
| `RAG_SESSION_ROLLING_SUMMARY` | on | See §8.4 — safe now, was not always. |
| `AGENT_THINKING_BUDGETS` | **off** | Held back deliberately: budget 0 regressed abstention. |

⚠️ **Read the live state, never this table:**
`railway variables --service backend-django`. Two of these moved within
hours of this document being written, and a stale flag table is worse
than none — it makes a cost number look explained when it is not.

⚠️ **A flag flip redeploys the service, so it has no retroactive effect on
data.** When a cost number disagrees with a flag's expected effect, get
the deploy time before concluding the flag is broken — the window may
simply predate it. Inside the container:

```bash
python -c "up=float(open('/proc/uptime').read().split()[0]); \
st=int(open('/proc/1/stat').read().split()[21])/100.0; print(up-st)"
```

(`/proc/uptime` alone is the *host's* on Railway — hundreds of days, and
useless.)

### Commands

| Command | Use |
| --- | --- |
| `ai_credit_report` | Consumption, exhaustion, blocked counts. **The one to read.** |
| `ai_credit_report --currency jpy` | Same, read in ¥/€/£. Refuses an unpinned currency rather than inventing a rate. |
| `ai_credit_report --compare-policy <f>` | Replay under a candidate policy, read-only |
| `ai_cost_report` | Yen view: providers, purposes, surfaces, coverage |
| `ai_cost_report --rebuild` | Re-derive rollups. Never touches the ledger. |
| `ai_credit_grant` | Manual grant or reversal, with a reason code |
| `ai_credit_benchmark` | Measure cost per request class. **Spends real money — run locally.** |
| `ai_cost_prune` | Retention. Never prunes ledger entries. |

### Rollback

Unset `AI_CREDITS_AUTHORITATIVE`. Enforcement stops immediately and the
daily ask limits resume; the frontend reverts on its own because the
`credits` payload disappears. Posted charges are **not** unwound.

---

**Related:** [`AI_CREDIT_ENGINE.md`](./AI_CREDIT_ENGINE.md)
· [`AI_COST_METER.md`](./AI_COST_METER.md)
· [`AI_USAGE_METERING_STRATEGY_AND_STAGE_ROADMAP_V2_EN.md`](./AI_USAGE_METERING_STRATEGY_AND_STAGE_ROADMAP_V2_EN.md)
· [`RAILWAY_DEPLOY.md`](../RAILWAY_DEPLOY.md)
· [`SUBSCRIPTION_TIERS.md`](../SUBSCRIPTION_TIERS.md)
