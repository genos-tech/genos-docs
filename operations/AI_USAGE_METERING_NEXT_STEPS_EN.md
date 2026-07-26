# AI Usage Metering and Cost-Control — Recommended Next Steps

**Product stage:** Just launched; currently no active customers  
**Recommendation:** Start Phase 1 now, while completing the remaining Phase 0 work in parallel.  
**Status of numbers:** All plan allowances and cost ceilings below are provisional and should be recalibrated as real usage data becomes available.

---

# English

## 1. Current situation

Genos has just been launched and currently has almost no active customers. This means there is not yet enough production usage to determine the perfect credit allowance for each plan.

However, the current daily request limits allow a single user to consume far more AI than their subscription price can safely support. Waiting for customer traction before adding cost controls would leave Genos exposed to unnecessary financial risk.

The correct approach at this stage is therefore:

> Start building and running the credit system now, but keep the initial allowances provisional and easy to adjust.

The goal is not to finalize the long-term pricing model before acquiring customers. The goal is to ensure that no single account can create financially dangerous usage while every real request generates useful data for improving the strategy.

---

## 2. Decision

### Start Phase 1 now

Do not wait for active customers before starting Phase 1.

Phase 1 should begin as soon as the minimum measurement infrastructure is working. It should run in shadow mode first, while temporary cost guardrails protect Genos from excessive usage.

Because Phase 1 itself does not enforce limits, Genos should temporarily apply both:

```text
existing request-count limit
AND
internal cost-based safety limit
```

Whichever limit is reached first should trigger a downgrade, pause, or manual review.

---

## 3. Immediate guardrails

These controls should be introduced before or alongside Phase 1.

### 3.1 Temporary per-user monthly AI cost ceilings

Use the following values as internal safety limits, not as permanently approved plan allowances:

| Plan | Temporary monthly direct-AI cost ceiling |
|---|---:|
| Free | ¥150 |
| Core | ¥600 |
| Pro | ¥1,500 |
| Max | ¥3,400 |

When an account approaches or reaches its temporary ceiling, Genos should be able to:

- Disable premium models.
- Route requests to the cheapest suitable model.
- Reduce the maximum number of agent steps.
- Pause further AI usage when necessary.
- Manually grant additional usage to a genuine early adopter.

### 3.2 Global business-level protection

Add a global monthly AI-provider budget based on the maximum loss the business can safely tolerate.

Recommended controls:

- Alerts at approximately 50%, 80%, and 100% of the global budget.
- A global kill switch for expensive AI execution.
- A per-request maximum cost.
- Per-account and per-IP abuse protection.
- No premium-model access for Free users.

The global budget should be based on available cash and risk tolerance, not on projected future revenue.

---

## 4. Phase 0 and Phase 1 work

Phase 0 and Phase 1 should proceed in parallel.

### 4.1 Complete measurement coverage

Every logical user request must include the cost of all related internal work:

- Query rewriting.
- Retrieval-related AI calls.
- Reranking.
- Agent reasoning steps.
- Tool-selection calls.
- Summarization.
- Self-critique.
- Provider retries and fallbacks.
- Cache reads, cache writes, and other provider-specific charges.

All internal calls must be grouped under one logical user-request ID.

### 4.2 Maintain a versioned provider rate card

The rate card should record:

- Provider and model.
- Input-token price.
- Output-token price.
- Cached-input price.
- Cache-write or cache-storage charges.
- Long-context pricing thresholds.
- Paid tool or search-call charges where applicable.
- Effective date.
- Internal USD/JPY conversion rate.

The rate card should be locked for a defined period so that customer credit consumption does not change every day because of foreign-exchange movements or temporary provider pricing changes.

### 4.3 Build the credit ledger in shadow mode

For every completed user request, record:

- User and workspace.
- Plan.
- Logical request ID.
- Provider and model usage.
- Measured provider cost.
- Calculated credit amount.
- Final request status.
- Whether a retry or fallback occurred.
- Whether the request would have exceeded the provisional balance.

During shadow mode, the old limits remain authoritative, but the system should calculate what would have happened under credits.

### 4.4 Add operational tools

At minimum, build:

- Manual credit grants.
- Per-user and per-workspace usage inspection.
- A feature switch for shadow versus authoritative credits.
- A kill switch for expensive models or all AI execution.
- Alerts for abnormal request cost.
- An audit trail for balance adjustments.

Manual intervention is acceptable at the current product stage because the user base is very small.

---

## 5. Validate Phase 1 without waiting for customer traffic

