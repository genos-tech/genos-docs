# The credit engine (shadow)

**Status:** built 2026-07-26; **LIVE in production since 2026-07-27** (`AI_CREDITS_SHADOW` + `AI_CREDITS_AUTHORITATIVE` both on — `AI_CREDIT_MODEL_AS_BUILT.md` is the flag-state tiebreaker). Entitlements cut 10/40/100/200 → 5/30/70/150 with the UX tier model flip (2026-07-31, `../UX_TIER_MODEL_PLAN.md`). Phase 1 of
[`AI_USAGE_METERING_STRATEGY_AND_STAGE_ROADMAP_V2_EN.md`](./AI_USAGE_METERING_STRATEGY_AND_STAGE_ROADMAP_V2_EN.md).

This is the commercial layer on top of
[`AI_COST_METER.md`](./AI_COST_METER.md): what a customer *would* be
charged, computed and posted to a ledger while **the existing daily ask
limits stay authoritative and no customer sees a number**.

It exists to answer one question, and the whole design is subordinate to
making that answer trustworthy:

> Under 10 / 40 / 100 / 200 credits at ¥15 per credit, **who would have
> run out, and when in the month?**

`ai_credit_report` prints the answer.

---

## 1. Three tables, three mutability contracts

```
AiSpendEvent      raw, ground truth, never rewritten
      ↓  derived, re-derivable  (--rebuild, under the CURRENT policy)
AiRequestCost     actual cost + eligible cost   (V2 layers 2–3)
      ↓  posted once, APPEND-ONLY, never recalculated
AiCreditEntry     the charge                    (V2 layer 6)
```

The third table is not an aesthetic choice. V2 §3.6 requires that an
already-posted charge is never recalculated — while `ai_cost_report
--rebuild` exists precisely to recompute rollups under today's policy.
Two contracts that opposite cannot share a table.

`AiCreditEntry.save()` refuses updates and `delete()` refuses outright.
Corrections are **reversal** entries pointing at the original through
`ref_id`, so the audit trail is the table rather than a parallel log.

**Balances are a view, never a counter.** `balance = Σ credits_milli`
over (user, period) — grants positive, charges negative — cached 60s.
Phase 0 already rejected reusing `ModelUsageCounter` for money: its
non-atomic check+increment race is tolerable only when every increment
is 1.

**Exactly-once is a constraint, not a lock.** Two partial unique
indexes: one `charge` per `request_id`, one `monthly` grant per
(user, period, plan). A resumed approval leg re-finishing, or two
concurrent first-reads of a month, lose to the database —
`IntegrityError` *is* the idempotency mechanism, which is why this
lazy-write-on-read needed none of the `select_for_update` machinery the
sprint bootstrap did.

---

## 2. What a request costs a customer

Four layers, each a separate stored number:

| Field | Meaning |
| --- | --- |
| `computed_jpy_milli` | what it cost **us** (sum of priced events) |
| `eligible_jpy_milli` | the customer-billable slice (V2 §3.3) |
| `shadow_credits_milli` | eligible ÷ `credit_jpy`, in milli-credits |
| `AiCreditEntry` charge | what was **posted**. Immutable. |

Eligibility exclusions all fail **customer-favorably**:

- an **unlisted surface** bills 0. Billable is exactly
  `{ask, thread_summary, note_summary, schedule}` (`schedule` since MIP-1960: a scheduled report
  with AI sentences, one charge per run that called the model; the digest is a plan feature and not
  billed); plain `/search/` is measured
  but deliberately not billed, and `index` / `eval` / `judge` are our
  own cost. A surface nobody classified excludes itself, so forgetting
  to add a new one under-charges rather than over-charges;
- **any non-success result** bills 0;
- cost above the per-request cap is ours (`absorbed`);
- `computed` is the **priced** sum, so a request carrying unpriced
  calls bills its lower bound — a metering gap can only under-charge.

### The policy is versioned, and fingerprinted twice

[`apis/credit_policy.yaml`](../../../genos-api/apis/credit_policy.yaml) is
the commercial file, kept apart from `llm_models.yaml` because "what a
call costs us" and "what we ask a customer to carry" change for
different reasons on different schedules — and a provider price edit
must never look like a pricing decision in review.

The loader derives **two** fingerprints:

| Version | From | Moves when |
| --- | --- | --- |
| `credit_policy_version` | `policy:` | the conversion rules change |
| `plan_entitlement_version` | `entitlements:` | what a plan grants changes |

