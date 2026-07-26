# AI Usage Metering, Credit Design, and Stage Roadmap — V2

## Complete recommendation from pre-traction to scale

**Product:** Genos  
**Product stage:** Publicly launched; currently approximately zero active customers  
**Date:** 2026-07-26  
**Status:** Recommended implementation strategy  
**Based on:** `AI_PRICING_STRATEGY_V1.md` and the subsequent strategy review  
**Supersedes:** The earlier next-steps and stage-roadmap drafts

---

# English

## 1. Executive recommendation

Genos should adopt monthly AI credits and start implementing the credit engine now.

The recommended design is not to expose raw provider cost directly as the product. Instead, Genos should separate:

1. **Actual AI usage and internal cost**, which must be measured precisely.
2. **A versioned conversion policy**, which translates eligible usage into customer credits.
3. **Stable plan entitlements**, such as Pro receiving 100 credits per month.
4. **Hidden yen-denominated safety limits**, which protect Genos even if the credit policy contains a bug or temporarily underestimates cost.

The customer-facing credit quantities can be selected now. They do not need to change every time the underlying calculation changes.

### Recommended initial monthly allowances

| Plan | Price | Monthly credits | Initial internal direct-AI ceiling | Ceiling as share of price |
|---|---:|---:|---:|---:|
| Free | ¥0 | **10** | **¥150** | Acquisition budget |
| Core | ¥1,200 | **40** | **¥600** | 50.0% |
| Pro | ¥2,500 | **100** | **¥1,500** | 60.0% |
| Max | ¥4,900 | **200** | **¥3,000** | 61.2% |
| Enterprise | Custom | Custom | Contract-specific | Contract-specific |

For the initial conversion policy, use an internal target of approximately:

```text
1 credit = ¥15 of eligible direct AI cost
```

This target is an internal implementation parameter, not a public promise that credits are money or redeemable at a fixed yen value.

The public plan can therefore remain:

```text
Pro = 100 credits per month
```

while the conversion logic evolves from policy X to policy Y. Historical charges must remain unchanged, and material reductions in what 100 credits can buy must be treated as a commercial change even when the visible allowance stays at 100.

### Immediate operating decision

> **Complete Phase 0 and build Phase 1 now, in parallel. Add temporary internal cost limits immediately. Move to authoritative credits as soon as the technical safety gates pass; do not wait for a specific customer count. Use customer behavior later to refine the conversion policy, allowances, pricing, top-ups, and team controls.**

---

## 2. Why this design is recommended

### 2.1 Credits can be stable even when the calculation changes

The customer does not need to know whether Genos currently uses:

- one provider or three providers;
- six reasoning steps or ten;
- one cache-pricing structure or another;
- a new routing algorithm;
- a more efficient retrieval or summarization design.

Those implementation details belong below the product layer. A plan entitlement such as “Pro includes 100 AI credits per month” can remain stable while a versioned policy determines how many credits a request consumes.

### 2.2 Credits are an abstraction, but not merely a cosmetic view

Once a credit charge is shown to a customer, deducted from a balance, sold in a top-up, or included in a contract, it becomes a commercial entitlement.

Therefore:

- the calculation may change prospectively;
- the balance may be presented as a view over an immutable ledger;
- an already-posted request charge must not be recalculated later;
- a large reduction in purchasing power requires the same care as a pricing change.

### 2.3 A separate financial ceiling is still required

A user could have 20 credits left while a bug causes those credits to represent far more actual provider cost than intended. Customer credits alone cannot protect against this failure mode.

Every account and workspace should therefore be governed by both:

```text
customer credit entitlement
AND
internal yen-denominated safety ceiling
```

The internal ceiling is a financial circuit breaker. It is not normally shown as the customer’s plan limit.

### 2.4 The proposed scale is easier to understand

The original provisional scale of 75 / 300 / 750 / 1,700 credits was mathematically valid but visually large and tied too closely to the estimate that one typical request costs approximately ¥2.

The recommended scale of 10 / 40 / 100 / 200:

- anchors the main plan at an intuitive 100 credits;
- preserves clear differences between tiers;
- gives Pro more credits per yen than Core;
- gives Max approximately the same or slightly better credit value than Pro;
- avoids making the visible plan numbers depend on one early per-request estimate;
- leaves enough precision because fractional credits are supported internally.

---

## 3. Recommended system architecture

Use seven distinct layers.

```text
1. Raw usage events
        ↓
2. Actual internal provider and tool cost
        ↓
3. Eligible customer-billable usage
        ↓
4. Versioned credit-conversion policy
        ↓
5. Quoted maximum and final posted charge
        ↓
6. Immutable customer credit ledger and plan entitlement
        ↓
7. Independent yen-denominated safety controls
```

### 3.1 Layer 1 — Raw usage events

Capture the complete activity generated by one logical user request:

- provider and model;
- fresh input tokens;
- cached input tokens;
- cache creation or write usage;
- cache storage where charged and attributable;
- output tokens;
- query rewrite calls;
- retrieval and reranking calls;
- agent reasoning steps;
- summarization and self-critique calls;
- paid web search and other paid tools;
- retries and provider fallbacks;
- request result and failure reason;
- user, workspace, plan, effort level, and request type.

All internal activity must be linked to one logical request ID.

Raw usage data is the source of truth and should not depend on the current customer credit policy.

### 3.2 Layer 2 — Actual internal cost

Calculate the direct variable cost of the logical request using a versioned provider rate card and a locked foreign-exchange assumption.

```text
actual internal cost =
    token charges
  + cache charges
  + search charges
  + paid tool charges
  + other directly attributable provider charges
```

Fixed infrastructure such as servers, databases, storage retained for the product, and baseline networking should not be charged request by request through credits. Those costs belong in the subscription price and overall margin model.

### 3.3 Layer 3 — Eligible customer-billable usage

Not every internal cost should be passed to the customer.

Exclude or absorb:

- failed Genos requests;
- provider failures;
- internal retries;
- extra cost caused by provider fallback;
- duplicate calls caused by bugs;
- cost above the maximum quoted before the request;
- known internal waste that has not yet been removed;
- shared or ambiguous cost that cannot be attributed reliably.

A customer pays for one successful logical request, not for Genos’s internal implementation mistakes.

### 3.4 Layer 4 — Versioned conversion policy

The conversion policy turns eligible cost and request attributes into credits.

Recommended initial policy:

```text
credit policy v1

unbounded credits = eligible direct AI cost in JPY / 15

final credits = min(
    unbounded credits,
    maximum credits quoted before the request
)
```

Additional rules:

- calculate and store credits with at least milli-credit precision;
- do not round every small request up to one whole credit;
- display a simplified value, such as one decimal place, while retaining precise ledger values;
- include request-specific paid searches and paid tools in the same credit calculation when attribution is reliable;
- retain a separate daily abuse circuit breaker where operationally useful, especially for Free accounts.

The policy may later include:

- request-class or effort-level adjustments;
- promotional subsidies;
- capability-specific pricing;
- minimum charges for very small requests;
- separate treatment for expensive autonomous jobs;
- model-independent quality or latency premiums.

Any such rule must be explicit, versioned, and measurable.

### 3.5 Layer 5 — Quote, reservation, and final charge

Before a request starts, show:

```text
Typical usage: X–Y credits
Maximum charge: Z credits
```

Recommended flow:

1. Estimate a request class from effort level, provider, context size, and requested capability.
2. Quote a typical range and a maximum.
3. Temporarily reserve the maximum from the available balance.
4. Run the request.
5. Charge the actual calculated amount up to the maximum.
6. Release unused reserved credits.

When the user lacks enough credits for the maximum, offer:

- a lower effort level;
- a cheaper provider or capability;
- a manual grant during the early stage;
- a top-up or upgrade only after those products exist.

For normal requests, the quoted maximum should generally remain a small percentage of the monthly allowance. Expensive autonomous or deep-research jobs should require separate confirmation and an explicit budget.

