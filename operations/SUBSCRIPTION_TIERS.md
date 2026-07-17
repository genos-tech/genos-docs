# Subscription tiers — model, limits, and operations

Canonical reference for the Genos subscription-tier system: what each
tier limits, how limits are enforced, how team plans work, and the
ops runbook. Supersedes the tier sections of
[`14_agent_phase13_14_implementation.md`](../mvp_roadmap/14_agent_phase13_14_implementation.md)
(the `UserFeatureAccess` grant model described there is deprecated and
unread).

Implemented across genos-api PRs #88–#93, genos-frontend PRs
#150–#153 (2026-07-17). Design principle: **only usage volumes and
retention are limited — never application features.** Every limited
dimension maps to a real marginal cost: LLM API spend, embedding +
OpenSearch indexing/storage, Postgres/media storage.

---

## 1. The tiers

Four tiers: `free` / `pro` / `max` / `enterprise`. Enterprise is
contact-sales only (never sold self-serve); Pro/Max are the self-serve
plans — and, via team plans (§3), also the small-team plans.

| Dimension | free | pro | max | enterprise | Cost driver |
|---|---|---|---|---|---|
| `llm_ask_daily` | 20 | 100 | 1000 | ∞ | LLM API spend (dominant marginal cost) |
| `web_search_daily` | 10 | 50 | 500 | ∞ | Tavily metered per call (2 credits/advanced search) |
| `model_daily` (per model) | Opus 0 (blocked), others 10–20 | Opus 20, others 50–100 | Opus 200, others 500–1000 | ∞ | Opus-class asks ≈10× flash-class cost |
| `task_create_monthly` | 200 * | 2 000 * | 10 000 * | ∞ | embeddings + OpenSearch rows + Postgres per task |
| `note_create_monthly` | 100 * | 1 000 * | 5 000 * | ∞ | notes are bigger docs → more chunks/embeddings + Yjs storage |
| `message_retention_days` | 90 * | ∞ | ∞ | ∞ | Slack-style upgrade lever; also bounds RAG search surface |
| `upload_max_mb` | 10 * | 25 * | 100 * | 200 * | per-file media storage |

`*` = **target value, currently dark**: shipped as `None` (unlimited)
until the deliberate enable PR flips the numbers. The daily AI quotas
(first three rows) are live today. `None` / missing key always means
"unlimited" at every enforcement site.

Thread/note AI summaries are charged against `llm_ask_daily` on
regeneration (cache hits are free) — no separate dimension.

Indicative self-serve pricing (placeholders for the Stripe phase):
free ¥0 · pro ~¥1,050 · max ~¥2,340 per user/month · enterprise
contact-sales.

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
  benefits" — the Slack model; Pro/Max ARE the small-team plans).
- **Effective tier** = `max(personal tier, plan of every active team
  membership)`, rank `free < pro < max < enterprise`. Resolved by
  `origin.search_engine.quota.get_effective_tier`, cached 60 s per
  user in Redis (the CLI mutations below evict the cache so changes
  land immediately; organic changes propagate within a minute).
- Members inherit on join and lose it on leave automatically — there
  is no seat assignment. Multi-team users get their best plan. Solo
  users can hold a personal tier without any team.

## 4. Enforcement map

All checks are **fail-open**: an infra error (DB/Redis hiccup) never
blocks a write and never hides data.

| Dimension | Where enforced | Failure surface |
|---|---|---|
| Daily AI asks / per-model | `agent_views.AgentAskView` pre-flight | 429 `{error, limit_reached, used, limit, category}` |
| Web searches | `search_web` tool pre-flight | `ToolError` in the transcript |
| Task creations (monthly) | `TaskMasterView.post`, `create_task` tool, `create_task_plan` tool (batch-aware: checks `len(tasks)+1` for a new milestone's backing task up front) | 429 (REST) / `ToolError` (agent) |
| Note creations (monthly) | personal/task/chat note REST creates + `create_note` tool (one shared cap) | 429 / `ToolError` |
| Upload size | all 7 attachment endpoints via `views/utils/upload_limits.check_upload_size` (chat endpoints fall back to their historical 25 MiB while dark; everything else to a 200 MiB absolute ceiling) | 413 with the same `limit_reached` payload |
| Message retention | `MessagesDeltaView` / `ThreadMessagesDeltaView` (filter + `retention` envelope key), `MessageDetailView` (404), and the RAG retrieval filter (§6) | hidden rows + frontend banner |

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
90 days while a pro member sees everything.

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
# Personal tier (free | pro | max | enterprise)
python manage.py feature_access set-tier --email user@example.com --tier pro

# Team plan — every active member inherits it as their effective tier
python manage.py feature_access set-team-plan --team-id <uuid> --plan pro

# Verify what a user actually resolves to (as that user):
curl -H "Authorization: Bearer $TOK" $API/api/v2/agent/features/
# → {"tier": "pro", "tier_source": "team", "tier_team": "Acme", ...}
```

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
  subscription → the portal only (plan switches with proration, no
  duplicate subscriptions). Operator-set paid tiers without a Stripe
  account show neither. Returning from checkout
  (`/?billing=success|cancelled`) pops a one-shot toast.
- Operator `set-tier` still works but note: a later subscription
  event for that user's Stripe customer will overwrite the personal
  tier. Manage non-Stripe users (enterprise, comps) via tiers/plans
  that have no Stripe subscription attached.

### Setup runbook

1. **Stripe dashboard**: create products "Genos Pro" and "Genos Max"
   with recurring monthly JPY prices. (Optional: enable Stripe Tax —
   set origin address + registrations — before flipping
   `STRIPE_AUTOMATIC_TAX=true`.)
2. **Env vars** on the api service (Railway `backend-django` / GCP;
   local: `genos-platform/docker/.env`):
   `STRIPE_SECRET_KEY`, `STRIPE_PRICE_PRO`, `STRIPE_PRICE_MAX`.
3. **Webhook**: dashboard → Developers → Webhooks → add endpoint
   `https://<api-host>/api/v2/billing/stripe/webhook/` with events
   `checkout.session.completed`, `customer.subscription.created`,
   `customer.subscription.updated`, `customer.subscription.deleted`;
   copy the signing secret into `STRIPE_WEBHOOK_SECRET`.
4. **Customer portal**: dashboard → Settings → Billing → Customer
   portal — enable it, and allow plan switching between the Pro/Max
   prices so subscribers can up/downgrade without support tickets.
5. Verify: `GET /api/v2/billing/config/` returns `enabled: true` with
   both plans; a test-mode checkout upgrades the tier within seconds
   of payment (watch the api logs for `stripe webhook ... tier set`).

Local webhook testing: `stripe listen --forward-to
localhost:8890/api/v2/billing/stripe/webhook/` (the CLI prints a
temporary `whsec_...` — use it as `STRIPE_WEBHOOK_SECRET` for the dev
container), then `stripe trigger checkout.session.completed`.

## 9. Enabling the limits (the flip)

The four dark dimensions flip from `None` to the §1 targets in a
single settings-only PR (api-7), after the frontend PRs are deployed.
Rollout note: the first message-delta after the flip stamps a
retention window; clients detect the change and evict + resync each
channel's cache once (dropping out-of-window rows).

## 10. v2 backlog

- **Total-storage quota** per user/team — needs byte-size columns on
  the task/note attachment tables (only `MessageAttachment.size_bytes`
  exists today) or upload-time accounting.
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