V2 §5.3 treats those as different commercial acts, so every rollup and
every ledger entry records both. Same mechanism, same rationale as the
rate-card fingerprint: two regimes must never share one identifier
because someone forgot to bump a string.

> ⚠️ **Everything in that file is provisional.** ¥15/credit and
> 10/40/100/200 are V2 §1's *recommended starting* numbers, and nothing
> is enforced. Shadow mode exists to find out whether they survive
> contact with measured usage.

`excluded_purposes` ships **empty, deliberately**: the known multi-turn
summary waste is a *regeneration pattern*, not a per-row cost, so it
cannot be excluded here — per V2 §3.3 that fix must land before credits
go authoritative rather than be hidden in policy.

---

## 3. The shadow decision (V2 layer 5)

Written at request **start**, because none of it is reconstructable
afterwards — the balance moves with every request:

| Field | |
| --- | --- |
| `quoted_max_credits_milli` | the policy's flat per-request max |
| `balance_before_milli` | the balance as it stood (NULL = unlimited / non-billable / meter-only) |
| `would_have_blocked` | the balance could not cover the quote |

That last column is the Phase 1 output. Non-billable surfaces get no
decision and no balance read at all.

**The quote is flat, and says so.** V2 §3.5's "Typical usage: X–Y
credits" needs per-request-class distributions that do not exist until
the benchmark has run. A narrower quote today would be hardcoded
guesswork wearing a decimal point; the flat cap is still the real
contract, since anything above it is absorbed.

### `finish_request`, not `close_request`

The request lifecycle's terminal call closes the rollup **and** settles
the charge. Settling deliberately does not live inside `close_request`,
because `--rebuild` replays that function — if posting lived there, a
rebuild under a newer policy would re-post history. `RebuildGuardTests`
fails the moment anyone moves it.

The charge is read from the **closed rollup row**, not recomputed: the
row is the settled statement, and the charge must match it exactly —
including the request's own period, so an ask that ran on June 30
charges June even when it settles after midnight.

---

## 4. Reading it

```
python manage.py ai_credit_report                  # this UTC month
python manage.py ai_credit_report --period 2026-06
python manage.py ai_credit_report --compare-policy candidate.yaml
```

Four sections: **Plans** (users, credits, 50/80/100% milestones,
would-have-blocked counts, and the *day* each exhausted allowance died),
**Billable request shape** (P50–P95/max, requests per 100 credits),
**Divergence** (real yen per credited yen — the absorption ratio), and
optionally **dual calculation**.

`--compare-policy` is V2 §5.1: replay every stored request under a
candidate policy file and diff totals, percentiles and per-plan
consumption. It is read-only by construction, and it can only exist
because the credit arithmetic in `credits.py` is **pure functions over
stored inputs** — no settings reads, no clock. That purity is what lets
us ask "what did we say it cost *then*" instead of only "what would it
cost *now*".

The dashboard grows a shadow-credits card, rendered only when the engine
has actually written something — an empty table would read as "credits
are live and nobody uses AI", two wrong claims at once.

### Operating the ledger

```
python manage.py ai_credit_grant --user <id> --credits 20 \
    --reason "early adopter ran out mid-eval" --actor kentaro
python manage.py ai_credit_grant --reverse <entry_id> --reason ... --actor ...
python manage.py ai_credit_grant --user <id> --list
```

`--reason` and `--actor` are required for every write and land on the
row. This is V2 gate 8, and the operating posture for early users is a
manual grant plus a conversation — never a wall.

---

## 5. Safety, which is *not* shadow

The yen ceilings enforce on **actual ledger yen**, independent of
anything credits say, so a credit-policy bug cannot take the business
with it (V2 §2.3). Values live in `credit_policy.yaml`
(`monthly_ceiling_jpy`: ¥150 / 600 / 1,500 / 3,000).

| Control | Strength | Default |
| --- | --- | --- |
| over the monthly ceiling | logs a WARNING | always on |
| `AI_CEILING_ROUTE_CHEAPEST` | serves the cheapest same-provider rung | off |
| `AI_CEILING_PAUSE` | 429s new asks | off |
| `AI_TEAM_MONTHLY_CEILING_USD` | WARNING, and **soft stop** for that team (below) | 0 = off |
| global budget 50% / 80% | WARNING, cron stays green | needs `AI_MONTHLY_BUDGET_JPY` |
| global budget 100% | ERROR — reds the cron | needs `AI_MONTHLY_BUDGET_JPY` |
| month's spend ≥ the whole budget | **soft stop** for everyone (below) | needs `AI_MONTHLY_BUDGET_JPY` |

