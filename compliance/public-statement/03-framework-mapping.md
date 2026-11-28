# Framework mapping: what Genos does, against public guidance (internal; approved by Ken and counsel on 2026-11-24)

> **Internal, not for customers. The public sentence it supports was approved by Ken and counsel on 2026-11-24.** Written 2026-11-24
> (MIP-2284 step 2). Index: [`README.md`](README.md). It reuses the risk
> register and control map ([`../RISK_REGISTER.md`](../RISK_REGISTER.md),
> [`../CONTROLS.md`](../CONTROLS.md), MIP-2275) and the policy set
> ([`../README.md`](../README.md), MIP-2274, still Draft).

## What this mapping supports, and what it does not

It supports one public sentence: **"Genos is built and run with reference to"**
these three sources. That is a statement about what the team looks at when it
decides. It is **not** a claim of compliance, conformance or a level.

| Source | Version read | What we did | What we did not do |
| --- | --- | --- | --- |
| IPA, 中小企業の情報セキュリティ対策ガイドライン | 第4.0版, 2026-03-27 | Answered the 25 diagnosis items from evidence ([`01-…`](01-security-action-self-diagnosis.md)); checked the five-article policy sample (付録2) | Read the 本編 line by line. Appendices 4 to 8 are mapped by title only (below) |
| OWASP ASVS | 5.0.0, 2025-05-30 | Mapped the 17 chapters to Genos controls and gaps | A requirement-by-requirement assessment. We did not read OWASP's level 1 and 2 definitions for this task, so **no level is claimed**. The mapping is the first pass of one |
| NIST CSF 2.0 | CSWP 29, 2024-02-26 | Mapped all 22 categories in the six functions | Set profiles or tiers |

Status words below: **In place** (a control exists and is evidenced in the repo
or a doc), **Partly** (exists with a stated gap), **Gap** (not yet; the task is
named), **Vendor** (the host or vendor provides it; it is their statement, not a
Genos control), **N/A**. "Evidence" is a file in this repo, or a code path
named as `repo:path`; where a policy is the evidence it is still Draft until
Ken approves MIP-2274. Production and console values were **not** read.

## 1. IPA 中小企業の情報セキュリティ対策ガイドライン 4.0

### The 25 diagnosis items

