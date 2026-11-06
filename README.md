# genos-docs

Canonical documentation for the **Genos** system — architecture, design,
implementation history, and operator runbooks. No code; docs only. Carved out of
`genos-platform` so documentation has a home of its own rather than riding along
with the infra/orchestration repo.

The system is split across service repos under the [`genos-tech`](https://github.com/genos-tech) org:

| Repo | Role |
| --- | --- |
| [genos-api](https://github.com/genos-tech/genos-api) | Django + DRF backend, Spotlight AI + OpenSearch |
| [genos-sockets](https://github.com/genos-tech/genos-sockets) | Flask Socket.IO real-time messaging |
| [genos-collab](https://github.com/genos-tech/genos-collab) | Hocuspocus/Yjs collaborative editing |
| [genos-frontend](https://github.com/genos-tech/genos-frontend) | React + Vite web client |
| [genos-platform](https://github.com/genos-tech/genos-platform) | Infra + local orchestration (docker-compose, Terraform) |
| **genos-docs** | This repo — all system documentation |

## Layout

Docs are grouped into topic folders:

| Folder | What's in it |
| --- | --- |
| [`spotlight/`](spotlight/) | The Spotlight AI agent — current architecture (`SPOTLIGHT_ARCHITECTURE.md`), quality (`SPOTLIGHT_QUALITY_ARCHITECTURE.md`), the Tier 1–4 technical roadmap (`SPOTLIGHT_FUTURE_ARCHITECTURE.md`) and its product counterpart — what Genos should be able to _do_ next (`GENOS_CAPABILITY_ROADMAP.md`), known limits + tunables (`SPOTLIGHT_AGENT_LIMITATIONS.md`), what Genos remembers about a person and how they see, stop sharing and erase it (`GENOS_MEMORY.md`), Genos as each member's secretary, usable from Claude and ChatGPT: the decisions, what is built (the worklog, the briefing) and what is planned (`GENOS_SECRETARY.md`), how a person edits a proposed write before approving it and undoes an approved one (`AGENT_APPROVAL_EDIT_UNDO.md`), why it can't yet reason about event order (`SPOTLIGHT_TEMPORAL_REASONING.md`), optimization notes, the Q0–Q2 + Tier 1/2 progress log, the evals-in-CI quality gate (`SPOTLIGHT_EVALS_CI.md`), and the demo script. |
| [`search/`](search/) | The OpenSearch retrieval layer — system overview, operator commands, the hybrid-search appendix, and the GraphRAG relational-recall guide (`GRAPH_RAG.md`). |
| [`operations/`](operations/) | Deploy + ops runbooks — `RAILWAY_DEPLOY.md`, `GCP_DEPLOY.md`, `GCP_MIGRATION.md`, `ENVIRONMENTS.md`, `MODEL_SWITCHING.md`, `HOW_TO_TEST.md`, `FULL_TESTS.md`, `BACKEND_SCALING.md`, `EMAIL_DOMAIN_SETUP.md`. **Login security** (what invalidates a token today, 2FA design, what "Okta" actually means): [`operations/AUTH_SECURITY_PLAN.md`](operations/AUTH_SECURITY_PLAN.md). **Secrets** (every production credential by name: owner, last rotation, what a rotation breaks, and what to do when one leaks): [`operations/SECRETS_INVENTORY.md`](operations/SECRETS_INVENTORY.md). **Alerts** (what emails Ken and why, one section per alert with what to do, and how to trigger each one once): [`operations/ALERTS.md`](operations/ALERTS.md). **Backups** (what has to be backed up, the tested Postgres and media restore, which data stores the internet can reach, zero-downtime database password rotation, and the object-storage decision): [`operations/BACKUP_RESTORE.md`](operations/BACKUP_RESTORE.md). **Edge** (TLS version, HSTS and the Cloudflare proxy/WAF decision for every public host): [`operations/EDGE_TLS_POLICY.md`](operations/EDGE_TLS_POLICY.md). **Threat model** (tenants, data stores, the AI agent and MCP, processors, consoles: what an attacker tries, what stops it, what is open): [`operations/THREAT_MODEL.md`](operations/THREAT_MODEL.md). **Asset inventory** (every service, domain, data store, repo and third-party account, with owner, data held and MFA status): [`operations/ASSET_INVENTORY.md`](operations/ASSET_INVENTORY.md). **Incident response** (first-hour checklist, cutting off a key, user or tenant, taking Genos offline, breach notification): [`operations/INCIDENT_RESPONSE.md`](operations/INCIDENT_RESPONSE.md). **Third-party review** (what each processor receives and whether Genos still needs it): [`operations/THIRD_PARTY_REVIEW.md`](operations/THIRD_PARTY_REVIEW.md). **Product readiness** (the table stakes missing before a global launch, ranked by when the user gives up): [`operations/PRODUCT_READINESS_PLAN.md`](operations/PRODUCT_READINESS_PLAN.md). **ACL model + cross-team sharing** (how a chat, project or note folder is lent to another organization, and the invariants that keep it safe): [`operations/ACL_AUDIT.md`](operations/ACL_AUDIT.md) and [`operations/CROSS_TEAM_SHARING.md`](operations/CROSS_TEAM_SHARING.md). Cost: `LLM_SPEND_MAP.md` (where LLM/Vertex money goes) + `LLM_TIER_COST_OPTIMIZATION.md` (tier limits). **Currency** (USD base, per-currency Stripe prices): [`operations/CURRENCY.md`](operations/CURRENCY.md). **Public API + MCP** (the contract with outside integrators): [`operations/PUBLIC_API.md`](operations/PUBLIC_API.md) and [`operations/MCP_SERVER.md`](operations/MCP_SERVER.md) — the latter is how an AI coding agent reads and works Genos tasks directly. **MCP OAuth** (how claude.ai, Claude Desktop and ChatGPT connect on a member's behalf, instead of a pasted key): [`operations/MCP_OAUTH.md`](operations/MCP_OAUTH.md) (architecture and security properties), [`operations/MCP_OAUTH_RUNBOOK.md`](operations/MCP_OAUTH_RUNBOOK.md) (turning it on, checking it, the kill switch, cutting off an app) and [`operations/MCP_OAUTH_CLIENTS.md`](operations/MCP_OAUTH_CLIENTS.md) (per-client notes; unverified until MIP-1080). **AI usage metering + credits lives in [`operations/ai_usage_metering/`](operations/ai_usage_metering/)** — start with **`AI_CREDIT_MODEL_AS_BUILT.md`** (what is actually live, how a request becomes a charge, what is still missing; supersedes the plans where they disagree). Then the design: `AI_COST_METER.md` (Phase 0 — the AiSpendEvent/AiRequestCost ledger, rate card, `ai_cost_report`, safety ceilings) and `AI_CREDIT_ENGINE.md` (Phase 1–2 — the immutable credit ledger, versioned policy, `ai_credit_report`). Strategy/plans: `AI_PRICING_STRATEGY_V1.md`, `AI_USAGE_METERING_STRATEGY_AND_STAGE_ROADMAP_V2_EN.md`. |
| [`chat/`](chat/) | Chat-system docs — v3 migration bug audit, legacy-traffic observability, and **message reminders** ([`chat/message-reminders.md`](chat/message-reminders.md) — a flag with a time on it: who computes "tomorrow 9am", why firing bypasses presence, and the three invariants tying reminders to flags) and **to-do reminders** ([`chat/todo-reminders.md`](chat/todo-reminders.md) — the same feature aimed at a to-do row: what differs, and what the two kinds deliberately share, down to one cron). |
| [`mvp_roadmap/`](mvp_roadmap/) | Implementation history — the numbered `NN_*` series (the search-engine MVP and the agent-phase build-out, in order). |
| [`marketing/`](marketing/) | Launch/marketing content drafts — platform-native founder posts (Reddit, Medium, note, Zenn, Show HN) with a publishing tracker. Not system documentation. |

## Note on code references

Docs link to source with **relative paths that assume the old monorepo layout**
(e.g. `../backend_django/origin/...`). Those are historical — map the prefixes to
the split repos when following them: `backend_django`→genos-api,
`backend`→genos-sockets, `backend_collab`→genos-collab, `frontend`→genos-frontend.
