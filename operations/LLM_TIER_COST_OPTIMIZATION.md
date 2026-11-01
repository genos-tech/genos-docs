# LLM / AI usage limits — cost model & tiering strategy

**Status:** decided (2026-07-19). Sets the **pro** and **max** LLM limits in
`genos-api/apis/settings.py` `SEARCH_ENGINE["TIER_QUOTAS"]` (companion PR in
genos-api). Free is unchanged (§9). The cost analysis (§1–4, §7–8) is the
evidence base; the strategy and limits are §5–6.

**Strategy:** Genos is an early-stage startup product (~0 paying customers). A
**deficit is deliberately accepted** in this phase — the goal is adoption, not
per-user profit. LLM cost is therefore a *bounded subsidy budget*, not a profit
gate. Limits are set by a **value-based Good-Better-Best tiering model** (§5).

**See also** [`LLM_SPEND_MAP.md`](./LLM_SPEND_MAP.md) — which code paths actually
spend money, what one ask is made of call-by-call, and the cost levers. It also
records the 2026-07-23 finding that the per-ask figures in §3 below are
**estimates with roughly an order of magnitude of uncertainty**, and that the
daily GCP bill is dominated by the **fixed infra floor**, not LLM spend.

**Supersedes** the *"How the paid-tier numbers are set"* rule in
[`SUBSCRIPTION_TIERS.md`](./SUBSCRIPTION_TIERS.md) §1 (*"worst-case COGS at cap ≤
2–3× price"*). That framed limits purely as a loss-tolerance; §5 replaces it with
a value-metric tiering model that positions the ladder, with cost as one of
three inputs.

Self-serve prices (live in Stripe, per user/month, fixed by request): **free ¥0
· core ¥1,200 · pro ¥2,500 · max ¥4,900 · enterprise contact-sales.** This doc
moves only the usage limits.

> ⚠️ **§6's Pro/Max limits are SUPERSEDED by §12** (2026-07-25), which re-runs
> the same X/Y/Z model for the new three-tier paid ladder (`core` added, Pro and
> Max repriced) and the expanded model catalog (a GPT provider + a fourth Claude
> rung). §1–§5 and §7–§11 still stand: the cost baseline, the tiering model, and
> the levers are unchanged. Read §12 for the shipped numbers.

---

## 0. TL;DR

1. **The steady-state floor is ~¥48k/month fixed infra** that exists before
   anyone pays. The larger ~¥92k the Jul bill would project to is inflated by
   **variable LLM spend that won't continue** — 96% of it is Claude (Vertex
   Model Garden), and it comes from **one dev running evals**, not real users.
2. **The server default is already Gemini Flash** (`settings.py:561`,
   verified). So a *typical* paying user is already cheap (~¥1/ask) and
   **already profitable** — the exposure is (a) the eval/dev Claude bill today,
   (b) users who opt into Claude, bounded by premium caps, and (c) the fixed
   floor.
3. **The current *max* caps are a runaway** (total 1000/day, 150 premium, 20
   opus) — a single cap-burner costs **~38–73× the max price**. That's not a
   priced envelope, it's an accident. The retune (§6) fixes it.
4. **Tiering model (§5):** set each tier's limits from three levers —
   **X · cost floor** (bounded subsidy), **Y · value fence** (asks/day +
   premium access, per persona), **Z · market anchor** (undercut ChatGPT
   Plus / Claude Pro, Good-Better-Best). Max = **2× the price but 3× the
   limits** → reads as "best value per yen," anchoring Pro as the default.
5. **New limits (§6, superseded by §12):** Pro `100 / 20 / 3` and Max
   `300 / 60 / 9` (total-flash-haiku / gemini-pro-&-sonnet / opus per day) — a
   clean **×3** Pro→Max ladder. Opus stays single-digit so the deficit tail is
   bounded even while limits are generous. **§12 replaces these** with the
   core/pro/max ladder that ships today.
6. **Deficit is bounded, not unlimited (§6, §7).** Worst-case subsidy ~¥24k/mo
   (pro) / ~¥72k/mo (max) per cap-burning tail user; *typical* users cost ~¥405
   / ~¥2,180. Break-even is a headcount problem — ~**50–100 paying users** cover
   the ~¥48k fixed floor — and the §8 levers shrink both the subsidy and the
   break-even at any time.

---

## 1. The real cost baseline (facts)

Source: GCP billing, this month, **month-to-date Jul 1–18 (18 days)**, one user
(the owner) doing development + evals. No paying customers.

| Product | MTD (¥) | Full-month proj.¹ (¥) | Bucket |
|---|---:|---:|---|
| Agent Platform Model Garden (**Claude** inference) | 24,771 | 41,285 | LLM (variable) |
| Cloud Run (api / sockets / collab / frontend) | 12,151 | 20,252 | Infra (fixed) |
| Charges not specific to a product (network/logging) | 5,310 | 8,850 | Infra (fixed) |
| Memorystore (Redis) | 3,932 | 6,553 | Infra (fixed) |
| Cloud SQL (Postgres) | 3,472 | 5,787 | Infra (fixed) |
| Compute Engine (OpenSearch / VM) | 3,363 | 5,605 | Infra (fixed) |
| Gemini on Agent Platform (**Gemini** inference) | 1,011 | 1,685 | LLM (variable) |
| Persistent Disk | 641 | 1,068 | Infra (fixed) |
| Artifact Registry | 216 | 360 | Infra (fixed) |
| Vertex Embeddings API | 212 | 353 | LLM (variable) |
| (6 smaller rows, each < ¥212) | ~150 | ~250 | mixed |
| **Total** | **~55,332** | **~92,220** | |

