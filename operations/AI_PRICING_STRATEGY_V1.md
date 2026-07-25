# AI Pricing Strategy — V1 proposal

**Status:** proposal for discussion. Nothing here is built or committed.
**Date:** 2026-07-25
**Decision requested:** approval in principle to replace "AI asks per day" with a
metered **AI credit** model, plus two numeric decisions listed in §7.

This document is self-contained. Every figure it relies on is stated inline.

---

## 1. Executive summary

Genos sells AI assistance today by counting **"asks per day"** — a user gets
N AI requests per day depending on their plan. That unit is disconnected from
what an AI request actually costs us, by a factor of roughly 10–20× between the
cheapest and most expensive request. As a result:

- Light users subsidize heavy users.
- Our worst-case exposure per paying user is **21–28× their subscription price**.
- Every time we add or swap an AI model, the entire pricing envelope has to be
  re-derived by hand.

The proposal is to sell a **monthly AI budget measured in credits**, where a
credit is computed from the **actual measured consumption of each request**,
weighted by what that consumption costs us. Users see one simple number per
request and a monthly balance.

The expected effect: worst-case exposure falls from ~25× the subscription price
to roughly **0.5–0.7×**, pricing stops being coupled to our model choices, and
users get a control they understand. Typical-user economics and our break-even
headcount are essentially unchanged — **this is a risk and fairness change, not
a revenue grab.**

---

## 2. Background — what we sell and how it is metered today

### 2.1 The product and the price ladder

Genos is a work collaboration product (chat, tasks, projects, notes) with an
integrated AI agent. Self-serve pricing, per user per month:

| Plan | Price |
|---|---:|
| Free | ¥0 |
| Core | ¥1,200 |
| Pro | ¥2,500 |
| Max | ¥4,900 |
| Enterprise | contact sales |

### 2.2 How AI usage is limited today

Every plan carries a set of **daily** caps:

| Per day | Free | Core | Pro | Max |
|---|---:|---:|---:|---:|
| Total AI asks | 20 | 100 | 250 | 500 |
| Web searches | 10 | 25 | 60 | 150 |
| Mid-cost AI model, each | 10 | 12 | 25 | 50 |
| Premium AI model, each | 0 | 2 | 4 | 10 |

Users also choose which AI model answers them. As of this month that choice was
simplified: users now pick a **provider** (Google Gemini, Anthropic Claude, or
OpenAI GPT) and an **effort level** (Low / Medium / High), and the system maps
that to a specific model. Low effort also runs a shorter reasoning process
(6 internal steps instead of 10) with a capped answer length.

### 2.3 Our cost structure

Two very different buckets:

**Fixed infrastructure — approximately ¥48,000 per month.** Servers, database,
cache, search cluster, storage, network. This accrues on wall-clock time and
exists whether or not anyone uses the product. It is the dominant cost at our
current volume and the main driver of break-even (roughly 48–97 paying users,
depending on the mix).

**Variable AI cost.** Charged by the AI providers per million tokens of text
processed. Current list prices, in US dollars per million tokens (we assume
¥150 per dollar):

| Provider | Model | Input | Output | Cached input |
|---|---|---:|---:|---:|
| Google | Gemini 3.5 Flash Lite | $0.30 | $2.50 | — |
| Google | Gemini 3.6 Flash *(default)* | $1.50 | $7.50 | $0.15 |
| Google | Gemini 3.1 Pro | $2.00 | $12.00 | — |
| Anthropic | Claude Haiku 4.5 | $1.00 | $5.00 | — |
| Anthropic | Claude Sonnet 5 | $3.00 | $15.00 | — |
| Anthropic | Claude Opus 5 | $5.00 | $25.00 | — |
| OpenAI | GPT-5.6 Luna | $1.00 | $6.00 | $0.10 |
| OpenAI | GPT-5.6 Terra | $2.50 | $15.00 | $0.25 |
| OpenAI | GPT-5.6 Sol | $5.00 | $30.00 | $0.50 |