Because Genos currently has almost no active usage, waiting for a week of production data may produce little or no useful evidence.

Instead, create a representative benchmark suite. It should include:

- A simple question.
- A short summary request.
- A project-wide or long-context analysis.
- A multi-step tool-using request.
- Multiple retrieval passes.
- Low, Medium, and High effort.
- Every supported provider.
- A failed request.
- A provider retry.
- A provider fallback.
- A multi-turn conversation.
- A request near the maximum allowed context or reasoning depth.

Running approximately 100–200 representative requests is a reasonable initial target, although coverage is more important than the exact count.

Validate that:

- Every logical request receives one final ledger result.
- Internal sub-calls are not omitted.
- Retries do not create duplicate customer charges.
- Failed requests are not charged.
- Fallback to a more expensive model cannot create an unlimited charge.
- Calculated totals reconcile with provider-reported costs.
- P50, P75, P90, P95, and maximum request costs are visible.
- The most expensive request remains below the internal per-request safety limit.

---

## 6. When to move from Phase 1 to Phase 2

Credits can become authoritative when all of the following are true:

1. No known major AI-cost path is missing from measurement.
2. Metered totals reconcile reasonably closely with provider-reported usage, with an initial tolerance of approximately 5–10%.
3. Failures, retries, and provider fallbacks have been tested.
4. A maximum customer charge per request exists.
5. Users can see their current balance and recent usage.
6. Running out of credits has a reasonable fallback instead of unexpectedly breaking the product.
7. Genos can manually grant credits to early users when the provisional allowance is wrong.
8. The system can be quickly switched back to shadow mode if a billing or metering issue is discovered.

Genos does **not** need the following before moving to Phase 2:

- A statistically significant sample of paying customers.
- Perfectly optimized monthly allowances.
- Credit top-up packs.
- Sophisticated team credit pooling.
- Final long-term gross-margin targets.
- A perfect pricing page.

---

## 7. Recommended early-user policy

When credits become authoritative, use a customer-friendly early-stage policy:

| Situation | Recommended policy |
|---|---|
| Request fails because of Genos or provider error | Charge 0 credits |
| Genos performs an internal retry | Do not charge twice |
| Genos falls back to a more expensive model | Do not exceed the original maximum charge |
| Actual cost exceeds the request cap | Genos absorbs the excess |
| Genuine early user runs out unexpectedly | Grant credits manually and investigate |
| Free account shows automated or abusive behavior | Rate-limit, downgrade, or suspend AI access |
| Allowance appears clearly too low or too high | Change it for future billing periods based on evidence |

At this stage, preserving trust and learning from early users is more important than enforcing every provisional rule rigidly.

---

## 8. What should remain provisional

Do not treat the following as final yet:

- The proposed 75 / 300 / 750 / 1,700 monthly credit allowances.
- The assumption that one credit equals approximately ¥2 of cost.
- The 50% / 60% / 70% AI budget allocation.
- The exact request-equivalence table shown on the pricing page.
- The permanent Free-plan allowance.
- Max-plan pricing.

These should be updated after real customer behavior becomes available.

---

## 9. What can wait

The following work should not block the initial credit launch:

- Credit top-up packs.
- Advanced team credit pooling.
- Automated seat-level budget allocation.
- Complex rollover rules.
- Promotional credit campaigns.
- Detailed capability differentiation between paid plans.
- Fully optimized long-term margin modeling.

Build these only when customer demand or operational complexity justifies them.

---

## 10. Recommended rollout

| Stage | Action | Outcome |
|---|---|---|
| Immediate guardrail | Keep current request caps, add per-user and global cost ceilings, disable Free premium access, and add kill switches | Financial exposure is bounded immediately |
| Phase 0 | Complete instrumentation and the provider rate card | All major AI costs are measurable |
| Phase 1 | Run the credit ledger in shadow mode and validate it with representative benchmark requests | The credit engine is proven without customer impact |
| Phase 2 | Make credits authoritative for new users, with manual overrides and customer-protection rules | Real customer usage begins calibrating the model |
| Phase 3 | Refine allowances, pricing, top-ups, team pooling, and plan packaging | The commercial model improves based on evidence |

---

## 11. Final recommendation

Start Phase 1 now.

Do not wait for customer traction to decide whether cost control is necessary. Customer usage should determine the final allowance and packaging—not whether Genos needs financial guardrails at all.

The launch objective should be:

> No single user can create financially dangerous AI usage, genuine early users can be supported manually, and every real request produces data that improves the next version of the strategy.