¹ Full-month = MTD × 30/18. The GCP forecast bars flatten after Jul 18 (dev
paused), so the *variable* projection is an "if usage continued" upper estimate.
**Fixed infra is time-based and continues regardless** — it is the number that
matters for break-even.

### Two buckets, two very different behaviours

| Bucket | MTD (¥) | Full-month (¥) | Scales with… |
|---|---:|---:|---|
| **Fixed infra** (Cloud Run, Redis, Postgres, Compute, Disk, Registry, network) | ~29,085 | **~48,475** | wall-clock time (mostly always-on) |
| **Variable LLM** (Model Garden + Gemini + Embeddings) | ~25,994 | ~43,323 | asks × per-ask cost |

**Headline finding:** even with **zero** customers there is a **~¥48k/month
fixed floor** that continues regardless of usage. The ~¥92k full-month figure
adds *variable* LLM spend that **will not continue** (the GCP forecast bars
flatten after dev paused) — so treat ¥48k, not ¥92k, as the steady-state floor.
The variable half is **96% Claude / 4% Gemini** (¥41,285 vs ¥1,685 projected),
i.e. Claude is ~24× the Gemini spend. This confirms the design intuition in
SUBSCRIPTION_TIERS.md — the Claude sonnet/opus caps are the only LLM cost lever
that moves the needle; Flash volume is rounding error.

> ⚠️ The ¥41k Claude figure is inflated by **eval + dev usage** (the Spotlight
> eval suite hammers Claude — see [`genos-eval-workflow`]). A real paying user
> is bounded by their caps, not by this number. But it proves per-ask Claude
> cost is high and that **eval spend is a real, separable line item** (§8.4).

---

## 2. Revenue model — the billing unit (verified)

The whole analysis assumes **¥1,200 / ¥2,500 is per-user revenue against
per-user COGS.** Verified in code:

- `origin/services/stripe_billing.py`: self-serve is a **personal**
  subscription (`mode=subscription`), one price per user →
  `CustomUser.tier`. `PURCHASABLE_PLANS = ("pro", "max")`.
- **Team per-seat billing (`TeamMaster.plan`) is an unbuilt "later phase."**
  Today a team plan can only be **operator-set** (comps / enterprise), and it
  lifts *every* member's effective tier for no self-serve revenue.

**Implication / risk to watch:** the effective-tier resolver
(`get_effective_tier`) already grants a whole team the best plan of any member.
If self-serve team billing ships later charging *one* price for a shared plan,
the per-user economics below break. Keep team plans operator-set (deliberate
comps) until per-seat billing exists, or price them per active member.

---

## 3. Per-ask cost model (assumptions — read the caveats)

An agent "ask" is **not one model call.** The controller runs a multi-step loop
(RAG retrieval → tool calls → critique), each step re-sending a growing context,
and Claude (opus) uses **extended thinking whose output tokens are billed**.
So per-ask cost ≫ a single request.

**What we can and cannot ground:**

- **Claude per-token is known** (FX **¥150/USD** assumed):
  Haiku $1/$5, Sonnet $3/$15, Opus $5/$25 per 1M in/out.
- **Gemini 3.5-flash / 3.1-pro-preview per-token is post-cutoff / unknown.** We
  do **not** invent it. We anchor on the empirically-grounded per-ask ranges
  already in SUBSCRIPTION_TIERS.md and reconcile against the ¥24.8k Model Garden
  reality.
- **The authoritative source is prod telemetry.** `gemini_client.py` already
  logs `usage_metadata` (prompt / cached / candidate / thought tokens); the
  Claude path should log the same. Aggregating a week of real
  `usage_metadata` → cost per (tier, model) is the follow-up that replaces every
  estimate below (§10).

**Working per-ask cost table** (mid estimate, with range; used for all math
below — treat as order-of-magnitude, not precise):

| Model class | Model | Per-ask ¥ (mid) | Per-ask ¥ (range) |
|---|---|---:|---:|
| Flash | `gemini-3.5-flash` | **1** | 0.5 – 2 |
| Haiku | `claude-haiku-4-5` | **2** | 1 – 4 |
| Gemini-pro | `gemini-3.1-pro-preview` | **10** | 5 – 15 |
| Sonnet | `claude-sonnet-4-6` | **18** | 8 – 30 |
| Opus | `claude-opus-4-7` | **60** | 30 – 120 |

Opus is the outlier (extended-thinking output tokens); it is ~60× a Flash ask
and ~3× a Sonnet ask. Every design choice below flows from this ordering.

---

## 4. Why the current caps lose money

`SEARCH_ENGINE["TIER_QUOTAS"]` today
([`settings.py:1057`](../../genos-api/apis/settings.py)):

| Dimension | free | pro | max |
|---|---:|---:|---:|
| `llm_ask_daily` (total) | 20 | 100 | 1000 |
| `gemini-3.5-flash` | 20 | 100 | 1000 |
| `claude-haiku-4-5` | 20 | 100 | 1000 |
| `gemini-3.1-pro-preview` | 10 | 30 | 150 |
| `claude-sonnet-4-6` | 10 | 30 | 150 |
| `claude-opus-4-7` | 0 | 5 | 20 |

**Worst-case-at-cap** is computed correctly as *"fill the total daily cap with
the most expensive models still allowed"* (not the sum of per-model caps, which
over-counts past the total; not total × cheap price, which under-counts):

**Pro** (total 100/day): 5 opus + 30 sonnet + 30 gemini-pro + 35 flash = 100
→ `5×60 + 30×18 + 30×10 + 35×1 = 300+540+300+35 =` **¥1,175/day →
~¥35,250/month** against a **¥1,200** price. Even at the *low* end of the ranges
(opus 30 / sonnet 8): ~¥690/day → ~¥20,700/month.
→ **~17–29× the price.**

