# Statement of Applicability (ISO/IEC 27001:2022) and SOC 2 control matrix

> **DRAFT. Not approved.** Written 2026-11-24 for MIP-2275 (milestone MIP-2200).
> Internal document. Ken approves the applicability decisions and exclusions;
> the approval is a dated comment on MIP-2275. Nothing here is published to
> customers. Anything a customer, auditor or buyer will read (a trust page, a
> questionnaire answer, a quoted control description) is a draft for Ken and
> counsel first.

| | |
| --- | --- |
| Status | Draft |
| Owner | Ken (sole operator) |
| Written | 2026-11-24 |
| Next review | 2027-02-24, then yearly and after every incident that exposed a gap |
| Built from | the policy set ([`README.md`](README.md), MIP-2274, genos-docs PR 454), the data map ([`../operations/DATA_MAP.md`](../operations/DATA_MAP.md), MIP-2256, genos-docs PR 456), [`RISK_REGISTER.md`](RISK_REGISTER.md), the findings note on MIP-2200 |
| Not read | Production values and console settings (Railway, GitHub org, vendors). A row that depends on one says `TBD (operator)`. |

**Merge order.** This file links the policies and the data map, so it merges
after genos-docs PR 454 and PR 456.

## 1. How to read it

- **Applicable** is `Yes`, `Partly` (part of the control is out of our hands or
  is the provider's) or `No` (excluded, with a reason).
- **Status** is `Met` (the control runs today and the evidence exists),
  `Partly` (it runs but a gap is open), `Gap` (the control is not yet in place),
  `Policy` (the rule is written; running evidence comes from MIP-2276), or
  `n/a` (excluded). It is honest, not aspirational: a gap is stated, with the
  task that closes it. An auditor reads the gap column first.
- **Evidence** is a place to look: a policy, a runbook, a code path, a CI job.
  Paths without a prefix are in genos-docs; `api:` is genos-api, `fe:`
  genos-frontend, `plat:` genos-platform, `sock:` genos-sockets, `collab:`
  genos-collab. **A dashboard screenshot is evidence only once MIP-2276 stores
  one**; until then the row says `TBD (operator)`.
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
| A.5.1 Policies for information security | Yes | Policy | A 13-policy set owned by Ken, reviewed yearly | `compliance/01` to `13`, `compliance/README.md` | Approval by Ken pending (MIP-2274) |
| A.5.2 Roles and responsibilities | Yes | Policy | One owner for every policy, incident lead, approver of every merge | `compliance/01` §2 | No second operator (R-24, MIP-2248, MIP-773) |
| A.5.3 Segregation of duties | Partly | Partly | One person holds every duty: compensating controls (required CI, owner-only merge of agent PRs, audit events, alerts) | `compliance/01` §5, `compliance/03` | Rulesets missing on private repos (MIP-2272); operator shell content not recorded (MIP-2260) |
| A.5.4 Management responsibilities | Yes | Policy | Ken is management; he approves policies and accepts risks in dated task comments | `compliance/01` | None beyond approval |
| A.5.5 Contact with authorities | Yes | Gap | Incident runbook says whom to notify (privacy regulator, police) | `operations/INCIDENT_RESPONSE.md` | No legal advisor named; no published security contact (MIP-729) |
| A.5.6 Contact with special interest groups | Partly | Partly | Dependabot, GitHub advisories and CodeQL are the feed; no membership of a group | `.github/dependabot.yml` per repo | Optional: subscribe to Railway and Vertex status and security notices (record in MIP-2276) |
| A.5.7 Threat intelligence | Partly | Partly | Threat model written for AI-agent attackers; advisories through Dependabot | `operations/THREAT_MODEL.md`, findings note | No scheduled review of threat sources (MIP-2278) |
| A.5.8 Information security in project management | Yes | Policy | Security lane (`genos-security` skill, `security-review`) on every change; tasks carry the Security tag | `compliance/03`, `.claude/skills/genos-security` | None |
| A.5.9 Inventory of information and other assets | Yes | Met | Asset inventory (accounts, services, repos, vendors) and the data map | `operations/ASSET_INVENTORY.md`, `operations/DATA_MAP.md`, `api:origin/data_map/model_field_classes.yaml` (CI test fails on an unclassified column) | Console settings `TBD (operator)` |
| A.5.10 Acceptable use of information and assets | Yes | Policy | Acceptable-use policy covers Ken's devices, accounts and AI agents | `compliance/13` | Device evidence not recorded (R-29) |
| A.5.11 Return of assets | No | n/a | One person; no staff to return assets. Re-open at the first hire or contractor | none | Add an off-boarding checklist before the first additional person |
| A.5.12 Classification of information | Yes | Policy | Four-class scheme; the data map classifies every model column `pii`, `content` or `none` | `compliance/08`, `operations/DATA_MAP.md` | Customer content is plaintext (R-16, MIP-2245) |
| A.5.13 Labelling of information | Partly | Partly | Documents carry a status line; classification is in the data map; no per-file labels (a one-person company has no need) | `compliance/08` | None |
| A.5.14 Information transfer | Yes | Partly | TLS everywhere (HSTS includes subdomains); email through Resend; encrypted vendor channels | `operations/EDGE_TLS_POLICY.md`, `compliance/04` | Vendor terms `TBD (operator)` (MIP-2246) |
| A.5.15 Access control | Yes | Partly | DRF default is `IsAuthenticated`, JWT only; API keys only under `/api/public/`; per-route ownership guards; CI guard fails an unguarded route | `api:apis/settings.py`, `api:origin/views/utils/scope_guards.py`, `operations/ACL_AUDIT.md`, `compliance/02` | See A.5.17, A.8.2 |
| A.5.16 Identity management | Yes | Met | One account per person; email verified; deletion anonymises and ends every credential | `compliance/02`, `api:origin/services/account_deletion.py`, `api:origin/services/credential_revocation.py` | None |
| A.5.17 Authentication information | Yes | Gap | Passwords hashed; tokens bound to the password hash; reset token 256-bit and hashed; refresh tokens rotate | `compliance/02`, `compliance/04`, `api:origin/views/common/auth_views.py` | No user 2FA (MIP-2239); signup skips validators (MIP-2238); unrotated secrets (MIP-791); 24 h token (MIP-2242) |
| A.5.18 Access rights | Yes | Partly | Team roles; removal rule cleans up keys, apps and invites; operator access is the owner only | `operations/MEMBER_MANAGEMENT.md`, `compliance/02` | Footholds survive a reset (MIP-2240); no scheduled access review (MIP-2276) |
| A.5.19 Information security in supplier relationships | Yes | Partly | Vendor register with data sent, region and risk | `operations/THIRD_PARTY_REVIEW.md`, `compliance/07` | Retention and training terms `TBD (operator)` (MIP-2246) |
| A.5.20 Security within supplier agreements | Yes | Gap | Standard vendor terms; DPAs to be accepted and recorded | `compliance/07` | Whether any DPA is accepted is `TBD (operator)` (MIP-2246) |
| A.5.21 Managing the ICT supply chain | Yes | Partly | Lockfiles, Dependabot, pip-audit, npm audit, Actions pinned to SHAs, gitleaks | `.github/workflows/ci.yml` and `secret-scan.yml` per repo, `compliance/03`, `compliance/06` | Nixpacks base images are not pinned; docs-to-plugin PAT (MIP-2270); build-time keyring (MIP-2231) |
| A.5.22 Monitoring and review of supplier services | Yes | Partly | Vendor review yearly and at every new vendor | `compliance/07`, `operations/THIRD_PARTY_REVIEW.md` | No evidence of a completed review yet (MIP-2276) |
| A.5.23 Information security for cloud services | Yes | Partly | Railway is the only host; a cloud-use section in the vendor policy; Vertex AI and Cloud Storage are the only Google use | `compliance/07`, `operations/RAILWAY_DEPLOY.md` | Railway attestations (SOC 2 report, encryption) held only as a forum answer (MIP-2245) |
| A.5.24 Incident management planning | Yes | Met | Runbook with roles, severities, steps and a contact list | `operations/INCIDENT_RESPONSE.md`, `compliance/12` | No exercise run (MIP-2262, MIP-775) |
| A.5.25 Assessment and decision on events | Yes | Met | Severity table; the `SecurityEvent` log and alert emails feed triage | `operations/INCIDENT_RESPONSE.md`, `operations/ALERTS.md`, `api:origin/models/common/security_event_models.py` | None |
| A.5.26 Response to incidents | Yes | Met | Runbook steps; `operator_cutoff` ends a member's credentials, audited | `operations/INCIDENT_RESPONSE.md`, `api:origin/services/credential_revocation.py` | No tenant suspend switch (deliberate); no broadcast path |
| A.5.27 Learning from incidents | Yes | Policy | A post-incident record and a policy review after each incident | `compliance/12`, `operations/MIP-617_CLOSEOUT.md` | No incident yet to show it ran |
| A.5.28 Collection of evidence | Yes | Partly | Append-only `SecurityEvent`; logs redacted; runbook says to snapshot before changing | `operations/INCIDENT_RESPONSE.md` | Operator shell content is not recorded (MIP-2260) |
| A.5.29 Information security during disruption | Yes | Partly | Daily and weekly Railway backups; restore runbook | `operations/BACKUP_RESTORE.md`, `compliance/10`, `compliance/11` | Restore never drilled (MIP-2248); no failover host |
| A.5.30 ICT readiness for business continuity | Yes | Gap | Continuity policy and rollback runbook | `compliance/11`, `operations/ROLLBACK.md` | Recovery time unmeasured; no copy outside Railway (MIP-773); owner-unavailable case has no procedure |
| A.5.31 Legal, statutory, regulatory and contractual requirements | Yes | Partly | Counsel reviews legal drafts; privacy and terms pages; counsel answers recorded | `legal/`, `compliance/09` | Privacy page still to name every processor (policy 07) |
| A.5.32 Intellectual property rights | Yes | Partly | Dependency licences visible in lockfiles; AI-generated code reviewed by the owner | `compliance/03` | No automated licence check (optional; add to MIP-2276 if a buyer asks) |
| A.5.33 Protection of records | Yes | Partly | Retention rules per data category; backups 27 days | `compliance/09`, `operations/DATA_MAP.md` | Purge crons not in IaC (R-06, MIP-2251) |
| A.5.34 Privacy and protection of PII | Yes | Partly | Data map; PII columns Fernet-encrypted with blind indexes; consent-gated analytics; thorough account deletion and export | `operations/DATA_MAP.md`, `legal/`, `api:origin/services/account_deletion.py` | Retention not running (MIP-2251); shorter periods (MIP-2252); Stripe after deletion (MIP-2254); erasures after a restore (MIP-2249) |
| A.5.35 Independent review of information security | Yes | Gap | A review by someone other than Ken: the pen test and the internal audit | `compliance/01` | No pen test booked (MIP-2267, MIP-2278, MIP-729); no independent internal audit (outsource, 1 to 2 days) |
| A.5.36 Compliance with policies, rules and standards | Yes | Policy | Yearly review recorded on each policy's task; the evidence job reports an overdue review | `compliance/README.md` | Evidence job not built (MIP-2276) |
| A.5.37 Documented operating procedures | Yes | Met | Runbooks for deploy, rollback, backup, incident, secrets, MCP OAuth, scheduler | `operations/` (RAILWAY_DEPLOY, ROLLBACK, BACKUP_RESTORE, INCIDENT_RESPONSE, SECRETS_INVENTORY, MCP_OAUTH_RUNBOOK, SCHEDULER) | None |

### A.6 People controls (8)

One person, no employees. Controls that govern an employment relationship are
excluded with that reason and must be re-opened for the first additional
person (employee, contractor or investor with access).

| Control | Appl. | Status | How we meet it | Evidence | Gaps |
| --- | --- | --- | --- | --- | --- |
| A.6.1 Screening | No | n/a | No staff. The sole operator is the founder. | none | Add background-check rules before the first hire |
| A.6.2 Terms and conditions of employment | No | n/a | No employees; the acceptable-use policy binds Ken and, in future, anyone given access | `compliance/13` | Signed acknowledgement for the first additional person |
| A.6.3 Awareness, education and training | Partly | Partly | Ken reads the policy set at each yearly review; the AI-agent threat model is part of it | `compliance/01`, `compliance/13` | Record the yearly review (MIP-2276) |
| A.6.4 Disciplinary process | No | n/a | One person | none | Needed at the first hire |
| A.6.5 Responsibilities after termination or change | No | n/a | No staff. Access removal for a member is covered by A.5.18 | `operations/MEMBER_MANAGEMENT.md` | Off-boarding checklist at the first hire |
| A.6.6 Confidentiality or non-disclosure agreements | Partly | Gap | Terms of service bind customers; no NDA with vendors or advisers on file | `legal/` | Counsel to say whether an NDA template is needed |
| A.6.7 Remote working | Yes | Partly | Ken works from his own devices; acceptable-use policy sets device rules | `compliance/13` | Device security evidence not recorded (R-29) |
| A.6.8 Information security event reporting | Yes | Met | Alerts email Ken; customers report through support; a published route is planned | `operations/ALERTS.md`, `compliance/12` | No published security contact (MIP-729) |

### A.7 Physical controls (14)

Genos has no office or data centre. Hosting is Railway's (its provider
attestations cover facilities); the only owned equipment is Ken's devices. So
7.1 to 7.6 and 7.11 to 7.12 are excluded, and 7.7 to 7.10, 7.13 and 7.14 are
applied to those devices only.