### 3.6 Layer 6 — Immutable credit ledger and plan entitlement

The plan grants credits. Requests and adjustments create immutable ledger entries.

```text
available balance =
    monthly plan grant
  + promotional grants
  + manual adjustments
  + purchased credits
  - posted request charges
  - expired credits
```

A ledger record should preserve at least:

```json
{
  "logical_request_id": "req_123",
  "actual_cost_jpy": 28.4,
  "eligible_cost_jpy": 24.0,
  "credits_charged": 1.6,
  "credit_policy_version": "cp-2026-08-v1",
  "rate_card_version": "rc-2026-08",
  "plan_entitlement_version": "pe-2026-08",
  "status": "posted"
}
```

When policy v2 is introduced, old requests remain charged under v1. Do not recalculate historical balances using the new policy.

### 3.7 Layer 7 — Independent financial safeguards

Implement safeguards that operate on actual yen cost, regardless of customer credits:

- maximum actual cost per logical request;
- per-account monthly direct-AI ceiling;
- per-workspace monthly direct-AI ceiling;
- global monthly AI-provider budget;
- alerts near 50%, 80%, and 100% of the global budget;
- automatic low-cost routing near a limit;
- kill switches for premium models, a provider, or all AI execution;
- per-account and per-IP automation controls;
- anomaly detection for loops and unusually expensive requests.

The recommended initial plan-level ceilings are the values in Section 1. They are internal risk limits and may be set lower if Genos’s available cash requires a smaller subsidy.

---

## 4. Recommended customer-facing rules

These policies should be fixed before credits become authoritative.

| Situation | Recommended policy |
|---|---|
| Successful request costs less than quoted maximum | Charge the measured amount |
| Actual cost exceeds quoted maximum | Genos absorbs the excess |
| Genos or provider fails | Charge 0 credits |
| Genos performs an internal retry | Do not charge the retry separately |
| Genos falls back to a more expensive provider or model | Do not exceed the original quote |
| User cancels before meaningful work is produced | Normally charge 0; define exceptions only if needed later |
| Credit calculation bug overcharges a user | Restore credits and retain an audit entry |
| Genuine early user unexpectedly reaches the limit | Grant credits manually and investigate |
| Free account appears automated or abusive | Rate-limit, downgrade, or suspend AI access |
| Policy changes | Apply to future requests only, normally from a billing boundary |

Additional recommendations:

- Keep the rate card and conversion policy stable within a billing period.
- Do not publicly promise that one credit equals a fixed yen amount or a fixed number of requests.
- Publish approximate examples only after benchmark and real-request distributions are stable.
- Provide a visible current balance and recent request history.
- Separate promotional, monthly, and purchased credits in the ledger because their expiration and refund policies may differ later.

---

## 5. How to change the conversion policy safely

The credit policy is intentionally changeable, but not casually changeable.

### 5.1 Use dual calculation before every material change

For a proposed policy Y:

```text
Actual customer charge: policy X
Shadow comparison: policy Y
```

Compare both policies across:

- the fixed benchmark suite;
- recent real requests;
- P50, P75, P90, P95, and maximum request charges;
- expected monthly consumption by plan and user type;
- internal direct AI cost and contribution margin;
- number of users who would reach 80% or 100% of their allowance.

Only then switch future requests to policy Y.

### 5.2 Treat purchasing-power changes explicitly

A stable allowance does not guarantee stable value. If 100 credits previously supported 300 representative requests and later supports only 180, the customer has experienced a meaningful reduction even though “100 credits” is unchanged.

Recommended guideposts:

| Expected change in representative purchasing power | Recommended treatment |
|---|---|
| Less than approximately 5% | Normal policy maintenance; deploy at a billing boundary and record the change |
| Approximately 5–15% reduction | Shadow-test, review customer impact, communicate clearly, and consider transition credits |
| More than approximately 15% reduction | Treat as a pricing or packaging change; consider grandfathering, temporary grants, or an allowance adjustment |
| Improvement in purchasing power | Normally pass meaningful efficiency gains through; small savings may be retained to restore margin if documented as policy |