**Max** (total 1000/day): 20 opus + 150 sonnet + 150 gemini-pro + 680 flash
→ `20×60 + 150×18 + 150×10 + 680×1 = 1200+2700+1500+680 =` **¥6,080/day →
~¥182,400/month** against **¥2,500**. Low end: ~¥3,200/day → ~¥96,000/month.
→ **~38–73× the price.**

**Free** (total 20/day): 10 sonnet + 10 gemini-pro → `10×18 + 10×10 =`
**¥280/day → ~¥8,400/month** of pure cost per free user who maxes out.

**Conclusion:** the current caps don't merely fail the new margin policy — they
**fail the old doc's own 2–3× rule by roughly an order of magnitude.** A single
heavy pro user can cost ~29× their subscription; a single heavy max user ~73×.
The cause is entirely the premium-model caps (opus + sonnet/gemini-pro); the
Flash/Haiku headline numbers are noise. (This is *tail* exposure — because the
default is Flash, a *typical* user comes nowhere near it; see §7.)

---

## 5. Strategy & the tiering model

**Startup land-grab, deficit accepted.** With ~0 paying customers, the phase
goal is **adoption, not per-user profit** — a deficit is fine until the customer
base grows. So cost stops being a *gate* and becomes a **bounded subsidy
budget**: set limits generously to win users, but keep the worst-case blast
radius of any one user bounded (opus, the ¥60 outlier, stays tight). The §1 cost
data is the *subsidy exposure*, not a profit target.

### The model — set limits from three levers (X × Y × Z)

Rather than picking numbers by feel, each tier's limits come from three inputs.
This is the standard **value-based, Good-Better-Best** approach: price on a
*value metric* that scales with what the customer gets, fence tiers by that
metric, and anchor the ladder with a premium top tier.

| Lever | Question | How it sets the limit |
|---|---|---|
| **X · Cost floor** | What can we afford to subsidize per user? | A per-tier subsidy budget. Deficit OK now, but **bound the tail** — keep the expensive **opus** cap single-digit so no single user is catastrophic. Flash is ~free, so it can be the big headline number. |
| **Y · Value fence** | Who is each tier *for*, and does the step-up feel worth it? | **Value metric = AI asks/day + premium-model access.** Each tier maps to a persona and the limits step up **×3** so the upgrade is legible and sells itself. |
| **Z · Market anchor** | Is it competitive, and does the ladder steer buyers? | Benchmark vs **ChatGPT Plus / Claude Pro (~$20 ≈ ¥3,000/mo)** — both Genos tiers undercut. Use **Good-Better-Best**: Max is the anchor that makes Pro the obvious default; Free is the funnel. |

### The Pro→Max ratio rule (the "max = pro × 2–4" rule)

Max is **priced at ~2× Pro** (¥2,500 / ¥1,200 = 2.08×) but given **2–4× the
limits** — we use **×3**. That deliberate *value > price* gap is the anchor
mechanic: Max offers ~**44% more usage per yen** than Pro, so it reads as the
"power-user best value" while Pro stays the default most people buy. Setting Max
limits to *exactly* 2× (matching the price) would make it a weak, dominated tier
nobody upgrades to; the 2–4× band is what makes the ladder pull. Pick the ratio
per dimension within that band by cost: cheap dimensions (flash) can go to ×4,
the expensive opus dimension stays lower — here a uniform **×3** keeps the story
simple ("Max is triple Pro").

---

## 6. The pro / max limits (value-based) — SUPERSEDED by §12

> **Historical.** These were the 2026-07-19 numbers, set when there were two
> paid tiers at ¥1,200 / ¥2,500 and six catalog models. Kept because §7's
> break-even math is derived from them and because the *method* below is what
> §12 re-runs. The shipped limits are in §12.


Personas set by the value fence (Y): **Free** = try-it funnel; **Pro** = the
daily individual power user (the default we expect most to buy); **Max** = the
professional / heavy user & team lead. Free is out of scope for this change
(§9); Pro and Max are retuned to a clean ×3 ladder:

| Dimension (per day) | free *(unchanged)* | **pro** | **max** | max ÷ pro |
|---|---:|---:|---:|---:|
| `llm_ask_daily` (total) | 20 | **100** | **300** | ×3 |
| `gemini-3.5-flash` | 20 | **100** | **300** | ×3 |
| `claude-haiku-4-5` | 20 | **100** | **300** | ×3 |
| `gemini-3.1-pro-preview` | 10 | **20** | **60** | ×3 |
| `claude-sonnet-4-6` | 10 | **20** | **60** | ×3 |
| `claude-opus-4-7` | 0 | **3** | **9** | ×3 |

**Changes vs today:** Pro premium `30→20` + opus `5→3` (cost-aware trim, Pro's
Flash headline of 100 kept). Max is the big fix — the runaway `1000 / 150 / 20`
becomes `300 / 60 / 9`. Price ratio **2.08×**, value ratio **3×** → Max delivers
~44% more per yen (the anchor).

