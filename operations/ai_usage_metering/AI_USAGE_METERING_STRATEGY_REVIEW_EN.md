# AI Usage Metering and Cost-Control Strategy

## Revised review for the post-launch, pre-traction stage

**Status:** Recommended direction, with final commercial numbers intentionally deferred  
**Date:** 2026-07-25  
**Context:** Genos has just launched and currently has no active customers. The strategy should therefore establish a safe foundation without over-optimizing for usage patterns that have not yet been observed.

---

# English

## 1. Updated conclusion

The direction of the original proposal is correct: Genos should move toward monthly, cost-aware AI usage controls rather than relying permanently on daily request counts.

However, the current business stage changes what should be finalized now.

With approximately zero active customers, the immediate financial risk is not aggregate AI spending from normal customer activity. The larger near-term risks are:

- building a complex billing system before learning how customers actually use the agent;
- choosing precise credit allowances based mainly on assumptions;
- slowing product iteration while the product is still searching for repeat usage;
- creating a customer-facing pricing model that may need to change soon after launch.

The recommended approach is therefore:

> **Build accurate internal AI cost metering and safety controls now. Run customer credits in shadow mode as usage begins. Defer final credit quantities, plan allocation percentages, top-up packs, and detailed team rules until real customer behavior exists.**

This is not a reason to postpone the strategy. It is a reason to separate the foundational architecture from the final commercial policy.

## 2. What should be approved now

The following decisions are appropriate even before Genos has active customers.

### 2.1 Approve the long-term architecture

Use two separate layers:

1. **Internal cost meter**
   - Records the actual variable cost of every logical user request.
   - Includes all model calls, cache activity, searches, paid tools, retries, and fallback activity.
   - Preserves the provider rate-card version and foreign-exchange assumption used for the calculation.

2. **Customer credit policy**
   - Converts internal cost into a stable and understandable customer charge.
   - Can include minimum charges, maximum charges, subsidies, plan-specific discounts, and promotional allowances.
   - Can change later without changing or corrupting the historical cost data.

The internal cost meter should be treated as accounting infrastructure. Customer credits should be treated as a commercial policy layered on top of it.

### 2.2 Approve complete measurement coverage

Every AI-related component of a user request should be attributed to one logical request ID, including:

- query rewriting;
- retrieval and reranking;
- the main agent loop;
- self-critique or validation;
- summarization;
- web searches and other paid tools;
- provider retries and model fallbacks.

At minimum, retain:

- user, workspace, plan, request type, and effort level;
- provider and model;
- fresh input, cached input, cache creation, and output usage;
- non-token tool costs;
- provider cost, normalized JPY cost, and rate-card version;
- request result: success, user cancellation, provider failure, application failure, or safety refusal;
- internal cost and any eventual customer credit charge as separate fields.

### 2.3 Approve basic financial guardrails

Even at low volume, Genos should have:

- a per-request internal cost ceiling;
- per-user and per-workspace daily and monthly safety limits;
- a global monthly AI budget alert;
- an emergency kill switch or provider-routing override;
- alerts for abnormal cost growth, repeated retries, and unexpectedly expensive requests;
- a low-cost fallback mode for free users or suspected automated abuse.

These controls protect against accidental loops, abusive accounts, provider incidents, and implementation mistakes. They are valuable even with a single user.

### 2.4 Approve customer-protection principles

Before credits ever become authoritative, the following principles should be fixed:

- A customer is charged for one logical request, not every internal provider call.
- Failed requests are not charged.
- Internal retries and provider fallbacks do not increase the customer charge.
- A request cannot exceed the maximum charge shown before it starts.
- Costs above the quoted maximum are absorbed by Genos.
- Fractional credits are supported internally; each small request is not rounded up to a full credit.
- Provider price or exchange-rate changes do not alter customer usage unpredictably during a billing period.

These rules are more important to finalize now than the exact number of credits in each plan.

## 3. What should remain provisional

The following items should not be treated as final decisions yet:

| Item | Recommended status now | Reason |
|---|---|---|
| Core / Pro / Max credit quantities | Provisional | No real monthly usage distribution exists |
| 50% / 60% / 70% AI cost allocation | Defer approval | It creates declining percentage margins and has not been validated against customer value |
| One credit = approximately ¥2 | Internal placeholder only | Current request-cost estimates vary widely |
| Credit top-up packs | ~~Do not build yet~~ **Built 2026-08-03** (owner decision; genos-api #288/#289) | Superseded — see `AI_CREDIT_MODEL_AS_BUILT.md` §10.1 |
| Shared team credit pools | Defer detailed policy | Team usage patterns and buyer behavior are unknown |
| Soft-limit downgrade behavior | Keep simple or manual | Full automation is unnecessary at zero scale |
| Detailed model-equivalence tables | Publish later | They will be misleading before measured distributions stabilize |
| Capability-based plan differentiation | Roadmap item | It should follow evidence about what customers value |

The plan can retain example numbers for scenario modeling, but they should be clearly labelled as illustrative rather than approved pricing.

## 4. Recommended launch-stage customer policy

At the current stage, simplicity and reversibility are more valuable than a fully optimized billing model.

A practical policy is:

### Free or early-access users

- Use the default or low-cost model only.
- Apply a bounded monthly internal AI budget and a daily abuse circuit breaker.
- Track shadow credits, but do not require users to understand the full credit system yet.
- Allow manual extensions for genuine evaluators, design partners, or useful feedback.
- Do not provide unrestricted premium-model access.

### Paid or operator-granted users

- Give a reasonable monthly usage allowance that is deliberately conservative but not optimized to the nearest yen.
- Continue to meter exact internal cost.
- Use manual overrides rather than building a complete top-up and exception system immediately.
- Avoid unexpectedly blocking the first serious users; early qualitative learning is worth more than perfect unit economics.

### Customer-facing language

During the early stage, it is acceptable to describe limits as a monthly AI usage allowance or fair-use budget. The backend can use shadow credits before credits become the primary pricing-page unit.

This preserves freedom to refine the commercial model without changing the underlying accounting architecture.

## 5. Stage-appropriate rollout

### Phase 0 — Build the measurement foundation now

**Customer impact:** none.

Build:

- complete request-level cost attribution;
- a versioned provider rate card;
- cost reconciliation against provider invoices or billing reports;
- internal dashboards and alerts;
- a representative benchmark suite of standard Genos tasks;
- shadow-credit calculations;
- per-request, per-user, per-workspace, and global safety controls.

Phase 0 should not depend on having customers. Synthetic and benchmark workloads can validate the mechanics while real usage is still low.

### Phase 1 — Observe the first real users in shadow mode

**Customer impact:** existing simple limits remain authoritative.

Measure:

- P50, P75, P90, P95, and maximum request cost;
- cost by effort level, provider, model, request type, and conversation length;
- monthly cost per active user and workspace;
- the proportion of cost caused by failures, retries, fallbacks, and internal waste;
- whether users understand predicted ranges and monthly balances;
- which users need more usage and why.

Manual support is acceptable here. At this stage, a founder learning directly from a blocked or confused user is more valuable than an elaborate automated policy.

### Phase 2 — Introduce customer-facing credits after evidence exists

Credits can become authoritative when:

- measurement covers all meaningful request components;
- internal totals reconcile closely with provider billing;
- standard benchmark costs are stable across releases;
- real requests provide a usable distribution, not merely a small average;
- customer-facing estimates and maximum charges are reasonably accurate;
- the proposed plan allowances have been simulated against realistic usage and total variable costs.

The trigger should be evidence quality, not an arbitrary deadline such as one week.

### Phase 3 — Optimize after traction

Only after customers demonstrate recurring usage should Genos invest in:

- top-up packs;
- sophisticated team pooling and administrative budgets;
- automated soft limits and downgrade paths;
- differentiated allowances by segment;
- pricing experiments and contribution-margin optimization;
- capability packaging such as priority processing or deep research modes.

## 6. Metrics worth tracking from the beginning

A compact initial dashboard should include:

- total AI cost per day and month;
- cost per successful logical request;
- P50, P90, and P95 request cost;
- cost per active user and workspace;
- cost by provider, model, effort level, and request type;
- failed-request and retry cost absorbed by Genos;
- cost of the top 1% of requests and users;
- average cost of a fixed benchmark suite over time;
- AI variable cost as a percentage of subscription revenue once paid usage begins.

These metrics will reveal both pricing problems and engineering regressions.

## 7. Revised executive summary — ready to paste into the strategy

Genos has recently launched and does not yet have meaningful active-customer usage. At this stage, the primary objective is not to optimize every plan allowance precisely. It is to establish accurate AI cost visibility, protect the business from accidental or abusive spend, and preserve the flexibility to refine pricing as customer behavior becomes observable.

The current daily “AI asks” model remains imperfect because one ask can contain multiple model calls and can vary materially in cost according to the selected provider, effort level, retrieved context, tools used, and answer length. In the long term, monthly AI credits are a better control because they can support bursty usage and align allowances more closely with variable cost.

We therefore propose a staged implementation. First, Genos will build a complete internal cost meter covering every component of a logical user request and run a credit calculation in shadow mode. Existing or simplified launch limits can remain authoritative while the first real users generate evidence. Customer-facing credits will be introduced only after request-cost distributions, failure behavior, and plan economics can be evaluated with representative data.

The architecture will separate exact internal cost from the customer-facing credit charge. Customers will not pay for failed requests, internal retries, provider fallbacks, or costs above a quoted per-request maximum. This prevents engineering inefficiency or provider behavior from becoming an unpredictable customer bill.

Approval is requested for the metering architecture, measurement work, safety controls, and customer-protection principles. Final credit quantities, AI budget percentages by plan, top-up pricing, and team-pooling rules will remain provisional until Genos has enough real usage to make those decisions responsibly.

## 8. Final recommendation

Proceed immediately with Phase 0, but keep the implementation deliberately lean.

The most important outcome now is not a perfect pricing table. It is a trustworthy cost ledger, clear safety limits, and an architecture that allows Genos to introduce or adjust customer credits without rebuilding the system.

Because there are no established customers to migrate, this is an unusually good time to build the correct foundation. At the same time, because there is no demonstrated usage pattern, it would be premature to lock in the proposed 300 / 750 / 1,700 credits or the 50% / 60% / 70% allocation as permanent policy.

The stage-appropriate decision is therefore:

> **Approve monthly cost-aware credits as the intended destination. Implement internal metering and shadow credits now. Keep public limits simple and reversible, and finalize the commercial numbers only after customers begin using the product repeatedly.**