These are operational guideposts rather than legal commitments.

### 5.3 Examples of which layer should change

| Situation | Conversion policy | Plan allowance |
|---|---|---|
| Provider changes token prices | Usually update | Usually unchanged |
| Foreign exchange assumption changes | Update at the next rate-card period | Usually unchanged |
| Metering bug is corrected | Update prospectively; compensate overcharges | Unchanged |
| Internal retries were mistakenly billed | Update | Unchanged |
| Search becomes part of request-specific cost | Update | Usually unchanged |
| Genos becomes more efficient | Requests should generally consume fewer credits | Unchanged |
| Genos intentionally increases Pro value | Possibly unchanged | Increase credits or add capability |
| Max margin is structurally insufficient | Possibly update | Change allowance, price, or both |
| Customers repeatedly hit limits and want more | Usually unchanged | Increase allowance, add top-ups, or encourage upgrade |
| New expensive autonomous capability is introduced | Add a specific rule and explicit budget | Existing allowance may remain unchanged |

---

## 6. What to do at the current stage

### Current business stage: pre-traction

Indicative profile:

- approximately 0–5 weekly active AI users;
- approximately 0–2 paying active AI users;
- little or no recurring customer usage;
- insufficient customer data to optimize pricing;
- manual support and credit adjustments are still easy.

The objective is:

> **Bound financial downside, prove the metering and ledger, launch a stable credit abstraction, and preserve freedom to refine the policy as real customers appear.**

### 6.1 Add immediate temporary guardrails

Phase 1 shadow mode does not protect the business by itself. Until credits become authoritative, enforce both:

```text
existing request-count limit
AND
internal cost-based safety limit
```

Whichever is reached first should trigger low-cost mode, a pause, or manual review.

Implement immediately:

- the internal monthly ceilings in Section 1;
- a maximum internal cost per logical request;
- a global monthly budget based on the maximum amount Genos can afford to lose;
- spending alerts;
- model/provider kill switches;
- no premium-model access for Free;
- reduced agent depth or cheaper routing near a safety limit;
- rate limits for suspicious automation.

Temporarily tighten the existing high request caps if cost-based enforcement cannot be shipped quickly.

### 6.2 Complete Phase 0 and build Phase 1 in parallel

Phase 0 and Phase 1 are not strictly sequential at this stage.

Build:

- complete request-level cost attribution;
- a versioned provider rate card;
- actual-cost and eligible-cost calculations;
- the versioned credit policy;
- an immutable ledger;
- shadow balances for every plan;
- manual credit grants and reversals;
- operational dashboards, alerts, and rollback switches.

### 6.3 Set the plan allowances now

Use the recommended 10 / 40 / 100 / 200 scale in configuration now, even while credits remain in shadow mode.

This provides several benefits:

- UI, API, ledger, and plan logic can be implemented against stable plan numbers;
- benchmark scenarios can simulate real plan exhaustion;
- future policy versions can be compared in terms of how much of the same allowance they consume;
- customer-facing documentation does not need to expose raw provider economics.

The allowances are recommended initial product packaging, not an irreversible lifetime promise. Change them only for a commercial reason, not for every technical correction.

### 6.4 Validate without waiting for production traffic

Create a representative benchmark suite including:

- a simple question;
- a short summary;
- a project-wide or long-context analysis;
- a multi-step tool-using request;
- Low, Medium, and High effort;
- every supported provider;
- a failed request;
- a retry;
- a provider fallback;
- a multi-turn conversation;
- a request near maximum context or reasoning depth.

Approximately 100–200 benchmark executions is a reasonable starting point, although scenario coverage matters more than the exact count.

Validate that:

- each logical request creates one final charge result;
- no major internal call category is missing;
- actual costs reconcile with provider-reported usage;
- failures charge zero;
- retries do not duplicate customer charges;
- fallbacks do not exceed the quoted maximum;
- policy v1 consumption is reasonable against 10 / 40 / 100 / 200 allowances;
- P50, P75, P90, P95, and maximum costs and credits are visible;
- the fixed benchmark does not become materially more expensive after a deployment without an alert.