### The monthly soft stop (MIP-2363)

When the calendar month's (UTC) ledger spend reaches `AI_MONTHLY_BUDGET_JPY`
(the whole product) or `AI_TEAM_MONTHLY_CEILING_USD` (one team), AI features run
plain until the month ends, taking the same way out as zero credits. Nothing
errors and no data is lost. The code is `origin/search_engine/spend_limits.py`.

| Path | While the limit is reached |
| --- | --- |
| ask (including in-app skill runs) | 429 `category=ai_monthly_limit`, money-free sentence |
| thread and note summary | a cached summary still shows; a new one gets the same 429 |
| scheduled report and dashboard AI part | the report is filed plain and says why |
| scheduled skill run | one line saying why; the schedule stays on |
| MCP `search_workspace` | plain search with its own notice |

It applies with credits authoritative or not, to every plan (enterprise and demo
included). **Not stopped:** index and query embeddings, Spotlight search, the
judge sampler, evals, the approval of an ask that is already paused, and a run
already under way. Totals are cached for 5 minutes, so a limit can be passed by
that much plus the runs in flight. A limit that cannot be read stops nothing.
With `AI_COST_METER` off nothing is counted.

The variables must have the **same values on the web service and on
`schedule-tick`** (and on the service running `ai_cost_report`, so the alert and
the stop agree). The stop logs a WARNING per limit, at most hourly.

The 50/80 lines matter: the cron **must stay green below 100%**, or a
red run stops meaning "over budget". Routing reuses the quota-fallback
plumbing and its `model_fallback` note, so the frontend needs nothing.
The pause message deliberately mentions no money — the user never chose
a budget and cannot act on a yen figure.

> ⚠️ **The ceiling is independent of the credit policy, but NOT of the
> rate card.** Both read `cost_jpy_milli`, so an under-priced rate
> understates the ceiling's own input and it cannot trip. Invoice
> reconciliation is the only control for that — which is why the
> provisional Tavily, Cohere and Vertex rates must be confirmed.

---

## 6. Measuring without customers

```
python manage.py ai_credit_benchmark --providers gemini --efforts low,medium
python manage.py ai_credit_benchmark --write-baseline
python manage.py ai_credit_benchmark --check-baseline
```

Drives the existing behavior suite across a provider × effort matrix
and reports token/credit percentiles plus each plan's allowance in
"requests like these". **Every cell is a live provider run** — a
deliberate operator action, not a cron, and it refuses to run with
`AI_COST_METER` off (¥0 cells would be confident nonsense).

The regression alarm compares **tokens**, never yen: yen moves when the
rate card or FX pin moves, and a price change reading as an engineering
regression is the exact confusion the alarm exists to prevent.
Threshold `AI_BENCHMARK_REGRESSION_PCT` (default 25%).

---

## 7. Retention

```
python manage.py ai_cost_prune --dry-run
python manage.py ai_cost_prune --days 90
```

Deletes **events only**, and refuses three things structurally: nothing
inside the reconciliation window (min 30 days), nothing without a
rollup (the only record those calls happened), and **nothing belonging
to a request with a posted charge** — pruning those would make a future
`--rebuild` derive a different eligible cost than the charge was posted
against, with nothing to surface the divergence.

---

## 7b. Phase 2 — credits as the customer's limit

`AI_CREDITS_AUTHORITATIVE` (default off, **requires
`AI_CREDITS_SHADOW`**) makes the balance the limit and retires the
daily ask count as a customer-facing number.

