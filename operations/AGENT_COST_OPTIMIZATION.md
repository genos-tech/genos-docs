# Agent cost optimization — toward $0.02 per ask

**Status: levers built, measured, and A/B-cleared (2026-07-27); awaiting the
production flag flips. Gemini-only by scope decision — GPT and Claude are out
of scope for this effort.**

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