### 6.5 Move to authoritative credits when technical gates pass

Do not wait for a particular customer count.

Phase 2 can begin when:

1. No known major cost path is missing.
2. Metered totals reconcile with provider usage within an initial tolerance of approximately 5–10%.
3. Failures, retries, fallbacks, and cancellation behavior are tested.
4. Quote and maximum-charge behavior exists.
5. Failed requests receive zero customer charge.
6. Historical ledger entries are immutable and auditable.
7. Users can see balance and recent usage.
8. Manual grants and reversals work.
9. An emergency switch can return the system to shadow mode or disable expensive execution.
10. Independent yen-denominated ceilings are enforced.

At Genos’s current scale, shadow mode can be short. Technical coverage and benchmark reliability matter more than elapsed time.

---

## 7. Technical phases

| Phase | Purpose | Main work | Exit condition |
|---|---|---|---|
| **Phase 0 — Measure** | Establish trustworthy internal cost data | Full attribution, rate card, reconciliation, benchmark suite | No major known cost path is missing |
| **Phase 1 — Shadow** | Test the complete credit system without customer enforcement | Policy v1, 10/40/100/200 balances, ledger, quotes, manual controls | Accuracy, failure behavior, and safety gates pass |
| **Phase 2 — Authoritative** | Make credits the official customer usage control | Balance UI, reservations, charges, soft handling, support playbook | Stable operation and usable real-customer evidence |
| **Phase 3 — Commercial optimization** | Improve packaging after recurring demand appears | Top-ups, team controls, allowance and pricing experiments | Repeated demand and enough data justify complexity |
| **Phase 4 — Scale and enterprise** | Operate credits as mature financial infrastructure | Budget administration, audit, forecasting, provider agreements | Enterprise and scale requirements become material |

Technical phase transitions are controlled by reliability and safety, not customer count.

---

## 8. Metrics that should control future decisions

### 8.1 Adoption and retention

- AI WAU and AI MAU;
- paying active AI users;
- active AI workspaces;
- successful logical requests per active user;
- four-week repeat rate;
- first-month to second-month AI retention.

### 8.2 Financial metrics

- total direct AI cost per day and month;
- direct AI cost per active user and workspace;
- direct AI cost as a percentage of subscription revenue;
- total variable contribution after AI, search, payment processing, and other variable costs;
- cost concentration in the top 1% of users and requests;
- use of the approved global AI budget;
- difference between credit consumption and actual yen cost.

### 8.3 Credit and customer-experience metrics

- percentage of active users reaching 50%, 80%, and 100% of allowance;
- time in the billing month when credits are exhausted;
- typical and maximum credits by request class;
- requests, tasks, or successful outcomes obtained per 100 credits;
- downgraded, rejected, or manually restored requests;
- support cases or confusion related to credits;
- explicit demand for more usage or top-ups.

### 8.4 Metering and operational quality

- reconciliation error against provider billing;
- cost and credit regression of the fixed benchmark suite;
- failed-request, retry, and fallback cost absorbed by Genos;
- number of manual grants and reversals;
- emergency routing or kill-switch use;
- policy-version differences during shadow comparison;
- ledger consistency and audit exceptions.

### 8.5 Decision rules

- **Technical transitions:** require the relevant quality gates; customer count is not required.
- **Financial or abuse risk:** act immediately when one safety threshold is breached.
- **Conversion-policy change:** compare old and new policies in shadow mode first.
- **Allowance or price change:** prefer at least two independent signals or two billing periods, except for an urgent loss-making condition.
- **New feature investment:** require repeated customer demand or recurring manual work.

---

## 9. Business stages and future actions

Customer count is only one signal. Move stages using a combination of active users, paying users, repeat behavior, request volume, spend, allowance-hit rate, and operational burden.

### Stage A — Pre-traction: now

**Guidepost profile**

