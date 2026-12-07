# Genos information security policy set (ISMS)

> **DRAFT. Not approved.** Written 2026-11-24 for MIP-2274 (milestone MIP-2200).
> The approval is Ken's: it is recorded as a dated comment on MIP-2274, and only
> then do the status lines below change from `Draft` to `Approved`. Nothing in
> this folder is published to customers. Wording that a customer, auditor or
> buyer will read (anything quoted in a questionnaire, a trust page or the
> privacy policy) also needs counsel's review first.

**Updated 2026-11-29** (MIP-2274): the policies were brought up to date with what
shipped after the first draft (two-step verification, 30-minute tokens, purge
jobs, red-team, vendor register). Still Draft.

These are the rules Genos runs by, written to match what is true **today**.
Each policy is short, names its owner and review date, links the evidence
(the runbook, the code, the CI check) and lists the **known gaps** with the
task that closes each one. A gap is stated, not hidden: an auditor reads the
gap list first, and a policy that claims more than the company does is worse
than none.

## The company and the scope

Genos is run by one person, **Ken** (owner of every policy; incident lead,
engineer, approver of every merge), working with **AI coding and operations
agents** that run on Ken's machines and act only on briefs Ken's master
session gives them (see
[`03-change-management-and-secure-development.md`](03-change-management-and-secure-development.md)).
There is no second human today. Where a standard expects separation of duties,
the policies name the **compensating controls** instead (required CI checks,
agent work merged only on the owner's decision, append-only audit events,
alert emails).