| Control | Appl. | Status | How we meet it | Evidence | Gaps |
| --- | --- | --- | --- | --- | --- |
| A.7.1 Physical security perimeters | No | n/a | No premises; data centres are Railway's | `operations/THIRD_PARTY_REVIEW.md` | Obtain Railway's attestation (MIP-2245) |
| A.7.2 Physical entry | No | n/a | No premises | none | None |
| A.7.3 Securing offices, rooms and facilities | No | n/a | No office; Ken works from home | none | None |
| A.7.4 Physical security monitoring | No | n/a | No premises | none | None |
| A.7.5 Protecting against physical and environmental threats | No | n/a | Provider's data centres; data survives through backups | `compliance/10` | None |
| A.7.6 Working in secure areas | No | n/a | No secure areas | none | None |
| A.7.7 Clear desk and clear screen | Yes | Policy | Screen lock and no unattended unlocked sessions, in the acceptable-use policy | `compliance/13` | Evidence `TBD (operator)` |
| A.7.8 Equipment siting and protection | Partly | Policy | Ken's devices only; home environment | `compliance/13` | Evidence `TBD (operator)` |
| A.7.9 Security of assets off-premises | Yes | Policy | All assets are portable devices; disk encryption required | `compliance/13` | Encryption status not recorded (R-29) |
| A.7.10 Storage media | Partly | Policy | No removable media in a workflow; backups are Railway's | `compliance/13`, `compliance/10` | None |
| A.7.11 Supporting utilities | No | n/a | Provider's | none | None |
| A.7.12 Cabling security | No | n/a | Provider's | none | None |
| A.7.13 Equipment maintenance | Partly | Policy | OS and tool updates on Ken's devices | `compliance/06`, `compliance/13` | Evidence `TBD (operator)` |
| A.7.14 Secure disposal or re-use of equipment | Yes | Policy | Wipe a device before it leaves Ken's hands | `compliance/13` | Evidence at the first disposal |