- 0–5 AI WAU;
- 0–2 paying active AI users;
- minimal recurring usage;
- manual intervention is easy.

**What to do**

- Implement immediate cost guardrails.
- Complete Phase 0 and Phase 1.
- Configure 10 / 40 / 100 / 200 plan entitlements.
- Move to authoritative credits as soon as technical gates pass.
- Keep policy v1 simple and cost-backed.
- Support genuine early users manually.
- Retain raw cost data independently from credits.

**What not to build yet**

- top-up checkout;
- advanced team allocation;
- complex rollover;
- automated pricing experiments;
- enterprise reporting.

### Stage B — First engaged users

**Guidepost trigger: one or more sustained signals**

- approximately 5–25 AI WAU;
- approximately 1–10 paying active AI users;
- several hundred successful real requests;
- recurring use by the same users over multiple weeks;
- approximately 25–50% of the global AI safety budget consumed.

**Objective**

Understand what the stable credit scale buys in real usage.

**What to do**

- Keep credits authoritative if Phase 2 is live.
- Review high-cost requests and high-consumption users individually.
- Interview users who reach 80% or 100% of allowance.
- Track requests and outcomes per 100 credits.
- Compare actual policy v1 consumption with one or more shadow alternatives.
- Improve quotes, usage history, and explanations.
- Record manual grants with reason codes.
- Avoid changing the public allowances because of one outlier.

**Evidence to move forward**

- approximately two billing periods where possible;
- stable P50 and P95 request cost and credit consumption;
- several recurring users or workspaces;
- enough usage to simulate monthly allowance behavior.

### Stage C — Early repeat usage

**Guidepost trigger: one or more signals**

- approximately 25–100 AI WAU;
- approximately 10–50 paying active AI users;
- recurring usage across several workspaces;
- more than approximately 5% of paying active users reaching the limit;
- approximately 50–80% of the global AI budget consumed;
- manual grants becoming regular weekly work.

**Objective**

Calibrate the commercial model and remove recurring friction.

**What to do**

- Review whether policy v1 still creates the intended purchasing power.
- Set a minimum contribution-margin policy including all variable costs.
- Decide whether to change the conversion policy, plan allowances, plan prices, or capability packaging.
- Add a controlled low-cost mode when credits are exhausted.
- Improve pre-request estimates and explicit budgets for expensive jobs.
- Decide the team direction: paid seats contribute credits to a shared workspace pool; free or guest members do not independently multiply the pool.
- Add workspace-admin limits only when real team demand appears.
- Begin cohort analysis by plan and billing month.

**Build top-ups only when demand is real**

A reasonable trigger is:

- more than approximately 5% of paying active users hit the limit in two consecutive billing periods; and
- multiple users explicitly want to continue immediately and are willing to pay.

If users hit the limit but do not want to pay more, investigate product value, policy calibration, or allowance design before building top-ups.

### Stage D — Repeatable growth

**Guidepost trigger: one or more signals**

- approximately 100–500 AI WAU;
- approximately 50–200 paying active AI users;
- AI spending repeatedly reaches approximately 80% of the approved global budget;
- provider routing and discounts materially affect margins;
- several manual adjustments or limit-related support cases occur each week.

**Objective**

Automate routine operations and protect contribution margin.

**What to do**

- Automate validated top-up purchases.
- Add workspace-admin budgets, member controls, and usage reporting.
- Introduce automated soft limits and controlled downgrade behavior.
- Maintain plan-level contribution-margin dashboards.
- Run controlled allowance, conversion-policy, and pricing experiments.
- Add benchmark cost and credit regressions to deployment checks.
- Optimize routing using quality, latency, and total cost.
- Reconcile against provider invoices monthly.
- Establish a formal rate-card and policy-change process.
- Strengthen automation and abuse detection.

### Stage E — Scale and enterprise readiness

**Guidepost profile**

- more than approximately 500 AI WAU;
- more than approximately 200 paying active AI users;
- material multi-user workspace activity;
- provider spend large enough to justify negotiated rates;
- enterprise buyers require budgets, auditability, and contractual controls.

