# UX tier model — implementation plan

**日本語版:** [`UX_TIER_MODEL_PLAN_JA.md`](UX_TIER_MODEL_PLAN_JA.md)
(this EN doc is the source of truth; if the two disagree, EN wins)

**Status:** ✅ **FULLY IMPLEMENTED AND MERGED 2026-08-01.** All five
pillars plus the fair-use flip are on `main`; the flip is **live in
production** (verified on the running Railway backend — free=read/low/
none, core=act/medium/own, pro=organize/high/team/weekly,
max=…/daily, credits 5/30/70/150). This doc is now the design RECORD;
`SUBSCRIPTION_TIERS.md` §1 is the living reference.
**Supersedes:** the volume-based rows in `SUBSCRIPTION_TIERS.md` §1 (that doc stays
the reference for tier *resolution*, Stripe, and ops — only the limit table changes).

**Update 2026-08-13 — the Memory row's *label* changed.** The pillar-C row
shipped as *"What it remembers"* and was reworded to **"What it draws on"**
(JA 「何を参照するか」) in frontend #466. The entitlement, the lanes, and every
per-tier value are unchanged — only the billing-page wording moved, because
"remembers" implied a memory store the user could inspect or curate and there is
no such UI. **This doc is left as written**, so §1.2's table and §6 still show
the original label; `SUBSCRIPTION_TIERS.md` §1.1 carries the current one, with a
footnote on what the entitlement actually widens. Rationale:
[`GENOS_CAPABILITY_ROADMAP.md`](../spotlight/GENOS_CAPABILITY_ROADMAP.md) §3.5.

**Update 2026-11-03 — MIP-891 added view / opt-out / erase around the Memory
pillar, and corrected how §6 reads.** What shipped: genos-api #553 (delete one
conversation, or all of a person's conversations in a team, with the index purged
right after the commit), genos-api #554 (a `share_answers_with_team` preference,
per-answer withdrawal and a list of what is shared) and a genos-frontend "What Genos
remembers" page. Two as-built facts differ from §6 and are left as written below:

1. **`search_knowledge_base` does not take its `exclude_lanes` "from the tier".**
   §6.2 says the tier sets it at both entry points. As built, only `SearchView`
   does; the agent's `search_knowledge_base` pins **both** lanes out for every
   plan (the grounding guard). So `agent_memory` never changes grounding. What
   `none` against `own` changes is whether `search_past_conversations` is
   declared, and that **does** change the agent's answers.
2. **The tier gates reading, never writing.** Every plan's completed runs are
   indexed (into the team lane under its sharing rule), and the asker's plan is
   never checked when an answer is collected for the team lane. That is why the opt-out and the erase exist on
   every plan.

The history window (§6.3) still only hides. User delete, operator retention and
account deletion are separate mechanisms. Behaviour, API contract and gaps:
[`GENOS_MEMORY.md`](../spotlight/GENOS_MEMORY.md).

**What shipped, by PR:**

| Pillar | PRs |
|---|---|
| Capability keys (§3.1, dark) | api #228 |
| A — Agency ladder (§4) + `/decide/` resume fix | api #229 |
| A — read-level draft-and-offer prompt (§4.3) + evals | api #234 |
| B — Depth ceiling (§5) | api #230 |
| B — Adaptive effort (§5.3) | api #236 *(dark: `AGENT_AUTO_EFFORT`)* |
| C — Memory lanes (§6) | api #231 |
| C — Agent-history retention (§6.3) | api #233 |
| D — Reach / integrations (§7) | api #232 |
| E — Proactive digest (§8) | api #237 *(dark until the cron service exists)* |
| F — Fair-use flip (§9) + the ladder | api #235 |
| Frontend | fe #339 (types + locks), #340 (capability rows + ja i18n), #341 (digest inbox + toggle) |
| Docs | docs #56 |
| *(unplanned, forced by the rollout)* | api #238 — split the agent-eval gate off `DEPLOY_TO_GCP` |

**Still dark after merge (deliberate):**

