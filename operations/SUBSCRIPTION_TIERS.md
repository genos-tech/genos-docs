# Subscription tiers — model, limits, and operations

Canonical reference for the Genos subscription-tier system: what each
tier limits, how limits are enforced, how team plans work, and the
ops runbook. Supersedes the tier sections of
[`14_agent_phase13_14_implementation.md`](../mvp_roadmap/14_agent_phase13_14_implementation.md)
(the `UserFeatureAccess` grant model described there is deprecated and
unread).

Implemented across genos-api PRs #88–#93, genos-frontend PRs
#150–#153 (2026-07-17); the `core` tier + repricing + GPT provider
landed 2026-07-25. **2026-07-31 — the UX tier model shipped**
(genos-api #228–#234 + the flip, genos-frontend #339/#340; design:
[`UX_TIER_MODEL_PLAN.md`](./UX_TIER_MODEL_PLAN.md)): tiers now sell
**experience** — what Genos does, how deeply it thinks, what it
remembers, what it can see, and whether it comes to you. Volume caps
did not disappear, but they stopped being the product: they are the
fair-use backstop (§1.2), sized to stop abuse, not to shape purchase
decisions. Application features outside the agent remain unlimited on
every tier; the *agent's capability ladder* is deliberately tiered.

---

## 1. The tiers

Five tiers: `free` / `core` / `pro` / `max` / `enterprise`. Enterprise is
contact-sales only (never sold self-serve); **Core / Pro / Max are the three
self-serve plans** — and, via team plans (§3), also the small-team plans.

`core` was added 2026-07-25 alongside a repricing: Pro moved ¥1,200 → ¥2,500
and Max ¥2,500 → ¥4,900, with Core taking the old ¥1,200 entry price. Existing
subscribers are **grandfathered** — see §8.2.

### 1.1 The experience ladder (what the tiers SELL)

Enforced through `TIER_QUOTAS` capability keys (fail-open accessors in
`origin/search_engine/quota.py`; the agent gates work by **not
declaring tools to the model** — never a padlock in the conversation,
per the conversational-only standing rule):

| Row | free | core | pro | max | enterprise |
|---|---|---|---|---|---|
| **What Genos does** (`agent_tool_level`) | `read` — answers; drafts writes for pasting | `act` — single writes, with approval | `organize` — composite writes (a milestone + task tree in ONE approval) | `organize` | `organize` |
| **How deeply it thinks** (`max_effort` + `auto_effort`) | `low` (= the default depth — no felt change at the flip) | `medium` | `high` + adaptive | `high` + adaptive | `high` + adaptive |
| **What it draws on** (`agent_memory`) † | `none` — this conversation | `own` — + your past conversations | `team` — + collected team answers | `team` | `team` |
| **Genos history** (`agent_history_retention_days`) | 30 d | 180 d | 365 d | ∞ | ∞ |
| **What it can see** (`integrations`) | workspace only | + web, + Google Calendar | + GitHub | + GitHub | + GitHub (custom later) |
| **Hand it to an AI agent** (`mcp_enabled`) | — (the first-month Core trial, §3.1, includes it) | MCP, 3 keys and apps | MCP, 10 keys and apps | MCP, 25 keys and apps | MCP, unlimited |
| **Start a huddle** (`huddle_start_enabled`; joining one is on every plan) | — | ✓ | ✓ | ✓ | ✓ |
| **Scheduled reports** (`schedules_enabled`, `schedules_max`) | — | ✓, up to 5 | ✓, up to 20 | ✓, up to 20 | ✓, up to 20 |
| **Webhook endpoints per team** (`webhooks_max`) | 0 | 3 | 10 | 25 | unlimited |
| **Huddles a person starts** (`huddle_minutes_month`), minutes a month | 0: joins, starts none | 800 | 1,500 | 3,000 | 3,000 (a contract can raise it) |

The MCP row's key and app counts are among the MCP limits in §1.2 (**live in `TIER_QUOTAS` since MIP-1614; binding when `MCP_TIER_LIMITS_MODE=enforce`**); the
scheduled-report and webhook counts are live (MIP-1960).

#### Huddles: who can start one, 2026-12-27

Decided by Ken. **Starting** a huddle takes Core or higher; **joining** one is on every plan. The plan of
the person who starts decides (their own plan, a paid plan of a team they are in, or the first-month Core
trial). Going into a chat's call while nobody is in it is starting. If a break takes everybody out, a
paid plan has to be first back in; the web app keeps trying, so the others follow by themselves. The
check is `huddles.join` (before anything is written, again under the huddle's lock, and before a retry
makes a new huddle); the refusal uses the code `huddle_minutes_used` with `monthlyMinutes: 0` and
`needsPlan`, which the apps read as "not in the plan". The monthly minute limits are checked first and
are unchanged by this rule.

#### The adopted v2 ladder (MCP-first), 2026-11-22