### A.8 Technological controls (34)

| Control | Appl. | Status | How we meet it | Evidence | Gaps |
| --- | --- | --- | --- | --- | --- |
| A.8.1 User endpoint devices | Yes | Policy | Ken's devices: disk encryption, screen lock, updates, no shared use | `compliance/13` | Evidence not recorded (R-29) |
| A.8.2 Privileged access rights | Yes | Partly | Only the owner has operator access; Django admin is disabled; ops endpoints behind tokens; operator commands and shells audited | `compliance/02`, `api:apis/urls.py` | Console MFA unrecorded (MIP-2280, MIP-771); shell content not recorded (MIP-2260) |
| A.8.3 Information access restriction | Yes | Met | Per-route ownership guards, a CI guard that fails an unguarded route, per-file media ACL, per-document ACL in collab, burst alert | `api:origin/views/utils/scope_guards.py`, `operations/ACL_AUDIT.md` (208 endpoints, closed) | A missed guard could be walked fast; detection only emails (MIP-2259) |
| A.8.4 Access to source code | Yes | Partly | Private repos under one GitHub org; owner is the only human writer; agents work on branches | `compliance/03` | Rulesets missing on private repos (MIP-2272); org 2FA not recorded (MIP-2280) |
| A.8.5 Secure authentication | Yes | Gap | JWT with refresh rotation and blacklist; password-hash-bound tokens; sign-in throttle 20/min and 300/h per IP, fail closed | `api:origin/views/common/auth_views.py`, `compliance/02` | No 2FA (MIP-2239); per-IP throttle only (MIP-2237); bot challenge (MIP-2235); sockets survive reset (MIP-2241) |
| A.8.6 Capacity management | Yes | Partly | Railway scaling; throttles; credit engine caps AI spend | `operations/BACKEND_SCALING.md` | No server-side limits on sockets or collab (MIP-2233) |
| A.8.7 Protection against malware | Partly | Partly | Servers are managed containers; uploads served by file ACL; Ken's devices use OS protection | `compliance/06` | No upload scanning (record the decision); endpoint evidence `TBD (operator)` |
| A.8.8 Management of technical vulnerabilities | Yes | Partly | Dependabot, pip-audit, npm audit, CodeQL, gitleaks on CI | `.github/workflows/ci.yml`, `codeql.yml`, `secret-scan.yml`, `.github/dependabot.yml`, `compliance/06` | No external pen test (MIP-2267, MIP-2278); secret-scanning push protection unrecorded (MIP-2271) |
| A.8.9 Configuration management | Yes | Partly | Infrastructure as code for Railway; production boot refuses dev keys, wildcard CORS and hosts | `api:.railway/railway.ts`, `plat:.railway/railway.ts`, `api:apis/settings.py` | Purge services missing from the IaC (MIP-2251); Nixpacks base images are not pinned |
| A.8.10 Information deletion | Yes | Partly | Account deletion anonymises and ends credentials; closed-team purge; purge commands exist | `api:origin/services/account_deletion.py`, `compliance/09` | Crons not scheduled (MIP-2251); erasures after restore (MIP-2249); Stripe (MIP-2254) |
| A.8.11 Data masking | Yes | Met | Logs redacted in all three backends; AST scan found no content in logger calls; no Sentry; gunicorn writes no access log | `compliance/05`, findings note §3 | None |
| A.8.12 Data leakage prevention | Yes | Partly | Export 5/h with alert; MCP 400/min; 24k-character result cap; egress tripwire on the agent | `operations/ALERTS.md`, `operations/MCP_SERVER.md` | Plan limits off by default, no daily or key caps, REST limit fails open (MIP-2266, MIP-2259) |
| A.8.13 Information backup | Yes | Partly | Daily and weekly Postgres backups, weekly uploads backup (Railway); dump restore rehearsed 2026-10-19 | `operations/BACKUP_RESTORE.md`, `compliance/10` | Railway restore never tested (MIP-2248); no off-Railway copy (MIP-773) |
| A.8.14 Redundancy of information processing facilities | Partly | Gap | One host, one region (Singapore); database redundancy is Railway's | `compliance/11` | No failover (accepted, R-30) |
| A.8.15 Logging | Yes | Partly | `SecurityEvent` rows (365 days), alert emails, redacted application logs | `compliance/05`, `operations/ALERTS.md` | Operator shell content not recorded (MIP-2260); Railway log retention unrecorded (MIP-2280) |
| A.8.16 Monitoring activities | Yes | Partly | Burst, export and sign-in alerts; uptime workflow | `operations/ALERTS.md`, `fe:.github/workflows/uptime.yml` | Nothing acts on an alert by itself (MIP-2259); no spray alert (MIP-2237) |
| A.8.17 Clock synchronization | Yes | Met | Provider-managed hosts; Ken's devices use NTP | `compliance/05` | None |
| A.8.18 Use of privileged utility programs | Partly | Partly | Operator shell access (`railway ssh`) by Ken only; production is read-only unless Ken says so | `compliance/02`, `compliance/03` | Shell content and direct database access not recorded (MIP-2260) |
| A.8.19 Installation of software on operational systems | Yes | Met | Software reaches production only through a built image from CI; no manual install | `compliance/03`, `compliance/06` | Nixpacks base images are not pinned |
| A.8.20 Networks security | Partly | Partly | Provider network; TLS; strict CSP; HSTS; Origin-checked cookie flows | `operations/EDGE_TLS_POLICY.md`, `fe:` CSP | No WAF or bot challenge (MIP-2235) |
| A.8.21 Security of network services | Partly | Partly | Railway edge and TLS are the provider's | `operations/EDGE_TLS_POLICY.md` | Railway attestation (MIP-2245) |
| A.8.22 Segregation of networks | Partly | Partly | Services are separate Railway services; Postgres and OpenSearch are private | `plat:.railway/railway.ts` | Record the exact network layout in MIP-2276 |
| A.8.23 Web filtering | No | n/a | No staff browsing estate; Ken's own devices | none | None |
| A.8.24 Use of cryptography | Yes | Partly | TLS; Fernet for PII and credentials; HMAC blind indexes; hashed tokens and keys; key inventory and rotation plan | `compliance/04`, `operations/SECRETS_INVENTORY.md` | Unrotated secrets (MIP-791, MIP-733); one shared HMAC (MIP-2243); content plaintext (MIP-2245) |
| A.8.25 Secure development life cycle | Yes | Met | Plan, isolate, build, verify, review, deliver flow with security lane; required CI | `compliance/03`, `.claude/skills/genos-dev-flow` | None |
| A.8.26 Application security requirements | Yes | Met | Security checklist for any new endpoint, auth, upload, webhook or fetch | `.claude/skills/genos-security`, `compliance/03` | None |
| A.8.27 Secure system architecture and engineering principles | Yes | Met | Fail-closed defaults, per-route guards, one outbound-fetch helper, no `dangerouslySetInnerHTML` | `api:apis/settings.py`, `api:origin/services/outbound_url.py`, findings note §3 | None |
| A.8.28 Secure coding | Yes | Met | Review (`code-review`, `security-review`), CodeQL, ruff, ESLint, tests first for bugs | `compliance/03`, `.github/workflows/codeql.yml` | Injection behaviour of the AI surface never measured (MIP-2264) |
| A.8.29 Security testing in development and acceptance | Yes | Partly | Full test suites in CI; route-access guard; migration guard | `.github/workflows/ci.yml`, `api:.github/workflows/migration-guard.yml` | No pen test, no AI red team (MIP-2267, MIP-2278); injection evals never run (MIP-2264) |
| A.8.30 Outsourced development | Yes | Policy | AI coding agents act on the owner's briefs only; every PR reviewed and merged by the owner; permission modes limit tools | `compliance/03`, `compliance/13` | Controls are procedural (R-23); no enforcement beyond briefs, modes and review |
| A.8.31 Separation of development, test and production environments | Yes | Met | Local docker stack and CI test databases are separate from production; production changes need the owner | `operations/ENVIRONMENTS.md`, `compliance/03` | None |
| A.8.32 Change management | Yes | Partly | One branch and PR per change; CI required; owner-only merge | `compliance/03`, `.github/workflows/ci.yml` | Branch ruleset still in evaluate mode; private repos have none (MIP-2272); no rollback evidence yet |
| A.8.33 Test information | Yes | Met | Tests use synthetic data; production data is not copied to tests; demo workspace is seeded text | `compliance/03` | None |
| A.8.34 Protection of information systems during audit testing | Yes | Policy | Audit and pen tests are read-only or on a copy; production writes need Ken's go | `compliance/06` | Pen test scope to be written (MIP-2267, MIP-2278) |

