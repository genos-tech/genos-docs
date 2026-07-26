# The AI credit model, as built

**Status: LIVE in production.** `AI_CREDITS_AUTHORITATIVE=true` on
`backend-django` — the monthly credit balance is the limit customers are
actually subject to. Daily ask counts no longer limit anyone.

*Last verified against production: 2026-07-26.*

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
stage needs production data we do not have yet — see
[§9](#9-why-the-roadmap-is-paused).

| Want | Read |
| --- | --- |
| How the machinery is designed and why | [`AI_CREDIT_ENGINE.md`](./AI_CREDIT_ENGINE.md) |
| The cost meter underneath it (Phase 0) | [`AI_COST_METER.md`](./AI_COST_METER.md) |
| Where we were going | [`..._ROADMAP_V2_EN.md`](./AI_USAGE_METERING_STRATEGY_AND_STAGE_ROADMAP_V2_EN.md) |
| Flags, deploys, the flip | [`RAILWAY_DEPLOY.md`](../RAILWAY_DEPLOY.md) §4.13–4.14 |
| Plan tiers and their other limits | [`SUBSCRIPTION_TIERS.md`](../SUBSCRIPTION_TIERS.md) |

---

## 1. The model in one page

A customer's plan grants **AI credits** each calendar month. Every AI
request they make consumes credits in proportion to what it actually
cost us to serve.

```
   1 credit  =  ¥15 of eligible direct AI cost
```

| Plan | Credits / month | Measured requests* | Internal ¥ ceiling |
| --- | ---: | ---: | ---: |
| Free | 10 | ~17 | ¥150 |
| Core | 40 | ~67 | ¥600 |
| Pro | 100 | ~168 | ¥1,500 |
| Max | 200 | ~336 | ¥3,000 |
| Enterprise | unlimited | — | none |

\* At the measured mean of **~0.60 credits per request** ([§7](#7-the-numbers)).
Not a promise — a heavy user gets fewer, a light user more. That is the
point of charging by cost rather than by request count.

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

It is not money, and is never shown as money. `¥15` is an internal
conversion parameter. Customer-facing copy says credits and only
credits — a yen figure is something the customer never agreed to and
cannot act on. There is a test asserting the refusal message contains
no `¥`.

---

## 2. How a request becomes a charge

Six layers, each a separate concern, in the order they run.

```
  1. RAW SPEND      every provider call        AiSpendEvent
         |                                     (never rewritten)
  2. ACTUAL COST    priced, summed per request AiRequestCost
         |                                     (derived, rebuildable)
  3. ELIGIBLE COST  what a customer may carry  AiRequestCost.eligible_jpy_milli
         |
  4. CREDITS        eligible ¥ -> credits      AiRequestCost.shadow_credits_milli
         |
  5. RESERVATION    checked while it runs      SpendContext.credit_budget_jpy_milli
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
3. **Cap at the per-request maximum** (5 credits = ¥75). Anything above
   is `absorbed` — ours.

When a request also made *unpriced* calls, its computed cost is a lower
bound and the customer is billed the lower bound. Deliberate: a
metering gap must never overcharge.

### Layer 4 — credits

`eligible_milli_yen / 15`, kept in **milli-credits**. Fractional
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
turns OpenAI's reasoning off ([§8.2](#82-openai-effort-rungs-no-longer-reason)).

So the ~0.60 blended mean was computed across two providers out of
three, and adding the cheapest one **pulls it down**. Every
requests-per-month number below inherits that, and is therefore a
*floor*, not an estimate. The blended mean needs re-deriving from a
full-matrix run — and preferably from real traffic rather than a
benchmark.

### What that implies

| Plan | Credits | ≈ requests / month | Old daily cap, monthly |
| --- | ---: | ---: | ---: |
| Free | 10 | ~17 | 600 |
| Core | 40 | ~67 | 3,000 |
| Pro | 100 | ~168 | 7,500 |
| Max | 200 | ~336 | 15,000 |

The right-hand column is not a like-for-like comparison — nobody made
600 asks a month — but it does show that the *felt* limit changes a
lot, most sharply on Free. Bounding free-tier exposure to ¥150/month is
the stated goal and this achieves it.

### How much of this is trustworthy

| Number | Confidence | Why |
| --- | --- | --- |
| Relative cost between request classes | **High** | Directly measured, consistent across providers |
| Absolute yen per request | **Medium** | Depends on the rate card; three rates are provisional |
| ¥15 per credit | **Low** | A round number chosen before measurement, never reconciled against an invoice |
| Requests-per-month figures | **Low–medium** | 36 cells of synthetic traffic, no real user mix |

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

### 8.2 OpenAI effort rungs no longer reason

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

### 8.3 Multi-turn summary regeneration — **fixed, unproven in prod**

Each turn used to re-summarise the whole earlier conversation from
scratch: turn N paid for a summary of turns 1..N-3, turn N+1 paid again
for 1..N-2. The waste was the *regeneration pattern*, not any single
call, so it could never be excluded per-row in `excluded_purposes` —
the fix had to be an efficiency change, and now is one.

The summary is built **incrementally**: each turn folds only the turns
that newly aged out into the summary it already had, so the prompt is
`summary + one turn` however long the conversation runs. State lives on
`AgentSession.rolling_summary_text` / `_through`.

Measured over a simulated 25-turn session:

| Turn | Old prompt | New prompt | Saving |
| ---: | ---: | ---: | ---: |
| 4 | 143 chars | 143 chars | 0% *(first summary — from scratch by design)* |
| 8 | 399 | 318 | 21% |
| 12 | 655 | 318 | 52% |
| 20 | 1,200 | 323 | 74% |
| 25 | 1,540 | 323 | 80% |

**63% fewer summary-prompt characters across the session**, and the new
figure is flat — the old one grows without bound.

**Still unproven where it counts:** `RAG_SESSION_ROLLING_SUMMARY` is
unset in production, so this is verified by tests and a simulation, and
has never run against real traffic. Watch the `summary` purpose line in
`ai_cost_report` after enabling it.

### 8.4 The quote is flat

`request_max_credits` is one number for every request. The roadmap
wants a per-class typical/max range ("this usually costs X–Y"), which
needs per-request-class distributions that 36 cells cannot supply.
Anything narrower today would be guesswork wearing a decimal point.

### 8.5 Periods are UTC calendar months, not billing anchors

A user who subscribes on the 20th gets a full grant on the 1st.
Nothing local stores a billing anchor (`current_period_end` is fetched
live from Stripe per call), so anchor-relative periods need either a
Stripe call per balance read or a new persisted field plus a webhook.
No current number depends on it.

### 8.6 Credit strings are English-only

`CreditBalance`'s copy exists only in the `en` dictionary. The other
six locales fall back to English at runtime, so a Japanese user sees
English credit copy in an otherwise translated modal.

### 8.7 Smaller, but real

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

1. **Nobody has been charged yet.** As of 2026-07-26 the production
   ledger holds 2 grant entries and **0 charges**. Every number in
   [§7](#7-the-numbers) comes from synthetic benchmark traffic.
2. **The rate card has not met an invoice** ([§8.1](#81-invoice-reconciliation-has-never-happened--the-big-one)).
3. **Entitlements are fingerprinted**, so changing them after data
   accumulates splits the record into two regimes that cannot be
   compared ([§5](#5-versioning-two-fingerprints-and-why-they-are-separate)).

So the sequence is: **accumulate real usage → reconcile against the
first invoices → decide whether ¥15 and 10/40/100/200 survive → only
then build further.**

### What to watch, and what would change a decision

Run `ai_credit_report` once real traffic has accumulated:

| Signal | Reading | Action |
| --- | --- | --- |
| Users at 100% of allowance | Allowances too small | Raise entitlements **before** the next window |
| `would_have_blocked` counts | Users being refused entry | Same |
| Day-of-month exhaustion | *When* people run out | Early = allowance too small; late = fine |
| Requests per 100 credits | Real-world cost per request | Compare against the 0.60 assumption |
| Credit-vs-yen divergence | Rate card drifting from policy | Re-derive ¥/credit |

`--compare-policy <file>` replays stored requests under a candidate
policy without writing anything, which is how a proposed change gets
tested before it becomes a change.

---

## 10. What is left to build

Nothing here is started, and nothing should start before
[§9](#9-why-the-roadmap-is-paused) resolves.

**Blocked on production data**

- Re-deriving ¥/credit and the entitlements from real usage.
- Per-class quotes (§8.4) — needs many more measured cells.

**Ready to build once the numbers settle**

- **Removing the ask-count machinery.** Counters, per-model caps, the
  web-search cap and the legacy payload keys. Deliberately deferred:
  it is the rollback path.
- **Top-up purchases.** Buy credits mid-month. The ledger already has
  `kind = purchased` and takes signed entries, so this is checkout and
  webhook work, not ledger work.
- **Team credit pooling.** One shared balance instead of per-seat. The
  ledger records `team_id` on every entry for exactly this.
- **Rollover.** Unused credits carrying into the next month. Needs an
  expiry model — `AiCreditEntry.kind` already separates monthly from
  promotional and purchased because their expiry rules will diverge.
- **Stripe-anchored periods** (§8.5).

**Independent of the pause**

- **Invoice reconciliation (§8.1)** — this is the unblocker, not a task
  waiting on one. Do it first.
- Porting the OpenAI adapter to `/v1/responses` so its effort rungs
  reason again (§8.2). Eval-gated.
- Enabling `RAG_SESSION_ROLLING_SUMMARY` now that the regeneration
  waste is fixed (§8.3) — and watching the `summary` purpose line
  afterwards, since the fix has only ever run in tests.
- Localising the credit strings (§8.6).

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

### Commands

| Command | Use |
| --- | --- |
| `ai_credit_report` | Consumption, exhaustion, blocked counts. **The one to read.** |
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