| | before the flip | after |
| --- | --- | --- |
| ask + summary limit | `llm_ask_daily` | credit **balance vs the request's quoted max** |
| per-model daily caps | enforced | **not enforced** |
| web-search daily cap | enforced | **not enforced** (priced into credits since #174) |
| Free daily counter | the plan limit | **abuse breaker only**, never shown as a limit |
| `/agent/features/` | daily blocks | daily blocks **+ a `credits` block** |

**Why the per-model and web-search caps go.** Both are *cost-shaping*
devices: they ration expensive calls to bound worst-case spend. Credits
bound that spend directly and per request, so keeping the caps would
refuse a request the customer has the credits to pay for — the "asks
per day" model leaking through the thing meant to replace it. The
web-search cap would additionally charge twice: once in credits, once
against an allowance the user is no longer shown.

**Why the check is against the QUOTE, not a typical cost.** Cost is
only known after a request runs. Gating on the quoted maximum is what
stops a user starting a request they cannot pay for; anything above it
is absorbed. That is the whole reason a quote exists.

**Why it refuses to enforce without the shadow flag.** With no ledger
being written, no charge is ever posted, so every balance reads full
forever. Enforcing on that would look like it works and gate nobody.

**Free keeps a daily circuit breaker** (V2 §4.3). The monthly credit
cap already bounds what a free account can *cost*; the breaker bounds
how fast it burns, which is what makes scripted signup farms
unattractive. It is never presented as a plan limit, and its copy
mentions neither credits nor upgrading — the user's balance is fine, so
"upgrade your plan" would be wrong advice.

### The frontend switch is the payload, not a flag

`credits` appears in `/agent/features/` and `/agent/models/` **only**
when the server enforces credits, and its presence is what makes the UI
render a balance instead of ask counts — the same contract `efforts[]`
uses. Either side can deploy first, and a client showing credits while
the server still enforced ask counts would be describing a limit that
isn't limiting anyone.

The UI **replaces** the daily rows rather than joining them: under
credits those counters still increment but describe nothing the user is
subject to, and two limits on screen when one applies is worse than the
old UI.

Two details worth preserving if that UI is ever rewritten:

- the low-balance warning fires when the balance can no longer cover
  **one request's quoted max** — the moment asking starts failing. A
  percentage threshold would stay silent through every failure on a
  10-credit plan;
- balances keep 2 decimals. A request can cost 0.11 credits, so
  rounding tells someone with 0.4 left that they have "0".

---

## 8. Rollout

1. Merge everything. All of it is inert: `AI_CREDITS_SHADOW` defaults
   off and requires `AI_COST_METER`.
2. **Flip `AI_CREDITS_SHADOW=true`** on the web service *and* the crons
   (the meter needed both; so does this).
3. Set the yen ceilings' levers only after reading
   `ai_cost_report --by-user`.
4. Run `ai_credit_benchmark` and record the measured per-request cost.
5. Read `ai_credit_report` weekly. **Only then** decide whether ¥15 per
   credit and 10/40/100/200 survive.
6. Phase 2: flip `AI_CREDITS_AUTHORITATIVE` (web **and** crons). The
   frontend needs no deploy — it switches on the payload.

Rollback is `AI_CREDITS_SHADOW=false`. The tables stay; nothing new is
written. Note that posted entries are never deleted — that is the point
of them.

**Phase 2 (authoritative credits) has deliberately no flag yet.** It
should not be one typo away.

---

## 9. Known gaps, named

- **The quote is flat**, not per-class (§3). The first benchmark run
  (2026-07-26, 36 live cells) measured **~0.60 credits per request**,
  max 2.28 — so the 5-credit cap sits at roughly 2x the worst real
  request and never bound. Per-class quotes still need more cells.
- **Invoice reconciliation has not happened** (V2 §6.5 gate 2). The
  credit unit rests on that benchmark and on three provisional rates
  (Vertex, Tavily, Cohere). Confirm against the first invoices before
  treating any allowance as settled.
- **Periods are UTC calendar months**, not Stripe billing anchors:
  nothing local stores an anchor (`current_period_end` is fetched live
  per call), and no shadow number depends on it. Revisit at Phase 2.
- **Charges are per user**, with `team_id` recorded — so V2 Stage C's
  team-pooling decision is a query change, not a migration.
- **Multi-turn summary waste is not excluded** (§2) and must be fixed
  before credits go authoritative.
- **The ceiling cannot detect an under-priced rate card** (§5).

---

**Related:** [`AI_COST_METER.md`](./AI_COST_METER.md)
· [`AI_USAGE_METERING_STRATEGY_AND_STAGE_ROADMAP_V2_EN.md`](./AI_USAGE_METERING_STRATEGY_AND_STAGE_ROADMAP_V2_EN.md)
· [`AI_PRICING_STRATEGY_V1.md`](./AI_PRICING_STRATEGY_V1.md)
· [`SUBSCRIPTION_TIERS.md`](../SUBSCRIPTION_TIERS.md)