In scope: the Genos product (genos-api, genos-sockets, genos-collab,
genos-frontend), its production environment on **Railway** (the only host),
the seven repos under `genos-tech` (the six code and docs repos and the public
`genos-claude-plugin`) under the GitHub org `genos-tech`, the accounts listed in
[`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md), and the
processors in [`../operations/SUBPROCESSORS.md`](../operations/SUBPROCESSORS.md).
Out of scope: the paused GCP project (not used for the app; only Vertex AI
calls and some Cloud Storage buckets) and the customers' own systems.

## The policies

| # | Policy | Owner | Status | Next review |
| --- | --- | --- | --- | --- |
| 00 | [ISMS framework (clauses 4 to 10, SOC 2 scope)](00-isms-framework.md) | Ken | Draft, proposed | 2027-11-24 |
| 01 | [Information security policy](01-information-security-policy.md) | Ken | Draft | 2027-11-24 |
| 02 | [Access control](02-access-control.md) | Ken | Draft | 2027-11-24 |
| 03 | [Change management and secure development (incl. AI coding agents)](03-change-management-and-secure-development.md) | Ken | Draft | 2027-11-24 |
| 04 | [Cryptography and key management](04-cryptography-and-key-management.md) | Ken | Draft | 2027-11-24 |
| 05 | [Logging and monitoring](05-logging-and-monitoring.md) | Ken | Draft | 2027-11-24 |
| 06 | [Vulnerability management](06-vulnerability-management.md) | Ken | Draft | 2027-11-24 |
| 07 | [Vendor management](07-vendor-management.md) | Ken | Draft | 2027-11-24 |
| 08 | [Data classification and handling](08-data-classification.md) | Ken | Draft | 2027-11-24 |
| 09 | [Retention and deletion](09-retention-and-deletion.md) | Ken | Draft | 2027-11-24 |
| 10 | [Backup and recovery](10-backup-and-recovery.md) | Ken | Draft | 2027-11-24 |
| 11 | [Business continuity](11-business-continuity.md) | Ken | Draft | 2027-11-24 |
| 12 | [Incident response](12-incident-response.md) | Ken | Draft | 2027-11-24 |
| 13 | [Acceptable use](13-acceptable-use.md) | Ken | Draft | 2027-11-24 |

Procedure under policy 11: [`BUSINESS_CONTINUITY.md`](BUSINESS_CONTINUITY.md),
the break-glass steps for when the operator is not available (Draft, MIP-2280).

**Review cycle (all policies).** At least once a year, after every security
incident that exposed a gap, and whenever a service, vendor or repo is added or
removed. The review is recorded as a dated comment on the policy's Genos task
and the "Next review" date above moves. A policy not reviewed by its date is
overdue, and the monthly evidence snapshot ([`evidence/`](evidence/README.md)) reports it.
The recurring reviews and their checklists are in [`REVIEW_CALENDAR.md`](REVIEW_CALENDAR.md) (Draft).

## Control map: ISO/IEC 27001:2022 Annex A and SOC 2 (2017 Trust Services Criteria, 2022 points of focus)

This maps each policy to the Annex A controls and the SOC 2 criteria it is the
written basis for. A policy is the *design*; the evidence that it *operates* is
collected by MIP-2276 and the risk register (MIP-2275), which are separate
tasks. "Mostly" means a part of the control needs a technical or evidence item
that is still open (the gap list in the policy).

| Policy | ISO 27001:2022 Annex A | SOC 2 criteria |
| --- | --- | --- |
| 01 Information security | A.5.1 policies, A.5.2 roles, A.5.4 management responsibilities, A.5.8 security in projects, A.5.36 compliance with policies, A.6.3 awareness (mostly) | CC1.1, CC1.4, CC2.1, CC2.2, CC3.1 to CC3.4, CC5.3 (CC1.2, CC1.3: no board; see 00) |
| 02 Access control | A.5.15 access control, A.5.16 identity management, A.5.17 authentication information, A.5.18 access rights, A.8.2 privileged access, A.8.3 information access restriction, A.8.5 secure authentication | CC6.1, CC6.2, CC6.3, CC6.6 |
| 03 Change and secure development | A.5.8, A.8.4 source code access, A.8.25 to A.8.29 secure development and testing, A.8.31 environment separation, A.8.32 change management, A.8.33 test information | CC8.1, CC7.1, CC3.4, CC5.2 |
| 04 Cryptography | A.8.24 use of cryptography, A.5.17, A.8.5 | CC6.1, CC6.7 |
| 05 Logging and monitoring | A.8.15 logging, A.8.16 monitoring activities, A.8.17 clock synchronization (platform-provided), A.8.11 data masking (log redaction) | CC7.1, CC7.2 |
| 06 Vulnerability management | A.8.8 technical vulnerabilities, A.8.7 malware (mostly: endpoint is Ken's machines), A.8.9 configuration management, A.8.19 software installation, A.5.7 threat intelligence (mostly), A.8.34 audit-test protection | CC7.1, CC7.2, CC3.2, CC4.1 |
| 07 Vendor management | A.5.19 supplier relationships, A.5.20 supplier agreements, A.5.21 ICT supply chain, A.5.22 monitoring suppliers, A.5.23 cloud services | CC9.2, CC3.2, C1.1, P6.4 (mostly) |
| 08 Data classification | A.5.9 inventory of assets, A.5.10 acceptable use of assets, A.5.12 classification, A.5.13 labelling, A.5.14 information transfer, A.8.10 information deletion (with 09) | C1.1, C1.2, CC6.1, P1.1 |
| 09 Retention and deletion | A.5.33 protection of records, A.5.34 privacy and PII, A.8.10 information deletion, A.5.31 legal requirements (mostly) | C1.2, P4.2, P4.3, P5.x (mostly), CC6.5 |
| 10 Backup and recovery | A.8.13 information backup, A.8.14 redundancy (mostly), A.5.29 security during disruption | A1.2, A1.3, CC9.1 |
| 11 Business continuity | A.5.29, A.5.30 ICT readiness for continuity, A.8.14 | A1.1, A1.2, A1.3, CC9.1 |
| 12 Incident response | A.5.24 planning, A.5.25 assessment, A.5.26 response, A.5.27 learning, A.5.28 evidence, A.6.8 event reporting | CC7.3, CC7.4, CC7.5, P6.3 (mostly) |
| 13 Acceptable use | A.5.10, A.6.2 terms of employment (mostly), A.6.7 remote working, A.6.4 disciplinary (not applicable: one person), A.7.7 clear desk and screen, A.8.1 user endpoint devices | CC1.1, CC1.4, CC5.3, CC6.7 |

The privacy criteria (P) listed above are for reference only: Privacy is not in
the proposed SOC 2 scope (00).

The full Statement of Applicability (all 93 Annex A controls, applicable or
not with a reason, how it is met, evidence, gaps) and the SOC 2 matrix are in
[`CONTROLS.md`](CONTROLS.md); the risk assessment and treatment plan is
[`RISK_REGISTER.md`](RISK_REGISTER.md) (MIP-2275, both Draft, updated
2026-11-29).

**Public statement without a paid certification (MIP-2284; wording approved by Ken and counsel on 2026-11-24).** Ken
decided on 2026-11-24 not to buy a certification now. The folder
[`public-statement/`](public-statement/README.md) holds the IPA SECURITY ACTION
★★ preparation (the pre-filled 25-item self-diagnosis and the public basic
policy), the mapping of what Genos does to the IPA guideline, OWASP ASVS 5.0 and
NIST CSF 2.0, and the proposed lines for the `/security` page and the
questionnaire pack. Genos itself is not certified; the folder says how to say so.

**Annex A controls with no policy of their own, settled in the Statement of
Applicability (`CONTROLS.md`):** A.5.3 (segregation of duties: compensating
controls, policy 01 §5), A.5.5 and A.5.6 (contact with authorities and groups),
A.5.11, A.5.32 (intellectual property), A.5.35 (independent review: none yet),
A.5.37 (documented procedures: the runbooks), A.6.1, A.6.5, A.6.6 (people
controls for one person), A.7.x physical (hosting is Railway's), A.8.6, A.8.12,
A.8.18, A.8.20 to A.8.23, A.8.30.

The management-system clauses (ISO 27001 clauses 4 to 10) and the SOC 2 scope are
in [`00-isms-framework.md`](00-isms-framework.md).

## Where the facts come from

Every statement below the policies was read from these on 2026-11-24 and must
be re-checked when they change: [`../operations/THREAT_MODEL.md`](../operations/THREAT_MODEL.md),
[`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md),
[`../operations/SECRETS_INVENTORY.md`](../operations/SECRETS_INVENTORY.md),
[`../operations/ALERTS.md`](../operations/ALERTS.md),
[`../operations/BACKUP_RESTORE.md`](../operations/BACKUP_RESTORE.md),
[`../operations/INCIDENT_RESPONSE.md`](../operations/INCIDENT_RESPONSE.md),
[`../operations/THIRD_PARTY_REVIEW.md`](../operations/THIRD_PARTY_REVIEW.md),
[`../operations/AUTH_SECURITY_PLAN.md`](../operations/AUTH_SECURITY_PLAN.md),
the findings note on MIP-2200 (2026-11-24), and on 2026-11-29 the code and
`.railway/railway.ts` on `main`, the GitHub API (rulesets, organisation settings)
and the comments on the MIP-2200 tasks. [`CONTROLS.md`](CONTROLS.md) and
[`RISK_REGISTER.md`](RISK_REGISTER.md) were brought up to date on 2026-11-29
(MIP-2275). **Production values and
console settings were not read** for this set: Railway variables, members,
log retention, GitHub org settings and vendor console settings are marked
`TBD (operator)` wherever a policy depends on them.
