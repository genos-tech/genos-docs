# Statement of Applicability (ISO/IEC 27001:2022) and SOC 2 control matrix

> **DRAFT. Not approved.** Written 2026-11-24, **updated 2026-11-29**, for [MIP-2275] (milestone [MIP-2200]).
> Detail of open items is kept in Genos (2026-12-11).
> Internal document. Ken approves the applicability decisions and exclusions;
> the approval is a dated comment on [MIP-2275]. Nothing here is published to
> customers. Anything a customer, auditor or buyer will read (a trust page, a
> questionnaire answer, a quoted control description) is a draft for Ken and
> counsel first.

| | |
| --- | --- |
| Status | Draft |
| Owner | Ken (sole operator) |
| Written | 2026-11-24; updated 2026-11-29 |
| Next review | 2027-02-28, then yearly and after every incident that exposed a gap |
| Built from | the policies ([`README.md`](README.md), as merged in genos-docs 528), the [vendor register](../operations/SUBPROCESSORS.md), the [data map](../operations/DATA_MAP.md), [`RISK_REGISTER.md`](RISK_REGISTER.md), code on `main` (genos-api `7e97fd40`) and task comments, all read 2026-11-29 |
| Not read | Production values and console settings. Where a row says a switch is on, it relies on a dated task comment |

## 1. How to read it

