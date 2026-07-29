# Agent cost optimization — toward $0.02 per ask

**Status: both levers are LIVE in production.** `GEMINI_EXPLICIT_CACHE` on
2026-07-27, `AGENT_TWO_TIER_LOOP` at 06:26 UTC 2026-07-28.
`AGENT_THINKING_BUDGETS` stays off (A/B #1 below). Gemini-only by scope
decision — GPT and Claude are out of scope for this effort.

## Confirmed on production traffic (24h to 06:19 UTC 2026-07-28)

This window is **cache-only** — it ends before the two-tier flip, so
two-tier still has no settled data.

| Effort | n | ¥/req | $/req | loop in/req | cached | thinking/req |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| low | 39 | ¥0.75 | **$0.0050** | 50.5k | **90%** | 0 |
| medium | 33 | ¥5.28 | **$0.0352** | 61.5k | **86%** | 1.3k |

- Medium $0.081 → $0.0352 is **−57% from the cache alone**, against a
  benchmark prediction of roughly half. The mechanism is confirmed
  independently of the cost: cached share went 38% → 86–90%, which case mix
  cannot produce by accident.
- **Against the target: low passes (4× under), medium still fails by 76%.**
  Score this per-effort. A blended `ask` figure (¥202.20 / 72 = $0.0187)
  does clear $0.02, but it averages our own low/medium count split and is
  the same averaging trap that once reported 0.40cr instead of 0.60.
- **Loop input is 61.5k/req vs 70.5k in the baseline — input has not grown**,
  so lever #4 (bounding tool-result size) stays correctly deferred.

**Verifying two-tier needs the model split, not ¥/req.** `loop_rung` works by
discard-and-rerun, so query `AiSpendEvent` for `purpose='loop'` grouped by
`(effort, model)`: **~2.3 flash-lite + ~1.0 flash per medium request** means it
fired as designed (expect ≈¥3.75/req). **~3.3 of each** means the rerun is
double-paying — invisible in a ¥/req number alone.

### ⏸️ Two-tier is still unverified, for want of traffic (checked 2026-07-29)

Twenty-six hours after the flip, **zero agent requests have run**. The last ask
in production was `2026-07-28T06:19:36Z` — seven minutes *before* the flag went
on at 06:26Z. Since then the only paid calls are the judge cron and a handful
of embeddings (8 events, ¥3.94 total).

So the flag has never executed a single loop step. This is not a defect and
there is nothing to debug; it is what an internal-only product with no users
looks like from the ledger.

**The practical consequence: the remaining cost levers cannot be evaluated.**
An A/B needs traffic, and the benchmark is synthetic by construction. Until
somebody is actually asking the agent questions, further optimisation here is
tuning against a simulation — which is the argument for stopping, not for
another lever. Measured spend is ~¥213/day against a fixed infra floor recorded
at ~¥1,600/day (`LLM_SPEND_MAP.md`), so this workstream is already optimising
the minority of the bill.

⚠️ A flag flip redeploys the service and has no retroactive effect. Before
concluding a flag is not firing, get the deploy time — see
[`AI_CREDIT_MODEL_AS_BUILT.md`](./ai_usage_metering/AI_CREDIT_MODEL_AS_BUILT.md) §11.

## Results (flag-on benchmark, 2026-07-27, same 9-cell matrix as the baseline)

| Effort | Before | After (`GEMINI_EXPLICIT_CACHE` + `AGENT_TWO_TIER_LOOP`) | |
| --- | --- | --- | --- |
| low | $0.008 | **$0.002** | 10× under target |
| medium | $0.081 | **$0.025** | 3.2× cut; ~25% over the ideal $0.02 |
| high | $0.058 | $0.028 | halved by the cache alone (no two-tier at high) |

Blended benchmark mean: 0.49cr → **0.18cr** per request. Verified
mechanically, not just by totals: cached share of loop input went **38% →
73%**, cache-create rows landed in the ledger (`cache_write_tokens`), and the
two-tier split ran 120 planning calls on flash-lite vs 43 synthesis calls.
Medium's remaining gap to $0.02 has two known levers left: the ~512 thinking
budget retest (A/B #3, below) and result-size bounds if real traffic shows
input growth the benchmark cases don't.

The target, set from what Slack/Notion/Asana-class agent products aim for:
**average cost per user request < $0.02 at low effort, ideally medium too**,
with agent answer quality held (the 155-case eval suite + LLM judge is the
arbiter, per-lever A/B before any flip). Speed is a co-goal, and every lever
here happens to cut latency too.

## Where we started (measured, not estimated)

`ai_credit_benchmark` matrix + `ai_cost_report --by-effort` (api #190/#191),
2026-07-26, local run at full prod parity (effort levels on, subprocess pins
active, rolling summary on):

| Effort | Mean $/request | vs $0.02 target |
| --- | --- | --- |
| low (flash-lite) | **$0.008** | ✅ 2.5× under |
| medium (3.6-flash) | **$0.081** | ❌ 4× over — the work is here |
| high (3.1-pro-preview) | **$0.058** | (cheaper than medium — fewer steps) |

### The anatomy of one medium ask ($0.081)

| Purpose | Model | calls/req | $/req | share |
| --- | --- | --- | --- | --- |
| loop | gemini-3.6-flash | 3.7 | $0.0810 | **99.6%** |
| rewrite | flash-lite (pinned) | 1.3 | $0.0002 | 0.2% |
| rerank | flash-lite (pinned) | 1.3 | $0.0001 | 0.2% |
| embed_query | gemini-embedding-001 | 3.7 | ~$0 | 0.0% |

Loop input: ~70.5K tokens/request, only **38% served from cache**; output 234
tok + **1,323 thinking tokens** (billed at the output rate).

Decomposed, medium's $0.081 is: **~81% uncached input, ~5% cached input,
~14% output+thinking** (thinking is ~85% of that slice).

### The finding that reordered the plan: implicit caching is unreliable

Per-call ledger reads on the same requests:

```
req A: call1 0% · call2 0%                      (two full-price prefix re-reads)
req B: call1 0% · call2 0% · call3 0% · call4 78% · call5 86% · call6 69%
req C: call1 83% · call2 0% · call3 78%          (hit, miss, hit — no pattern)
```

A loop call on a cache **miss** costs ~$0.028; a **hit** ~$0.010. The prefix
(system prompt ~4.8K + 57 tool declarations ~9–13K tokens) is byte-identical
across calls *and* requests — every one of those misses re-bought identical
bytes at full rate. If the prefix hit reliably, medium lands at roughly
**$0.040 before any other lever**.

## Levers, ranked by the data

| # | Lever | Expected at medium | Status |
| --- | --- | --- | --- |
| 1 | **Explicit `CachedContent`** for the static prefix (guaranteed hits instead of best-effort implicit) | ~−50% | design done, SDK surface verified (`google-genai` 2.3.0) |
| 2 | **Two-tier loop** — tool-selection steps on flash-lite ($0.006/call even on a miss), synthesis on the effort's rung | large; compounds with #1 | pending, eval-gated (the B3 planning-split infra exists, off) |
| 3 | **Thinking budgets** (api #192): `efforts.*.thinking_budget`, Gemini `ThinkingConfig`, flag `AGENT_THINKING_BUDGETS` | ~−12% + a measured **−45% mean latency** | shipped dark; **budget 0 rejected by A/B — see below**; a middle budget re-tests after the two-tier A/B |
| 4 | Bound tool-result size at source (append-only, so cache-safe) | growth was mild in benchmark cases; confirm on real traffic first | deferred pending prod data |

### A/B #1 — medium `thinking_budget: 0` vs default (2026-07-27, 74×2 runs + judge)

| Signal | A (default thinking) | B (budget 0) |
| --- | --- | --- |
| Pass count | 72/74 | 72/74 |
| Mean latency | 13,866 ms | **7,587 ms (−45%)** |
| judge faithfulness / citation / completeness | 0.98 / 0.98 / 0.99 | 0.99 / 0.99 / 0.99 |
| tool_recall / tool_excl_ok | 1.000 / 1.000 | 1.000 / 1.000 |
| **abstention_correct (n=4)** | **1.000** | **0.500** |

Verdict: **rejected at 0**, despite the latency win. With thinking fully off
the model gets worse at *knowing when not to answer* — abstention halved and
`no_result_quantum_computing` flipped PASS→FAIL. That failure class is
user-visible and exactly what the quality mandate protects. Next test is a
**middle budget (~512)** — the per-call anatomy shows thinking concentrates
in a few 600–1,500-token synthesis-adjacent calls, which a cap would clip
without removing deliberation — and it runs **after** the two-tier A/B,
because two-tier moves medium's planning steps to flash-lite (which doesn't
think) and changes where thinking matters at all.

### A/B #2 — medium two-tier loop on vs off (2026-07-27, 74×2 runs + judge)

| Signal | A (single-model) | B (two-tier) |
| --- | --- | --- |
| Pass count | 73/74 | 72/74 |
| Mean latency | 13,953 ms | **11,059 ms (−21%)** |
| judge faithfulness / citation / completeness | 1.00 / 1.00 / 1.00 | 1.00 / 0.99 / 1.00 |
| tool_recall / tool_excl_ok | 1.000 / 1.000 | 1.000 / 1.000 |
| abstention_correct (n=4) | 0.500 | 0.750 |

Verdict: **accepted.** The one flipped case
(`acl_unauthorized_fetch_pm_chat`) re-ran PASS in both arms — its own YAML
comment records it as a chronic nightly false-FAIL — and the refusal
behavior it protects held in both arms. Note the A-arm abstention reading
(0.500 here vs 1.000 in A/B #1's A arm): n=4 makes that metric swing two
cases per run, which is worth remembering when reading A/B #1's rejection —
the no-result case flip and the principle carried that verdict, not the
abstention number alone.

**Dropped, with the number that killed it:** retrieval de-dup
(memoize rewrite / skip rerank). Once the effort-level subprocess pins landed,
rewrite + rerank + embeds total **0.4%** of request cost. There is nothing
there.

**Not being done, still:** re-enabling tool subsetting (regressed
`fetch_pm_chat`; varying declarations breaks the cacheable prefix — now a
*stronger* reason, since lever #1 makes the prefix the asset);
hand-trimming tool descriptions; downgrading any effort's synthesis rung.

## Cost-meter changes this work added

- `AiSpendEvent.purpose` now covers every call type: `web_search`,
  `embed_query`, Cohere `rerank` (api #190).
- `ai_cost_report --by-effort` — purpose × effort anatomy with per-request
  means, cached-input share and thought tokens/request (api #190).
- Eval/benchmark spend rows carry `effort` (api #191), so the anatomy can
  read benchmark runs, not just prod traffic.

## Verification per lever

Ship dark behind a flag → `agent_eval_compare --judge --provider gemini
--effort medium --b-overrides '{"<FLAG>": true}'` (the `--provider/--effort`
binding is api #192 — without it no effort profile activates on the eval path
and the A/B compares baseline to itself) → trajectory diff → flip on Railway
one lever at a time → watch `ai_cost_report --by-effort` between flips.

CI note: the `agent-evals` / `agent-trajectory-diff` workflow runs are
cancelled on these PRs by hand — every lever merges dark (byte-identical
flag-off), and the local A/B above is the actual quality gate.