**Objective**

Operate credits as mature product and financial infrastructure.

**What to do**

- Negotiate provider discounts or committed-use pricing.
- Add enterprise budgets, department allocation, approvals, and audit exports.
- Forecast AI cost, credit liability, and margin by cohort and contract.
- Establish multi-provider financial and reliability failover policies.
- Add anomaly detection for compromised accounts and runaway agents.
- Separate monthly, promotional, and purchased credits for accounting.
- Define refund, dispute, expiration, and service-credit policies.
- Assign formal ownership across product, engineering, finance, and support.

---

## 10. Feature-specific triggers

| Decision or feature | Recommended trigger |
|---|---|
| **Change conversion policy** | Shadow comparison shows a clear accuracy, fairness, or margin improvement without an unacceptable purchasing-power reduction |
| **Change plan allowance** | Repeated allowance friction or margin evidence across at least two signals or billing periods |
| **Change subscription price** | Contribution margin remains below target, or customer value and willingness-to-pay evidence supports a new price |
| **Build top-up packs** | More than ~5% of paying active users repeatedly reach the limit and several explicitly want to pay for more |
| **Build team pooling** | Several active multi-member workspaces need shared usage control or manual allocation becomes recurring work |
| **Add workspace-admin budgets** | Team owners request member-level controls or one member repeatedly consumes most of a shared pool |
| **Add credit rollover** | Customers demonstrate bursty multi-month usage and repeatedly object to expiration; accounting impact is understood |
| **Add expensive autonomous jobs** | Users value the capability and the product can quote and enforce a separate job budget |
| **Negotiate provider pricing** | Expected savings materially exceed the time and contractual complexity |
| **Add enterprise controls** | A real enterprise opportunity requires budgets, audit logs, retention, or contractual limits |

---

## 11. Recommended order of work

### Do now

1. Configure initial plan entitlements: Free 10, Core 40, Pro 100, Max 200.
2. Add per-request, per-account, per-workspace, and global yen-denominated guardrails.
3. Complete request-level cost attribution and the versioned provider rate card.
4. Implement actual cost, eligible cost, policy v1, and the immutable ledger.
5. Build shadow balances, quote/reservation behavior, manual grants, and rollback controls.
6. Run the benchmark suite and reconcile provider costs.
7. Make credits authoritative as soon as the technical gates pass.
8. Keep current ask limits only as temporary compatibility or abuse circuit breakers, then retire model-specific cap machinery.

### Do after the first engaged users appear

1. Observe real purchasing power: outcomes and requests per 100 credits.
2. Review limit-hit users and expensive requests manually.
3. Shadow-test policy alternatives without changing historical charges.
4. Improve quotes, usage history, and customer education.
5. Decide whether the first change should be policy, allowance, price, or product efficiency.

### Do after repeat usage and demand are proven

1. Add top-ups only if users repeatedly want to buy more.
2. Implement paid-seat contributions to a shared team pool when multi-user demand appears.
3. Automate soft limits, team administration, and operational exceptions.
4. Run pricing and packaging experiments.
5. Add provider negotiations and enterprise controls as scale justifies them.

---

## 12. Final recommendation

Adopt a stable public credit scale now:

```text
Free  = 10 credits/month
Core  = 40 credits/month
Pro   = 100 credits/month
Max   = 200 credits/month
```

Use an initial cost-backed policy of approximately ¥15 of eligible direct AI cost per credit, but keep that value internal and versioned. Preserve exact raw usage and actual cost separately. Post request charges to an immutable ledger, never recalculate historical usage, and retain independent yen-denominated ceilings.

The core operating principle is:

> **Keep the customer entitlement stable, keep the internal economics measurable, and keep the conversion policy changeable—but never hide a material reduction in purchasing power behind an unchanged credit number.**

At Genos’s current stage, the goal is not perfect pricing. The goal is to eliminate dangerous exposure, launch a durable abstraction, learn from the first customers, and defer unnecessary commercial complexity until real demand exists.