Mapped one by one in [`01-security-action-self-diagnosis.md`](01-security-action-self-diagnosis.md).
Summary: Part 1 基本的対策 (items 1 to 6) is partly in place (software
updates and backups are controls in the repos, but the device and console
facts are Ken's to confirm); Part 2 従業員としての対策 (7 to 17) depends on Ken's
devices and workplace, which the repos cannot show; Part 3 組織としての対策
(18 to 25) is in place for the website and partly for vendors, the written
rules and incident preparation (the rules and the vendor facts wait for
Ken's approval and answers).

### The appendix tools

Appendix titles are from the guideline's page (read 2026-11-24). Only 付録2 and
付録3 were read in full for this task.

| IPA appendix | Genos counterpart | Status |
| --- | --- | --- |
| 付録2 情報セキュリティ基本方針（サンプル） | [`02-basic-policy-public.md`](02-basic-policy-public.md) | In place as a draft |
| 付録3 5分でできる！情報セキュリティ自社診断 | [`01-…`](01-security-action-self-diagnosis.md) | Pre-filled; Ken answers |
| 付録5 情報セキュリティ関連規程（サンプル） | The 13 policies, [`../README.md`](../README.md) | Draft (MIP-2274) |
| 付録6 資産管理台帳（サンプル） | [`../../operations/ASSET_INVENTORY.md`](../../operations/ASSET_INVENTORY.md), [`SECRETS_INVENTORY.md`](../../operations/SECRETS_INVENTORY.md), [`DATA_MAP.md`](../../operations/DATA_MAP.md) | In place; MFA column still `TBD (operator)` (MIP-2280) |
| 付録7 中小企業のためのクラウドサービス安全利用の手引き | [`../07-vendor-management.md`](../07-vendor-management.md), [`SUBPROCESSORS.md`](../../operations/SUBPROCESSORS.md) | Partly: the register's vendor-side facts need Ken's answers (MIP-2246) |
| 付録8 中小企業のためのセキュリティインシデント対応の手引き | [`../12-incident-response.md`](../12-incident-response.md), [`INCIDENT_RESPONSE.md`](../../operations/INCIDENT_RESPONSE.md) | Partly: no exercise yet (MIP-2262) |
| 付録4 情報セキュリティハンドブック（ひな形） | None. One operator: [`../13-acceptable-use.md`](../13-acceptable-use.md) is the rule for people and agents | Gap, becomes useful with a second person |
| 付録1 セキュリティ人材の確保・育成 | None | N/A for one operator |

## 2. OWASP ASVS 5.0, chapter by chapter

Read at <https://asvs.owasp.org/> and the chapter files of
<https://github.com/OWASP/ASVS/tree/master/5.0/en> (2026-11-24). Code paths are
the ones named in the policies, the questionnaire pack and the existing
`/security` page copy, which cite their own evidence.

| ASVS chapter | What Genos does | Evidence | Status and gaps |
| --- | --- | --- | --- |
| V1 Encoding and Sanitization | Django ORM for queries; strict CSP with no inline or eval scripts; no `dangerouslySetInnerHTML`; stored text fenced before it reaches the AI model | [P03 §5](../03-change-management-and-secure-development.md), [QUESTIONNAIRE AIS-05](../QUESTIONNAIRE.md), `api:origin/search_engine/agent/model_fence.py` | In place |
| V2 Validation and Business Logic | DRF serializers; upload limits per tier; throttles on sign-in, public API, export | [QUESTIONNAIRE AIS-07](../QUESTIONNAIRE.md), `api:origin/views/utils/upload_limits.py` | Partly: no per-account sign-in limit (MIP-2237) |
| V3 Web Frontend Security | CSP, `frame-ancestors 'none'`, HSTS with subdomains, Secure cookies | [EDGE_TLS_POLICY](../../operations/EDGE_TLS_POLICY.md), `api:apis/settings.py` | In place; TLS minimum version is a dashboard decision still open |
| V4 API and Web Service | JWT-only API; API keys valid only under `/api/public/`; production refuses a wildcard CORS entry or `ALLOWED_HOSTS` | [P01 §3](../01-information-security-policy.md), [P02 §2](../02-access-control.md) | In place |
| V5 File Handling | Type allowlist and content sniffing on uploads; absolute 200 MiB ceiling; `/media/` checks the owning object's ACL | [THREAT_MODEL](../../operations/THREAT_MODEL.md) (uploads, media) | Partly: no malware scanning; files not encrypted by the app (volume encryption is the host's) |
| V6 Authentication | Salted PBKDF2 hashes; throttled sign-in failing closed; password reset ends every session | [P02 §2, §4](../02-access-control.md), `api:origin/views/common/auth_views.py` | Partly: no user 2FA (MIP-2239); signup applies only min length 8 (MIP-2238) |
| V7 Session Management | Access token 24 h, refresh 7 days, rotated and blacklisted; sign-out revokes the family; JWT bound to the password hash | [P02 §2](../02-access-control.md) | Partly: 24 h is long (MIP-2242); open sockets survive a reset (MIP-2241) |
| V8 Authorization | `scope_guards` on every route; CI fails an unguarded route; ACL audit of 208 endpoints closed | [ACL_AUDIT](../../operations/ACL_AUDIT.md), `api:origin/views/utils/scope_guards.py` | In place |
| V9 Self-contained Tokens | HMAC-signed JWT, hashed API-key and OAuth tokens | [P04 §2](../04-cryptography-and-key-management.md) | Partly: one shared HMAC lets any service holding it mint a session (MIP-2243) |
| V10 OAuth and OIDC | MCP OAuth with PKCE (S256), one resource per token, hashed tokens, refresh-token reuse ends the chain | [MCP_OAUTH](../../operations/MCP_OAUTH.md), [P02 §2](../02-access-control.md) | In place |
| V11 Cryptography | Fernet (field encryption) with a rotatable key list; HMAC blind index; no home-made algorithms | [P04](../04-cryptography-and-key-management.md), `api:origin/services/crypto.py` | Partly: keys unrotated after Railway's 2026-10-21 notice (MIP-791, MIP-733); no escrow (MIP-773); customer content not encrypted by the app (MIP-2245) |
| V12 Secure Communication | HTTPS with HSTS on every public host; internal calls over Railway's private network with signed secrets | [EDGE_TLS_POLICY](../../operations/EDGE_TLS_POLICY.md), [P04 §2](../04-cryptography-and-key-management.md) | In place; Railway states TLS 1.2 or 1.3 and WireGuard on its private network (Vendor) |
| V13 Configuration | Production refuses to boot on dev keys, wildcard CORS or hosts; secrets only in Railway variables; lockfiles | [P04 §3](../04-cryptography-and-key-management.md), [P06 §4](../06-vulnerability-management.md) | Partly: floating base images (MIP-2269); PII keyring in the frontend build environment (MIP-2231) |
| V14 Data Protection | Classification, data map, retention and deletion, account deletion and export | [P08](../08-data-classification.md), [P09](../09-retention-and-deletion.md), [DATA_MAP](../../operations/DATA_MAP.md) | Partly: the purge crons are not running (MIP-2251); export does not hold everything |
| V15 Secure Coding and Architecture | Required `pip-audit`, `npm audit`, `gitleaks`; Dependabot; Actions pinned to a SHA; reviewed PR for every change | [P03 §3](../03-change-management-and-secure-development.md), [P06 §2](../06-vulnerability-management.md) | In place for the public repos; private repos have no ruleset (MIP-2272) |
| V16 Security Logging and Error Handling | Append-only `SecurityEvent`; log redaction in the three backends; alert emails to the owner | [P05](../05-logging-and-monitoring.md), [ALERTS](../../operations/ALERTS.md) | Partly: no spray alert (MIP-2235); a hand-typed operator shell line writes no audit row (MIP-2260) |
| V17 WebRTC | The product has no WebRTC | `grep` of genos-frontend `src/` for `RTCPeerConnection` and `WebRTC` found nothing, 2026-11-24 | N/A |

**OWASP Top 10 (2025)** is the shorter list the same controls answer. The
categories as published at <https://top10.owasp.org/2025>: A01 Broken Access
Control (V8 above), A02 Security Misconfiguration (V13), A03 Software Supply
Chain Failures (V15; Dependabot, pinned Actions, lockfiles; open: floating base
images and the docs-to-plugin publish step, MIP-2269, MIP-2270), A04
Cryptographic Failures (V11, V12), A05 Injection (V1), A06 Insecure Design
(threat model and risk register), A07 Authentication Failures (V6, V7), A08
Software or Data Integrity Failures (V15, V9), A09 Security Logging and Alerting
Failures (V16), A10 Mishandling of Exceptional Conditions (error handling in
V16; not assessed separately).

## 3. NIST CSF 2.0, function and category

Six functions and 22 categories, from CSWP 29 (<https://doi.org/10.6028/NIST.CSWP.29>,
2024-02-26, read 2026-11-24).

| Category | What Genos does | Evidence | Status and gaps |
| --- | --- | --- | --- |
| **GOVERN** | | | |
| GV.OC Organizational Context | Scope, stakeholders, legal drafts with counsel | [`../README.md`](../README.md), [`../../legal/`](../../legal/) | Partly: legal duties are tracked with counsel ([P01 §7](../01-information-security-policy.md)); the policy set itself has no counsel review yet |
| GV.RM Risk Management Strategy | Risk register with likelihood, impact, treatment, task; yearly and incident-driven re-ranking | [`RISK_REGISTER.md`](../RISK_REGISTER.md), [P01 §4](../01-information-security-policy.md) | In place (Draft; scores need Ken's approval) |
| GV.RR Roles, Responsibilities, Authorities | One owner for everything; agents act under written briefs | [P01 §2](../01-information-security-policy.md), [P03 §4](../03-change-management-and-secure-development.md) | Partly: no backup operator (MIP-2248, MIP-773) |
| GV.PO Policy | 13 policies with owner, review date and gaps | [`../README.md`](../README.md) | Draft until MIP-2274 is approved |
| GV.OV Oversight | Yearly findings review (last 2026-11-24); a scheduled evidence job is the missing half | [P01 §8](../01-information-security-policy.md) | Partly: evidence job not built (MIP-2276) |
| GV.SC Supply Chain Risk Management | Vendor register with data sent, region, retention, DPA status; vendors' own pages read 2026-11-24; Railway states that it holds a SOC 2 Type II report (Vendor; the report is not yet read) | [`SUBPROCESSORS.md`](../../operations/SUBPROCESSORS.md), [P07](../07-vendor-management.md) | Partly: DPA acceptance and several vendor facts are Ken's to confirm (MIP-2246) |
| **IDENTIFY** | | | |
| ID.AM Asset Management | Inventories of services, accounts, repos, secrets and data | [`ASSET_INVENTORY.md`](../../operations/ASSET_INVENTORY.md), [`SECRETS_INVENTORY.md`](../../operations/SECRETS_INVENTORY.md), [`DATA_MAP.md`](../../operations/DATA_MAP.md) | In place; MFA column and rotation dates incomplete |
| ID.RA Risk Assessment | Threat model from code; vulnerability sources ranked; findings note | [`THREAT_MODEL.md`](../../operations/THREAT_MODEL.md), [P06](../06-vulnerability-management.md) | In place; no external penetration test yet (MIP-2278, MIP-2267) |
| ID.IM Improvement | Incident learning step; gap lists with tasks in every policy | [P12](../12-incident-response.md) | Partly: no exercise yet (MIP-2262) |
| **PROTECT** | | | |
| PR.AA Identity Management, Authentication, Access Control | Named accounts, least privilege, `scope_guards`, API-key and OAuth scoping, quarterly access review | [P02](../02-access-control.md) | Partly: no user 2FA (MIP-2239); console MFA not recorded (MIP-2280) |
| PR.AT Awareness and Training | One person reads the runbooks; every agent brief carries the security rules | [P01 §6](../01-information-security-policy.md) | Partly: no exercise, no external material followed |
| PR.DS Data Security | Field encryption, hashes, TLS, classification, retention, backups | [P04](../04-cryptography-and-key-management.md), [P08](../08-data-classification.md), [P09](../09-retention-and-deletion.md), [P10](../10-backup-and-recovery.md) | Partly: customer content not encrypted by the app; no copy outside Railway (MIP-2245, MIP-773) |
| PR.PS Platform Security | Locked dependencies, pinned Actions, boot-time config checks, required CI, agent isolation | [P03](../03-change-management-and-secure-development.md), [P06 §4](../06-vulnerability-management.md) | Partly: floating base images (MIP-2269) |
| PR.IR Technology Infrastructure Resilience | Railway private network; rollback by redeploy or revert; tools can be switched off without a deploy | [ROLLBACK](../../operations/ROLLBACK.md), [P03 §2](../03-change-management-and-secure-development.md) | Partly: single provider, single region choice not confirmed (Q-REGION-DB) |
| **DETECT** | | | |
| DE.CM Continuous Monitoring | Security event log, alert emails, CodeQL and audits on a schedule | [P05](../05-logging-and-monitoring.md), [ALERTS](../../operations/ALERTS.md) | Partly: alerts go to one mailbox; nobody covers when the owner is away |
| DE.AE Adverse Event Analysis | Alerts for bursts and failures; analysis by the owner | [ALERTS](../../operations/ALERTS.md) | Partly: no per-account spray alert (MIP-2235) |
| **RESPOND** | | | |
| RS.MA Incident Management | Roles, severities, runbook | [P12](../12-incident-response.md), [INCIDENT_RESPONSE](../../operations/INCIDENT_RESPONSE.md) | Partly: never exercised |
| RS.AN Incident Analysis | Assessment and evidence steps; append-only events | [P12](../12-incident-response.md) | Partly: no audit row for hand-typed operator commands (MIP-2260) |
| RS.CO Incident Response Reporting and Communication | Who to tell and when; counsel for breach questions | [P12 §6](../12-incident-response.md) | Gap: no named legal advisor; disclosure wording undecided (Q-DISCLOSE) |
| RS.MI Incident Mitigation | Kill switches (`AGENT_DISABLED_TOOLS`), operator cutoff, rotate-and-redeploy procedure | [P03 §2](../03-change-management-and-secure-development.md), [SECRETS_INVENTORY](../../operations/SECRETS_INVENTORY.md) | In place; no tenant-suspend switch by design |
| **RECOVER** | | | |
| RC.RP Incident Recovery Plan Execution | Restore from a Railway backup or a dump, with a verification list; rollback | [P10 §3](../10-backup-and-recovery.md), [BACKUP_RESTORE](../../operations/BACKUP_RESTORE.md) | Partly: no timed restore from a Railway backup (MIP-2248); erasures not replayed after a restore (MIP-2249) |
| RC.CO Incident Recovery Communication | Same path as RS.CO | [P12 §6](../12-incident-response.md) | Gap, as RS.CO |

## 4. What this shows

- **Strongest:** access control and tenant isolation, change management with
  required checks, dependency and secret scanning, the written inventories and
  the vendor register, and incident and recovery runbooks.
- **Weakest:** anything that depends on a second person or on Ken's own
  devices; the unrotated secrets (MIP-791, MIP-733); no user 2FA (MIP-2239); no
  external penetration test (MIP-2278); no exercise of the incident runbook
  (MIP-2262).
- **No new gaps were found by this mapping.** Every gap above already has a
  task named in the policy set or the risk register. The two out-of-date
  evidence lines are listed at the end of
  [`01-…`](01-security-action-self-diagnosis.md).