Decided by Ken on 2026-11-22 (note "Decision: tier plan v2 (MCP-first) adopted with every
recommendation" on MIP-1214, which adopts the draft's section 5 as written). Over MCP the model is the
user's own, so the tiers differ by MCP reach and volume, team and admin features, and retention; the
in-app agent and AI credits stay in the tiers as today, and credit packs are the top-up. Prices are
unchanged (¥1,200 / ¥2,500 / ¥4,900; revisit after the trial month ends 2026-12-21 and the 2026-11-28
shadow review). The MCP numbers are live in `TIER_QUOTAS` (MIP-1614, Ken 2026-11-22) and bind when
`MCP_TIER_LIMITS_MODE=enforce` is set on `backend-django` (production was found on `enforce` on 2026-11-24,
recorded on MIP-2266 and not re-read since; changing the switch is a production write that needs Ken's go).

| | Free ¥0 | Core ¥1,200 | Pro ¥2,500 | Max ¥4,900 | Enterprise |
|---|---|---|---|---|---|
| Workspace in the app | yes | yes | yes | yes | yes |
| Creations a month (tasks and notes each) | 50 | 200 | 500 | unlimited | unlimited |
| Connected AI apps over MCP, per person | none (first-month Core trial) | 3, live (MIP-1614) | 10, live (MIP-1614) | 25, live (MIP-1614) | unlimited |
| API keys, per person (new ones) | REST only, uncapped | 3, live (MIP-1614) | 10, live (MIP-1614) | 25, live (MIP-1614) | unlimited |
| MCP calls per minute, per key or app | none | 60, live (MIP-1614) | 120, live (MIP-1614) | 240, live (MIP-1614) | unlimited |
| MCP calls per day, per person | none | 3,000, live (MIP-1614) | 10,000, live (MIP-1614) | 30,000, live (MIP-1614) | unlimited |
| `search_workspace` per day | none | no separate cap (a search spends AI credits) | no separate cap | no separate cap | unlimited |
| Bulk items per call / list page | none | 10 / 50, live (MIP-1614) | 30 / 100, live (MIP-1614) | 30 / 100, live (MIP-1614) | unlimited |
| Chat history (MCP reads follow it) | 180 days | 365 days | unlimited | unlimited | unlimited |
| Upload size per file | 5 MB | 25 MB | 50 MB | 95 MB | 95 MB |
| All uploads together, per person (MIP-4075) | 500 MB | 5 GB | 10 GB | 20 GB | 20 GB |
| Total storage per team | n/a | no cap yet (byte accounting first) | no cap yet | no cap yet | no cap yet |
| **Webhook endpoints per team** (live, MIP-1960) | 0 | 3 | 10 | 25 | unlimited |
| **Scheduled reports per person** (live, MIP-1960) | none | 5 | 20 | 20 | 20 |
| Team members per team | no cap (check first; no seat sale decided) | no cap | no cap | no cap | no cap |
| In-app agent: depth, tools, credits | as today (5 credits a month) | as today (30) | as today (70) | as today (150) | unlimited |
| Support | community | email | priority email | priority email | by contract |
| SSO, SCIM, audit export | no | no | no | no | with the first Enterprise contract |

**Webhook endpoints per team** (`webhooks_max`). New endpoints over the cap are refused (HTTP 429,
`code: plan_limit`, with `used` and `limit`) with a sentence naming the cap; endpoints that already exist
are kept and keep delivering, also after a downgrade (deleting one frees a slot; auto-disabled endpoints
count). The team's OWN plan (`TeamMaster.plan`) decides, not the creator's effective tier: an endpoint
belongs to the team and outlives whoever made it. So a first-month Core trial, or a personal payer on a
Free team, gets 0 on that team (open question for Ken, in the PR). Free is 0. There is no MCP tool that
creates webhooks, so the REST create is the one place that enforces.

**Scheduled reports per person** (`schedules_max`). Replaces the one constant `MAX_SCHEDULES_PER_MEMBER = 20`
with the per-tier value. A new schedule over the cap is refused (HTTP 429, `code: plan_limit`) with a sentence naming the cap; schedules
above a lowered cap are kept and keep running, and can be deleted or turned off. Free has none
(`schedules_enabled`, MIP-1213).

**Reports with AI sentences are charged to AI credits.** A scheduled report whose job uses AI (today:
"What to do today") makes one model call for the report's sentences. Each run that makes the call posts
ONE charge to the credit ledger (surface `schedule`, exactly once per request), like the other AI
surfaces. When the member has no credits left the report still runs, without the AI sentences, and the
report says so. A report whose AI part is off, or that has nothing to explain, costs nothing.

**Huddles** (`huddle_minutes_month`, MIP-4071 and MIP-4074, decided by Ken on 2026-12-27). Starting a
huddle takes Core or higher; joining one is on every plan. The number is minutes in a calendar month
(UTC), for the huddles that person STARTS, in all their teams together: everybody's time in the call
counts for the starter (four people for ten minutes is 40). 0 means the plan starts none, so the one
number is also the switch. It replaces the per-team limits (`HUDDLES_TEAM_MONTHLY_MINUTES` and
`HUDDLES_TEAM_MONTHLY_MINUTES_BY_PLAN`), which the code does not read any more.

- **Whose plan:** the starter's effective tier (§3): their own plan, a paying team of theirs, or the
  first-month Core trial. So each member of a paying team has the team plan's minutes of their own.
- **Who the starter is:** whoever comes in first after asking to join an empty call, not who asked first.
  When everybody drops out, somebody on Core or higher has to be first back. If they were in it and are
  back within 60 seconds, it is still the call of the same starter, unless that starter has no minutes
  left: then it is theirs.
- **Used up:** nobody new gets into the calls that person started, and they start no new one (403
  `huddle_total_minutes_used`, with `minutesOf`: `you` or `starter`). Running calls of theirs, and only
  theirs, end at `HUDDLES_END_CALLS_AT_PERCENT` (default 110). They can still join what others start.
- **A plan that ends during a call** leaves 0 minutes: the call ends within minutes.
- **Calls without a starter** (from before this, or whose starter deleted the account) count only for
  the total.
- **The last limit** is `HUDDLES_TOTAL_MONTHLY_MINUTES`, for all of Genos.

The effort ceiling **clamps, never 403s** (a saved preference outlives
a downgrade); agent-history windows **hide, never delete** (§5's rule,
applied to agent sessions; erasing is the owner's own action since
MIP-891, see [`GENOS_MEMORY.md`](../spotlight/GENOS_MEMORY.md) §4);
safety surfaces (approval previews, citations, undo) are identical on
every tier by rule.

† **Row label reworded 2026-08-13** (frontend #466, JA 「何を参照するか」).
The row shipped as *"What it remembers"*, which implied a memory store
the user could inspect or curate. `agent_memory` is not a store: it is
a **read gate**, and every plan writes the same conversation data.
(MIP-891 later added a page where people see what is shared and erase
conversations; it does not change the entitlement.) Be precise about what the row buys, because it is a billing claim.
It changes two things, at two seams:

- **`none` → `own` changes the agent's answers.**
  `memory_disabled_tools()` (`agent/tool_tiers.py`) undeclares
  `search_past_conversations` at `none`, so from `own` up the model can
  recall the user's earlier conversations and ground a reply in them.
  An earlier version of this footnote said the setting widened only
  Spotlight search results and not the agent's answers. That was wrong
  for this step.
- **`own` → `team` changes only Spotlight typeahead**: "Previous
  answer" cards. The agent's own grounding pins both memory lanes out
  for *every* tier (`origin/search_engine/agent/tools/search_kb.py` —
  "grounding guard, tier-independent"), and the one non-test caller of
  `memory_exclude_lanes()` is the `/search/` typeahead entry point in
  `origin/search_engine/views.py`.

Pinned by `origin/tests/test_memory_lanes.py`. What the lanes hold, who
can erase them and how team sharing is switched off:
[`GENOS_MEMORY.md`](../spotlight/GENOS_MEMORY.md). Background:
[`GENOS_CAPABILITY_ROADMAP.md`](../spotlight/GENOS_CAPABILITY_ROADMAP.md) §3.5.

### 1.2 Fair use (the footer — no longer the product)

**2026-07-31 — fair-use flip** (with the UX tier model): task/note
caps became one figure applied to each counter **separately**; core
message retention 365 d (was ∞); AI credit entitlements cut to
5/30/70/150 (`apis/credit_policy.yaml` — the cut lands lazily, next
period or first balance read, no clawback). Earlier 2026-07-26
revision history: free retention loosened 90 → 180, free upload
tightened 10 → 5 MB.

⚠️ **These numbers are asserted by tests** — `test_quota_monthly`
(incl. the capability ladder above), `test_creation_caps`,
`test_message_retention`, `test_upload_size_tiers`,
`test_agent_features_endpoint`, `test_stripe_billing`,
`test_credit_benchmark`, `test_tier_plan_v2_caps` (webhook and schedule counts), `test_huddle_start_plan` (huddle minutes), and, for the MCP volume numbers below (proposed,
dark), `test_mcp_tier_limits` and `test_mcp_key_connection_caps`. Changing one means changing the doc AND the
tests, on purpose.

| Dimension | free | core | pro | max | enterprise | Cost driver |
|---|---|---|---|---|---|---|
| **price / user / month** | ¥0 | **¥1,200** | **¥2,500** | **¥4,900** | contact sales | — |
| AI credits / month | 5 | 30 | 70 | 150 | ∞ | the customer's real AI limit (`credit_policy.yaml`) |
| `llm_ask_daily` | 20 | 100 | 250 | 500 | ∞ | anti-abuse only under credits (Free breaker reads it) |
| `web_search_daily` | 10 | 25 | 60 | 150 | ∞ | Tavily metered per call; skipped when credits rule |
| `model_daily` — **highend** (opus-5 / gpt-sol), *each* | 0 (blocked) | 0 (blocked) | 4 | 10 | ∞ | ≈¥60–70/ask; also gated by `max_effort` |
| `model_daily` — **middle** (gemini-pro / sonnet-5 / gpt-terra), *each* | 10 / 10 / 0 | 12 | 25 | 50 | ∞ | ≈¥10–18/ask |
| `model_daily` — **light** (flash-lite / 3.6-flash / haiku / gpt-luna), *each* | 20 | 100 | 250 | 500 | ∞ | ≈¥1–2/ask — cheap enough to be the headline |
| `task_create_monthly` | 50 | 200 | 500 | ∞ | ∞ | embeddings + OpenSearch rows + Postgres per task |
| `note_create_monthly` | 50 | 200 | 500 | ∞ | ∞ | notes are bigger docs → more chunks/embeddings + Yjs storage |
| `message_retention_days` | 180 | 365 | ∞ | ∞ | ∞ | Slack-style upgrade lever; also bounds RAG search surface |
| `upload_max_mb` | 5 | 25 | 50 | 95 | 95 | per-file media storage |
| `upload_total_mb` | 500 | 5,120 | 10,240 | 20,480 | 20,480 | all of one person's uploads together (MIP-4075; see section 4, "File storage per person") |
| `huddle_minutes_month` | 0 | 800 | 1,500 | 3,000 | 3,000 | the media server's minutes and data |

**MCP volume limits (LIVE values: MIP-1367 phase 3, switched on by MIP-1614).** Volume and reach only; which tools a plan gets is MIP-1825 and is not in this table. The live values in `TIER_QUOTAS` equal the numbers below (pinned in `MCP_TIER_LIMITS_PROPOSED`, `genos-api/origin/services/mcp_tier_limits.py`, and a test compares the two); `MCP_TIER_LIMITS_MODE` (off / shadow / enforce) decides whether they bind: `enforce` applies them. Every call weighs 1 and there is no separate search cap (MIP-1214 decisions, 2026-11-22). Ken may tune the numbers after asking pilot users. Free has no MCP and its REST keys are not capped by these. Details and the flip order: [`MCP_SERVER.md`](./MCP_SERVER.md) §6, "Limits by plan".

| Limit | Core | Pro | Max | Enterprise |
| --- | --- | --- | --- | --- |
| MCP calls per minute, per key or connected app | 60 | 120 | 240 | unlimited |
| MCP calls per day, per person across all keys and apps | 3,000 | 10,000 | 30,000 | unlimited |
| API keys per person (new ones only) | 3 | 10 | 25 | unlimited |
| Connected AI apps per person (new ones only) | 3 | 10 | 25 | unlimited |
| `update_tasks_bulk` items per call | 10 | 30 | 30 | unlimited |
| `create_task_plan` tasks per call | 10 | 20 | 20 | unlimited |
| Largest list page a caller may ask for | 50 | 100 | 100 | unlimited |
| Chat history MCP reads can reach | follows plan | follows plan | follows plan | unlimited |

`model_daily` is **not written by hand** — it is derived per cost class from
[`genos-api/apis/llm_models.yaml`](../../genos-api/apis/llm_models.yaml), the
single file that also defines the model picker. A model absent from
`model_daily` counts as *unlimited*, so hand-maintaining both lists meant one
forgotten tier silently uncapped a premium model. Swapping a model is now a
one-file edit — see [`MODEL_SWITCHING.md`](./MODEL_SWITCHING.md) §B5.

> `class` in that file is a **cost bucket** (¥/ask), which is not always the
> rung users see. Gemini's top rung, `gemini-3.1-pro-preview` at $2/$12, is
> cost class `middle` — Google ships nothing in the premium band.

The LLM dimensions (`llm_ask_daily` + `model_daily`) are set by the
value-based model in
[`LLM_TIER_COST_OPTIMIZATION.md`](./LLM_TIER_COST_OPTIMIZATION.md) §12 (model
lineup refreshed in §13), not
the "~2–3× price" rule below. That doc carries the derivation, the
worst-case-at-cap arithmetic, and the break-even.

> ⚠️ **`model_daily` caps are PER MODEL, and a model missing from a tier's
> dict means UNLIMITED for that tier — not zero.** Both matter more now that
> there are three providers: the per-model mid caps *shrank* (20 → 12 at the
> entry tier) precisely because the number of mid rungs went 2 → 3, so the
> class budget stayed put while the blast radius didn't triple. Any new
> catalog rung must be added to **every** tier; `test_every_catalog_model_is_capped_in_every_paid_tier`
> in `test_quota_monthly.py` fails the build if you forget.

All dimensions are **live** (the dark-ship phase ended with the enable
flip, api #94). `None` / missing key always means "unlimited" at every
enforcement site.

**How the paid-tier LLM numbers are set:** superseded by
[`LLM_TIER_COST_OPTIMIZATION.md`](./LLM_TIER_COST_OPTIMIZATION.md) — the
"~2–3× price" loss-tolerance rule below no longer applies to the
`model_daily` LLM dimensions (`llm_ask_daily` + the per-model caps).
Genos is pre-revenue-scale; that doc sets core/pro/max LLM limits by a
value-based X (cost floor) / Y (value fence) / Z (market anchor) model
instead, with a deliberately bounded — not eliminated — worst-case
subsidy. The original 2026-07-17 rule, kept below for history, still
applies as-is to `web_search_daily` and the task/note/upload caps.

worst-case monthly COGS with every cap burned every day must stay
within ~2–3× the plan price. `llm_ask_daily` is the generous headline
number — it's real cost only for flash-class asks; the expensive
models are bounded by their own `model_daily` caps, which is where the
economics actually live. Web search has linear per-call cost and no
caching, hence the tighter caps. Task/note/upload caps are anti-abuse,
not economics — their marginal cost is negligible.

Thread/note AI summaries are charged against `llm_ask_daily` on
regeneration (cache hits are free) — no separate dimension.

Self-serve pricing (live in Stripe): free ¥0 · **core ¥1,200 · pro
¥2,500 · max ¥4,900** per user/month · enterprise contact-sales.
Grandfathered subscribers keep their original price and plan (§8.2).

## 2. Configuration

Everything lives in one table: `SEARCH_ENGINE["TIER_QUOTAS"]` in
`genos-api/apis/settings.py`. Per-environment override without a code
change:

```bash
# Full-replace JSON override (ops tuning, or rigging tiny limits for
# manual verification). Same shape as the settings.py default.
TIER_QUOTAS_JSON='{"free": {"llm_ask_daily": 2, "task_create_monthly": 3, ...}, ...}'
```

Invalid JSON fails loud at boot (better than silently running with
default limits).

## 3. Tier resolution — personal tiers and team plans

- `CustomUser.tier` — the user's PERSONAL tier (default `free`).
- `TeamMaster.plan` — a TEAM's plan ("one member pays, every member
  benefits" — the Slack model; Core/Pro/Max ARE the small-team plans).
- **Effective tier** = `max(personal tier, plan of every active team
  membership, Core while a first-month trial runs (§3.1))`, rank
  `free < core < pro < max < enterprise`. Resolved by
  `origin.search_engine.quota.get_effective_tier`, cached 60 s per
  user in Redis (the CLI mutations below evict the cache so changes
  land immediately; organic changes propagate within a minute).
- Members inherit on join and lose it on leave automatically — there
  is no seat assignment. Multi-team users get their best plan. Solo
  users can hold a personal tier without any team.

### 3.1 The first month of Core, free (temporary offer, MIP-1737)

**Status: built, OFF by default, nothing switched on.** Every person gets
the first 30 days on Core. It grants Core's **existing** values and changes
no number in §1: the Free plan, the limits tables and which tools a plan
gets are untouched. No card, no Stripe object, no charge, ever.

- **Mechanism: an overlay, not a tier write.** A `CoreTrial` row (one per
  person: `user`, `started_at`, `ends_at`, the notice stamps) is read by
  `quota.resolve_effective_tier` as one more candidate for the best of the
  three above. `CustomUser.tier` and `tier_set_by` are never written, so the
  two-writer invariant of §8.3 holds, Stripe cannot erase a trial early (a
  webhook "free" lands on a tier that was already free), a payer is never
  lowered (the best candidate wins), and the end is a clock comparison: day 30
  needs no job. An operator-set tier with an end date was rejected: it would be
  a third tier writer, needs a job to write the tier back, and a person pinned
  at Core would not be offered Checkout (it is offered to
  `personal_tier == "free"`, which a trial never changes).
- **Who and when.** A NEW account: when its address is proven (at once for
  Google / GitHub sign-in; when the verification link is used for an email
  signup; at an invited signup). EXISTING accounts: once, 30 days from the
  moment the operator runs `manage.py first_month_trial grant-existing --apply
  --yes` after switching the offer on (never back-dated). Always skipped:
  an account whose effective plan is already Core or above (their one trial
  is not burned unseen), demo / system / inactive accounts, an account whose
  sign-in provider gave no address (nothing to tell two such people apart
  by), anyone who has had one (while their account exists).
- **One per person, while the account exists.** The row is one per account
  (`user` is unique), and the account system already keeps the address unique
  across live accounts, so nothing about the address is stored on the trial
  row. Deleting an account deletes its trial row and no copy of the address or
  its hash is kept (MIP-1779: do not keep personal data that is not
  necessary). The price: a person who deletes the account and signs up again
  may have a new first month. `+tag` and dots are not folded: the account
  system treats them as different addresses.
- **The switch.** Environment variable `FIRST_MONTH_CORE_TRIAL` (`true` / `1` /
  `yes` / `on`; default off), read at call time like `MCP_TIER_LIMITS_MODE`.
  A Railway variable change restarts the service; no code deploy and no
  `apis/settings.py` edit. Off means no NEW trial anywhere; running trials keep
  their 30 days. Ending the offer is turning it off.
- **Day 30.** The plan reads as before (Free for someone who never paid). Data
  is kept: message and agent-history windows hide and never delete (§5),
  scheduled reports pause with reason `plan` and are kept, and a connected AI
  app or an API key is refused by the MCP plan gate at every call and works
  again when the plan does (the connection is listed with `paused: true`). The
  public REST API is on every plan and is not affected.
- **What a user sees.** `/agent/features/` carries `trial_ends_at` (ISO, only
  while the trial is what grants the plan); Settings → Plan & Usage and the
  plans page show "your free month of Core ends on <date>".
- **Credits and cost.** The trial rides the ordinary credit engine: Core's 30
  credits per UTC month. A 30-day trial touches two UTC months (three in the
  rare February case), so up to 2 x 30 = 60 credits are grantable, about
  US$6 at `credit_usd` 0.10, plus one request's overshoot; the monthly
  ceiling for Core ($4, `AI_CEILING_PAUSE` on in production) stops new asks
  per month. MCP `search_workspace` (a query rewrite plus an embedding) is not
  a billable surface; the MCP volume limits (3,000 calls a day for Core, MIP-1614) bound it
  once `MCP_TIER_LIMITS_MODE=enforce` is set.
- **Not built yet.** The notices 5 days and 1 day before the end (MIP-1764).

```bash
python manage.py first_month_trial status
python manage.py first_month_trial grant-existing            # dry run
python manage.py first_month_trial grant-existing --apply --yes
```

## 4. Enforcement map

Behaviour on an infra error is set per check; open items are tracked in Genos.

| Dimension | Where enforced | Failure surface |
|---|---|---|
| Agency ladder + memory tool + integrations | `agent/tool_tiers.disabled_tools_for_user` → the `disabled_tools` union in `AgentAskView` **and** the `/decide/` resume leg (incl. a veto on the pending call itself) | none — the tool is simply not declared; at `read` level a system-prompt branch drafts the content for pasting |
| Effort ceiling (`max_effort`) | `resolve_user_effort(..., max_effort=)` — **clamps, never 403s**; `/agent/models/` marks locked rungs | none — the request runs at the ceiling |
| Memory lanes | `search.py::_build_filter(exclude_lanes=)` — unconditional, set per entry point only (never blanket: `search_past_conversations` opts into its lane) | lane absent from results |
| Agent history window | sessions list filter + detail 404 + the `conversation`-lane cutoff in `_build_filter` | hidden sessions (404 = not-found, never "locked"). Hides only; the owner's delete is separate and not gated by it ([`GENOS_MEMORY.md`](../spotlight/GENOS_MEMORY.md) §4) |
| Daily AI asks / per-model | `agent_views.AgentAskView` pre-flight | 429 `{error, limit_reached, used, limit, category}` |
| Web searches | `search_web` tool pre-flight (+ a reach-gate `ToolError` defence) | `ToolError` in the transcript |
| Task creations (monthly) | `TaskMasterView.post`, `create_task` tool, `create_task_plan` tool (batch-aware: checks `len(tasks)+1` for a new milestone's backing task up front) | 429 (REST) / `ToolError` (agent) |
| Note creations (monthly) | personal/task/chat note REST creates + `create_note` tool (one shared cap) | 429 / `ToolError` |
| Upload size | every attachment endpoint **and all four avatar endpoints** (api #293) via `views/utils/upload_limits.check_upload_size`; the client guard resolves the same tier value (fe #371) | 413 with the same `limit_reached` payload |
| All uploads of a person | the same endpoints and custom emoji, via `views/utils/upload_limits.check_upload_room`; the number comes from `services/stored_files.py` | 413 `{error, limit_reached, category, used_bytes, limit_bytes}`; 507 `{error, code: "storage_full"}` when the disk itself has no room |
| MCP volume limits (live values, applied in `enforce` mode; see §1.2) | `views/public/mcp/limit_gate.py` (`McpView._dispatch`: per minute, per day, search per day; `_call_tool`: bulk size, page size, chat window), `history_window.py` (`get_chat_thread`), `api_key_views.ApiKeyListCreateView.post` and `mcp_consent_views.McpConsentDecisionView.post` (new keys and connected apps only); accessors in `services/mcp_tier_limits.py` | 429 `{limit_reached, used, limit, category}` (JSON-RPC shaped with `Retry-After` on the MCP route), or an `isError` tool result; a plan that cannot be looked up is Core's row |
| Message retention | `MessagesDeltaView` / `ThreadMessagesDeltaView` (filter + `retention` envelope key), `MessageDetailView` (404), and the RAG retrieval filter (§6) | hidden rows + frontend banner |

> **Upload size is enforced in two places, and only one of them is the
> enforcement.** The server is authoritative; the client guard exists so
> a 60 MB file is refused instantly instead of after a slow multipart
> POST. Until fe #371 that client guard was a flat 5 MB — the *free*
> tier's number — so the browser, not the plan, was the binding
> constraint for every paying user, and a Max subscriber's 100 MB
> entitlement was unreachable. Two rules keep it honest: the client
> resolves the tier from `/agent/features/` rather than a constant, and
> when it *can't* (payload not loaded, fetch failed, `upload_max_mb`
> null) it stays permissive and lets the 413 answer. A client guard that
> is stricter than the server is invisible — nothing errors, the
> entitlement is simply absent.
>
> No plan goes above 95 MB a file: the edge in front of the api refuses a
> request body over 100 MB with its own error page, so the api's absolute
> ceiling (95 MiB, which also caps any tier value) keeps the app's own
> answer in front.
>
> Note the `fallback_bytes` arm of `check_upload_size` (chat's historical
> 25 MiB) is now unreachable: it applies only when the tier supplies no
> cap, and every tier supplies one.

### File storage per person (MIP-4075)

Each file on the media volume has a row in `StoredFile`: who uploaded it and its size. The default
storage writes the row when it saves a file and removes it when it deletes one, so a new upload
endpoint is counted as soon as it goes through the upload gate.

- **Counts:** every upload, in every team: chats, tasks, notes, pasted pictures, custom emoji,
  avatars. **Does not count:** the smaller copies the server makes, a file that is only read (an
  import), and HTML notes, which have their own storage (`html_note_storage_mb`).
- **Existing files are never touched.** Only a new upload over the limit is refused, also after a
  downgrade.
- **Freed at once:** a file removed from a task or a note, a deleted note, a deleted chat message, a
  deleted emoji, a deleted group chat (for everybody who sent files to it), a replaced avatar. **Freed after about 30 days:** the files of a deleted task, when
  the task is purged.
- **Still shown elsewhere** (a picture of a deleted message that a note or another message shows):
  still counts, because it can still be opened.
- **Deleted but still on the disk** (a deleted message's files): out of the person's total at once.
  What a person holds plus what they both uploaded and deleted this way in the last 30 days may be at
  most twice the limit; over that the 413 has `category: "upload_storage_deleted"`.
- **Files from before the ledger** count for nobody until `backfill_stored_files` has run (a dry run
  unless `--apply --yes`; it prints counts only).
- **The disk as a whole** is watched too: [Uploads disk](./ALERTS.md#uploads-disk).

### Counting semantics (monthly caps)

Creations increment `ModelUsageCounter` rows (keys `__task_create__`
/ `__note_create__`, one row per user/day, summed over the UTC
calendar month). **Deleting a resource never refunds quota** — the
cost (embedding calls, index writes) was already paid, and notes
hard-delete so a `COUNT(*)` couldn't even see past creations. The
check→increment pair is not atomic; bounded overcount under
concurrency is accepted (same as the daily quotas). Charges land on
the authenticated creator, AFTER a successful create. The create-form
bootstrap row (`is_init_task`) is a real create and charges a unit.

## 5. Message retention — hide, not delete

Slack's model: messages older than the viewing user's window are
**hidden from reads, never deleted**. Upgrading (or a team buying a
plan) restores full history instantly — no destructive cron exists.
Retention is **per-viewer**: in a shared channel, a free member sees
180 days while a pro member sees everything.

- Delta endpoints filter `ts_sent_at >= cutoff` AFTER the
  reaction-union (a fresh reaction can't resurrect an out-of-window
  message) and stamp an additive envelope key:
  `retention: {days, cutoff, truncated}`.
- Deep links (`MessageDetailView.get`) 404 out-of-window messages —
  same existence-hiding rule as non-membership.
- Frontend (`channelService`): a CHANGE in the reported window
  (upgrade or downgrade) evicts the channel's cache + checkpoints and
  full-resyncs once; a render-time cutoff filter guards IDB-cached
  rows that age past the window between syncs. The chat panes show a
  "messages older than N days are hidden" strip only when
  `truncated` is true.

## 6. Retention in RAG (OpenSearch cost containment)

The creation caps bound indexing volume (fewer docs → fewer embedding
calls → smaller index). The retention window ALSO applies to
retrieval: `search._build_filter` adds a clause hiding chat-family
chunks (`chat`, `thread_summary`) whose `created_at` (= `ts_sent_at`
for chat chunks) is older than the viewer's window — otherwise
Spotlight/agent grounding would surface messages the chat UI hides.
Non-chat entities are untouched.

**Known v1 caveat:** `thread_summary` chunks carry their regeneration
timestamp, so a freshly regenerated summary of old messages can still
surface a coarse digest to a free viewer. Accepted for v1.

## 7. Ops runbook

```bash
# Personal tier (free | core | pro | max | enterprise)
python manage.py feature_access set-tier --email user@example.com --tier core

# Team plan — every active member inherits it as their effective tier
python manage.py feature_access set-team-plan --team-id <uuid> --plan pro

# Verify what a user actually resolves to (as that user):
curl -H "Authorization: Bearer $TOK" $API/api/v2/agent/features/
# → {"tier": "pro", "tier_source": "team", "tier_team": "Acme", ...}
```

Both write commands **pin** what they set (`tier_set_by='operator'`) so
Stripe cannot reset it to free — see §8.3, which is also where the
`--source stripe` escape hatch lives.

> Two different things are called a tier's *source*, so read the noun
> carefully: the `tier_source` key above is `personal` | `team` (which
> **entity** granted the effective tier), while the `tier_set_by`
> **column** is `stripe` | `operator` (who last **wrote** the personal
> tier).

On Railway prefix with `railway run --service backend-django python
backend_django/manage.py …` (see RAILWAY_DEPLOY.md §4.6.5). Locally:
`docker exec genos-api python manage.py …`.

Users see their own plan under **Settings → Plan & Usage** (tier
badge + usage bars; "Pro — via team X" when team-granted). The old
`feature_access grant/revoke/list` subcommands only manage the
deprecated `UserFeatureAccess` rows and are kept for history.

## 8. Stripe billing (self-serve personal subscriptions)

Implemented in genos-api #95 + genos-frontend #154 (2026-07-17).
`CustomUser.tier` stays the single source of truth — the webhook
performs exactly the writes `set-tier` does (tier + effective-tier
cache evict). Team per-seat subscriptions (→ `TeamMaster.plan`) are a
later phase; the resolver already supports them.

### Architecture

- `origin/services/stripe_billing.py` owns all Stripe logic; views
  are thin. Endpoints: `GET /api/v2/billing/config/` (what the Plan &
  Usage tab may offer), `POST /billing/checkout/` (Checkout Session,
  mode=subscription), `POST /billing/portal/` (customer portal), and
  `POST /billing/stripe/webhook/` (signature-verified event sink).
- **Tier changes happen ONLY via verified webhook events** — never on
  the browser's success redirect. Event map:
  `checkout.session.completed` → bind `stripe_customer_id` + set tier
  from session metadata; `customer.subscription.created/updated` →
  `active`/`trialing` = price→tier, terminal statuses = `free`,
  `past_due` keeps the tier (dunning grace);
  `customer.subscription.deleted` → `free` (fires at period end after
  cancel-at-period-end). Everything is idempotent; unknown users /
  unmapped prices / other event types are acked + logged.
- Frontend: free personal tier → checkout buttons; existing personal
  subscription → the portal only (an upgrade is charged the difference now, a
  downgrade takes effect at period end with no credit; no
  duplicate subscriptions). Operator-set paid tiers without a Stripe
  account show neither. Returning from checkout
  (`/?billing=success|cancelled`) pops a one-shot toast.
- **Only a free user may reach Checkout.** A second Checkout Session on
  an existing customer creates a *second* subscription rather than
  changing the first, and `reconcile_from_stripe` takes the **best**
  active tier — so the app would look entirely healthy while the user
  was billed twice. The rule is enforced in one place,
  `genos-frontend/src/features/billing/planCta.ts`, and pinned by test.
- **Portal deep links** (genos-api #153 / genos-frontend #258) are how
  a subscriber changes plan. `POST /billing/portal/` takes an optional
  `flow`, so the plans page can put a real button on every card instead
  of one generic "Manage billing":

  | `flow` | Stripe `flow_data` | lands on | used by |
  | --- | --- | --- | --- |
  | *(omitted)* | — | portal home | banner, invoices/payment method |
  | `update` + `plan` | `subscription_update_confirm` | confirm-this-switch | per-tier upgrade / switch buttons |
  | `switch` | `subscription_update` | Stripe's plan picker | team rows (one row, no target tier to name) |
  | `cancel` | `subscription_cancel` | cancel screen | the Free card, for a subscriber |

  The `update` flow restates `quantity` **explicitly** from the current
  subscription item: it is 1 personally but the *seat count* for a
  team, and omitting it would resize the team as a side effect of a
  plan change. It also always targets the **current** price, never a
  `_LEGACY` one — grandfathered ids resolve inbound only (§8.2), so
  switching plan moves the subscriber onto today's price.

  > ⚠️ `switch` and the portal home **do not** carry that guarantee:
  > they hand the user Stripe's own picker, which offers whatever the
  > dashboard permits. If a retired price is still selectable there,
  > anyone can move onto it and `tier_for_price()` will map it happily —
  > re-grandfathering them at today's click. Archiving retired prices is
  > the fix (§8.2 step 5); it is not something the app can enforce.

  Any flow the portal configuration refuses degrades to the portal home
  with a logged warning rather than erroring at the user — see the
  hard requirement in setup step 5.
- Operator `set-tier` still works but note: a later subscription
  event for that user's Stripe customer will overwrite the personal
  tier. Manage non-Stripe users (enterprise, comps) via tiers/plans
  that have no Stripe subscription attached.

### Test mode vs live mode

Stripe's test and live modes are **separate object worlds**: products,
prices, customers, subscriptions and webhook endpoints created in one
do not exist in the other, and their ids differ. So each environment
needs its own matched set:

| | local dev | Railway prod |
|---|---|---|
| `STRIPE_SECRET_KEY` | `sk_test_…` | `sk_live_…` |
| `STRIPE_PRICE_CORE` / `_PRO` / `_MAX` | test-mode `price_…` | live-mode `price_…` |
| `STRIPE_PRICE_PRO_LEGACY` / `_MAX_LEGACY` | test-mode `price_…` | live-mode `price_…` |
| `STRIPE_WEBHOOK_SECRET` | from `stripe listen` (per session) | the live endpoint's signing secret |
| customer portal | configure with Test mode ON | configure again in live mode |

> **A `sk_live_` key in `docker/.env` charges real cards from
> localhost.** Keep live keys in Railway variables only.

Two id shapes are easy to confuse: `prod_…` is a **product**,
`price_…` is a **price**. The env vars want **price** ids — the code
maps incoming subscription events by price id, so a `prod_…` there
means every webhook logs "unmapped price" and no tier ever changes.

### Setup runbook

1. **Stripe dashboard**: create products "Genos Core", "Genos Pro" and
   "Genos Max" with recurring monthly JPY prices (¥1,200 / ¥2,500 /
   ¥4,900). JPY is **zero-decimal** — ¥1,200 is `unit_amount: 1200`, not
   `120000`. (Optional: enable Stripe Tax — set origin address +
   registrations — before flipping `STRIPE_AUTOMATIC_TAX=true`.) Repeat
   in the other mode; ids differ. **Do not edit an existing price's
   amount** — Stripe prices are immutable; a reprice is always a NEW
   price object, which is exactly why §8.2 exists.

   Product descriptions (shown on the Stripe-hosted checkout and in the
   customer portal). Three distinct adjectives, one per rung, so the
   ladder reads correctly wherever the three appear together:

   | product | description |
   | --- | --- |
   | `genos-core` | Genos Core plan — everyday AI usage limits, unlimited message history, premium AI models included |
   | `genos-pro` | Genos Pro plan — higher AI usage limits, unlimited message history, larger uploads |
   | `genos-max` | Genos Max plan — maximum AI usage limits, unlimited message history, largest uploads |

   Core's third clause is *premium models*, not uploads, because that
   is the honest Free→Core differentiator: free is capped at **0**
   opus-class asks per day, Core gets 2 (§1). Its upload bump
   (10 → 25 MB) is the weaker sell.
2. **Env vars** on the api service — Railway `backend-django` / GCP,
   or `genos-platform/docker/.env` locally:
   `STRIPE_SECRET_KEY`, `STRIPE_PRICE_CORE`, `STRIPE_PRICE_PRO`,
   `STRIPE_PRICE_MAX`, `STRIPE_WEBHOOK_SECRET`, and (after a reprice)
   `STRIPE_PRICE_PRO_LEGACY` / `STRIPE_PRICE_MAX_LEGACY`. Locally these must also be listed in the
   api service's `environment:` block in `docker/docker-compose.yml`
   (there is no `env_file:` — a var not enumerated there never reaches
   the container, and billing silently reports `enabled: false`).
3. **Rebuild the dev image after a dependency change**:
   `cd genos-platform/docker && docker compose build api`. The dev
   image bakes deps at build time, so after `stripe` landed in
   genos-api's `Pipfile.lock` a plain restart leaves the container
   without the package — `billing_enabled()` stays `False` with no
   error. (`pip install` inside a running container does NOT survive
   `compose up`, which recreates it.)
4. **Webhook**: dashboard → Developers → Webhooks → add endpoint
   pointing at the **API host, not the frontend** —
   `https://api.genosai.dev/api/v2/billing/stripe/webhook/`
   (`genosai.dev` is the SPA; it would return HTML and silently drop
   every event — see ENVIRONMENTS.md for the host map). Events:
   `checkout.session.completed`, `customer.subscription.created`,
   `customer.subscription.updated`, `customer.subscription.deleted`.
   Copy the signing secret into `STRIPE_WEBHOOK_SECRET`.
5. **Customer portal**: dashboard → Settings → Billing → Customer
   portal. Configure it in **both** modes — it is a dashboard setting,
   stored per mode, and completely separate from the `STRIPE_PRICE_*`
   env vars (those drive checkout only). Required:
   - **Switch plans** enabled, with **all three current prices** listed
     under Products — Core ¥1,200, Pro ¥2,500, Max ¥4,900. This is what
     the plans page's per-card upgrade/switch buttons drive; a price
     missing here makes its button silently fall back to the portal
     home. **Remove retired prices from this list** — leaving them in
     is how the portal ended up offering Pro and Max at their old
     ¥1,200 amounts (2026-07-25) while checkout charged the new ones.
   - **Cancel subscriptions** enabled. Mode `at_period_end`: the UI
     copy promises access until the end of the current billing period.

   > Editing a price in the dashboard does not touch this list, and
   > nothing in the app can read or repair it. Whenever §8.2 runs, this
   > step runs too — in **both** modes.
6. Verify: `GET /api/v2/billing/config/` returns `enabled: true` with
   both plans; a test-mode checkout upgrades the tier within seconds
   of payment (watch the api logs for `stripe webhook ... tier set`).
   A bare `POST` to the webhook path should answer **400
   invalid_signature** — that means Django is there and verifying; a
   404 means the route isn't deployed.

### Local webhook testing

Stripe cannot reach `localhost`, so the dashboard endpoint is
irrelevant here — use the CLI:

```bash
brew install stripe/stripe-cli/stripe && stripe login
stripe listen --forward-to localhost:8890/api/v2/billing/stripe/webhook/
#   prints "Your webhook signing secret is whsec_…"  ← put THAT in docker/.env
#   (it is regenerated per session; re-copy it if you restart the CLI)
docker compose up -d api        # reload env
stripe trigger checkout.session.completed
```

Real flow: Settings → Plan & Usage → Upgrade to Pro → card
`4242 4242 4242 4242`. Checkout buttons only render for
`personal_tier: "free"` — an account already on a paid tier (e.g. one
set via `set-tier` during testing) sees the portal button or nothing,
which looks like a bug but isn't.

To replay an event that failed while the code was broken:
`stripe events resend <evt_id>` — the payment and subscription already
exist in Stripe, only the tier write was lost.

### 8.1 Cancellation & refund policy (user-facing legal)

The user-facing policy lives at **`https://genosai.dev/legal`** — the
特定商取引法に基づく表記 page (`genos-frontend/src/lp/LegalPage.tsx`,
public route, ja operative text + en summary). Policy in force:

- Cancel anytime (portal); effective **at period end**; paid features
  stay until then; no further charges.
- **No refund for a started month** (policy D9, Ken, 2026-11-21). Cancel
  any time; the plan ends at the end of the paid period.
- **Refunds only for erroneous or duplicate charges**, decided case by case
  by support review (genos.support@genosai.dev) and refunded on that charge.
  This is not a prorated refund: no partial amount is computed for unused days.
- Prices stated on the page (¥1,200 / ¥2,500 / ¥4,900 tax incl., plus
  the grandfathering note) must be kept in sync if Stripe prices ever
  change — the page is static text. See §8.2 step 7.

**There is no immediate-cancel-and-prorated-refund path.** Do not cancel a
subscription immediately in the dashboard to return money for unused days.
An immediate cancel fires `customer.subscription.deleted` and drops the tier
to `free` at once, which contradicts the promise that a paid plan runs to the
end of the paid period. A refund alone never changes the tier; only
subscription events do.

What the code actually does (checked in `origin/services/stripe_billing.py`,
2026-11-21; Stripe itself was not called):

- **Cancel.** The portal cancel link is a deep link with
  `flow_data.type = subscription_cancel` (`_portal_flow_data`). The code
  never sets a cancel mode. Immediate versus at-period-end comes from the
  portal configuration, field `features.subscription_cancel.mode` (dashboard:
  Settings → Billing → Customer portal → Subscriptions → cancellation). The
  code comment says "at period end". **Verified 2026-11-21, live mode, read
  through the Stripe connector (read only): `mode` = `at_period_end`,
  `proration_behavior` = `none`.** That matches D9. **Test mode
  (same account, Test mode on), same day: identical, `at_period_end` and `none`.**
- **Plan switch.** The portal confirm link (`subscription_update_confirm`) sets
  the new price and carries the current quantity. The code passes no proration
  or schedule parameter, so the timing follows the portal configuration, field
  `features.subscription_update`. **Verified 2026-11-21, live mode (read only):
  `proration_behavior` = `always_invoice`, `billing_cycle_anchor` =
  `unchanged`, `default_allowed_updates` = `price`. Switched 2026-11-22 (live,
  by the owner): `schedule_at_period_end.conditions` =
  `[decreasing_item_amount]`.** Result:
  - **Upgrade:** takes effect now and is invoiced at once for the difference
    over the rest of the period (`always_invoice`).
  - **Downgrade:** takes effect **at the end of the billing period, with no
    credit** (decided by the owner on 2026-11-21, policy D9: no refund for a
    started month). Stripe attaches a subscription schedule whose next phase is
    the lower price; nothing is invoiced or credited now. The tier stays on the
    higher plan until renewal, then drops through the ordinary
    `customer.subscription.updated` handler (the tier follows the
    subscription's current price).
  - **Pending change shown.** `subscription_overview` returns `pending_plan` /
    `pending_change_at`, read from the subscription's schedule with one GET (no
    write; a failed read degrades to "nothing pending"), and the app shows
    "Changes to <plan> on <date>" under the renewal line (genos-api #1021,
    genos-frontend #1100).
  - **Upgrade while a downgrade is pending:** the schedule is released so the
    customer does not drop back at renewal after paying for the higher plan
    (genos-api #1024; the team path, genos-api #1038). A cancel while a
    downgrade is pending drops the pending change and sets `cancel_at`.
  - The test-mode setting was verified end to end on test clocks 2026-11-21
    (no invoice, no credit, tier drops at renewal). The in-app copy was
    changed to match (genos-frontend #1115).
- **Team seats.** `sync_team_subscription_quantity` sends
  `proration_behavior="none"` when a seat is removed, so no credit is given for
  the unused part of a started period (policy D9: no refund for a started
  month). Adding a seat prorates (`create_prorations`, the pro-rata charge
  folds into the next invoice) **only for seats above the period's high-water
  mark**. Decided by the owner on 2026-11-21 (no credit) and 2026-11-22 (a seat
  removed and re-added in the same billing period costs nothing extra).
  - *High-water mark.* The highest seat quantity already paid for in the
    current billing period lives in the Stripe subscription metadata
    `genos_seat_hwm = "<current_period_start>:<quantity>"` (no database table,
    survives restarts). A mark whose period start differs from the
    subscription's current one is ignored, so it resets every period.
  - *Raising the quantity.* To a value at or below the mark:
    `proration_behavior="none"`. Above the mark: the quantity is first set to
    the mark with `none`, then to the target with `create_prorations`, so only
    the extra seats are charged.
  - *Failure and concurrency.* The mark is written in the same `modify` call as
    the quantity, so a failed Stripe call leaves it unchanged (the next
    membership change retries). A per-team Postgres advisory lock serializes
    concurrent syncs. If Stripe gives no period start, no mark is kept and a
    re-add prorates as before.

Where the policy is wired into Stripe:

- **Customer portal → terms link**: the portal configuration's
  `business_profile.terms_of_service_url` points at
  `https://genosai.dev/legal`. Test mode is set (confirmed 2026-11-21: same two URLs). **Live mode, checked 2026-11-21:
  already `https://genosai.dev/legal`** (privacy URL `https://genosai.dev/privacy`);
  when the interim terms page (MIP-1843) is live, decide whether it should point
  at `/terms` instead. To change it: dashboard (Test mode OFF) → Settings → Billing →
  Customer portal → Business information, or via API on the default
  `billing_portal.Configuration`.
- **Checkout consent checkbox** (`STRIPE_TOS_CONSENT=true`): adds the
  required "I agree to the terms" checkbox — auditable acceptance per
  subscription. **Prerequisite**: set the account's terms-of-service
  URL in the dashboard (Settings → Business → Public details) first;
  Stripe rejects session creation without it, exactly like
  `AUTOMATIC_TAX`. Local dev also needs the compose passthrough
  (`STRIPE_TOS_CONSENT` in the api `environment:` block).

### 8.2 Repricing & grandfathering (how the price→plan map works)

**Scope of grandfathering — decided 2026-07-31:** grandfathering
covers **price + tier identity only; limits track the tier.** There is
no entitlement-freeze mechanism, and the UX tier model flip applied
tier-wide with no carve-out (accepted deliberately: pre-revenue,
~a-dozen users; announce in release notes). A legacy ¥1,200 Pro
subscriber is a Pro subscriber at ¥1,200 — with Pro's *current*
capabilities and fair-use numbers, whatever those are today.

**Stripe prices are immutable, and Stripe never repoints an existing
subscription at a new price object.** So a reprice is always: create a
new price, sell that one to new customers, and leave every existing
subscription renewing on the id it was bought with.

That is the whole reason `settings.STRIPE` carries two families:

| Env var | Role |
|---|---|
| `STRIPE_PRICE_CORE` / `_PRO` / `_MAX` | **Current** prices. What a new checkout is sold at. `price_for_plan()` reads only these. |
| `STRIPE_PRICE_PRO_LEGACY` / `_MAX_LEGACY` | **Grandfathered** ids (comma-separated). Resolve on incoming webhooks, never offered at checkout. |

`tier_for_price()` is deliberately **many-to-one**: it checks current ids
first, then the legacy lists. Drop the legacy vars and every
grandfathered subscriber's next renewal arrives with an id the webhook
can't map — it logs `unmapped price`, no tier write happens, and the
user silently decays toward `free`. There is no error and no alert; the
first signal is a support ticket.

**The 2026-07-25 reprice specifically.** Pro's old price was ¥1,200 —
numerically identical to what **Core** now costs. The old price id is
still mapped to `pro`, not `core`, on purpose: a grandfathered
subscriber keeps the plan and limits they bought, not the plan that
happens to cost what they pay today. `test_legacy_pro_price_does_not_become_core`
pins that.

**Runbook for the next reprice:**

1. Create the new price in Stripe (both modes). Never edit the old one.
2. Append the OLD id to that plan's `_LEGACY` var (comma-separated —
   it accumulates across reprices; nothing is ever removed while a
   subscription still renews on it).
3. Point the plan's current `STRIPE_PRICE_*` var at the NEW id.
4. Deploy **both env changes together.** Between them, either new
   customers buy at the old price or existing ones stop resolving.
   Check every config surface — Railway `backend-django` variables are
   a separate surface from GCP/Terraform, and whichever one is live
   must carry both the new `PRICE_*` and the `_LEGACY` ids.
5. **Repoint the Customer Portal at the new prices** — Dashboard →
   Settings → Billing → Customer portal → Products. This is a SEPARATE
   Stripe-side configuration that the `STRIPE_PRICE_*` env vars do not
   touch: those control *checkout* only. Miss this step and the app
   sells the new price while the portal keeps offering the old one — a
   subscriber clicking "Manage billing" sees the pre-reprice ladder.
   Symptom to recognise: the portal's plan list shows the OLD amounts
   while `GET /api/v2/billing/plans/` shows the new ones.

   Since genos-frontend #258 this list is load-bearing for the **app's
   own** plan cards, not just the portal: each per-tier switch button
   deep-links into `subscription_update_confirm` for that price, which
   the portal refuses unless the price is listed here. The failure is
   quiet by design (the button falls back to the portal home and logs
   `portal flow 'update' failed`), so it will not show up as an error —
   grep the api logs for that string after any reprice.

   > ⚠️ **Remove the legacy prices from the portal list.** Leaving them
   > selectable lets ANY customer switch onto the retired cheap price —
   > the portal's list is "what you may switch TO", not "what exists".
   > Grandfathered subscribers keep their rate by *not* switching;
   > Stripe still displays their own current price to them even when it
   > isn't in the switchable list.

   **Then archive the old price** (dashboard → the product → the price →
   Archive, i.e. `active: false`). This is the control that actually
   holds: the portal product list is a presentation setting we can't
   read back through the API (`subscription_update.products` comes back
   absent on a dashboard-managed configuration), whereas an archived
   price cannot be used for a NEW subscription at all. **Archiving does
   not affect existing subscriptions** — grandfathered subscribers keep
   renewing on it, which is the whole point, and `tier_for_price()` maps
   it regardless of `active`.

   > As of 2026-07-25 live mode has the retired prices archived; **test
   > mode does not** (both ¥1,200 Pro and ¥2,500 Max are still
   > `active: true`). So a test-mode subscriber opening the portal's own
   > plan picker may be able to select a retired price — the constrained
   > `update` deep link can't, but the `switch` picker inherits whatever
   > the dashboard permits.

   Also check each product's **default price** points at the current
   one. Our code never reads `default_price` (checkout passes an
   explicit price id), so a stale or missing default won't break
   billing — but it misleads every other Stripe surface that does read
   it (payment links, dashboard quick-actions).
6. Verify: `GET /api/v2/billing/plans/` shows the new amount, and
   `stripe events resend <evt_id>` of a grandfathered subscriber's last
   `customer.subscription.updated` still logs `tier set to <plan>`.
7. Update the ¥ figures on the **`/legal` page** (`genos-frontend/src/lp/LegalPage.tsx`,
   ja + en) — it is static text and legally required (特定商取引法).

**What subscribers see.** Nothing changes for them until they act.
Their own current price is what the portal shows them, whatever the
switchable list contains. Switching — from the plans page's per-tier
buttons or from inside the portal — moves them onto a **current** price
at the new rate with proration, and there is no way back to the legacy
price once they leave it. Say so in any upgrade prompt: it is a one-way
door, and the plans page now makes that door a single click.

### 8.3 Tier provenance — why an operator-set tier survives Stripe

**Status: implemented (api #292, 2026-08-03).** This section is kept at
length because the *reasoning* is the part that isn't obvious from the
code, and because the two rejected options are worth not re-litigating.

`reconcile_from_stripe` rewrites `user.tier` from what Stripe says, and
"Stripe says nothing" means `free`. It had exactly one carve-out —
`enterprise`, skipped as operator-managed. A hand-set `core`/`pro`/`max`
had none, so any return from checkout or the portal silently demoted it.

Observed on 2026-08-03: an account set to `max` by hand read `free`
minutes later, with `tier for … : max -> free (reconcile)` in the log.

#### Why this got worse when credit packs shipped

It used to be nearly unreachable. The reconcile bails at **"no billing
account"** when the user has no `stripe_customer_id`, and a comped
account that never bought anything never had one. So comping was safe
by accident.

Credit packs removed that accident. Buying one calls `ensure_customer`,
which **binds a customer id to an account that has no subscription** —
precisely the shape the reconcile then reads as "lapsed, set to free".
Any comped user who buys credits becomes demotable on their next return
from Stripe. That is a new exposure created by a feature that has
nothing to do with tiers, which is what makes it worth writing down
rather than filing.

#### Why it cannot just be "skip the reconcile"

Nothing records *why* a tier holds its value. `user.tier` is a bare
string, so the reconcile cannot distinguish:

- *comped by an operator, no subscription intended* — must be left alone
- *paid once, subscription lapsed or was cancelled* — **must** be reset
  to `free`, and doing so is the entire purpose of the repair path

Both are "tier is pro, Stripe has nothing". Protecting the first without
provenance means never demoting the second, which would leave lapsed
subscribers on a paid tier indefinitely.

#### The options, and why A won

| | What | Cost | Risk |
| --- | --- | --- | --- |
| **A. Tier provenance** ✅ | A `tier_set_by` (`stripe` \| `operator`) column, written by `feature_access set-tier`; the reconcile declines to reset an `operator` tier. | Migration + CLI + a branch in two functions. | Low. An operator who forgets the flag gets the old behaviour. |
| **B. Comp via enterprise only** | Document that comping means `enterprise`, which is already protected. | Nothing. | Enterprise carries *unlimited* credits and every capability — it cannot express "comp them at Pro". |
| **C. Accept it** | Re-run `set-tier` after any billing round-trip. | Nothing. | Silent, and the person who notices is the comped customer losing access. |

**A**, because it generalises the carve-out that already existed for
enterprise rather than inventing a new concept. B and C both stay
available and cost nothing, but B can only comp at the top of the ladder
and C fails quietly at the customer's expense.

#### What was built

Two columns — `CustomUser.tier_set_by` and `TeamMaster.plan_set_by`,
each `stripe` | `operator` — and one rule at the two functions every
tier write in the product already passes through
(`stripe_billing._set_personal_tier` / `_set_team_plan`):

> A **Stripe reset-to-free** against an operator-set tier is declined.
> Every other Stripe write applies **and** returns the account to
> billing management.

`free` is exactly the removal: it is the only tier Stripe ever writes
that isn't a live subscription's plan (`tier_for_price` returns only
`PURCHASABLE_PLANS`).

**The asymmetry is the design, not an oversight.** `tier_set_by` records
who *last wrote* the tier, not what anyone intended by it. Someone
comped at `pro` who later subscribes to `pro` must lose the pin —
otherwise they keep `pro` for free the day they cancel. That release
writes no new tier *value*, which is why the `previous == tier` early
return had to go from both the service and the CLI; the CLI's was also
why re-running `set-tier` on an already-correct tier silently failed to
pin it.

One consequence to state rather than discover: subscribing at a **lower**
tier than the comp lowers the account. An explicit act at checkout wins,
and the operator can re-pin.

Contrast with `enterprise`, which is skipped *entirely* — even by an
upgrade. Two protections of different strength, deliberately: enterprise
is contract-managed and sits above every purchasable plan, so there is
nothing Stripe could say about it worth acting on.

Migration `0182` defaults every existing row to `stripe` (the old
behaviour) and backfills `enterprise` to `operator`. That subset is not
a guess — no configured price maps to enterprise and the checkout arm
refuses any plan outside `PURCHASABLE_PLANS`, so an enterprise row can
only have been set by hand. It also closes a gap that predated the
column: the reconcile always skipped enterprise, but `handle_event`
never did. `core`/`pro`/`max` are deliberately **not** backfilled —
pinning a genuinely lapsed subscriber would freeze them on a paid tier
forever, which is the failure the reconcile exists to prevent.

#### Comping an account

```bash
railway ssh --service backend-django \
  "python manage.py feature_access set-tier --email <email> --tier max"
```

Pins by default; prints `'max' (unchanged) — now operator-set` when the
tier was already right, so you can see the pin landed. `--source stripe`
hands the account back to billing when a comp ends. `set-team-plan`
takes the same flag.

**Comps predating api #292 are still demotable** until re-run once — the
migration could not tell them from lapsed subscribers.

The credits themselves are unaffected either way — the ledger is keyed
on the user, not the tier, and a demotion does not claw back a granted
allowance (§8.6 of `AI_CREDIT_MODEL_AS_BUILT.md`).

## 9. Enabling the limits (the flip)

The four dark dimensions flip from `None` to the §1 targets in a
single settings-only PR (api-7), after the frontend PRs are deployed.
Rollout note: the first message-delta after the flip stamps a
retention window; clients detect the change and evict + resync each
channel's cache once (dropping out-of-window rows).

## 10. v2 backlog

- **Total-storage quota per team.** The one per person is in place (section 4, MIP-4075).
- **Index pruning / ILM** for out-of-window chat chunks, and/or
  skip-(re)indexing them — retention currently filters at query time
  only, so index storage still grows.
- **Destructive retention** (hard-delete after a long grace period)
  if storage cost ever warrants it — requires a `CronCommand` sweep
  and careful handling of the per-model delete conventions
  (`Message.deleted_at` vs note hard-deletes vs `is_deleted` booleans).
- **Stripe self-serve billing** (§8).
- Monthly windows are UTC-calendar-month; per-user-timezone windows
  if it ever matters.
