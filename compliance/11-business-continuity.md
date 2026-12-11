# 11. Business continuity

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: [`../operations/INCIDENT_RESPONSE.md`](../operations/INCIDENT_RESPONSE.md)
> §6 and §8, [`../operations/ROLLBACK.md`](../operations/ROLLBACK.md),
> [`../operations/BACKUP_RESTORE.md`](../operations/BACKUP_RESTORE.md),
> [`../operations/BACKEND_SCALING.md`](../operations/BACKEND_SCALING.md).
> No availability commitment (SLA) is made to customers by this document.

## 1. Rule

Genos should keep running, or come back in a known way, when a service, the
host, a vendor or its owner is not available. Decisions about what to
restore first are made now, not during the outage.

## 2. What the service depends on

One Railway project: backend-django (API), backend-flask (sockets),
backend-collab, frontend, Postgres, Redis, OpenSearch and the cron services;
DNS at Cloudflare, which also proxies the web app and API (since 2026-12-11; runbook rollback in
[`../operations/CLOUDFLARE_EDGE_RUNBOOK.md`](../operations/CLOUDFLARE_EDGE_RUNBOOK.md) §7); email through Resend; AI through Google Vertex (Anthropic and OpenAI for a member's own model choice; policy 07)
(asset inventory §1 to §5). All production is on Railway: a Railway outage is
a Genos outage, and a Cloudflare
proxy outage takes the web app and API with it.

## 3. Restore order

1. Postgres (all customer data) and the API. 2. Frontend and DNS. 3. Sockets
and collab (real-time features degrade to reload-and-fetch). 4. OpenSearch
(search and the AI agent degrade; reindex rebuilds it). 5. Crons, email,
notifications. 6. AI features, behind kill switches until the model vendor
answers.

## 4. Degrading on purpose

Each dependency has a defined failure mode so a vendor outage does not become
a data incident: sign-in refuses when Redis is unreachable (fail closed);
AI features are switched off, not queued, when credits are at zero or a vendor
is down; `AGENT_DISABLED_TOOLS`, `MCP_DISABLED` and `PUBLIC_API_DISABLED`
switch parts off without a deploy; search falls back when OpenSearch is
unavailable (the index is a derived copy).

## 5. Scenarios and first moves

| Scenario | First move |
| --- | --- |
| Bad deploy | Redeploy the previous deployment, or revert the PR (ROLLBACK §3, §4) |
| Data loss or corruption | Backup restore (policy 10) |
| Secret or console compromise | Policy 12 §4 and SECRETS_INVENTORY; take Genos offline if needed (INCIDENT_RESPONSE §6) |
| Railway outage | Wait, post a notice. Second environment: open item, tracked in Genos (MIP-773, MIP-2277)                                          |
| Model vendor outage | Switch provider by `LLM_PROVIDER` / `EMBEDDING_PROVIDER` variables, or disable the AI features (MODEL_SWITCHING) |
| Owner unavailable | Automatic controls keep running (fail-closed boot, throttles, key expiry, alert emails). What a successor would do: [`BUSINESS_CONTINUITY.md`](BUSINESS_CONTINUITY.md). Residual risk accepted (2026-11-24); detail in Genos |
| Loss of the owner's machine | Revoke its sessions and tokens at Railway, GitHub, Stripe and the others from another device; rotate secrets it held |

## 6. Communication

Customers are told by email if downtime or an incident affects them. Status page, maintenance page and in-app banner: open item, tracked in Genos
(MIP-2296). Wording that
customers read is approved by Ken and, for breach notices, counsel
(policy 12 §6).

## 7. Testing and review

A restore drill each quarter (policy 10) and a yearly incident or outage
exercise (policy 12 §5) are the tests. The plan is reviewed after each. A
quarterly break-glass check is proposed
([`BUSINESS_CONTINUITY.md`](BUSINESS_CONTINUITY.md) §4).

## 8. Known gaps

Residual single-operator risk accepted (2026-11-24, MIP-2280). Open items are
tracked in Genos (MIP-2280, MIP-773, MIP-2296).
