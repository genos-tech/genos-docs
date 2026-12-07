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
DNS at Cloudflare; email through Resend; AI through Google Vertex (Anthropic and OpenAI for a member's own model choice; policy 07)
(asset inventory §1 to §5). All production is on Railway: a Railway outage is
a Genos outage, and there is no second host.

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
| Railway outage | Wait, post a notice; no failover exists. Decision pending whether to build a second environment (MIP-773 and MIP-2277 discussion) |
| Model vendor outage | Switch provider by `LLM_PROVIDER` / `EMBEDDING_PROVIDER` variables, or disable the AI features (MODEL_SWITCHING) |
| Owner unavailable | **Nothing happens** except the automatic controls (fail-closed boot, throttles, key expiry, alert emails). This is the largest continuity gap. What a successor would do: [`BUSINESS_CONTINUITY.md`](BUSINESS_CONTINUITY.md) |
| Loss of the owner's machine | Revoke its sessions and tokens at Railway, GitHub, Stripe and the others from another device; rotate secrets it held |

## 6. Communication

Customers are told by email if downtime or an incident affects them. A public
status page with subscribers is designed (Better Stack) and **does not exist
yet** (MIP-2296); there is no maintenance page or in-app banner. Wording that
customers read is approved by Ken and, for breach notices, counsel
(policy 12 §6).

## 7. Testing and review

A restore drill each quarter (policy 10) and a yearly incident or outage
exercise (policy 12 §5) are the tests. The plan is reviewed after each. A
quarterly break-glass check is proposed
([`BUSINESS_CONTINUITY.md`](BUSINESS_CONTINUITY.md) §4).

## 8. Known gaps

No second operator (accepted 2026-11-24, MIP-2280); the offline copy of
recovery codes is not confirmed (MIP-2280, MIP-773); no failover host; no
status page yet (MIP-2296); recovery time not measured (MIP-2248); the
owner-unavailable procedure ([`BUSINESS_CONTINUITY.md`](BUSINESS_CONTINUITY.md))
is not rehearsed and names no successor (MIP-2280).