Note the spread: **the most expensive model costs about 17 times more per unit
of input than the cheapest**, and about 12 times more per unit of output.
"Cached input" is a large discount some providers give when we resend text they
have seen recently — we do this constantly, so it materially reduces real cost.

### 2.4 What one "ask" actually is

A single user question is **not** a single AI request. Internally it triggers:

1. A **query rewrite** — one AI call that generates alternative phrasings.
2. **Retrieval** — searching the user's data, once per phrasing (currently 4).
3. **Reranking** — one AI call per retrieval pass, to sort results by relevance.
4. **The agent loop** — up to 10 AI calls, one per reasoning step, each of which
   may call one of our 57 internal tools.
5. **A self-critique pass** — up to 2 more AI calls.

Total: roughly **6 to 10 AI calls per user question**, plus around 4 search
operations. Every one of those calls re-sends the descriptions of all 57 tools,
which dominates the text volume processed.

---

## 3. What's wrong with the current model

### 3.1 "One ask" is not a unit of cost

A user asking *"summarize this thread"* and a user asking *"analyze six months
of project history and tell me what's blocking us"* both consume **one ask** from
their daily allowance. The second can genuinely cost us **10 to 20 times more**
than the first, because it runs more reasoning steps, retrieves more data, and
generates a longer answer.

The consequence is a cross-subsidy in the wrong direction: the customer who
uses the product lightly pays for the customer who uses it heavily. Our own
pricing draft identified this correctly.

### 3.2 The model dimension has the same problem again

Even holding request complexity constant, the same request costs 10–17× more on
a premium model than on the default one. We partially handle this with per-model
daily caps — but that is what creates problem 3.3.

### 3.3 Worst-case exposure is large, and expensive to even calculate

To know the most a single user can cost us, we currently have to compute a
**worst-case composition**: fill the daily ask allowance with the most expensive
models still permitted, multiply out, and total it. Today's answer:

| Plan | Price | Worst-case AI cost / month | Ratio |
|---|---:|---:|---:|
| Core | ¥1,200 | ~¥26,200 | **21.8×** |
| Pro | ¥2,500 | ~¥62,200 | **24.9×** |
| Max | ¥4,900 | ~¥135,600 | **27.7×** |

A single determined user on any paid plan can cost us more than twenty times
what they pay. This was a knowing decision — we are pre-revenue and accept a
subsidy to win adoption — but it is an uncomfortably wide door to leave open,
and it is not something we can defend indefinitely.

Worse, **that calculation has to be redone every time the model lineup
changes.** When we went from one premium model to three, the same per-model cap
of "3 per day" silently became nine premium requests per day instead of three.
Nothing in the system flagged it. We have now done this derivation three times
this month alone.

### 3.4 Daily limits do not match how people work

Real usage is bursty. A user might do nothing Monday and Tuesday, then 120
requests on Wednesday preparing for a review, then a handful Thursday and Friday.
Under daily caps they hit a wall on Wednesday despite very low usage overall.
People do not plan their day around a request quota; they think in terms of
whether the tool will be there when they need it.

### 3.5 The free tier has been an open-ended subsidy

A free user who maxes their daily premium allowance every day can cost us on the
order of **¥8,400 per month**. Free users are a customer-acquisition cost by
design, but that figure is not a budget — it is an accident of how the caps
compose.

---

## 4. The proposed solution — a metered AI credit budget

### 4.1 What the customer sees

Three things, and nothing else:

1. **A monthly credit balance**, shown in their plan settings.
2. **A cost per request**, shown after each one: *"This request used 3 credits."*
3. **The effort dial they already have.** Low effort runs a shorter process on a
   lighter model and therefore costs fewer credits. The effort picker will show
   a typical range — *"Low: usually 1–2 credits"* — so the choice is informed
   before they ask.

The customer-facing rule is one sentence: **simple requests use fewer credits;
deeper work uses more.** They never need to know about tokens, models, or
internal reasoning steps.

### 4.2 How a credit is calculated

Internally, a credit is a unit of **measured cost**. For each request we already
receive, from every AI provider, the exact volume of text processed. We sum
across every internal call the request made, weighting each part by what that
part costs:

```
credits for a request =
    for every AI call the request made, add up:
        (fresh input text  × that model's input price)
      + (cached input text × that model's cached price)
      + (generated text    × that model's output price)
```

…then divide by a single constant that defines what one credit is worth, and
round.

This is deliberately the simplest formula that is actually correct. It is pure
addition on numbers the providers hand us anyway, and it runs after the request
has finished, so it adds no delay for the user.

**Why weight by price rather than just count text volume.** Counting raw text
alone would be simpler still, but it would recreate exactly the problem we are
trying to solve — one unit of Claude Opus text costs us 17 times what one unit of
Gemini Lite text costs. Charging both the same would mean cheap-model users
subsidize premium-model users. The weighting is what makes the credit track
reality.

### 4.3 Monthly instead of daily

Credits refresh monthly, not daily. The Wednesday-heavy user is served properly.
We would keep a **daily circuit breaker on the free tier only**, to prevent
automated abuse of free accounts.

### 4.4 How much each plan gets

Because a credit is a unit of cost, the only strategic question becomes:
**what share of the subscription price are we willing to spend on AI?** That
single percentage sets everything else.

Recommended policy, with the share rising up the ladder so that higher plans
visibly offer more value per yen:

| | Free | Core ¥1,200 | Pro ¥2,500 | Max ¥4,900 |
|---|---:|---:|---:|---:|
| Share of price budgeted for AI | — | **50%** | **60%** | **70%** |
| Monthly AI cost ceiling | ¥150 | ¥600 | ¥1,500 | ¥3,400 |
| **Credits per month** *(provisional)* | 75 | 300 | 750 | 1,700 |
| …as default-model requests (1 credit each) | 75 | 300 | 750 | 1,700 |
| …as mid-model requests (~3 credits each) | ~25 | ~100 | ~250 | ~570 |
| …as premium-model requests (~15 credits each) | not offered | ~20 | ~50 | ~115 |
| Credit increase vs. price increase | — | — | 2.5× for 2.08× | 2.27× for 1.96× |

Two provisional assumptions make that table arithmetic rather than judgement,
and both are stated so the rows can be checked:

- **One credit ≈ the cost of one typical default-model request ≈ ¥2.** This is
  our current best estimate and carries real uncertainty (§6.3).
- **A mid-model request costs about 3 credits and a premium one about 15**,
  derived from those models' published prices (2× and 3.3× the default model
  per unit of text respectively) plus the longer answers they produce. Every
  "…as X requests" row above is simply the credit allowance divided by these.

The percentages, by contrast, carry no uncertainty — and they are what actually
needs approval. Once we measure the true per-request cost, every credit number
follows arithmetically without revisiting the strategy.

**A per-request ceiling of 25 credits** applies on every plan. Any single
request that would cost more than that is capped, and the excess is our cost,
not the customer's. This does two jobs: it protects customers from a runaway
request, and it is what makes the worst case in §5.1 a closed number.

The last row is the commercial mechanism: **every step up the ladder gives more
additional credits than it charges additional yen**, which makes each upgrade
read as better value and positions Max as the anchor that makes Pro the natural
default purchase.

---

## 5. Why this is better — and what it costs us

### 5.1 Advantages

**Charges track costs.** The single most important property. What a customer
pays for is what we actually paid for, at the level of the individual request.
The cross-subsidy in §3.1 disappears.

**Worst-case exposure becomes small and, for the first time, exactly
calculable.** Because credits are cost units, the most a user can cost us is
their monthly allowance plus one capped request — no composition analysis, no
assumptions about model mix, no re-derivation when the model lineup changes.
Concretely, that is roughly ¥650 on Core, ¥1,550 on Pro and ¥3,450 on Max,
against prices of ¥1,200 / ¥2,500 / ¥4,900. **Exposure falls from 21–28× the
subscription price to about 0.5–0.7×** — and unlike today's figure, it is a
number we can state without a spreadsheet.