**Why these numbers — X/Y/Z applied:**
- **Y (value fence):** Flash/Haiku are the generous headline (cheap, "feels
  unlimited"); Gemini-pro/Sonnet are the mid "quality" fence; Opus is the scarce
  "wow." Every dimension steps ×3 to Max so the upgrade is legible.
- **X (cost floor / subsidy):** Opus stays single-digit — it's ¥60/ask, so 3/day
  (pro) and 9/day (max) is where the tail blast-radius is deliberately bounded.
  Flash is ~free, so it carries the big headline number safely.
- **Z (market anchor):** both tiers undercut the ~¥3,000 incumbents on price
  while offering multi-model choice; Max at 2× price / 3× limits anchors Pro.

**Subsidy exposure (deficit accepted, but visible).** Worst-case-at-cap LLM COGS
= fill the daily total with the priciest allowed model (mid per-ask costs from
§3):

| Tier | Worst-case composition | ¥/day | ¥/month (tail) | typical (§7) |
|---|---|---:|---:|---:|
| pro | 3 opus + 20 sonnet + 20 gemini-pro + 57 flash | ~797 | **~24k** | ~¥405 |
| max | 9 opus + 60 sonnet + 60 gemini-pro + 171 flash | ~2,391 | **~72k** | ~¥2,180 |

The worst case is a rare tail — a user maxing every *premium* ask every day.
Because the default is Flash, *typical* usage is far cheaper (§7). That tail is
the **accepted startup subsidy**; it stays bounded (opus is capped) and is
shrinkable any time via the §8 levers or a later premium-cap trim. **The value
metric and the ×3 ladder are the fixed strategy; these caps are the dial we turn
as the customer base and telemetry mature.**

---

## 7. Break-even by customer count

This is the direct answer to *"it depends how many customers I have."* Every
number below derives from **one input — typical per-user LLM COGS/month** —
computed straight from the §3 per-ask table, so the two tables reconcile.

**Step 1 — typical monthly usage** (default is Flash, so most asks are ¥1):

| Tier | Asks/mo | Flash | Sonnet | Opus |
|---|---:|---:|---:|---:|
| typical pro | 150 | 135 (90%) | 15 (10%) | 0 |
| typical max | 400 | 320 (80%) | 70 (17.5%) | 10 (2.5%) |

**Step 2 — per-user LLM COGS/month**, at three §8 states. The §8 levers only
touch the Claude portion (caching + thinking cap ⇒ ~50% off at "partial",
~65% off at "full"); Flash is unaffected.

| Scenario | Pro COGS | Max COGS |
|---|---:|---:|
| **Today** (Flash default only) | `135×1 + 15×18` = **¥405** | `320×1 + 70×18 + 10×60` = **¥2,180** |
| **§8-partial** (+ Claude caching, ~50% off Claude) | `135 + 15×9` = **¥270** | `320 + 70×9 + 10×30` = **¥1,250** |
| **§8-full** (+ thinking cap, ~65% off Claude) | `135 + 15×6` = **¥225** | `320 + 70×6 + 10×21` = **¥950** |

**Step 3 — contribution/user** = price − COGS − marginal infra. Marginal infra
≈ **¥150/user/mo** (embeddings + OpenSearch rows + storage — *the softest input
here; a guess, not from the bill*).

| Scenario | Pro contribution | Max contribution | Blended³ /user |
|---|---:|---:|---:|
| Today | 1200−405−150 = **+¥645** | 2500−2180−150 = **+¥170** | **+¥503** |
| §8-partial | 1200−270−150 = **+¥780** | 2500−1250−150 = **+¥1,100** | **+¥876** |
| §8-full | 1200−225−150 = **+¥825** | 2500−950−150 = **+¥1,400** | **+¥998** |

³ Blended = 0.7·pro + 0.3·max.

**Step 4 — break-even** = fixed floor ¥48,475 ÷ blended contribution:

| Scenario | Blended/user | Users to break even |
|---|---:|---:|
| Today | ¥503 | **~97** |
| §8-partial | ¥876 | **~55** |
| §8-full | ¥998 | **~49** (and lower once §8.6 cuts the floor) |

**Blended monthly P&L** (§8-full, +¥998/user; Net = users×998 − 48,475):

| Paying users | Revenue (70% pro / 30% max) | Net |
|---:|---:|---:|
| 10 | ~¥15,900 | **−¥38k** |
| 50 | ~¥79,500 | **+¥1k** (~break-even) |
| 100 | ~¥159,000 | **+¥51k** |
| 500 | ~¥795,000 | **+¥450k**⁴ |

⁴ At 500 users the fixed floor steps up (bigger Cloud SQL / more Cloud Run
instances) beyond the flat ¥48k — treat the 500-row net as an optimistic ceiling.

**The shape is the whole story:** a **fixed ~¥48k nut**, then profit past
~50–100 paying users. Two things move that break-even point most —
**the pro/max mix** (max users are ~2–3× the contribution once §8 lands, so
selling max harder helps a lot) and **the §8 work** (which nearly halves the
break-even headcount, mainly by rescuing the premium-heavy max user).

---

## 8. The levers that actually create margin (ranked)

Caps bound the tail; these create the margin. Ranked by ¥ impact given the
96%-Claude bill **and** the verified fact that Flash is already the default —
so the ¥41k Claude spend is opt-in Claude usage (evals + dev), not the default
path.

**8.1 — Move evals / dev off the paid Claude path (biggest lever *today*).**
The default is already Flash, so real users are cheap; the entire ¥41k/month
Claude bill is the owner explicitly selecting Claude for evals + dev
([`genos-eval-workflow`]). Route evals to Flash where quality allows, use the
**Batch API (50% off)** for eval suites, or budget eval spend as a separate,
capped line item. This is the single biggest real-money cut available right now,
before any customer exists.

**8.2 — Cache the Claude prompt prefix (biggest lever *once users pick
Claude*).**
Gemini already gets *implicit* caching (`gemini_client.py` logs
`cached_content_token_count`). Claude via Vertex Model Garden does **not** cache
automatically — the large, stable `AGENT_SYSTEM_PROMPT` + RAG scaffolding is
re-billed at full input price on **every step of every ask.** Adding
`cache_control` breakpoints on the frozen prefix (system prompt + tool list) can
cut Claude *input* tokens ~90% on repeated steps. This is what rescues the
premium-heavy max user's margin in §7 (the "§8-partial" column).

**8.3 — Cap Claude output / extended-thinking tokens.**
`CLAUDE_MAX_TOKENS` defaults to 4096 (`claude_client.py:87`); opus extended
thinking bills those as output at $25/1M. Lower the cap for sonnet/opus, or gate
extended thinking to opus-only, or to the max tier only. Thinking output is the
single reason opus is ~60× a Flash ask (the §7 "§8-full" column).

**8.4 — Keep Flash the default (already done) — and consider gating Claude
selection.**
`GEMINI_MODEL=gemini-3.5-flash` + `LLM_PROVIDER=gemini` is the verified server
default, so no change is needed to protect the *typical* user. The remaining
lever is *who may opt into Claude*: e.g. restrict Claude sonnet/opus selection
to the max tier, so pro users get the cheap default + Gemini-pro but not the
expensive Claude path. Optional; a packaging decision.

**8.5 — Trim per-ask step count for lower tiers.**
Each RAG/critique step is another billed round-trip. Fewer critique steps
(`RAG_CRITIQUE_MAX_STEPS`) or shallower retrieval for free/pro directly cuts
per-ask cost proportionally.

**8.6 — Right-size the ¥48k fixed floor.**
Zero customers should not cost ¥48k/month. Candidates: Cloud Run **min
instances → 0** (or 1) on non-critical services; smaller Cloud SQL / Memorystore
tiers; consolidate or stop the Compute Engine VM when idle; scale-to-zero dev
env. See [`gcp-cost-rightsizing`] — a parallel env was already downsized once.
Every ¥1 off the floor is ~1/48,000 of a paying user you no longer need.

**8.7 — Consider pricing / packaging changes (owner decision, out of scope
here).** Premium-model access is structurally expensive at ¥1,200. Options:
metered overage above the included premium caps; a higher max price; or framing
premium models as a max-tier-only differentiator. Flagged, not recommended
here — the prices were given as fixed.

---

## 9. Free tier = customer-acquisition cost (unchanged in this change)

Free is **pure cost** by definition — its job is the funnel (Z: Free is the
Good-Better-Best entry point that seeds conversion). **This change does not touch
Free** (scope was Pro + Max); it stays `20 / 10 / 0` (total / gemini-pro &
sonnet / opus).

- Worst-case per maxed-out free user today ≈ **~¥8,400/month** (10 sonnet + 10
  gemini-pro daily). That's a large per-free-user subsidy if free signups
  outrun conversion.
- **Recommended follow-up** (separate change): drop free premium to ~0 (Flash +
  Haiku only), cutting worst-case to ~¥900/month, and treat the "taste of
  premium" as a conversion experiment measured against real data rather than
  left on by default. Deferred here to keep this PR scoped to Pro/Max.

---

## 10. What ships now & next steps

**Shipping now (this change):**
1. **§6 Pro/Max limits** written into `SEARCH_ENGINE["TIER_QUOTAS"]`
   (companion genos-api PR). Because the tier system reads limits live and
   supports `TIER_QUOTAS_JSON`, the numbers can also be A/B-tuned per environment
   without a deploy.
2. **§5 tiering model** adopted as the rule for how limits are set, superseding
   SUBSCRIPTION_TIERS.md §1's loss-tolerance rule.

**Next (separate changes, not blocking this one):**
3. **Cut the eval/dev Claude bill (§8.1)** — ¥41k/month of real spend at zero
   customers, no product change needed. Then **cache the Claude prefix (§8.2)**
   and **cap thinking tokens (§8.3)** to shrink the max-user subsidy.
4. **Right-size the fixed floor (§8.6)** — pure waste at zero customers; directly
   lowers the §7 break-even headcount.
5. **Replace estimates with prod telemetry — BUILT 2026-07-26, not yet
   switched on.** The internal cost meter supersedes the
   "aggregate `usage_metadata`" plan: a persisted ledger covering every
   paid call on every surface (LLM, embeddings, web search, rerank),
   priced at write time from a versioned rate card, with `plan` and
   `effort` denormalized onto each row — so cost-per-(tier, model) is a
   `GROUP BY`, not a reconstruction. See
   [`AI_COST_METER.md`](./AI_COST_METER.md);
   read it with `python manage.py ai_cost_report`.

   ⚠️ It is flag-gated `AI_COST_METER`, **default off**. **Every yen
   figure in this document remains an estimate with roughly an order of
   magnitude of uncertainty until that flag is flipped and a week of
   data exists.** Do not re-tune the §12 caps from the numbers here;
   re-tune them from the ledger.
6. **Free-tier premium trim (§9)** and the **future monetization moves (§11)**
   as the customer base grows.

### Assumptions (so future-you can re-run the math)
- FX **¥150/USD**. GCP data **MTD Jul 1–18** (18 days); full-month × 30/18.
- Per-ask cost table in §3 (mid + range); Gemini per-token unknown → anchored on
  SUBSCRIPTION_TIERS.md's grounded ranges + reconciled to the ¥24.8k Model
  Garden actual.
- Billing = **per-user self-serve** (verified §2); team per-seat unbuilt.
- Break-even mix 70% pro / 30% max, marginal infra ~¥100–200/user/month.

---

## 11. Future marketing / monetization strategy

The X/Y/Z model in §5 is built to be **re-run**, not a one-time calibration.
These are the moves expected to change its inputs as the product matures — flag
them now so the tier system isn't redesigned from scratch each time.

**Near-term (0 → ~100 customers — validates §7's break-even):**
- **Land-grab pricing holds.** Keep the deficit-tolerant subsidy (§5) through
  this phase; the goal is proving product-market fit and building a usage
  telemetry base (§10.5), not margin.
- **Free → Pro conversion funnel.** Once free-tier telemetry exists, run the
  "taste of premium" experiment flagged in §9 (e.g. a tiny sonnet allowance)
  and measure lift against its ~¥1,080/free-user/month cost — a direct X-lever
  input (does the subsidy pay for itself in conversions?).
- **Team plans (self-serve, per-seat).** SUBSCRIPTION_TIERS.md §3 already
  supports "one member pays, every member benefits," but Stripe billing is
  personal-only (§2) — building self-serve per-seat billing is the highest-
  leverage revenue move available, since it turns each team into N potential
  seats instead of one personal subscription arbitraging the whole team's
  access. **Re-run §2's billing-unit check** before touching tier economics
  once this ships — it changes the revenue side of every table in this doc.

**Mid-term (~100 → ~1,000 customers — the Z lever gets real):**
- **Telemetry-driven re-tuning.** Replace the §3 estimated per-ask costs with
  real `usage_metadata` aggregates (§10.5) and re-derive §6's limits from
  actual heavy-tail behavior instead of assumed worst-case composition — the
  caps become evidence-based rather than assumption-bounded.
- **Competitive re-anchoring (Z).** Re-benchmark against ChatGPT
  Plus/Business, Claude Pro/Team, and Gemini Advanced pricing/limits at that
  time — incumbents move their own tiers, and Z is explicitly "check the
  market," not "check it once."
- **Usage-based add-ons.** Once the free-vs-subsidy tension bites (real
  customers hitting caps and asking for more), consider metered overage above
  the included premium caps (§8.7) rather than only raising base price —
  keeps the value-metric story (§5) intact while capturing willingness-to-pay
  from power users.
- **Enterprise self-serve tier.** Currently contact-sales only
  (SUBSCRIPTION_TIERS.md §1). A self-serve "Team" tier between Max and
  Enterprise (per-seat, moderate multi-seat discount) is a natural Z-lever
  move once team billing (above) exists.

**Longer-term (post-PMF — margin becomes the target again):**
- **Flip X back to a margin gate.** Once adoption is proven and the deficit
  has done its job, revisit §5: reintroduce a margin floor (this doc's earlier
  60%-typical-margin framing, kept in git history) as a *ceiling* on how far
  the subsidy can drift, not just a bounded tail.
- **Structural cost levers become permanent infra, not one-offs.** §8.2
  (Claude prompt caching) and §8.3 (thinking-token caps) should graduate from
  "next step" to always-on defaults, lowering the cost floor under every future
  pricing decision.

---

## 12. The core / pro / max limits (2026-07-25) — CURRENT

> **Model names in this section are superseded by §13** (the 2026-07-25
> catalog refresh). Every *number* below still holds — the refresh was
> designed not to move them — but the models filling each class changed.
> §13 shows the mapping.

Supersedes §6. Two things changed at once, and they interact:

1. **A third paid tier + a reprice.** `core` ¥1,200 · `pro` ¥2,500 · `max`
   ¥4,900. Core takes Pro's old entry price; Pro and Max each roughly double.
2. **The model catalog grew 6 → 9** — a GPT provider (`gpt-5.6-luna` /
   `-terra` / `-sol`) plus a fourth Claude rung (`claude-opus-4-8`).

### 12.1 Why more models forced the per-model caps DOWN

Worst-case-at-cap is "fill the daily total with the priciest models still
allowed" (§4's method). With one premium rung, a `3/day` cap meant 3 premium
asks. With **three** premium rungs, `3/day` each means **9**. Holding the
per-model number constant while tripling the rung count triples the tail
exposure for free.

So the caps below are sized on the **class budget** (cap × number of rungs),
not the per-model number. That is why the entry tier's mid cap reads as a cut
(20 → 12) while the tier is actually *more* generous: 2 mid rungs × 20 = 40
became 3 × 12 = 36, at a price point that also bought a bigger `llm_ask_daily`.

Per-ask cost classes used throughout (FX ¥150/USD; §3 method, extended to GPT
from its published $/1M — luna $1/$6, terra $2.50/$15, sol $5/$30):

| Class | Models | ¥/ask (mid) |
|---|---|---:|
| flash | `gemini-3.5-flash`, `claude-haiku-4-5`, `gpt-5.6-luna` | 1–2 |
| mid | `gemini-3.1-pro-preview`, `claude-sonnet-4-6`, `gpt-5.6-terra` | 10–18 |
| premium | `claude-opus-4-7`, `claude-opus-4-8`, `gpt-5.6-sol` | 60–70 |

### 12.2 The shipped ladder

| per day | free | **core** | **pro** | **max** | ent |
|---|---:|---:|---:|---:|---:|
| price/mo | ¥0 | ¥1,200 | ¥2,500 | ¥4,900 | — |
| `llm_ask_daily` | 20 | 100 | 250 | 500 | ∞ |
| `web_search_daily` | 10 | 25 | 60 | 150 | ∞ |
| flash-class *each* | 20 | 100 | 250 | 500 | ∞ |
| mid-class *each* | 10/10/0 | 12 | 25 | 50 | ∞ |
| premium *each* | 0 | 2/0/2 | 4 | 10 | ∞ |

Step ratios — **every LLM dimension steps up by more than the price does**,
which is the Good-Better-Best pull (Y + Z):

| | core→pro | pro→max |
|---|---:|---:|
| price | 2.08× | 1.96× |
| `llm_ask_daily` | 2.5× | 2.0× |
| mid | 2.08× | 2.0× |
| premium | 2.0× | 2.5× |

Two deliberate packaging (not cost) lines:

- **`claude-opus-4-8` is 0 on free and core.** Both Opus rungs cost the same
  per ask, so exclusive access to the *newest* Opus is a pure value fence for
  pro/max — it buys differentiation at zero marginal cost.
- **`gpt-5.6-terra` is 0 on free.** Free's premium taste is a fixed budget
  (10 gemini-pro + 10 sonnet), not a per-provider entitlement. Granting the new
  mid rung there would have inflated the free subsidy purely as a side effect of
  adding a provider; free's worst case stays exactly where it was (~¥280/day).

### 12.3 Worst-case-at-cap — the constraint that set the numbers

The binding constraint was **not** the ×3 story from §6 (which, extended
naively to a third tier, gives Max `900/180/27` ≈ ¥215k/mo ≈ **44× price** —
i.e. it reproduces exactly the runaway §4 was written to kill). It is: *keep
worst-case-at-cap as a multiple of price inside the ~20–29× band the
2026-07-19 caps already knowingly ran at.*

Filling each tier's daily total priciest-first:

| Tier | Composition | ¥/day | ¥/mo (tail) | ÷ price |
|---|---|---:|---:|---:|
| core | 2 sol + 2 opus-4-7 + 12×3 mid + 60 flash | ~872 | ~26.2k | **21.8×** |
| pro | 4 sol + 4 opus-4-8 + 4 opus-4-7 + 25×3 mid + 163 flash | ~2,073 | ~62.2k | **24.9×** |
| max | 10 sol + 10 opus-4-8 + 10 opus-4-7 + 50×3 mid + 320 flash | ~4,520 | ~135.6k | **27.7×** |

All three land inside the band (today's pro/max run at 20× / 29×). **The
accepted subsidy envelope is unchanged in shape — it was not widened to pay for
either the extra tier or the extra provider.**

### 12.4 Typical users and break-even

Worst case is a rare tail; the server default is still Flash, so typical usage
is far cheaper (§7's logic, re-run):

| Tier | Typical asks/mo | Mix | COGS/mo | Contribution¹ |
|---|---:|---|---:|---:|
| core | 120 | 90% flash / 10% mid | ~¥324 | **+¥726** |
| pro | 250 | 85/13/2 | ~¥1,106 | **+¥1,244** |
| max | 600 | 80/17/3 | ~¥3,396 | **+¥1,354** |

¹ price − COGS − ~¥150/user marginal infra (§7 step 3; still the softest input).

Blended at 50% core / 35% pro / 15% max ≈ **+¥1,001/user/month** → break-even
against the ~¥48,475 fixed floor at **~48 paying users**, roughly half the ~97
under the old pricing. **The price rise does that work, not the limits** — the
§8 levers (Claude prompt caching, thinking-token caps) are still unbuilt and
would push it lower again.

### 12.5 Z — where the market anchor moved

The Z lever is "check the market," not "check it once" (§11). Re-benchmarked
2026-07-25: the **$20/month anchor has held** across the major assistants and
is not expected to move before 2027; what changed is that premium tiers
expanded *upward* ($100–250/mo), and prosumer tools cluster at **$15–50/user**
while team products sit far higher per seat. The generalised failure mode named
repeatedly in that literature is **flat pricing meeting power users who consume
10–50× the average** — which is precisely what §12.3's worst-case column exists
to bound.

That reshapes the ladder: at ¥1,200 (~$8) Core now undercuts the $20 anchor
substantially rather than merely matching it, Pro at ¥2,500 (~$17) sits just
under it, and Max at ¥4,900 (~$33) is the first tier priced *above* the
incumbents — sold on multi-model choice (three providers now) plus the premium
caps, and acting as the anchor that makes Pro the default buy.

> Sources for the Z re-benchmark are secondary market write-ups, not vendor
> price sheets. Treat the $20-anchor and $15–50 prosumer band as directional;
> re-check against actual competitor pricing pages before the next reprice.

### 12.6 What did NOT change, and the open follow-up

- **§3's per-ask costs are still estimates** with roughly an order of magnitude
  of uncertainty (§6 caveat, `LLM_SPEND_MAP.md` §6). Every yen figure in §12
  inherits that. The GPT rows are worse — they are extrapolated from list price
  alone, with no production telemetry at all.
- **The §10.5 follow-up is now more valuable, not less**: aggregating real
  `usage_metadata` per (tier, model) would replace three providers' worth of
  estimates. GPT's `usage.prompt_tokens_details.cached_tokens` is already wired
  into the neutral sink, so it lands in the same offline report.
- **Adding a provider adds a bill, not just a rung.** OpenAI is billed outside
  GCP entirely — it will not show up in the GCP cost console that §1's baseline
  came from. Whoever re-runs §1 must add the OpenAI invoice by hand or the
  variable half of the bill will silently under-report.

---

## 13. The 2026-07-25 model refresh — caps unchanged, and why

The catalog moved out of `settings.py` into
[`genos-api/apis/llm_models.yaml`](../../genos-api/apis/llm_models.yaml) so
models can be swapped as providers ship them. The first refresh went in at the
same time. **Not one cap number changed**, and that was the design goal — the
§12 derivation was hard-won and re-running it on every model release is not a
sustainable process.

### 13.1 What each class now contains

| Class (¥/ask) | Before | After |
| --- | --- | --- |
| **light** ~1–2 | `gemini-3.5-flash`, `claude-haiku-4-5`, `gpt-5.6-luna` | `gemini-3.5-flash-lite`, **`gemini-3.6-flash`**, `claude-haiku-4-5`, `gpt-5.6-luna` |
| **middle** ~10–18 | `gemini-3.1-pro-preview`, `claude-sonnet-4-6`, `gpt-5.6-terra` | `gemini-3.1-pro-preview`, **`claude-sonnet-5`**, `gpt-5.6-terra` |
| **highend** ~60–70 | `claude-opus-4-7`, `claude-opus-4-8`, `gpt-5.6-sol` | **`claude-opus-5`**, `gpt-5.6-sol` |

**Why the numbers survive**, checked against §12.3's method:

- **The worst case in each class is unchanged.** light is still `gpt-5.6-luna`
  ($1/$6); middle is still $3/$15 (`claude-sonnet-5` replacing
  `claude-sonnet-4-6` at the same price); highend is still `gpt-5.6-sol`
  ($5/$30). Worst-case-at-cap only ever sees the priciest allowed model.
- **Premium rungs went 3 → 2.** `claude-opus-4-7` and `-4-8` were the same
  price ($5/$25) — two rungs for one cost step — and collapse into
  `claude-opus-5`. §12.1's argument runs in reverse here: fewer premium rungs
  at a constant per-model cap means *less* tail exposure, not more.
- **Mid rungs stay at 3**, so the class budget that set `12 / 25 / 50` is
  untouched.
- **The extra light rung is free.** Adding `gemini-3.5-flash-lite` alongside
  `gemini-3.6-flash` costs nothing in the worst case: light caps already equal
  the umbrella `llm_ask_daily`, so no combination of light models can exceed a
  budget the umbrella already bounds.

Net: worst-case-at-cap is **flat to slightly down**, and the 21.8× / 24.9× /
27.7× ratios in §12.3 still stand as an upper bound.

### 13.2 The one number that genuinely improved

The **server default dropped ~5× in per-ask cost**: `gemini-3.5-flash`
($1.50/$9.00) → `gemini-3.6-flash` ($1.50/$7.50), with
`gemini-3.5-flash-lite` ($0.30/$2.50) available beneath it. Since Gemini is
the default provider and carries most volume, this is a real reduction in the
*variable* half of the bill — unlike the cap changes, which only move the
theoretical ceiling.

It also lands §7 levers 2 and 3 of [`LLM_SPEND_MAP.md`](./LLM_SPEND_MAP.md) on
a current model: `RAG_RERANKER_MODEL` / `RAG_REWRITE_MODEL` should point at
`gemini-3.5-flash-lite`. Those remain **unset** — flipping them changes answer
quality on every ask and wants an eval run first.

### 13.3 Two packaging lines dissolved

§12.2 listed two deliberate non-cost fences. One is gone, one remains:

- ~~`claude-opus-4-8` is 0 on free and core~~ — **gone.** It existed only
  because there were two same-priced Opus rungs to differentiate. With one
  Opus, `claude-opus-5` follows the plain class caps (0 / 2 / 4 / 10), so
  **core gains newest-Opus access** it did not have. That is a small,
  deliberate giveaway at the entry tier, not an oversight.
- `gpt-5.6-terra` is 0 on free — **kept**, for the original reason: free's
  premium taste is a fixed budget, not a per-provider entitlement.

Free's composition shifts slightly (`gemini-3.1-pro-preview` at 10/day is now
its top rung rather than one of two mid rungs) but its worst case is
unchanged at ~¥280/day.

### 13.3a Update, 2026-11 (MIP-859): the Claude rungs and the Gemini default moved again

This section is a dated record of the 2026-07-25 refresh and is left as written. What changed since:

- Claude rungs are now `claude-haiku-5-5` ($0.10/$0.50, tiered to $0.50/$2.50 above 100K prompt tokens), `claude-sonnet-5-5` ($2/$10) and `claude-opus-5-5` ($4/$20). Same cost classes (light / middle / highend), so no cap moved.
- The "$3/$15" middle rung above was never what Anthropic billed: the Sonnet 5 intro price of $2/$10 became permanent. The worst case at the middle cap is therefore lower than §12 and §13 assume, which only widens the margin.
- The Gemini default stays `gemini-3.6-flash`: `gemini-3.8-flash` is priced the same ($1.50/$7.50) but was unreliable on Vertex (504 timeouts) when tried, so it was not adopted (genos-api #487, left as a draft).

Current prices: the model table in [`LLM_SPEND_MAP.md`](./LLM_SPEND_MAP.md) and `genos-api/apis/llm_models.yaml` (the source of truth). Switch procedure: [`MODEL_SWITCHING.md`](./MODEL_SWITCHING.md).

### 13.4 Gemini has no premium rung — on purpose

Google's priciest model here is `gemini-3.1-pro-preview` at $2/$12, which is
**mid-cost**, not premium. It is Gemini's *top* rung in the picker (list
position) while carrying cost class `middle`.

Those two are deliberately different things: **`class` picks a cap and must
track ¥/ask; the user-facing rung is list position.** Classing Gemini's top
model as `highend` for symmetry would meter a $2/$12 model as though it cost
¥60/ask. The same distinction going the other way is what keeps
`gemini-3.6-flash` — the server default — on light caps that equal the
umbrella, instead of being throttled to 12 asks/day on core.

Watch for a genuine Gemini premium model in a future release; until then the
absence is a fact about Google's lineup.

---

**Related:** [`SUBSCRIPTION_TIERS.md`](./SUBSCRIPTION_TIERS.md) ·
[`MODEL_SWITCHING.md`](./MODEL_SWITCHING.md) §B5 (how to swap a model) ·
[`genos-eval-workflow`] · [`gcp-cost-rightsizing`] ·
[`gcp-deploy-cd-gaps`] · `genos-api/apis/llm_models.yaml`