- **Applicable** is `Yes`, `Partly` (part of the control is out of our hands or
  is the provider's) or `No` (excluded, with a reason).
- **Status** is `Met` (the control runs and there is evidence to look at),
  `Partly` (it runs, but a gap is open), `Planned` (there is **no evidence
  yet** that it operates; the open task that would give it is named), or `n/a`
  (excluded, with the reason). A written policy alone is `Planned`.
- **Evidence** is a place to look: a policy, a runbook, a code path, a CI job.
  Paths without a prefix are in genos-docs; `api:` is genos-api, `fe:`
  genos-frontend, `plat:` genos-platform, `sock:` genos-sockets, `collab:`
  genos-collab. **A dashboard screenshot is evidence only once [MIP-2276] stores
  one**; until then the status is kept in Genos.
- **Risks** point to [`RISK_REGISTER.md`](RISK_REGISTER.md) ids.
- **One-person company.** There are no employees, no office and no staff
  systems. People, physical and some network controls are excluded or
  reduced, and each exclusion says why. AI agents are *not* people for the
  people controls: they are treated as outsourced development under A.8.30
  and policy 03, with the owner reviewing and merging every change.
- **Compensating controls** where a standard expects two people (A.5.3,
  CC1.3, CC5.1, CC8.1): required CI checks, owner-only merge, agent PRs
  reviewed by the owner, append-only security events, alert emails. They are
  named in policy 01 §5 and policy 03.

## 2. ISO/IEC 27001:2022 Annex A: Statement of Applicability (93 controls)

### A.5 Organizational controls (37)

| Control | Appl. | Status | How we meet it | Evidence | Gaps |
| --- | --- | --- | --- | --- | --- |
| A.5.1 Policies for information security | Yes | Planned | 13 policies and an ISMS framework page, written and updated 2026-11-29; **not approved** | `compliance/00` to `13`, `compliance/README.md` | Approval and first review record: [MIP-2276] |
| A.5.2 Roles and responsibilities | Yes | Planned | One owner for every policy, incident lead, approver of every merge | `compliance/01` §2 | Approval pending ([MIP-2276]); single operator: residual risk accepted, detail in Genos (R-24, [MIP-2280], [MIP-773]) |
| A.5.3 Segregation of duties | Partly | Partly | One person holds every duty: compensating controls (required CI on the two public repos, owner-decided merges, audit events, alerts) | `compliance/01` §5, `compliance/03` | Open item, tracked in Genos ([MIP-2272])                                                                                                                                                                         |
| A.5.4 Management responsibilities | Yes | Planned | Ken is management; he approves policies and accepts risks in dated task comments | `compliance/01` | No dated approval or risk acceptance yet ([MIP-2275]) |
| A.5.5 Contact with authorities | Yes | Partly | Incident runbook says which authorities may need notice | `operations/INCIDENT_RESPONSE.md` §7 | Open item, tracked in Genos ([MIP-2641])                |
| A.5.6 Contact with special interest groups | Partly | Planned | Dependabot, GitHub advisories and CodeQL are the feed; no membership of a group | `.github/dependabot.yml` per repo | No record of reading vendor security notices ([MIP-2276]) |
| A.5.7 Threat intelligence | Partly | Partly | Threat model for AI-agent attackers; local red-team run 2026-11-24; advisories through Dependabot | `operations/THREAT_MODEL.md`, findings note, [MIP-2267] | Open item, tracked in Genos ([MIP-775])           |
| A.5.8 Information security in project management | Yes | Partly | Security lane (`genos-security` skill, `security-review`) on every change; tasks carry the Security tag | `compliance/03` §5; `genos-security` skill and `security-review` (workspace tooling) | Open item, tracked in Genos ([MIP-2276])                                                                                        |
| A.5.9 Inventory of information and other assets | Yes | Partly | Asset inventory and data map; a CI test fails on an unclassified model column | `operations/ASSET_INVENTORY.md`, `operations/DATA_MAP.md`, `api:origin/data_map/model_field_classes.yaml` (CI test fails on an unclassified column) | Open item, tracked in Genos ([MIP-2645])        |
| A.5.10 Acceptable use of information and assets | Yes | Planned | Acceptable-use policy covers Ken's devices, accounts and AI agents | `compliance/13` | Open item, tracked in Genos ([MIP-2645])          |
| A.5.11 Return of assets | No | n/a | One person; no staff to return assets. Re-open at the first hire or contractor | none | Add an off-boarding checklist before the first additional person |
| A.5.12 Classification of information | Yes | Partly | Four-class scheme; the data map classifies every model column | `compliance/08`, `operations/DATA_MAP.md` | R-16: residual risk, acceptance pending ([MIP-2275]); detail in Genos                               |
| A.5.13 Labelling of information | Partly | Met | Documents carry a status line; classification is in the data map; no per-file labels (a one-person company has no need) | `compliance/08` | None |
| A.5.14 Information transfer | Yes | Partly | TLS everywhere with HSTS; email through Resend | `operations/EDGE_TLS_POLICY.md`, `compliance/04` | Open item, tracked in Genos ([MIP-2246])         |
| A.5.15 Access control | Yes | Partly | API denies by default (JWT only); API keys only under `/api/public/`; per-route access declarations enforced by CI | `api:apis/settings.py`, `api:origin/views/utils/scope_guards.py`, `api:origin/tests/test_route_access.py`, `operations/ACL_AUDIT.md` | Open item, tracked in Genos ([MIP-2278])                                         |
| A.5.16 Identity management | Yes | Met | One account per person; email verified; deletion anonymises and ends every credential | `compliance/02`, `api:origin/services/account_deletion.py`, `api:origin/services/credential_revocation.py` | None |
| A.5.17 Authentication information | Yes | Partly | Passwords hashed, validated at signup and reset, breached passwords refused; optional two-step verification; 30-minute tokens bound to the password hash; refresh reuse ends the family | `compliance/02` §4, `api:origin/services/password_policy.py`, `api:origin/services/mfa.py` | Secrets rotated 2026-11-29 ([MIP-791], [MIP-733]); session signing RS256 since 2026-11-29 ([MIP-2243]). Open item, tracked in Genos ([MIP-2292])    |
| A.5.18 Access rights | Yes | Partly | Team roles; removal cleans up keys, apps and invites; password re-entry and an email for new keys, webhooks and apps | `operations/MEMBER_MANAGEMENT.md`, `api:origin/services/recent_auth.py`, `api:origin/services/credential_revocation.py` | Open item, tracked in Genos ([MIP-2276])         |
| A.5.19 Information security in supplier relationships | Yes | Partly | Vendor register: data sent, region, retention, training terms, DPA link | `operations/SUBPROCESSORS.md`, `compliance/07` | Open item, tracked in Genos ([MIP-2246])                        |
| A.5.20 Security within supplier agreements | Yes | Planned | Standard vendor terms | `compliance/07` | Open item, tracked in Genos ([MIP-2246]) |
| A.5.21 Managing the ICT supply chain | Yes | Partly | Lockfiles, Dependabot, pip-audit, npm audit, Actions pinned to SHAs, gitleaks, digest-pinned production base images, SBOM per build, install scripts off, manual plugin publish | `.github/workflows/{ci,secret-scan,sbom}.yml` per repo, `compliance/03` | Open item, tracked in Genos ([MIP-2635], [MIP-2270])                                                           |
| A.5.22 Monitoring and review of supplier services | Yes | Planned | Yearly vendor review and at every new vendor | `compliance/07` | Open item, tracked in Genos ([MIP-2276])                                         |
| A.5.23 Information security for cloud services | Yes | Partly | Railway is the only host; Google only for model calls and cost-report storage | `compliance/07`, `operations/RAILWAY_ATTESTATION_REQUEST.md` | Open item, tracked in Genos ([MIP-2284])                  |
| A.5.24 Incident management planning | Yes | Partly | Runbook with roles, steps and contacts; one paper tabletop 2026-11-29 | `operations/INCIDENT_RESPONSE.md`, `operations/IR_DRILL_2026-11-29.md` ([genos-docs #529](https://github.com/genos-tech/genos-docs/pull/529)), `compliance/12` | Open item, tracked in Genos ([MIP-2262]) |
| A.5.25 Assessment and decision on events | Yes | Partly | Severity table; `SecurityEvent` log and alert emails | `compliance/12` §3, `operations/ALERTS.md` | Alerts can wake the operator at night since 2026-12-11. Residual risk accepted (2026-12-11); detail in Genos ([MIP-2652])                     |
| A.5.26 Response to incidents | Yes | Partly | Runbook steps and two playbooks; `operator_cutoff` for a user, API keys or connected apps, audited | `api:origin/management/commands/operator_cutoff.py` | Open item, tracked in Genos ([MIP-2641])   |
| A.5.27 Learning from incidents | Yes | Planned | A post-incident record and a policy review after each incident | `compliance/12` §5, `operations/IR_DRILL_2026-11-29.md` ([genos-docs #529](https://github.com/genos-tech/genos-docs/pull/529)) | Open item, tracked in Genos ([MIP-2262])                         |
| A.5.28 Collection of evidence | Yes | Partly | Append-only `SecurityEvent`; redacted logs; runbook says to export before changing; `operator_access_report` gives ids and counts of what a credential did | `operations/INCIDENT_RESPONSE.md` | Open item, tracked in Genos ([MIP-2296], [MIP-2297])                                                                                                         |
| A.5.29 Information security during disruption | Yes | Partly | Daily and weekly Railway backups; restore runbook | `operations/BACKUP_RESTORE.md`, `compliance/10`, `compliance/11` | A restore of a fresh dump and uploads was drilled 2026-12-11. Open item, tracked in Genos                                          |
| A.5.30 ICT readiness for business continuity | Yes | Planned | Continuity policy, rollback runbook, break-glass procedure for an unavailable owner | `compliance/11`, `compliance/BUSINESS_CONTINUITY.md`, `operations/ROLLBACK.md` | Data restore drill timed 2026-12-11 (1 min 44 s). Open item, tracked in Genos ([MIP-773], [MIP-2280])                                                                                                                      |
| A.5.31 Legal, statutory, regulatory and contractual requirements | Yes | Partly | Counsel reviews legal drafts; privacy and terms pages | `legal/`, `compliance/09` | Open item, tracked in Genos ([MIP-2641])                                             |
| A.5.32 Intellectual property rights | Yes | Partly | Dependency licences visible in lockfiles; AI-generated code reviewed by the owner | `compliance/03` | Residual risk, acceptance pending ([MIP-2275]); detail in Genos                                  |
| A.5.33 Protection of records | Yes | Partly | Retention periods run daily in production since 2026-11-28 | `compliance/09` §3, cron heartbeats, [MIP-2251] | Open item, tracked in Genos ([MIP-2281])                         |
| A.5.34 Privacy and protection of PII | Yes | Partly | Data map; PII columns encrypted with blind indexes; consent-gated analytics; deletion, export, erasure replay after restore | `operations/DATA_MAP.md`, `legal/`, `api:origin/services/account_deletion.py` | Open item, tracked in Genos ([MIP-2281])                               |
| A.5.35 Independent review of information security | Yes | Planned | A review by someone other than Ken: pen test and internal audit | none | Open item, tracked in Genos ([MIP-2278], [MIP-2645])             |
| A.5.36 Compliance with policies, rules and standards | Yes | Planned | Yearly review recorded on each policy's task; the evidence job reports an overdue review | `compliance/README.md` | Open item, tracked in Genos ([MIP-2276])                 |
| A.5.37 Documented operating procedures | Yes | Partly | Runbooks for deploy, rollback, backup, incident, secrets, MCP OAuth, scheduler | `operations/` (RAILWAY_DEPLOY, ROLLBACK, BACKUP_RESTORE, INCIDENT_RESPONSE, ALERTS, SECRETS_INVENTORY, MCP_OAUTH_RUNBOOK, MFA_LOST_DEVICE_RUNBOOK, SCHEDULER) | Some runbook lines are stale ([MIP-2634]) |

### A.6 People controls (8)

One person, no employees. Controls that govern an employment relationship are
excluded with that reason and must be re-opened for the first additional
person (employee, contractor or investor with access).

| Control | Appl. | Status | How we meet it | Evidence | Gaps |
| --- | --- | --- | --- | --- | --- |
| A.6.1 Screening | No | n/a | No staff. The sole operator is the founder. | none | Add background-check rules before the first hire |
| A.6.2 Terms and conditions of employment | No | n/a | No employees; the acceptable-use policy binds Ken and, in future, anyone given access | `compliance/13` | Signed acknowledgement for the first additional person |
| A.6.3 Awareness, education and training | Partly | Planned | Ken reads the policy set at each yearly review; the AI-agent threat model is part of it | `compliance/01`, `compliance/13` | No record of the yearly review ([MIP-2276]) |
| A.6.4 Disciplinary process | No | n/a | One person | none | Needed at the first hire |
| A.6.5 Responsibilities after termination or change | No | n/a | No staff. Access removal for a member is covered by A.5.18 | `operations/MEMBER_MANAGEMENT.md` | Off-boarding checklist at the first hire |
| A.6.6 Confidentiality or non-disclosure agreements | Partly | Planned | Terms of service bind customers; no NDA with vendors or advisers on file | `legal/` | Open item, tracked in Genos ([MIP-2645])       |
| A.6.7 Remote working | Yes | Planned | Ken works from his own devices; acceptable-use rules | `compliance/13` | Device status is kept in Genos ([MIP-2645]) |
| A.6.8 Information security event reporting | Yes | Partly | Alerts email Ken; outside reporters use the support mailbox named in `security.txt` | `operations/ALERTS.md`, `fe:public/.well-known/security.txt` | Residual risk accepted; detail in Genos                                                                          |

### A.7 Physical controls (14)

Genos has no office or data centre. Hosting is Railway's (its provider
attestations cover facilities); the only owned equipment is Ken's devices. So
7.1 to 7.6 and 7.11 to 7.12 are excluded, and 7.7 to 7.10, 7.13 and 7.14 are
applied to those devices only.

| Control | Appl. | Status | How we meet it | Evidence | Gaps |
| --- | --- | --- | --- | --- | --- |
| A.7.1 Physical security perimeters | No | n/a | No premises; data centres are Railway's | `operations/THIRD_PARTY_REVIEW.md` | Open item, tracked in Genos ([MIP-2284])                  |
| A.7.2 Physical entry | No | n/a | No premises | none | None |
| A.7.3 Securing offices, rooms and facilities | No | n/a | No office; Ken works from home | none | None |
| A.7.4 Physical security monitoring | No | n/a | No premises | none | None |
| A.7.5 Protecting against physical and environmental threats | No | n/a | Provider's data centres; data survives through backups | `compliance/10` | None |
| A.7.6 Working in secure areas | No | n/a | No secure areas | none | None |
| A.7.7 Clear desk and clear screen | Yes | Planned | Screen lock and no unattended unlocked sessions, in the acceptable-use policy | `compliance/13` | Device status is kept in Genos ([MIP-2645]) |
| A.7.8 Equipment siting and protection | Partly | Planned | Ken's devices only; home environment | `compliance/13` | Device status is kept in Genos ([MIP-2645]) |
| A.7.9 Security of assets off-premises | Yes | Planned | All assets are portable devices; disk encryption required | `compliance/13` | Device status is kept in Genos ([MIP-2645]) |
| A.7.10 Storage media | Partly | Planned | No removable media in a workflow; backups are Railway's | `compliance/13`, `compliance/10` | Device status is kept in Genos ([MIP-2645]) |
| A.7.11 Supporting utilities | No | n/a | Provider's | none | None |
| A.7.12 Cabling security | No | n/a | Provider's | none | None |
| A.7.13 Equipment maintenance | Partly | Planned | OS and tool updates on Ken's devices | `compliance/06`, `compliance/13` | Device status is kept in Genos ([MIP-2645]) |
| A.7.14 Secure disposal or re-use of equipment | Yes | Planned | Wipe a device before it leaves Ken's hands | `compliance/13` | Device status is kept in Genos ([MIP-2645]) |

### A.8 Technological controls (34)

| Control | Appl. | Status | How we meet it | Evidence | Gaps |
| --- | --- | --- | --- | --- | --- |
| A.8.1 User endpoint devices | Yes | Planned | Ken's devices: disk encryption, screen lock, updates, no shared use | `compliance/13` | Device status is kept in Genos (R-29, [MIP-2645]) |
| A.8.2 Privileged access rights | Yes | Partly | Only the owner has operator access; Django admin disabled; operator commands, shells and inline scripts recorded | `compliance/02`, `api:apis/urls.py` | Open item, tracked in Genos ([MIP-2645], [MIP-2272])                                              |
| A.8.3 Information access restriction | Yes | Met | Per-route access declarations enforced by CI, per-file media ACL, per-document ACL in collab; tenant isolation held in the 2026-11-24 local red-team | `api:origin/views/utils/scope_guards.py`, `operations/ACL_AUDIT.md`, [MIP-2267] | Monitoring of misuse is under A.8.16 |
| A.8.4 Access to source code | Yes | Partly | Two public repos and the private ones under one GitHub org; owner is the only human writer | `compliance/03` | Open item, tracked in Genos ([MIP-2272])                                          |
| A.8.5 Secure authentication | Yes | Partly | Optional two-step verification; passkeys implemented and on in production since 2026-12-07; per-account backoff and spray alert; per-IP throttle failing closed; refresh rotation and family revocation; sockets dropped when a login ends | `api:origin/views/common/auth_views.py`, `api:origin/services/signin_backoff.py`, `compliance/02`; passkeys: real-device check 2026-12-07 ([MIP-2984]), `fe:src/__tests__/PasskeyRealBrowserMIP2984.test.ts`, `passkey.*` and `signin.*` security events | Human check on forms since 2026-12-06 ([MIP-2294]); RS256 since 2026-11-29 ([MIP-2243]). Open item, tracked in Genos ([MIP-2235]) |
| A.8.6 Capacity management | Yes | Partly | Railway scaling; throttles; sockets and collab flood limits; AI spend capped by credits | `operations/BACKEND_SCALING.md` | Open item, tracked in Genos ([MIP-2235]) |
| A.8.7 Protection against malware | Partly | Partly | Servers are managed containers; images re-encoded; files served by ACL | `compliance/06` | Residual risk, acceptance pending ([MIP-2275]); detail in Genos ([MIP-2645])                                               |
| A.8.8 Management of technical vulnerabilities | Yes | Partly | Dependabot, pip-audit, npm audit, CodeQL, gitleaks; local red-team | `.github/workflows/ci.yml`, `codeql.yml`, `secret-scan.yml`, `.github/dependabot.yml`, `compliance/06` | Open item, tracked in Genos ([MIP-2278], [MIP-774], [MIP-2271])                                                                                                |
| A.8.9 Configuration management | Yes | Partly | Infrastructure as code for Railway; production boot refuses unsafe settings | `api:.railway/railway.ts`, `plat:.railway/railway.ts`, `api:apis/settings.py` | Open item, tracked in Genos ([MIP-2272])                                   |
| A.8.10 Information deletion | Yes | Partly | Account deletion (Stripe cancelled first), closed-team purge, daily retention jobs | `api:origin/services/account_deletion.py`, `compliance/09` | Hand-run purges for deleted tasks and files ([MIP-2281]) |
| A.8.11 Data masking | Yes | Met | Logs redacted in all three backends; AST scan found no content in logger calls; no Sentry; gunicorn writes no access log | `compliance/05`, `api:apis/log_redaction.py`, findings note §3 | None |
| A.8.12 Data leakage prevention | Yes | Partly | Export throttled with an alert; MCP plan limits and result caps; egress check on the agent's web search | `operations/ALERTS.md`, `operations/MCP_SERVER.md` §6, [MIP-2266] | Residual risk accepted (2026-12-11); detail in Genos ([MIP-2652])                                |
| A.8.13 Information backup | Yes | Partly | Daily and weekly backups of Postgres and uploads (Railway); restore drill on a fresh copy of production passed 2026-12-11 | `operations/BACKUP_RESTORE.md`, `compliance/10` | Open item, tracked in Genos ([MIP-773])                                    |
| A.8.14 Redundancy of information processing facilities | Partly | Planned | One host, one region; database redundancy is Railway's | `compliance/11` | R-30: residual risk, acceptance pending ([MIP-2275]); detail in Genos |
| A.8.15 Logging | Yes | Partly | `SecurityEvent` rows (365 days), operator actions recorded, redacted application logs | `compliance/05`, `operations/ALERTS.md` | Open item, tracked in Genos ([MIP-2645], [MIP-2296])                                      |
| A.8.16 Monitoring activities | Yes | Partly | Alerts for export, refused bursts, sign-in spray, read and write volume, unlisted operator commands, crons, 5xx; outside uptime probe; a key or AI app is paused on a burst (since 2026-12-06) | `operations/ALERTS.md`, `fe:.github/workflows/uptime.yml` | Night alert by phone tested 2026-12-11 ([MIP-2637]). Residual risk accepted (2026-12-11); detail in Genos ([MIP-2652])                     |
| A.8.17 Clock synchronization | Yes | Met | Provider-managed hosts | `compliance/05` §5 | None |
| A.8.18 Use of privileged utility programs | Partly | Partly | `railway ssh` by the owner only; production read-only unless Ken says so; shells recorded | `compliance/02`, `compliance/03` | Residual risk, acceptance pending ([MIP-2275]); detail in Genos                                                             |
| A.8.19 Installation of software on operational systems | Yes | Partly | Software reaches production only through Railway builds of `main`; no manual install | `compliance/03`, `compliance/06` | Open item, tracked in Genos |
| A.8.20 Networks security | Partly | Partly | Provider network; TLS; strict CSP; HSTS; Origin-checked cookie flows | `operations/EDGE_TLS_POLICY.md`, `fe:` CSP | Open item, tracked in Genos ([MIP-2235]) |
| A.8.21 Security of network services | Partly | Partly | Railway edge and TLS are the provider's | `operations/EDGE_TLS_POLICY.md` | Open item, tracked in Genos ([MIP-2284]) |
| A.8.22 Segregation of networks | Partly | Partly | Services are separate Railway services; Postgres and OpenSearch are private | `plat:.railway/railway.ts` | Open item, tracked in Genos ([MIP-2276])             |
| A.8.23 Web filtering | No | n/a | No staff browsing estate; Ken's own devices | none | None |
| A.8.24 Use of cryptography | Yes | Partly | TLS; Fernet for PII and credentials; HMAC blind indexes; hashed tokens and keys; key inventory and rotation plan | `compliance/04`, `operations/SECRETS_INVENTORY.md` | Secrets rotated 2026-11-29 ([MIP-791], [MIP-733]); RS256 since 2026-11-29 ([MIP-2243]); R-16 residual risk, detail in Genos |
| A.8.25 Secure development life cycle | Yes | Partly | Plan, isolate, build, verify, review, deliver flow with security lane; required CI | `compliance/03`; required CI on genos-api and genos-frontend | Open item, tracked in Genos ([MIP-2272])           |
| A.8.26 Application security requirements | Yes | Partly | Security checklist for any new endpoint, auth, upload, webhook or fetch | `compliance/03` §5, `genos-security` skill (workspace tooling) | Open item, tracked in Genos ([MIP-2276])                                                                                        |
| A.8.27 Secure system architecture and engineering principles | Yes | Met | Fail-closed defaults, per-route guards, one outbound-fetch helper | `api:apis/settings.py`, `api:origin/services/outbound_url.py`, findings note §3 | None |
| A.8.28 Secure coding | Yes | Partly | Review (`code-review`, `security-review`), CodeQL, ruff, ESLint, tests first for bugs | `compliance/03`, `.github/workflows/codeql.yml` | Open item, tracked in Genos ([MIP-2276])                                                                                                     |
| A.8.29 Security testing in development and acceptance | Yes | Partly | Full test suites in CI; route-access and migration guards; one injection eval run and a local red-team (2026-11-24) | `.github/workflows/ci.yml`, `api:.github/workflows/migration-guard.yml` | Open item, tracked in Genos ([MIP-2295], [MIP-2303], [MIP-2278])             |
| A.8.30 Outsourced development | Yes | Partly | AI coding agents act on the owner's briefs; merges are the owner's decision | `compliance/03` §4, PR history | Open item, tracked in Genos ([MIP-2272])                                     |
| A.8.31 Separation of development, test and production environments | Yes | Met | Local docker stack and CI test databases are separate from production; production changes need the owner | `operations/ENVIRONMENTS.md`, `compliance/03` | None |
| A.8.32 Change management | Yes | Partly | One branch and PR per change; CI required on two repos; owner-decided merges | `compliance/03`, `.github/workflows/ci.yml` | Open item, tracked in Genos ([MIP-2272])                                                                                                                                  |
| A.8.33 Test information | Yes | Met | Tests use synthetic data; production data is not copied to tests; demo workspace is seeded text | `compliance/03` | None |
| A.8.34 Protection of information systems during audit testing | Yes | Planned | Audit and pen tests are read-only or on a copy; production writes need Ken's go | `compliance/06` | No audit test has run yet; scope to be written with the pen test ([MIP-2278]) |

**Counts (2026-11-29, from the tables above):** 93 controls; 14 excluded, each with a reason; 79 applicable, of which **8 Met, 48 Partly, 23 Planned**. No control is certified or audited.

## 3. SOC 2: Trust Services Criteria matrix

**Scope proposal** (same as `00-isms-framework.md` §5; no SOC 2 audit is
planned, Ken 2026-11-24): Security (CC1 to CC9), Availability (A1) and
Confidentiality (C1). Processing Integrity and Privacy are out.

| Criterion | Intent (short) | Status | How we meet it | Evidence | Gaps |
| --- | --- | --- | --- | --- | --- |
| CC1.1 | Commitment to integrity and ethical values | Planned | Policies 01 and 13 state the values and rules | `compliance/01`, `compliance/13` | Not approved ([MIP-2276]) |
| CC1.2 | Board oversight independent of management | Planned | One owner, no board; an outside reviewer is the compensating control | `compliance/00` §5 | Open item, tracked in Genos ([MIP-2278], [MIP-2645]) |
| CC1.3 | Structure, authority and responsibility | Planned | Owner of every policy; roles named | `compliance/01` §2 | Not approved ([MIP-2276]); single operator: detail in Genos ([MIP-2280]) |
| CC1.4 | Commitment to competence | Planned | Ken's work record; agent briefs | `compliance/00` §3 | No record ([MIP-2276]) |
| CC1.5 | Accountability for responsibilities | Planned | Every policy has an owner and review date | `compliance/README.md` | No review recorded yet ([MIP-2276]) |
| CC2.1 | Quality information for internal control | Partly | Alerts, `SecurityEvent` log, CI results | `operations/ALERTS.md` | Evidence job ([MIP-2276]) |
| CC2.2 | Internal communication of responsibilities | Partly | Policies; standing rules in every agent brief | `compliance/03` §4 | Agent briefs are not retained as evidence ([MIP-2276]) |
| CC2.3 | External communication | Partly | Privacy page, terms, `/security` page, `security.txt`, support mailbox | `fe:public/.well-known/security.txt`, `legal/` | Open item, tracked in Genos ([MIP-2296], [MIP-2641])            |
| CC3.1 | Objectives specified | Planned | ISMS objectives proposed | `compliance/00` §2 | Not approved, no target dates ([MIP-2276]) |
| CC3.2 | Risks identified and analysed | Partly | Register and threat model | `compliance/RISK_REGISTER.md`, `operations/THREAT_MODEL.md` | Scores not approved ([MIP-2275]) |
| CC3.3 | Fraud risk considered | Partly | One person with every privilege (R-05, R-23); audit events and alerts | `compliance/RISK_REGISTER.md` | [MIP-2272] |
| CC3.4 | Changes that affect risk assessed | Planned | Register updated with each new vendor, service or data category | `compliance/RISK_REGISTER.md` §5 | No record of it operating ([MIP-2276]) |
| CC4.1 | Ongoing and separate evaluations | Partly | CI, CodeQL, audits, one local red-team | `.github/workflows/`, [MIP-2267] | Open item, tracked in Genos ([MIP-2278], [MIP-2645]) |
| CC4.2 | Deficiencies communicated and corrected | Partly | Gaps are Genos tasks with an owner and status | Tasks under [MIP-2200] and [MIP-682] | A few are accepted with no task of their own, awaiting signature ([MIP-2275]) |
| CC5.1 | Control activities selected to mitigate risk | Partly | This matrix and the register | `compliance/CONTROLS.md` | Not approved ([MIP-2275]) |
| CC5.2 | General controls over technology | Partly | Required CI, secure development, owner-decided merges | `compliance/03` | [MIP-2272] |
| CC5.3 | Controls deployed through policies | Planned | Policy set | `compliance/README.md` | Not approved ([MIP-2276]) |
| CC6.1 | Logical access security | Partly | Deny by default, access declarations, encryption of PII and credentials, optional 2FA | `api:apis/settings.py`, `compliance/02`, `compliance/04` | Secrets rotated and RS256 signing since 2026-11-29 ([MIP-791], [MIP-2243]). Open item, tracked in Genos ([MIP-2645]) |
| CC6.2 | Registration and credential issuance | Partly | Email verification, password rules, re-entry for new credentials, credentials ended on reset and deletion | `compliance/02` | Human check since 2026-12-06 ([MIP-2294]). Open item, tracked in Genos ([MIP-2292]) |
| CC6.3 | Access authorised, modified, removed | Partly | Member removal rule; operator cut-off | `operations/MEMBER_MANAGEMENT.md` | Open item, tracked in Genos ([MIP-2276]) |
| CC6.4 | Physical access | n/a | Carved out to Railway; Ken's devices under A.7 | `compliance/00` §5 | Open item, tracked in Genos ([MIP-2284]) |
| CC6.5 | Disposal of data and equipment | Partly | Account deletion, retention jobs, device wipe rule | `compliance/09`, `compliance/13` | [MIP-2281], [MIP-2645] |
| CC6.6 | Protection against external threats | Partly | Throttles, CSP, outbound-fetch guard, flood limits, kill switches | `api:origin/services/outbound_url.py` | [MIP-2235] |
| CC6.7 | Transmission, movement and removal of information | Partly | TLS; export limits; MCP plan limits | `operations/EDGE_TLS_POLICY.md`, `operations/ALERTS.md` | [MIP-2259] |
| CC6.8 | Prevention of unauthorised software | Partly | Lockfiles, gitleaks, Railway builds `main`, install scripts off | `compliance/03` | [MIP-2635] |
| CC7.1 | Detection of vulnerabilities and configuration changes | Partly | Dependabot, audits, CodeQL, migration guard | `compliance/06` | [MIP-2278], [MIP-2271] |
| CC7.2 | Monitoring for anomalies | Partly | Security alerts and cron alerts | `operations/ALERTS.md` | [MIP-2259] |
| CC7.3 | Security events evaluated | Partly | Severity table | `compliance/12` §3 | No event record yet beyond alerts ([MIP-2276]) |
| CC7.4 | Incident response | Partly | Runbook, cut-off, one paper tabletop | `operations/INCIDENT_RESPONSE.md`, `operations/IR_DRILL_2026-11-29.md` ([genos-docs #529](https://github.com/genos-tech/genos-docs/pull/529)) | [MIP-2262], [MIP-2641] |
| CC7.5 | Recovery from incidents | Partly | Backups, rollback runbook, restore drill (2026-12-11) | `operations/BACKUP_RESTORE.md`, `operations/ROLLBACK.md` | Open item, tracked in Genos ([MIP-773])   |
| CC8.1 | Change management | Partly | PR, CI, owner-decided merge, migration guard | `compliance/03` | Open item, tracked in Genos ([MIP-2272])                               |
| CC9.1 | Business disruption risk mitigation | Partly | Backups, continuity policy, break-glass procedure | `compliance/10`, `compliance/11`, `compliance/BUSINESS_CONTINUITY.md` | [MIP-773], [MIP-2280] |
| CC9.2 | Vendor and partner risk | Partly | Vendor register and policy | `operations/SUBPROCESSORS.md`, `compliance/07` | [MIP-2246] |
| A1.1 | Capacity monitored and managed | Partly | Railway scaling, throttles, search capacity alerts | `operations/BACKEND_SCALING.md`, `operations/ALERTS.md` | [MIP-2235] |
| A1.2 | Backups and recovery infrastructure | Partly | Railway backups; restore runbook | `operations/BACKUP_RESTORE.md` | [MIP-773] |
| A1.3 | Recovery plan tested | Partly | Restore drill on a fresh copy of production passed 2026-12-11; quarterly | `operations/BACKUP_RESTORE.md` | Open item, tracked in Genos ([MIP-773])   |
| C1.1 | Confidential information identified and protected | Partly | Classification, access guards, encryption of PII; content relies on host encryption | `compliance/08`, `operations/DATA_MAP.md` | [MIP-2284] |
| C1.2 | Confidential information disposed of | Partly | Retention jobs running since 2026-11-28; account deletion | `compliance/09` | [MIP-2281] |
| PI1.1 to PI1.5 | Processing integrity | n/a | Not in the proposed scope | none | Re-open if a buyer asks ([MIP-2277]) |
| P1.1 to P8.1 | Privacy | n/a | Not in the proposed scope (`compliance/00` §5). Privacy work is tracked under ISO A.5.34 | `operations/DATA_MAP.md`, `legal/` | Open item, tracked in Genos ([MIP-2277])                                   |

## 4. What unlocks the most controls

Done since writing: secrets rotated 2026-11-29 ([MIP-791], [MIP-733]); restore
drill passed 2026-12-11.

Open items, detail in Genos:

1. **[MIP-2645]**: about a dozen `Planned` rows.
2. **[MIP-2276]**: most remaining `Planned` rows.
3. **[MIP-773]**: A.5.30, A.8.13, A1.2, A1.3.
4. **[MIP-2272]**: A.5.3, A.8.4, A.8.32, CC8.1.
5. **[MIP-2647]**.
6. **[MIP-2246]**: A.5.19 to A.5.23, CC9.2.

## 5. Evidence plan

An auditor needs proof that a control *operated*. [MIP-2276] (not built) is to
store it. The **recurring** column is what the policies promise; none has a
recorded run yet, so before an audit keep only the cadences that will be run
(`00-isms-framework.md` §4).

| Evidence | Source | Frequency | Controls |
| --- | --- | --- | --- |
| CI and CodeQL results, required-check settings | GitHub | each merge; settings quarterly | A.8.25 to A.8.32, CC8.1 |
| Dependabot and audit results | GitHub, CI | monthly | A.8.8, CC7.1 |
| Access review: members, API keys, connected apps, console users | Genos Settings, consoles | quarterly | A.5.18, A.8.2, CC6.3 |
| Console MFA and members | consoles | quarterly | A.8.5, CC6.1 |
| Restore drill record | Railway, BACKUP_RESTORE | quarterly | A.8.13, A1.3 |
| Alert and `SecurityEvent` sample, incident and exercise records | Genos, mailbox, `operations/` | monthly; exercise yearly | A.5.24 to A.5.27, A.8.16, CC7.2 |
| Vendor review record | `operations/SUBPROCESSORS.md` | yearly | A.5.22, CC9.2 |
| Policy and risk review comments | Genos task comments | yearly and after incidents | A.5.1, A.5.36, CC3.4 |
| Retention job heartbeats and the period variables | Railway cron | monthly (an unset period still "succeeds") | A.8.10, C1.2 |
| Device checks | Ken's devices | yearly | A.7.7 to A.7.9, A.8.1 |

## 6. How this file stays current

A control changes status in the same PR that changes the control. The
yearly review (and each incident) re-reads every row; a row whose evidence
moved is fixed in the review PR. Exclusions are re-opened at the first
additional person, the first office and the first new vendor category. Never
put secrets, personal data or customer names in this file.

[MIP-682]: https://genosai.dev/workspace/tasks/project/1/task/1474
[MIP-733]: https://genosai.dev/workspace/tasks/project/1/task/1602
[MIP-773]: https://genosai.dev/workspace/tasks/project/1/task/1642
[MIP-774]: https://genosai.dev/workspace/tasks/project/1/task/1643
[MIP-775]: https://genosai.dev/workspace/tasks/project/1/task/1644
[MIP-791]: https://genosai.dev/workspace/tasks/project/1/task/1697
[MIP-2200]: https://genosai.dev/workspace/tasks/project/1/task/3292
[MIP-2235]: https://genosai.dev/workspace/tasks/project/1/task/3327
[MIP-2243]: https://genosai.dev/workspace/tasks/project/1/task/3335
[MIP-2246]: https://genosai.dev/workspace/tasks/project/1/task/3338
[MIP-2248]: https://genosai.dev/workspace/tasks/project/1/task/3340
[MIP-2251]: https://genosai.dev/workspace/tasks/project/1/task/3343
[MIP-2259]: https://genosai.dev/workspace/tasks/project/1/task/3351
[MIP-2262]: https://genosai.dev/workspace/tasks/project/1/task/3354
[MIP-2266]: https://genosai.dev/workspace/tasks/project/1/task/3358
[MIP-2267]: https://genosai.dev/workspace/tasks/project/1/task/3359
[MIP-2270]: https://genosai.dev/workspace/tasks/project/1/task/3362
[MIP-2271]: https://genosai.dev/workspace/tasks/project/1/task/3363
[MIP-2272]: https://genosai.dev/workspace/tasks/project/1/task/3364
[MIP-2275]: https://genosai.dev/workspace/tasks/project/1/task/3367
[MIP-2276]: https://genosai.dev/workspace/tasks/project/1/task/3368
[MIP-2277]: https://genosai.dev/workspace/tasks/project/1/task/3369
[MIP-2278]: https://genosai.dev/workspace/tasks/project/1/task/3370
[MIP-2280]: https://genosai.dev/workspace/tasks/project/1/task/3372
[MIP-2281]: https://genosai.dev/workspace/tasks/project/1/task/3373
[MIP-2284]: https://genosai.dev/workspace/tasks/project/1/task/3376
[MIP-2294]: https://genosai.dev/workspace/tasks/project/1/task/3386
[MIP-2984]: https://genosai.dev/workspace/tasks/project/1/task/4282
[MIP-2295]: https://genosai.dev/workspace/tasks/project/1/task/3387
[MIP-2296]: https://genosai.dev/workspace/tasks/project/1/task/3388
[MIP-2297]: https://genosai.dev/workspace/tasks/project/1/task/3389
[MIP-2303]: https://genosai.dev/workspace/tasks/project/1/task/3395
[MIP-2634]: https://genosai.dev/workspace/tasks/project/1/task/3738
[MIP-2635]: https://genosai.dev/workspace/tasks/project/1/task/3739
[MIP-2636]: https://genosai.dev/workspace/tasks/project/1/task/3740
[MIP-2637]: https://genosai.dev/workspace/tasks/project/1/task/3741
[MIP-2638]: https://genosai.dev/workspace/tasks/project/1/task/3742
[MIP-2639]: https://genosai.dev/workspace/tasks/project/1/task/3743
[MIP-2640]: https://genosai.dev/workspace/tasks/project/1/task/3744
[MIP-2641]: https://genosai.dev/workspace/tasks/project/1/task/3745
[MIP-2643]: https://genosai.dev/workspace/tasks/project/1/task/3747
[MIP-2645]: https://genosai.dev/workspace/tasks/project/1/task/3749
[MIP-2292]: https://genosai.dev/workspace/tasks/project/1/task/3384
[MIP-2647]: https://genosai.dev/workspace/tasks/project/1/task/3751
[MIP-2652]: https://genosai.dev/workspace/tasks/project/1/task/3756
[MIP-756]: https://genosai.dev/workspace/tasks/project/1/task/1625