**Model changes stop being pricing events.** We can add a provider, swap in a
newer model, or change our internal architecture, and the pricing model needs no
adjustment at all. Given that we changed the model lineup three times this month,
this removes a recurring source of both work and risk.

**Efficiency improvements automatically reach customers.** When we make the AI
cheaper to run — as we did this month with response caching and by routing
internal sub-steps to cheaper models — each credit simply buys more requests.
The customer's plan gets better without us doing anything. Under the current
model, efficiency gains accrue only to us.

**It matches how people actually work.** Monthly budgets absorb bursty usage.

**The free tier becomes a defined budget** (¥150/user/month) rather than an
open-ended one (~¥8,400 worst case).

**It simplifies the system.** The entire machinery of per-model daily caps,
cost-class categorization, and automatic downgrade-when-capped becomes
redundant — the credit meter subsumes all of it.

### 5.2 Disadvantages and risks — stated plainly

**Cost per request is less predictable for the customer.** This is the real
cost of the change. Under "20 asks per day," a user knows exactly what they
have. Under credits, they know only after asking. We mitigate this by showing
the cost after every request, showing typical ranges in the effort picker, and
keeping the balance visible — but the objection is legitimate and some users
will dislike it.

**Our inefficiency becomes the customer's bill.** If we ship a change that makes
the AI take three extra reasoning steps, customers pay for our regression. This
also creates a perverse incentive: worse engineering would increase revenue. Two
mitigations are non-negotiable if we proceed — a **maximum credit charge per
request** (anything above it is our cost, not theirs), and monitoring
"average credits per standard request" as a tracked regression metric.

**We cannot refuse a request before knowing its cost.** Cost is only known once
the request completes, so a user with 5 credits left can start a request costing
20. This is why the worst case is "allowance plus one capped request" rather
than exactly the allowance, and why the 25-credit per-request ceiling in §4.4 is
a requirement of the design rather than a nicety.

**We lose a simple marketing headline.** "250 AI requests per day" is easier to
put on a pricing page than "750 credits per month." We would need to publish an
equivalence table showing roughly what a plan buys.

**It requires engineering work before it can ship** (§6.1), and it exposes an
uncomfortable question about our current pricing (§6.4).

---

## 6. Additional considerations

### 6.1 Three things must be built or fixed first

**Measurement coverage is incomplete.** We currently capture text volume only
for the main reasoning loop. The query rewrite, reranking, and summarization
calls — which are 2 to 5 of the 6 to 10 calls in a request — are not measured at
all. Until they are, the meter undercounts by roughly a third. The fix is
mechanical but must be done first.

**Our price table is incomplete.** Only 4 of our 9 models have their discounted
"cached input" rate recorded, and none record the cost of writing to cache.
Billing on today's data would charge customers the full rate for text that we
actually get at a 90% discount — meaning customers would pay full price for the
caching optimization we just shipped, cancelling out its benefit to them. All 9
entries need completing.

**Two arithmetic details need verifying** in how providers report their numbers,
to avoid systematically over- or under-charging. Small, but they must be checked
against the providers' documentation rather than assumed.

### 6.2 Known internal waste should be fixed before we bill for it

We are aware of at least one place where the system does redundant AI work: in a
multi-turn conversation, each turn regenerates a summary of the conversation
that is nearly identical to the previous turn's. Today that waste is ours.
Under credits it becomes the customer's. It should be fixed before we flip, not
after.

### 6.3 The credit unit must be measured, not estimated

Our internal estimates of the cost of a single typical request currently span an
order of magnitude — roughly ¥1 to ¥19, depending on the estimation method. That
uncertainty is why §4.4's credit counts are marked provisional.

We began collecting exact per-request measurements yesterday. A week of that
data settles the question definitively and should precede any published number.
Note this data can establish the *cost shape* of a request; it cannot yet tell
us how much a typical customer uses per month, because we do not have enough
paying customers — that is what the percentage-of-price policy in §4.4 covers.

### 6.4 One uncomfortable finding this surfaces