**Counts (2026-11-24, from the tables above):** 93 controls; 14 excluded
(`No`: A.5.11, four in A.6, eight in A.7, A.8.23), each with a reason; 79
applicable (`Yes` or `Partly`). Of the applicable controls, the status columns are the honest
picture: the readiness work is the list of gaps, not the list of controls.

## 3. SOC 2: Trust Services Criteria matrix

**Scope proposal (Ken decides, with MIP-2277).** The Security category (Common
Criteria CC1 to CC9) is mandatory. We propose Availability (A1) and
Confidentiality (C1) in the first report and defer Processing Integrity (PI1)
and Privacy (P) until a buyer asks, because the data map and retention work
(MIP-2251, MIP-2252) must run first. Deferred rows are listed so the work is
visible; they carry `Not in first report`.

| Criterion | Intent (short) | Status | How we meet it | Evidence | Gaps |
| --- | --- | --- | --- | --- | --- |
| CC1.1 | Commitment to integrity and ethical values | Policy | Policy 01 and 13 state the values and rules | `compliance/01`, `compliance/13` | Approval pending |
| CC1.2 | Board oversight independent of management | Partly | One owner; no board. Compensating: an outside reviewer (pen test, internal audit) | `compliance/01` §5 | No advisor board (A.5.35) |
| CC1.3 | Structure, authority and responsibility | Policy | Owner of every policy; roles named | `compliance/01` | No second operator (MIP-2248) |
| CC1.4 | Commitment to competence | Partly | Ken's skills and agent briefs; no hiring | `compliance/01`, `compliance/13` | Record the yearly training (MIP-2276) |
| CC1.5 | Accountability for responsibilities | Policy | Every policy has an owner and a review date | `compliance/README.md` | None |
| CC2.1 | Quality information for internal control | Partly | Alerts, `SecurityEvent` log, CI results, the evidence job (planned) | `operations/ALERTS.md` | Evidence job (MIP-2276) |
| CC2.2 | Internal communication of control responsibilities | Policy | Policies and agent briefs | `compliance/` | None |
| CC2.3 | External communication | Partly | Privacy page, terms, status via support; draft security page is for Ken and counsel | `legal/` | No published security contact (MIP-729); no status page |
| CC3.1 | Objectives specified | Policy | Policy 01 sets security objectives | `compliance/01` | None |
| CC3.2 | Risks identified and analysed | Met | [`RISK_REGISTER.md`](RISK_REGISTER.md) and the threat model | `compliance/RISK_REGISTER.md`, `operations/THREAT_MODEL.md` | Approval of scores pending |
| CC3.3 | Fraud risk considered | Partly | One person with every privilege is risk R-23 and R-05; audit events and alerts compensate | `compliance/RISK_REGISTER.md` | MIP-2260, MIP-2272 |
| CC3.4 | Changes that affect risk assessed | Policy | The register is updated with every new vendor, service or data category | `compliance/RISK_REGISTER.md` §5 | None |
| CC4.1 | Ongoing and separate evaluations | Partly | CI, CodeQL, audits, alerts | `.github/workflows/` | No independent evaluation yet (A.5.35) |
| CC4.2 | Deficiencies communicated and corrected | Partly | Every gap is a Genos task under MIP-2200 or MIP-682 | Genos tasks in this register | None |
| CC5.1 | Control activities selected to mitigate risk | Met | The matrix and register | `compliance/CONTROLS.md`, `compliance/RISK_REGISTER.md` | None |
| CC5.2 | General controls over technology | Met | Required CI, secure development, owner-only merge | `compliance/03` | MIP-2272 |
| CC5.3 | Controls deployed through policies | Policy | Policy set | `compliance/README.md` | Approval pending |
| CC6.1 | Logical access security | Partly | Fail-closed auth, ownership guards, encryption of PII and credentials | `api:apis/settings.py`, `compliance/02`, `compliance/04` | MIP-2239, MIP-2237, MIP-791, MIP-2231 |
| CC6.2 | User registration and credential issuance | Partly | Email verification; credentials ended on reset and deletion | `compliance/02` | MIP-2238, MIP-2240 |
| CC6.3 | Access authorized, modified and removed | Partly | Member removal rule; operator cutoff | `operations/MEMBER_MANAGEMENT.md` | MIP-2240, MIP-2276 (access review) |
| CC6.4 | Physical access | n/a | Hosting is Railway's (carve-out); Ken's devices (A.7.x) | `operations/THIRD_PARTY_REVIEW.md` | Railway attestation (MIP-2245) |
| CC6.5 | Disposal of data and equipment | Partly | Account deletion, purge commands, device wipe | `compliance/09`, `compliance/13` | MIP-2251 |
| CC6.6 | Protection against external threats | Partly | Throttles, CSP, SSRF guard, kill switches | `api:origin/services/outbound_url.py` | MIP-2235, MIP-2233 |
| CC6.7 | Transmission, movement and removal of information | Partly | TLS; export limits; egress tripwire | `operations/EDGE_TLS_POLICY.md`, `operations/ALERTS.md` | MIP-2266 |
| CC6.8 | Prevention of unauthorized software | Met | Software reaches production only through CI builds; lockfiles; gitleaks | `compliance/03` | MIP-2269 |
| CC7.1 | Detection of vulnerabilities and configuration changes | Partly | Dependabot, audits, CodeQL, migration guard | `compliance/06` | MIP-2267, MIP-2278, MIP-2271 |
| CC7.2 | Monitoring for anomalies | Partly | Burst, export and sign-in alerts | `operations/ALERTS.md` | MIP-2259, MIP-2237, MIP-2260 |
| CC7.3 | Security events evaluated | Met | Severity table in the runbook | `operations/INCIDENT_RESPONSE.md` | None |
| CC7.4 | Incident response | Partly | Runbook, cutoff, restore | `operations/INCIDENT_RESPONSE.md` | MIP-2262, MIP-775 |
| CC7.5 | Recovery from incidents | Partly | Backups, rollback runbook | `operations/BACKUP_RESTORE.md`, `operations/ROLLBACK.md` | MIP-2248 |
| CC8.1 | Change management | Partly | PR, CI, owner merge; migration guard | `compliance/03` | MIP-2272 |
| CC9.1 | Business disruption risk mitigation | Partly | Backups, continuity policy | `compliance/10`, `compliance/11` | MIP-773, MIP-2248 |
| CC9.2 | Vendor and partner risk | Partly | Vendor register and policy | `operations/THIRD_PARTY_REVIEW.md`, `compliance/07` | MIP-2246 |
| A1.1 | Capacity monitored and managed | Partly | Railway scaling, throttles, credit engine | `operations/BACKEND_SCALING.md` | MIP-2233 |
| A1.2 | Environmental protections, backups, recovery infrastructure | Partly | Railway backups; restore runbook | `operations/BACKUP_RESTORE.md` | MIP-2248, MIP-773 |
| A1.3 | Recovery plan tested | Gap | Dump restore rehearsed 2026-10-19; Railway restore not tested | `operations/BACKUP_RESTORE.md` | MIP-2248 |
| C1.1 | Confidential information identified and protected | Partly | Classification, ownership guards, encryption of PII; content plaintext | `compliance/08`, `operations/DATA_MAP.md` | MIP-2245, MIP-2266 |
| C1.2 | Confidential information disposed of | Partly | Retention policy, purge commands, account deletion | `compliance/09` | MIP-2251, MIP-2252 |
| PI1.1 to PI1.5 | Processing integrity (quality, inputs, processing, outputs, storage) | Not in first report | Tests, validation, transactions; no PI-specific report | `.github/workflows/ci.yml` | Decide with MIP-2277 |
| P1.1 | Privacy notice | Not in first report | Privacy page (live text in `fe:src/lp/PrivacyPage.tsx`); counsel reviews | `legal/` | Counsel |
| P2.1 | Choice and consent | Not in first report | Consent-gated analytics; consent banner for EU and UK (counsel 2026-11-21) | `legal/` | Counsel |
| P3.1, P3.2 | Collection limited and explicit consent | Not in first report | Data map; minimisation principle | `operations/DATA_MAP.md` | MIP-2252 |
| P4.1 to P4.3 | Use, retention and disposal | Not in first report | Retention policy; deletion | `compliance/09` | MIP-2251, MIP-2252, MIP-2254 |
| P5.1, P5.2 | Access and correction | Not in first report | Profile editing, account export, deletion | `operations/DATA_MAP.md` | MIP-2249 |
| P6.1 to P6.7 | Disclosure and notification, incl. vendors and breach notice | Not in first report | Vendor register; incident runbook | `compliance/07`, `compliance/12` | MIP-2246 |
| P7.1 | Quality of personal information | Not in first report | Members edit their own data | `operations/DATA_MAP.md` | None |
| P8.1 | Privacy inquiries and complaints | Not in first report | Support email | `legal/` | No documented process |