- ~~**The digest never fires until the Railway cron service exists.**~~
  **✅ RESOLVED — the `agent-digest` cron is LIVE and delivering**
  (verified 2026-08-02 against production: service present on `0 * * * *`,
  auto-deploys from `main`, digests delivered 2026-07-31 and 2026-08-01 at
  23:00 UTC = 08:00 JST). Setup runbook, for reference:
  [`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md) §4.15.

  ⚠️ **Do not read a quiet tick as a broken cron.** `sent=0 skipped=0
  failed=0` is the NORMAL log line for ~23 of every 24 hourly ticks — the
  command selects on the user's LOCAL 08:00, so most ticks match nobody.
  Confirm delivery from `InboxItems(item_type=6)` / `digest_last_sent_at`,
  never from the cron's exit status.

  ⚠️ **Reach is tier-gated to near-zero today.** A digest needs
  `pro`/`max`; as of 2026-08-02 production has ONE qualifying account (a
  personal `tier=max`) and every team is on the `free` plan, so 11 of the
  12 digest-enabled users correctly receive nothing. Sizing digest cost or
  judging digest quality off production volume will mislead you — use
  `agent_digest --preview --user-id <id>`.
- **`AGENT_AUTO_EFFORT` is unset**, so "auto" resolves like an unset
  preference. Measure the router's cost in an A/B before flipping
  (`AGENT_COST_OPTIMIZATION.md` method).

**As-built deltas from this plan (verified 2026-07-31 → 2026-08-01):**

1. **§5.2 dissolved** — `DEFAULT_EFFORT` moved to `low` for preference-less
   users (api #204, after this doc was written), so capping Free at `low`
   matches the default experience instead of degrading it. Decision: Free =
   `low`; the depth row stands as designed.
2. **§8's infra premise is obsolete** — the GCP env was destroyed 2026-07-30
   (empty tfstate; unversioned). The digest cron must be Railway
   config-as-code in genos-api (`railway-*-entrypoint.sh` + per-cadence
   `.toml`, the ai-cost-dashboard trio pattern), NOT `jobs.tf`. The
   "untargeted terraform apply reverts crons" trap is gone; an apply now
   rebuilds the whole env from zero. ⚠️ webpush needs the `WEBPUSH_VAPID_*`
   triple on the cron service (per-service env; `webpush_sender.py` silently
   no-ops without it), and `PUSH_COVERED_CATEGORIES` is a FRONTEND constant.
3. **`CustomUser.timezone` shipped** (api #213/#214) — the digest fires at
   8am LOCAL via an hourly tick, not one UTC slot.
4. **§4.2's resume-leg warning was a live bug** — `resume_agent` carried no
   `disabled_tools` at all (even the web-search toggle leaked post-approval).
   Fixed in api #229, including a veto on the pending call itself.
5. Open questions §12 resolved 2026-07-31: Free effort = `low`; Free fully
   read-only; tightening accepted with NO entitlement grandfathering
   (SUBSCRIPTION_TIERS.md §8.2 records the scope); digest opt-out
   (`digest_enabled` default true); the Support row is NOT printed on the
   pricing pages until staffing is confirmed.

---

## 0. How to use this doc

You are (probably) a fresh session picking this up cold. Read in this order:

1. **§1** — the decision and the target table. This is what the user wants.
2. **§2** — verified facts. Re-verify anything older than a week before relying on it.
3. **§3** — the seams. Every enforcement point, with paths.
4. **§4–§9** — one section per pillar; each is self-contained.
5. **§10** — the PR series and merge order. Start here when writing code.
6. **§11** — traps. Read before your first PR, not after your first bug.

Prerequisite reading in this repo: `operations/SUBSCRIPTION_TIERS.md` (§3 tier
resolution, §8 Stripe), `operations/AI_CREDIT_ENGINE.md`, `operations/EFFORT_LEVELS.md`.

**Repo conventions:** one branch + PR per change off `main` (fetch first — merged
branches get deleted). The maintainer merges. Run tests inside the docker container.
⚠️ Never run two `manage.py test` at once against genos-api — the second drops
`test_origin` and invalidates the first.

---

## 1. The decision

### 1.1 The principle (user, 2026-07-27)

> *"I really want to divide the tiers based on UX. Not how much data users can retain,
> not how much credit users can get. I want users to pay experience. Good experience
> must be available in expensive tier."*

The original proposal was a 9-row table of volumes (credits, retention windows,
creation caps, upload size). That table sells **allowance**. The approved model sells
**capability**: what Genos does, how well it thinks, what it remembers, what it can
see, and whether it comes to you unprompted.

Volume limits do not disappear — they stop being the product. They become an
invisible fair-use backstop (§9), sized to stop abuse, not to shape purchase
decisions.

**Why volume limits can't be deleted outright:** AI cost is variable and usage-driven.
`LLM_TIER_COST_OPTIMIZATION.md` documents the current caps running at 20–29×
worst-case monthly COGS against price — deliberately, as a pre-revenue subsidy. A
tier with excellent UX and no ceiling is an unbounded liability on the cheapest plan.
The fair-use line is what keeps the subsidy bounded while the headline stays about
experience.

### 1.2 The target table

| Row | Free | Core ($10) | Pro ($20) | Max ($40) | Enterprise |
|---|---|---|---|---|---|
| **What Genos does** | Answers | Acts | Organizes | Organizes | Organizes |
| **How deeply it thinks** | Quick | Thorough | Deep | Deep + adaptive | Deep + adaptive |
| **What it remembers** | This conversation | Your history | + your team's | + your team's | + your team's |
| **What it can see** | Your workspace | + web, + Calendar | + GitHub | + GitHub | + custom |
| **Comes to you** | — | — | Weekly digest | Daily digest + alerts | Custom |
| **Support** | Community | Email | Priority | Priority | Dedicated |
| *Fair use* | *5 Cr · 50/mo · 6mo · 5MB* | *30 Cr · 200/mo · 1yr · 25MB* | *70 Cr · 500/mo · ∞ · 50MB* | *150 Cr · ∞ · ∞ · 100MB* | *custom* |

### 1.3 Mapping from the original 9 rows

Nothing is lost; four rows get promoted into pillars and five get demoted to fair use.

| Original row | Becomes |
|---|---|
| AI web search availability | §7 Reach ("what it can see") |
| Save AI response as Note | §4 Agency — it's just "Core's Genos can write notes" |
| Premium AI models / "High" effort | §5 Depth ("how deeply it thinks") |
| Genos response reuse | §6 Memory ("what it remembers") |
| Genos history retention | §6 Memory |
| AI credits per month | §9 fair use (footer) |
| Message retention | §9 fair use (footer) |
| Tasks/Notes per month | §9 fair use (footer) |
| File upload size | §9 fair use (footer) — **already correct in code, no change** |
| — *new* — | §4 Agency ladder ⭐ |
| — *new* — | §8 Proactive digest ⭐ |

### 1.4 A design rule that constrains everything here

From the Wave-1 feedback round (2026-07-10), recorded in
`mvp_roadmap/23_agent_bau_work_agent_implementation.md`:

> **NO fixed UI buttons for agent capabilities — conversational only.** The user
> disliked per-capability UI affordances and had them removed.

So tier gating must **not** become a wall of padlocks. Every agent-facing gate below
works by *not declaring a tool to the model* — a Free user's Genos simply answers
instead of acting, and never mentions a capability it doesn't have. Padlocks are
acceptable only on genuine settings surfaces (the Integrations page, the effort
picker), never in the conversation.

---

## 2. Verified facts (2026-07-27)

Re-verify before relying on these — they are point-in-time.

| Fact | How verified | Why it matters |
|---|---|---|
| Prod flags: `AGENT_EFFORT_LEVELS=true`, `AI_CREDITS_AUTHORITATIVE=true`, `AI_CREDITS_SHADOW=true`, `AI_COST_METER=true` | `railway ssh --service backend-django` | `resolve_user_effort` **is** the live path, so §5 is buildable. Credits **are** the live customer limit. |
| 🔴 **Premium models are currently unenforced.** `llm_models.yaml` says `free: {highend: 0}`, but `agent_views.py:958` skips the per-model `check_remaining` entirely when credits are authoritative. | code read + flag check | **Free users can use Opus today.** §5 closes a live cost leak, it does not merely add a fence. |
| A class cap can never gate "High". Gemini's three rungs are class light/light/**middle**, so gemini-at-High is not `highend`. | `llm_models.yaml` rung comments | The ceiling must be on the **effort rung**, not the cost class. |
| `ensure_monthly_grant` has `delta = target - already; if delta <= 0: return` | `credit_ledger.py:96` | Cutting entitlements cannot claw back or go negative. |
| Upload limits already equal the target exactly (5/25/50/100/200 MB) | `settings.py` TIER_QUOTAS + `upload_limits.py` | ~~No work.~~ **The server was right; the CLIENT capped every tier at a flat 5 MB (fe #371), and avatars had no check at all (api #293). "The numbers are correct" only checked one of the two halves.** |
| Tool registry: **57 tools — 13 write (`requires_approval=True`), 44 read** | enumerated from `agent/tools/*.py` | The agency ladder's raw material. |
| `SUBSCRIPTION_TIERS.md` §8.2 covers **price** grandfathering only (Stripe price ids, `tier_for_price()`); there is no entitlement-grandfathering mechanism | doc read | See §12 open question 3. |

---

## 3. The seams — where enforcement lives

All tier resolution goes through **`get_effective_tier(user_id)`** =
max(personal `CustomUser.tier`, the `plan` of every active team), rank
free < core < pro < max < enterprise, 60s Redis-cached
(`origin/search_engine/quota.py:135`). Every gate below inherits that, so **a free
user in a paying team gets the paying team's experience on all of it.**

| Pillar | Enforcement seam | Path |
|---|---|---|
| Agency (§4) | `disabled_tools` union → tool declarations | `agent/controller.py:238` `_build_tool_declarations()`; assembled at `agent_views.py:1155` |
| Depth (§5) | effort resolution | `llm/choice.py:194` `resolve_user_effort()` |
| Memory (§6) | OpenSearch filter exclusions | `search.py:808` `_build_filter()`; history at `AgentSessionsListView` / `AgentSessionDetailView` |
| Reach (§7) | same `disabled_tools` union as Agency | `controller.py:238` |
| Proactive (§8) | *new* — cron + digest command | new |
| Fair use (§9) | existing quota engine | `quota.py`, `credit_policy.yaml`, `upload_limits.py` |

**The payload contract — three places or it drifts.** Every capability must appear in:

1. `AgentFeaturesView` (`GET /api/v2/agent/features/`) — so in-app UI can adapt.
2. `_PLAN_LIMIT_KEYS` in `origin/views/common/billing_views.py` — so the pricing
   table renders it. ⚠️ `BillingPlansView` is `AllowAny` + `authentication_classes=[]`
   for the public marketing page. The new keys are **tier config, not user data**, so
   this stays safe. **Never add per-user data to that view.**
3. `planBenefits.ts` in genos-frontend — shared by `/workspace/plans` (`PlansHome.tsx`)
   and the public `/plans` (`lp/PlansPage.tsx`).

Plus FE types: `PlanLimits` in `services/billingApi.ts`, features type in
`services/agentApi.ts`.

### 3.1 New `TIER_QUOTAS` keys (all pillars)

In `genos-api/apis/settings.py`, `SEARCH_ENGINE["TIER_QUOTAS"]`:

```python
"agent_tool_level":   "read" | "act" | "organize",     # §4
"max_effort":         "low" | "medium" | "high",       # §5
"auto_effort":        bool,                            # §5b
"agent_memory":       "none" | "own" | "team",         # §6
"agent_history_retention_days": int | None,            # §6
"integrations":       ["web", "google_calendar", "github"],  # §7
"digest_cadence":     None | "weekly" | "daily",       # §8
"mcp_enabled":        bool,                            # §9 (added 2026-08-03)
```

Target values:

| Key | free | core | pro | max | enterprise |
|---|---|---|---|---|---|
| `agent_tool_level` | `read` | `act` | `organize` | `organize` | `organize` |
| `max_effort` | `low` | `medium` | `high` | `high` | `high` |
| `auto_effort` | `false` | `false` | `true` | `true` | `true` |
| `agent_memory` | `none` | `own` | `team` | `team` | `team` |
| `agent_history_retention_days` | `30` | `180` | `365` | `None` | `None` |
| `integrations` | `[]` | `["web","google_calendar"]` | `+["github"]` | `+["github"]` | all |
| `digest_cadence` | `None` | `None` | `weekly` | `daily` | `daily` |
| `mcp_enabled` | `false` | `false` | `true` | `true` | `true` |

Accessors go in `origin/search_engine/quota.py` beside `get_message_retention_days`
/ `get_upload_max_bytes`, with the same **fail-open** contract: any infra error
returns the *permissive* value. A Redis hiccup must never silently downgrade someone.

---

## 4. Pillar A — the AGENCY ladder ⭐

**Row:** *What Genos does* — Answers / Acts / Organizes.
**This is the highest-value, lowest-cost item in the plan.** The seam already exists.

### 4.1 The ladder

| Level | Tier | Genos can… | Tools added |
|---|---|---|---|
| `read` | Free | **Answer.** Search the workspace, cite sources, summarize threads and notes. | 44 read tools |
| `act` | Core | **Act.** One thing at a time, with approval. | + the 11 single-write tools |
| `organize` | Pro, Max, Ent | **Organize.** A whole milestone + task tree in ONE approval; 30 tasks reprioritized at once. | + `create_task_plan`, `update_tasks_bulk` |

Write-tool classification (13 total):

- **Composite / `organize`-only (2):** `create_task_plan`, `update_tasks_bulk`
- **Single / `act` (11):** `create_task`, `create_note`, `update_task`, `update_note`,
  `add_comment`, `assign_task`, `create_todo_item`, `update_todo_item`,
  `create_calendar_event`, `update_calendar_event`, `delete_calendar_event`

The three calendar writes are *also* gated by §7 Reach — the two sets union, which is
the correct composition (Free has no calendar at all; Core has calendar **and** `act`,
so it can create events).

### 4.2 Implementation

New module `origin/search_engine/agent/tool_tiers.py`:

```python
# The SINGLE-write tools `act` unlocks. Hand-maintained; everything
# else is derived, and the direction of the derivation is the whole
# point — see the docstring.
SINGLE_WRITE_TOOLS = frozenset({
    "create_task", "create_note", "update_task", "update_note",
    "add_comment", "assign_task", "create_todo_item", "update_todo_item",
    "create_calendar_event", "update_calendar_event", "delete_calendar_event",
})

def disabled_tools_for_level(level: str) -> set[str]:
    """Tools to hide from the model at this agency level.

    Both the write set and the composite set are DERIVED, so an
    unclassified new tool fails CLOSED at every level:
      * a new tool with requires_approval=True is automatically hidden
        from `read`;
      * a new write tool nobody adds to SINGLE_WRITE_TOOLS falls into
        the composite remainder, so it is hidden from `act` too, and
        only `organize` gets it.
    Hand-maintaining the SINGLE list rather than the COMPOSITE one is
    what buys that second property — the reverse (deriving singles from
    a hand-listed composite set) would silently hand every forgotten
    tool to Core. Same structural reasoning as `model_daily` being
    derived from llm_models.yaml rather than written per tier.
    """
    if level == "organize":
        return set()
    writes = {t.name for t in REGISTRY.values() if t.requires_approval}
    if level == "read":
        return set(writes)
    return writes - SINGLE_WRITE_TOOLS   # level == "act"
```

Wire into the existing union at `agent_views.py:1155`:

```python
disabled_tools = _persisted_disabled_tools(request.user) | _tier_disabled_tools(user_id)
```

`_build_tool_declarations` (`controller.py:238`) already unions the operator
kill-switch on top, so nothing downstream changes.

⚠️ **Also wire the `/decide/` resume leg.** A run paused for approval resumes
through a different code path; if it doesn't apply the same gate, an approval issued
before a downgrade could execute after it. Grep for every `disabled_tools=` call site
in `controller.py` (there are several: lines ~1374, 1397, 1410, 2582, 2618, 2741).

### 4.3 Free must feel *limited*, not *broken*

A read-only Genos that says "I can't do that" is a worse product, not a cheaper one.
Add a system-prompt branch for `read` level: when the user asks for a write, Genos
**produces the content and offers it for the user to paste**, and mentions once that
creating it directly is available on a paid plan. Never a bare refusal.

This needs a `cases.yaml` eval — see §11.

### 4.4 Test-enforced classification

Add a test asserting **every** `requires_approval` tool is in exactly one of
{`COMPOSITE_TOOLS`, derived-singles}. Adding a write tool without classifying it then
fails CI instead of silently landing in the wrong tier.

---

## 5. Pillar B — the DEPTH ladder

**Row:** *How deeply it thinks* — Quick / Thorough / Deep / Deep + adaptive.

Replaces the original "Premium AI models included" row. Selling model names is bad:
buyers don't know them, and they rot on every provider release. `efforts` in
`apis/llm_models.yaml` already bundles a coherent experience:

| Row reads | Effort | Actually |
|---|---|---|
| **Quick answers** | `low` | rung 0, 6 steps, 1 rewrite variant, `thinking_budget: 0` |
| **Thorough answers** | `medium` | rung 1, 10 steps, 3 variants, reranker |
| **Deep reasoning** | `high` | rung 2, 10 steps, 3 variants, critique |

### 5.1 Implementation

`resolve_user_effort` (`llm/choice.py:194`) gains a ceiling and **clamps down**:

```python
def resolve_user_effort(preferred_provider, preferred_effort, preferred_model,
                        max_effort: str = "high") -> LlmChoice:
```

⚠️ **Clamp, never 403.** A saved `preferred_llm_effort="high"` outlives a downgrade
(the preference is a `CustomUser` column; the subscription is Stripe state). The user
must keep working at their ceiling, not hit a wall. Same reasoning as the existing
stale-model fallback.

`AgentModelsView` filters/marks `efforts[]` so the picker cannot offer what the server
will refuse. FE: `useLlmModelPreference` + `SettingsModal` render the unavailable rung
as locked with an upgrade hint. (A padlock is acceptable here — it's a settings
control, not the conversation. See §1.4.)

Also set `tier_caps.core.highend: 0` in `llm_models.yaml` (currently `2`) so the class
caps agree with the new table — belt and braces for a credits-off rollback.

### 5.2 ⚠️ Free drops from medium to low — this is a real regression for free users

Today **everyone** defaults to `medium` (`DEFAULT_EFFORT`), and the MEDIUM INVARIANT
in `llm_models.yaml` pins medium as byte-identical to the historical default
experience. Capping Free at `low` genuinely degrades what free users get today: fewer
steps, one rewrite variant, cheapest rung.

That is the intended trade (it is what "pay for experience" means), but it is a
tightening on existing users and should be a deliberate call, not a side effect. See
§12 open question 1.

### 5.3 Adaptive effort (§5b) — the Max/Pro differentiator

Today effort is a **config chore**: the user picks it in Settings. The premium
experience is Genos choosing per question — a trivial lookup runs low, "why is this
blocked and what should we do" runs high.

Design:
- New effort value `"auto"` selectable in the picker, offered only when
  `auto_effort` is true for the tier.
- A router in front of `resolve_user_effort`: one rung-0 call with a tiny
  classification prompt → `low|medium|high`, then clamped by `max_effort`.
- New flag `SEARCH_ENGINE["AGENT_AUTO_EFFORT"]`, default off.
- **Fail-open to `medium`** on any router error or timeout.
- Router cost must be negligible — rung 0, tight output cap. Measure it in the A/B
  before flipping; `AGENT_COST_OPTIMIZATION.md` has the method.

This fits §1.4 perfectly: it *removes* a control rather than adding one.

---

## 6. Pillar C — the MEMORY ladder

**Row:** *What it remembers* — This conversation / Your history / + your team's.

Same code as the original rows 5+6, entirely different story. "Genos gets smarter the
more your team uses it" is a far better Pro pitch than "response history retention: 1
year".

### 6.1 The two lanes

- **`conversation`** — the per-user memory lane, private. The
  `search_past_conversations` tool opts into it.
- **`spotlight_answer`** — collected team answers ("Previous answer" cards). Surfaced
  in Spotlight typeahead; **deliberately excluded from agent grounding** (the
  answer→grounding loop guard). See `spotlight/` docs and `agent/source_visibility.py`.

| `agent_memory` | Tier | Lanes |
|---|---|---|
| `none` | Free | neither; `search_past_conversations` disabled |
| `own` | Core | `conversation` only |
| `team` | Pro+ | both |

### 6.2 Implementation

`search.py:808` `_build_filter()` gains an explicit parameter:

```python
def _build_filter(..., exclude_lanes: frozenset[str] = frozenset()):
```

⚠️ **Today's exclusion only lives in the `else` branch** — an explicit `entity_types`
request bypasses it entirely. The new parameter must apply **unconditionally**, which
is the "parameter to exclude" the user asked for.

⚠️ **Silent-empty failure mode.** `search_past_conversations` opts in via
`entity_types=["conversation"]`. An unconditional `must_not` on the same field
combined with that `terms` clause yields **zero hits and no error**. So:
`exclude_lanes` defaults empty, is set **only** from the tier at the two entry points
(`SearchView`, the agent's `search_knowledge_base`), and is never blanket-applied.
A wiring slip otherwise makes a Pro user's tool return empty forever with nothing in
the logs. **Cover this with a test.**

Private data is unaffected — ACL filtering (`acl_user_ids`) is independent and
already applies at every lane.

### 6.3 Genos history retention

`agent_history_retention_days`: 30 / 180 / 365 / None / None.

- `AgentSessionsListView` → filter `last_active_at__gte=cutoff`.
- `AgentSessionDetailView` → 404 an out-of-window session.
- Cut the `conversation` lane to the same window, or the agent still *recalls* asks
  the user can no longer *see*.
- **Anchor is the SESSION** (`last_active_at`), not the run. A session inside the
  window may hold runs older than the cutoff; they stay visible. Simpler and
  defensible — stated so review doesn't rediscover it as a bug.
- **Hide, never delete.** No rows removed, so an upgrade restores full history. This
  is a standing product rule (Slack model) — see `SUBSCRIPTION_TIERS.md` §5.

---

## 7. Pillar D — REACH (integrations)

**Row:** *What it can see* — Your workspace / + web, + Calendar / + GitHub.

10 integration tools are built today and **completely ungated**
(`OAUTH_INTEGRATIONS_ENABLED = true` in `features/integrations/featureFlags.ts`).

| Integration | Tools |
|---|---|
| `web` | `search_web` |
| `google_calendar` | `list_calendars`, `list_calendar_events`, `create_calendar_event`, `update_calendar_event`, `delete_calendar_event` |
| `github` | `fetch_pr`, `list_pr_comments`, `list_pr_commits`, `list_pr_files`, `list_pr_reviews` |

Enforcement: same `disabled_tools` union as §4 — map the tier's `integrations` list to
tool names and disable the complement. **Remove the tool; never let it error.** A tool
that always raises burns an agent step and confuses the model into retrying.

Defence in depth: `web_search.py::_run` should also raise `ToolError` if the tier
lacks `web`, covering any path that doesn't pass `disabled_tools`.

The existing `web_search_daily` cap is untouched — it is already skipped when credits
are authoritative, so this is a **separate gate, not a repurposing**.

FE: the Integrations page (`features/integrations/IntegrationsHome.tsx`) should show
unavailable connectors as locked with an upgrade link. Acceptable padlock per §1.4.

---

## 8. Pillar E — PROACTIVE Genos ⭐⭐ (the only substantial new build)

**Row:** *Comes to you* — — / — / Weekly digest / Daily digest + alerts.

Today **Genos only speaks when spoken to.** A scheduled run that arrives unasked —
*"3 tasks slipped, the API milestone is blocked on Kenta, this note is stale"* — is
what makes a top tier obviously worth 4× Free. It is the only row in the table no
competitor row currently touches.

### 8.1 Infra precedent (all of it already exists)

- 7 Cloud Run Jobs + Cloud Scheduler in `genos-platform/infra/gcp/jobs.tf`
- Background agent runs with completion notices (fe #219 / api #142)
- Web push (`services/webpush_dispatch.py`, `webpush_gating.py`)
- Inbox items with an `item_type` map

### 8.2 Design (v1 — deliberately minimal)

**Model.** Avoid a scheduling table for v1. Add to `CustomUser`:
`digest_enabled: bool` (default true), `digest_last_sent_at: datetime`,
plus the existing timezone if there is one. Cadence comes from the **tier**
(`digest_cadence`), not from user config — fewer knobs, and it makes the tier the
felt difference.

**Command.** `manage.py agent_digest --cadence weekly|daily`:
1. Resolve eligible users: `digest_cadence == <cadence>` for their effective tier,
   `digest_enabled`, and due (`digest_last_sent_at` older than the cadence).
   ⚠️ **Batch the tier resolution.** `get_effective_tier` is a Redis read plus a
   possible team JOIN per user — calling it in a per-user loop over the whole user
   table is fine at today's ~12 users and is not fine later. Resolve tier→users in
   bulk (personal tiers in one query, team plans in one join) and filter from that.
2. Per user, run a scripted agent ask with a **per-run** digest brief
   (`_build_prompt`) — see **Content** below; the fixed prompt this plan
   originally specified is what made every edition read the same.
3. Write an Inbox item + fire a web push.
4. Stamp `digest_last_sent_at`. **Idempotent** — a re-run must not double-send.

**Content.** Reuse the me-scoped read tools that already exist: `get_my_focus_tasks`,
`get_my_blockers`, `get_stale_tasks`, `get_my_throughput`, `list_my_mentions`,
`list_my_inbox`. No new tools needed.

⚠️ **A fixed prompt produces a fixed digest.** As first shipped, `DIGEST_PROMPT`
was one constant asking for "3-6 short markdown bullets, most urgent first… no
greetings, no preamble, no sign-off". Consecutive daily editions then differed
only in their overdue day-counts — the workspace state barely moves overnight,
and the writer had no idea what it had already said. Three things fix that, and
all three live in `agent_digest.py`:

- **Memory.** `_recent_editions` hands the last two editions (truncated) to the
  prompt, and the brief makes the DELTA the story: an item that has not moved is
  only raised again when the not-moving _is_ the news, phrased differently.
- **A menu, not a skeleton.** The brief lists five areas (work aimed at them,
  people, momentum, the day itself, drift) and asks for the **2-4 that actually
  have signal** — which also bounds tool calls per run. A digest that surveys
  everything says nothing, and the step cap degrades a long run into tool-less
  synthesis.
- **A system-level voice override.** The house prompt (`agent/prompts.py`) is
  tuned for Spotlight Q&A and mandates the exact shape we were trying to escape
  — "prefer 3-5 bullets over a paragraph", "**bold** the load-bearing word(s) of
  each bullet", "no throat-clearing intros … and no closing summaries". Per-run
  instructions lose to a system rule, so `DIGEST_SYSTEM_EXTRA` is passed as
  `run_agent(system_extra=…)` (appended _after_ the base prompt) to countermand
  it for this surface only. **Changing the digest's voice without this is
  pushing on a string.**

**Headline.** The writer emits `TITLE: <headline>` on line 1; the command lifts
it into `item_body.title` (a field the schema always had and nothing rendered)
and uses it as the **web-push title**. "Your Genos digest" every morning is a
notification people learn to swipe away. `item_body.title` falls back to that
string when a run omits its headline, and the frontend treats that exact value as
"no headline" and renders nothing — the chip already says _Genos digest_.

**Sentinel.** `NOTHING_TO_REPORT` is matched by **equality on the whole answer**,
never as a substring. The substring test was safe for clipped bullets and is not
safe for prose — a conversational edition can legitimately contain the words.

**Language.** The digest is written in the user's UI language (`CustomUser.language`,
7 locales, English fallback). Note this is _not_ `resolve_email_locale`, whose set
is `{"ja"}` — that gate is about email template directories on disk, and an
LLM-written digest has no such constraint.

**Reading the copy before shipping it.** `--preview` generates for real and prints
to stdout: no Inbox item, no push, no stamp, and the once-per-period guard is
ignored so you can iterate. Pair with `--user-id`. Prompt changes that cannot be
eyeballed do not get made.

**Cost.** Each digest is a real agent run. It must **not** consume the user's credits
— it's a plan feature they didn't ask for at that moment. This is automatic: add
`digest` as a new surface and simply **do not** list it in
`credit_policy.yaml` `billable_surfaces`. An unlisted surface is not billable by
construction. But the cost is real to *us* — size it before enabling (the run is
one ask per user per cadence; at daily cadence for Max that is 30 asks/user/month).

**Delivery traps** (from prior incidents):
- `POST /inbox/` has historically **dropped `item_optionals`** — the live `send()`
  must mirror the POST payload exactly.
- Web push has a `PUSH_COVERED_CATEGORIES` gate; a new category must be added or the
  push is silently dropped.
- Agent notices have no `source`, so the frontend must call `intent.onOpen`.

**Platform.** New Cloud Run Job + Scheduler entry in `jobs.tf`. ⚠️ On Railway, a cron
`startCommand` **replaces** the Dockerfile `CMD` — each cron needs its own entrypoint.
⚠️ An untargeted `terraform apply` reverts existing crons to `:latest`; read the full
plan and use `-target`.

**Quality risk.** A digest that says nothing useful is worse than no digest. This
needs eval attention before it ships — treat the digest prompt like any other agent
change and run the eval suite.

---

## 9. Pillar F — fair use (the footer)

No longer a selling point; just a bounded backstop. All of this is existing
enforcement — **numbers only**.

| Dimension | free | core | pro | max | ent | Where |
|---|---|---|---|---|---|---|
| AI credits/mo | 5 | 30 | 70 | 150 | ∞ | `apis/credit_policy.yaml` `entitlements:` (currently 10/40/100/200) |
| `task_create_monthly` | 50 | 200 | 500 | None | None | `TIER_QUOTAS` (currently 100/500/1500) |
| `note_create_monthly` | 50 | 200 | 500 | None | None | `TIER_QUOTAS` (currently 50/300/1000) |
| `message_retention_days` | 180 | 365 | None | None | None | `TIER_QUOTAS` (core currently None) |
| `upload_max_mb` | 5 | 25 | 50 | 100 | 200 | ✅ **already correct — no change** |

**Decision (2026-07-27):** the monthly figure applies to tasks and notes
**separately** (50 tasks *and* 50 notes on Free), keeping the existing two-counter
model. Not a combined cap.

**Credit-cut timing — verified safe.** `ensure_monthly_grant` materializes a period's
grant lazily and exactly once per plan, with a `delta <= 0: return` guard. So a user
whose grant is already materialized this month keeps the old higher amount; a user who
hasn't read a balance yet this month gets the new lower number immediately. The cut
lands *next period, or first balance read of this period — whichever comes first.* No
clawback, no negative balance, no special handling. **Note the rollout is not
uniformly "next month".**

Editing `entitlements:` moves the `plan_entitlement_version` fingerprint. That is
**intended** — it is how ledger rows written under the old entitlements stay
distinguishable.

### 9.1 Task/Note retention — explicitly OUT of scope

The original table had one "Message/Task/Note retention" row. **Only messages are
implemented, and only messages are in scope here.**

Task/note retention is a separate project: ~15 view modules
(`origin/views/task/` × 5, `origin/views/note/` × 9), the OpenSearch retention filter
is chat-family-only today, and the frontend needs the eviction/resync mechanism that
only chat has (`v3:retn:*`). It also needs a decision nobody has made: do hidden tasks
still count in dashboards, velocity, milestone progress, and team capacity?
(Recommendation when it happens: counted in aggregates, hidden in lists — the
aggregate is not the data. And anchor on `updated_at`, confirmed 2026-07-27, so a
2-year-old task touched yesterday stays visible — which means items can *re-enter*
the window and the FE must treat "absent → present" as normal.)

---

## 10. The PR series

Dark-ship discipline throughout: **every new key ships permissive** (`organize`,
`high`, `team`, all integrations, `None` retention) at every enforcement site, so PRs
merge in any order with zero user impact. One MERGE-LAST PR sets the real values.
This is the same sequence the original tier series used (api #88…#93 dark, then #94
the flip).

⚠️ **api before fe** for anything reading new payload keys — otherwise the page
renders a limit the server hasn't served yet (the api #118 → fe #173 trap).

| # | Repo | Contents | Depends on |
|---|---|---|---|
| **A1** | api | New `TIER_QUOTAS` keys (all permissive) + `quota.py` accessors + `/agent/features/` and `_PLAN_LIMIT_KEYS` additions. No behaviour change. | — |
| **A2** | api | §4 Agency: `tool_tiers.py`, wire the `disabled_tools` union **incl. every `/decide/` resume path**, classification test | A1 |
| **A3** | api | §4.3 read-level system prompt branch + `cases.yaml` evals | A2 |
| **A4** | api | §5 Depth: `max_effort` ceiling + clamp in `resolve_user_effort`, `AgentModelsView` payload, `tier_caps.core.highend: 0` | A1 |
| **A5** | api | §6 Memory: `_build_filter` `exclude_lanes` + `search_past_conversations` gate | A1 |
| **A6** | api | §6.3 history retention: sessions list/detail + conversation-lane cutoff | A1 |
| **A7** | api | §7 Reach: integration→tool map into the same union + `web_search.py` defence | A2 |
| **F1** | fe | Types (`billingApi.ts`, `agentApi.ts`) + effort picker lock + Integrations page lock + upgrade hints | A1, A4, A7 |
| **F2** | fe | Pricing UI: new `planComparisonRows.ts` + ✓/✗ matrix on `PlansHome.tsx` **and** `lp/PlansPage.tsx` + i18n (en+ja) | A1 |
| **B1** | api | §5.3 adaptive effort: router + `AGENT_AUTO_EFFORT` flag (default off) | A4 |
| **B2** | api | §8 digest: `CustomUser` fields + migration + `agent_digest` command + digest prompt | A1 |
| **B3** | api | §8 delivery: Inbox item + web push category | B2 |
| **B4** | platform | §8 Cloud Run Job + Scheduler in `jobs.tf` (+ Railway cron entrypoint) | B2 |
| **B5** | fe | Digest surfacing in Inbox + a settings toggle for `digest_enabled` | B3 |
| **★ Z1** | api | **MERGE LAST — the flip.** All `TIER_QUOTAS` values set to §3.1; credits 5/30/70/150; create caps 50/200/500; core `message_retention_days: 365` | everything |
| **D1** | docs | Rewrite `SUBSCRIPTION_TIERS.md` §1/§4 against the new model; link this doc | Z1 |

**Merge order:** A1 → (A2…A7 in any order; A3 after A2) → F1, F2 → (B1…B5 any time) →
**Z1** → D1.

Suggested weekend slice if time is short: **A1 → A2 → A4 → A5 → A7 → F1 → F2 → Z1.**
That ships four of the five pillars. The digest (B2–B5) is the natural second weekend.

### 10.1 Testing

Existing suites to extend: `test_creation_caps.py`, `test_message_retention.py`,
`test_quota_monthly.py`, `test_spotlight_answer_visibility.py`,
`test_llm_effort_resolution.py`, `test_stripe_billing.py` (plans payload),
`test_credit_enforcement.py`.

New tests needed:
- every `requires_approval` tool is classified exactly once (§4.4)
- `exclude_lanes` never applied blanket → a `team`-tier `search_past_conversations`
  still returns hits (§6.2)
- effort **clamps**, never raises, for a saved `high` on a free tier (§5.1)
- digest command is idempotent across two runs in the same window (§8.2)

Agent behaviour evals (`agent_eval`) for A3 and B2 — both change the system prompt,
so run `agent_eval_compare` before flipping anything on.

---

## 11. Traps

1. **The `/decide/` resume leg.** §4.2. An approval issued before a downgrade must not
   execute a tool the user no longer has.
2. **Fail-open vs fail-closed.** Quota accessors fail **open** (infra error →
   permissive) — never downgrade someone because Redis blinked. But the tool
   *classification* fails **closed** (a new unclassified write tool is hidden from
   `read`). Both are deliberate; don't unify them.
3. **The silent-empty search.** §6.2. A blanket `must_not` makes a Pro user's memory
   tool return empty forever with nothing in the logs.
4. **`BillingPlansView` is public.** §3. Tier config only, never per-user data.
5. **Effort clamps, never 403s.** §5.1. The saved preference outlives the subscription.
6. **60s effective-tier cache.** Tier changes propagate within a minute;
   `invalidate_effective_tier` shortens it for CLI/webhook paths. Tests that flip a
   tier mid-test must evict.
7. **Two plans surfaces.** `/workspace/plans` and public `/plans` share
   `planBenefits.ts` *by design* — that sharing is the only thing keeping marketing
   and product honest. Don't fork it.
8. **The pricing UI is a shape change, not new rows.** `planBenefits.ts` renders what
   a tier *has*; the target is a ✓/✗ matrix. A false capability rendered as *absent*
   makes Free's card look identical to Core's on exactly the rows that now separate
   them. ✗ rows must render as an explicit cross.
9. **Never gate safety.** Approval previews, citations, source chips, undo, and
   feedback stay identical on every tier. A Free user approving a bulk change with a
   worse preview is a support incident, not an upsell.
10. **No artificial throttling.** Speed differences must come from the effort ladder
    (low genuinely returns faster), never from an inserted delay.
11. **Dev-server staleness.** The api dev server's stat reloader can serve stale code
    after branch switches — a gate that "isn't applying" may just need an api restart.
    genos-sockets has no reloader at all.
12. **Never run two `manage.py test` at once.** The second drops `test_origin` and
    invalidates the first, even from a separate code tree.

---

## 11.1 Rollback

Z1 flips seven keys across five pillars in one PR. If one pillar turns out badly —
say the agency ladder makes Free feel broken — you must be able to walk **that** back
without reverting the credit cuts. Three independent levers, cheapest first:

1. **`TIER_QUOTAS_JSON`** — the no-deploy, per-environment full-replace override for
   everything in §3.1. Set the offending key back to its permissive value and restart.
   ⚠️ It is a **FULL replace** and runs *after* the `llm_models.yaml` `model_daily`
   injection, so an override that omits `model_daily` uncaps every model for that
   tier. Copy the whole table, edit one value.
2. **`AGENT_DISABLED_TOOLS`** — the existing ops kill-switch, unioned in at the same
   choke point (`controller.py:238`). Cannot *grant* a tool back, but it can take one
   away instantly if a tier is handed something it shouldn't have.
3. **Per-pillar flags** — `AGENT_AUTO_EFFORT` (§5.3) and the digest cron schedule
   (§8) are independently switchable without touching tier config at all.

Every pillar's permissive default is in §10's dark-ship note: `organize`, `high`,
`team`, all integrations, `None` retention. Reverting a pillar means restoring its
key to that value, not reverting a commit.

---

## 12. Open questions — decide before Z1

1. **Free drops from `medium` to `low` effort (§5.2).** This measurably degrades what
   free users get today. Intended, or should Free stay at `medium`?
   ⚠️ **If you pick medium/medium/high, the depth row must be re-cut or deleted** —
   Free and Core would be identical on it, and a five-tier table with a headline row
   that can't tell two tiers apart is worse than one row fewer. The fallback in that
   case is to fold depth into §4 Agency and run a five-row table.
2. **Is Free's Genos fully read-only (§4.3)?** Or does Free keep `create_task` so it
   isn't a pure chatbot? Read-only is the cleaner story; one write tool is the safer
   adoption play.
3. **Grandfathering.** `SUBSCRIPTION_TIERS.md` §8.2 covers **price** grandfathering
   only. Existing Core subscribers lose unlimited message retention and premium
   models; existing Pro users drop 1500→500 monthly tasks. Accept, or design a legacy
   tier name? There is no existing entitlement-grandfathering mechanism.
4. **Digest opt-in or opt-out?** §8.2 assumes `digest_enabled` defaults **true**.
   Opt-out gets adoption; opt-in is more polite.
5. **Support rows** (Community / Email / Priority / Dedicated) are a commitment, not
   code. Confirm they're deliverable before printing them.
