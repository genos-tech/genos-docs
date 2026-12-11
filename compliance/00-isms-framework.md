# 00. ISMS framework (ISO 27001 clauses 4 to 10) and SOC 2 scope

> **DRAFT, proposed, not approved** (MIP-2274, written 2026-11-29). Owner: Ken.
> Next review: 2027-11-24. Index: [`README.md`](README.md). The policies 01 to 13
> are the Annex A side; this page is the management system around them. Nothing
> here has been run yet unless it says so.

## 1. Context and interested parties (4.1 to 4.3)

A one-person software company offering Genos as a hosted service, operated from
Japan, with AI agents doing much of the engineering. It depends on Railway for
all production hosting. **ISMS scope:** the scope in the [README](README.md).

| Interested party | What they require |
| --- | --- |
| Customers and their members | Their content stays theirs, private and available; honest answers about vendors |
| Regulators (APPI in Japan; GDPR / UK GDPR where customers are there) | Lawful handling and breach notice; duties to be confirmed by counsel |
| Counsel | Review of public wording and legal duties |
| Vendors (Railway, Stripe, model vendors, GitHub, Google) | Their terms of use and security duties |

## 2. Objectives (6.2), proposed

| Objective | Measure | Target date |
| --- | --- | --- |
| Rotate every secret exposed by the 2026-10-21 disclosure | `SECRETS_INVENTORY.md` has no `Unknown` or `Never` in scope (MIP-791) | Done 2026-11-29 |
| Prove a restore | One timed restore from a Railway backup (MIP-2248), then quarterly | Drill passed 2026-12-11; then quarterly |
| Know who can get in | MFA and member list recorded for every console (MIP-771) | Ken to set |
| No critical finding open past its target time | Policy 06 §3 | Ongoing |

## 3. Roles, competence and documents (5.3, 7.2, 7.5)

Roles are in policy 01 §2. Ken's competence is the record of work in the repos
and tasks; no formal training record exists. Documents are controlled by git
history (version, author, date) and approved by a dated comment on the policy's
Genos task.

## 4. Measuring, auditing, reviewing, correcting (9.1 to 10.2), proposed

- **Measurement:** the evidence job (MIP-2276, not built).
- **Internal audit:** once a year by someone other than Ken or Ken's agents,
  because one person cannot audit their own work. None has happened; buying one
  is a money decision (with MIP-2277).
- **Management review:** once a year, Ken, written as a Genos note covering:
  earlier actions, changes in context and requirements, incidents and findings,
  objective results, audit results, risk register changes, improvements.
- **Nonconformity:** every audit or review finding becomes a task with its cause,
  the fix and a check that the fix worked.
- **Cadences.** Policies 02, 05, 10 and 12 name weekly, quarterly and yearly
  runs. None has recorded evidence yet. A missed run is an audit exception, so
  before any audit Ken keeps only the cadences that will really be run.

## 5. SOC 2 scope, proposed

No SOC 2 audit is planned (Ken, 2026-11-24: no paid certification for now). If
one is: **in scope** Security (common criteria), Availability and
Confidentiality; **out** Privacy and Processing Integrity. CC1.2 and CC1.3 expect
board oversight; there is no board, so an outside reviewer is the compensating
control.

**Subservice organisations (carve-out).**

| Organisation | Controls Genos relies on from it |
| --- | --- |
| Railway | Physical security, platform access, encryption at rest, backups, network |
| Google (Vertex AI, Cloud Storage) | Security of model calls and storage |
| GitHub | Source control, CI, secret scanning |
| Stripe | Card handling |

**What customers are responsible for:** their own passwords and two-step
verification, who they add to and remove from a team, their API keys, webhooks
and connected AI apps, and what they choose to share.