## 4. Gaps in one list (for Ken's priority)

Everything marked `Gap` or `Partly` above resolves to a task. The tasks that
unlock the most controls, in order: MIP-791 (rotate secrets: A.8.24, A.5.17,
CC6.1), MIP-2239 (2FA: A.5.17, A.8.5, CC6.1), MIP-2280 (console MFA and
settings: A.8.2, A.8.4, A.8.15), MIP-2251 (schedule the purge crons: A.8.10,
A.5.33, C1.2, P4.x), MIP-2248 and MIP-773 (restore drill and off-Railway
copy: A.8.13, A.5.30, A1.2, A1.3), MIP-2246 (vendor terms and DPAs: A.5.19 to
A.5.23, CC9.2), MIP-2272 (rulesets: A.5.3, A.8.4, A.8.32, CC8.1), and
MIP-2276 (the evidence job that turns every `Policy` row into `Met`).

## 5. Evidence plan

An auditor needs proof that a control *operated*, not that it exists. Policy
evidence rows marked `Policy` become `Met` only when MIP-2276 stores the
artefact. Plan (owner: Ken; the collection job is MIP-2276):

| Evidence | Source | Frequency | Controls |
| --- | --- | --- | --- |
| CI and CodeQL results, required-check settings | GitHub | each merge; settings screenshot quarterly | A.8.25 to A.8.32, CC8.1 |
| Dependabot and audit results | GitHub, CI | monthly | A.8.8, CC7.1 |
| Access review: members, API keys, connected apps, console users | Genos Settings, consoles | quarterly | A.5.18, A.8.2, CC6.3 |
| Console MFA status | Railway, GitHub, Stripe, email, DNS | quarterly | A.8.5, CC6.1 |
| Backup and restore drill record | Railway, BACKUP_RESTORE | quarterly (first drill MIP-2248) | A.8.13, A1.3 |
| Alert and `SecurityEvent` sample, incident log | Genos, mailbox | monthly | A.8.15, A.8.16, CC7.2 |
| Vendor review record | THIRD_PARTY_REVIEW | yearly | A.5.22, CC9.2 |
| Policy and risk review comments | Genos task comments | yearly and after incidents | A.5.1, A.5.36, CC3.4 |
| Purge run logs | Railway cron | daily once MIP-2251 lands | A.8.10, C1.2 |
| Device checks: disk encryption, lock, updates | Ken's devices | yearly | A.8.1, A.7.7 to A.7.9 |

## 6. How this file stays current

A control changes status in the same PR that changes the control. The
yearly review (and each incident) re-reads every row; a row whose evidence
moved is fixed in the review PR. Exclusions are re-opened at the first
additional person, the first office and the first new vendor category. Never
put secrets, personal data or customer names in this file.