Our current internal estimate of what a *typical* Max-plan user consumes is
around ¥3,400 of AI per month. The recommended Max budget is also ¥3,400. In
other words, if that estimate is right, a normal Max user is already consuming
essentially the entire healthy allowance for their plan.

That estimate deserves a clear health warning: it comes from an **assumed**
usage profile written when the plans were designed, not from observed customer
behavior. We have no paying Max users to measure, so it has never been checked
against reality even once.

Today this is invisible, because daily caps hide it. Under a credit meter it
becomes a customer hitting a wall in week three.

There are two possible explanations, and measurement will tell us which:
either the estimate is stale — likely, since it predates this month's caching
and routing improvements — or **Max is genuinely underpriced.** Either way, this
is a question we need answered, and the credit model is what makes it visible
and decidable rather than hidden.

### 6.5 Commercial details to settle later

- **Soft limits rather than hard stops.** When credits run out, degrade to a
  limited allowance on the cheapest model rather than refusing service. Half of
  this mechanism already exists.
- **Credit top-up packs**, as our draft proposed. These must be priced *above*
  the subscription rate per credit — otherwise a customer buying packs for
  premium-model use loses us money on every pack.
- **Web searches stay a separate allowance.** They are billed per search by an
  external provider and do not fit a text-volume formula.
- **Existing customers.** We have a small number of users today, all on free or
  operator-granted plans, so migration is low-risk. Credits are more generous
  than current free limits, so nobody is worse off.
- **Team plans.** Currently one paying member lifts their whole team's plan.
  Under credits we must decide whether a team shares one pool or each member gets
  their own. This needs a decision before team billing scales.

### 6.6 Capability differentiation is a separate question

Our draft proposed differentiating plans by capability as well as volume —
concurrent AI tasks, priority processing, deep research mode. **None of these
exist today.** They are reasonable roadmap items but cannot appear on a pricing
page until built. File upload size limits and message history retention, by
contrast, are already implemented per plan and can be used immediately.

One caution: the draft listed unlimited message history on every plan. Free
users are currently limited to 90 days of history, and that limit is one of our
more effective upgrade drivers. It should not be given away.

---

## 7. Conclusion and recommendation

**Recommendation: adopt metered AI credits.**

The current "asks per day" model is misaligned with our costs in two independent
dimensions, leaves us exposed to 21–28× our subscription price per user, and
forces a manual pricing re-derivation every time we change AI models — which we
now do roughly monthly. A credit metered on actual measured consumption fixes all
three, gives customers a control they understand, and passes our efficiency
improvements through to them automatically.

It is honest to say that this **does not materially improve typical-user
economics or move our break-even point.** Break-even stays where it is because
credits change what we *charge for*, not what a typical customer actually
consumes: roughly ¥48,000 of fixed monthly infrastructure divided by roughly
¥1,000 of profit per customer per month — after AI costs and their share of
running costs — is **about 48 paying customers**, before and after. What the
change does is eliminate the tail risk, make the pricing defensible, and
decouple our commercial model from our technical choices.

**Two decisions are needed to proceed:**

1. **The share of subscription price budgeted for AI.** Recommended: 50% for
   Core, 60% for Pro, 70% for Max. This is the single number that determines
   every plan's allowance.
2. **Whether the Free plan gets premium-model access at all.** Recommended: no.
   With a 75-credit monthly budget it amounts to only two or three premium
   requests, and it is the most likely target for automated abuse.

**Proposed sequence:**

| Phase | Work | Outcome |
|---|---|---|
| 0 | Complete measurement coverage and the price table; measure one week of real usage | The credit unit is known, not guessed |
| 1 | Build the credit engine behind a switch, running alongside the existing limits with the old ones still authoritative | Verified against real traffic with zero customer impact |
| 2 | Switch credits to authoritative; update plan pages, settings, and billing copy | Live |
| 3 | Credit top-up packs; retire the old per-model cap machinery | Additional revenue; simpler system |

Phase 0 is worth starting regardless of the decision on this proposal — the
measurement it produces is the first real data we will have on what our AI
actually costs per request, and it improves any pricing decision we make.
