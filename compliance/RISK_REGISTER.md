# Genos risk register

> **DRAFT. Not approved.** Written 2026-11-24 for MIP-2275 (milestone MIP-2200).
> Internal document. Ken approves the scoring and the accepted risks; the
> approval is a dated comment on MIP-2275, and only then does the status line
> below change. Nothing here is published to customers; anything a customer,
> auditor or buyer will read is a draft for Ken and counsel.

| | |
| --- | --- |
| Status | Draft |
| Owner of every risk | Ken (sole operator; no second person exists) |
| Written | 2026-11-24 |
| Next review | 2027-02-24 (quarterly while the open items below are being closed), then yearly |
| Seeded from | the findings note "Findings: security and data posture, 2026-11-24" on MIP-2200 (§2 threat table, §4 ranked gaps), [`../operations/THREAT_MODEL.md`](../operations/THREAT_MODEL.md), [`../operations/DATA_MAP.md`](../operations/DATA_MAP.md) (MIP-2256, genos-docs PR 456), the policy set in this folder (MIP-2274, genos-docs PR 454) |
| Not read | Production values, Railway and vendor console settings. Where a rating depends on one it says `TBD (operator)`. |

This register is the *risk assessment and treatment plan* that ISO/IEC 27001
clause 6.1.2 and 6.1.3 ask for, and the risk assessment a SOC 2 auditor reads
for CC3.1 to CC3.4. [`CONTROLS.md`](CONTROLS.md) is the Statement of
Applicability and the SOC 2 control matrix; each risk below names the controls
that treat it, and each control gap there names the same task.

## 1. Method

**Likelihood** (over the next 12 months, given the controls that exist today):

| Score | Meaning |
| --- | --- |
| 1 | Rare: needs an unlikely chain of events |
| 2 | Unlikely: possible, no sign of it |
| 3 | Possible: happens to comparable services |
| 4 | Likely: automated attacks try it routinely against internet services |
| 5 | Almost certain: it is happening or will happen without a change |

**Impact** (to customers, to Genos, to Ken):

| Score | Meaning |
| --- | --- |
| 1 | Negligible: no customer data, no downtime beyond minutes |
| 2 | Minor: one member's data or under a few hours of degraded service |
| 3 | Moderate: one team's data, or a day of downtime, or a reportable event |
| 4 | Major: several teams' data, or every session forgeable, or loss of data with no restore |
| 5 | Severe: all customers' content or personal data exposed or lost; the company's trust is gone |

**Score** = likelihood × impact. **Rating:** 1 to 5 Low, 6 to 11 Medium, 12 to
19 High, 20 to 25 Critical. The scores are Ken's one-person judgement made on
the evidence in the findings note; an external review (MIP-2267, MIP-2278)
should move them.

**Treatment** (ISO 27001 clause 6.1.3): *Mitigate* (a task changes the
control), *Accept* (Ken signs it off with a reason and a review date),
*Transfer* (insurance or a vendor takes it; none yet), *Avoid* (stop doing the
thing). **Target** is the score expected once the linked task is done.

**AI agents as attackers** are treated as a faster, cheaper, tireless version of
every external threat (they read public source, spray credentials and walk ids at
machine speed). **AI agents as operators** (Genos's own coding and operations
agents) are treated in R-23.

## 2. Register

Sorted by current score. Ids are stable: never reuse one.

| Id | Risk | L | I | Score | Rating | Treatment | Task | Target | Controls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R-01 | **Unrotated secrets** after the Railway disclosure of 2026-10-21. `JWT_SECRET_KEY`, `FIELD_ENCRYPTION_KEYS`, `BLIND_INDEX_KEYS` and vendor keys are Unknown or Never rotated (`SECRETS_INVENTORY.md`); only `DATABASE_URL` was rotated (2026-11-21). A holder of `JWT_SECRET_KEY` forges a session for any user. | 3 | 5 | 15 | High | Mitigate | MIP-791, MIP-733 | 3 | A.8.24, A.5.17, A.5.14; CC6.1, CC6.7 |
| R-02 | **Account takeover without a second factor.** Phished, stuffed or breached passwords give full access; there is no TOTP or WebAuthn. | 4 | 4 | 16 | High | Mitigate | MIP-2239 | 8 | A.5.17, A.8.5; CC6.1, CC6.2 |
| R-03 | **Credential stuffing and spraying** on sign-in. The throttle counts per IP only; no per-account limit, no alert, no bot challenge. | 4 | 3 | 12 | High | Mitigate | MIP-2237, MIP-2235 | 6 | A.8.5, A.8.16; CC6.1, CC7.2 |
| R-04 | **Footholds survive a takeover or a reset.** A stolen session can create a 365-day API key or a webhook that outlives the victim's password reset; the owner is not emailed. | 3 | 4 | 12 | High | Mitigate | MIP-2240 | 6 | A.5.18, A.8.2; CC6.2, CC6.3 |
| R-05 | **Operator and vendor consoles taken over** (Railway, GitHub, Stripe, email, DNS): MFA status unrecorded, shell actions unaudited. One console login is every secret. | 3 | 5 | 15 | High | Mitigate | MIP-2280, MIP-2260, MIP-771 | 5 | A.5.15, A.8.2, A.8.15; CC6.1, CC6.3, CC7.2 |
| R-06 | **Retention is "forever" in practice.** The purge commands exist but `retention-purge`, `housekeeping-prune` and `purge-deleted-tasks` are not in the Railway IaC; personal data outlives its stated period (a privacy-law and trust risk). | 5 | 3 | 15 | High | Mitigate | MIP-2251, MIP-2252 | 4 | A.8.10, A.5.33, A.5.34; C1.2, P4.2, P4.3 |
| R-07 | **No evidence of security, no certification.** No external pen test, no certificate; buyers (Japan: ISMS; US: SOC 2) ask for proof and a lost deal is the realised impact. | 4 | 3 | 12 | High | Mitigate | MIP-2275, MIP-2276, MIP-2277, MIP-2267, MIP-2278 | 6 | A.5.35, A.5.36; CC4.1, CC2.3 |
| R-08 | **PII keyring and OAuth secrets in the wrong build or service.** The frontend build holds the PII keyring and runs install scripts; OAuth secrets sit on sockets. A malicious npm package could read the keys that decrypt every email. | 2 | 5 | 10 | Medium | Mitigate | MIP-2231 | 4 | A.8.4, A.8.25, A.5.21, A.8.24; CC6.1, CC8.1 |
| R-09 | **Supply chain**: npm, pip, Docker (floating base images), GitHub Actions, and the docs-to-plugin pipeline that publishes skills to customers' agents with a personal access token and no review step. | 3 | 4 | 12 | High | Mitigate | MIP-2269, MIP-2270, MIP-2231 | 6 | A.5.21, A.8.8, A.8.30, A.8.32; CC7.1, CC8.1, CC9.2 |
| R-10 | **Backup loss or unusable restore.** The Railway restore was never tested; no copy outside Railway; backup encryption attested only by a forum answer; no second operator holds recovery codes. | 2 | 5 | 10 | Medium | Mitigate | MIP-2248, MIP-773, MIP-2245 | 4 | A.8.13, A.5.30; A1.2, A1.3, CC9.1 |
| R-11 | **Erasures return after a restore.** A restored backup resurrects data a member asked to delete. | 3 | 3 | 9 | Medium | Mitigate | MIP-2249 | 3 | A.8.10, A.5.34; P4.3, P5.2 |
| R-12 | **One missed ownership guard harvested at machine speed.** Sequential integer ids; one route without a `scope_guards` check can be walked at about 1,500 requests/min before a human reads the burst-alert email. Detection only emails; nothing suspends a key. | 3 | 4 | 12 | High | Mitigate | MIP-2259, MIP-2267 | 6 | A.8.3, A.8.16, A.5.15; CC6.1, CC7.2 |
| R-13 | **Prompt injection through stored content** (task, note, chat, PR, calendar, skill text) steering the Genos agent. Fences and approval cards exist; the injection evals have never run against the model. | 3 | 3 | 9 | Medium | Mitigate | MIP-2264 | 6 | A.8.28, A.8.29, A.8.11; CC6.1, CC7.1 |
| R-14 | **Injected or bulk writes over MCP.** Write-scoped keys can run about 50 write tools without a person in the loop (bulk updates, whole-note replace). | 3 | 3 | 9 | Medium | Mitigate | MIP-2265 | 4 | A.8.3, A.8.28; CC6.1, CC6.6 |
| R-15 | **Bulk exfiltration** through MCP, REST v1 or export: plan limits off by default, no key or connection caps, no daily cap, the REST limit fails open. | 3 | 4 | 12 | High | Mitigate | MIP-2266, MIP-2259 | 6 | A.8.12, A.8.16, A.5.14; C1.1, CC6.7, CC7.2 |
| R-16 | **Customer content is plaintext** in Postgres and OpenSearch (messages, tasks, notes, AI history, Yjs documents). A database dump or a backup exposure reads it; disk encryption is attested only by a forum answer. | 2 | 5 | 10 | Medium | Accept (with MIP-2245 to attest the disk and decide) | MIP-2245 | 5 | A.8.24, A.5.12, A.8.13; C1.1, CC6.1 |
| R-17 | **Personal data copied to vendors.** Embeddings (OpenAI), LLM calls (Google Vertex AI), Stripe, Resend, PostHog receive personal data; retention, training terms and DPAs are `TBD (operator)`. | 3 | 3 | 9 | Medium | Mitigate | MIP-2246, MIP-2253, MIP-2255 | 6 | A.5.19 to A.5.23, A.5.34; CC9.2, P6.4, P6.5 |
| R-18 | **A Stripe subscription keeps billing after account deletion**, and `stripe_customer_id` is kept (decision 2026-11-02, MIP-874). To reproduce. | 3 | 2 | 6 | Medium | Mitigate | MIP-2254 | 2 | A.8.10, A.5.34; P4.3 |
| R-19 | **Short-lived tokens that are not short.** The access token lives 24 hours and survives logout; refresh-token reuse does not revoke the family; open sockets survive a reset or a cutoff; one shared HMAC lets collab (or any holder) mint a session. | 2 | 4 | 8 | Medium | Mitigate | MIP-2241, MIP-2242, MIP-2243 | 4 | A.8.5, A.5.17; CC6.1, CC6.2 |
| R-20 | **Weak passwords at signup and enumeration.** Signup skips the password validators and says the email exists; reset timing differs. | 4 | 2 | 8 | Medium | Mitigate | MIP-2238, MIP-2232 | 4 | A.5.17, A.8.5; CC6.1 |
| R-21 | **Flood or abuse of real-time services.** No server-side event limits, connection caps or document size cap on sockets and collab; no bot challenge on signup (denial of wallet). | 3 | 2 | 6 | Medium | Mitigate | MIP-2233, MIP-2235 | 3 | A.8.6, A.8.20; A1.1, CC6.6 |
| R-22 | **Location and metadata in files.** EXIF GPS is kept in uploads; avatars are public; the team owner sees members' IP and user agent. | 3 | 2 | 6 | Medium | Mitigate | MIP-2234, MIP-2252 | 2 | A.5.34, A.8.10; P4.1, P4.2 |
| R-23 | **AI coding and operations agents act beyond their brief** (a bad PR, a destructive command, a leaked secret in a log) and there is no second human to catch it. Compensating controls: owner-only merge, required CI, branch rules, briefs, permission modes. | 3 | 4 | 12 | High | Mitigate | MIP-2272, MIP-2260 | 6 | A.5.3, A.8.30, A.8.32; CC5.2, CC8.1 |
| R-24 | **One person is a single point of failure.** Owner unavailable (illness, device loss, lost recovery codes): no one can operate, rotate or restore; no procedure exists. | 2 | 5 | 10 | Medium | Mitigate | MIP-2248, MIP-773 | 6 | A.5.2, A.5.30, A.6.1 to A.6.5; A1.2, CC9.1 |
| R-25 | **Incident handling untested.** No exercise run, no legal advisor named, no published security contact or vulnerability-report route, no broadcast path to customers. | 3 | 3 | 9 | Medium | Mitigate | MIP-2262, MIP-775, MIP-729 | 4 | A.5.24 to A.5.27, A.6.8; CC7.3, CC7.4, CC7.5 |
| R-26 | **Automated reconnaissance of public source.** genos-api and genos-frontend are public; an attacker's agent diffs every merge for new bugs within minutes. Nothing relies on obscurity (CodeQL, route-access CI guard). | 4 | 2 | 8 | Medium | Accept (the repos stay public; MIP-2278 probes it) | MIP-2278, MIP-2267 | 6 | A.8.8, A.8.29; CC7.1 |
| R-27 | **Leaked API key** (`gnos_` keys are hashed, scoped, 90-day default) is not registered for GitHub secret scanning; not checkable from code. | 3 | 2 | 6 | Medium | Mitigate | MIP-2271 | 3 | A.5.17, A.8.12; CC6.1 |
| R-28 | **SSRF through webhooks, link titles, CIMD, GitHub or Google fetches.** Every outbound fetch goes through `outbound_url.fetch_public` (no redirects, private ranges refused); no unguarded fetch was found. | 1 | 4 | 4 | Low | Accept (re-check on every new fetch; the CI route guard and review cover it) | none | 4 | A.8.20, A.8.26; CC6.6 |
| R-29 | **Physical loss or theft of Ken's devices** (laptop, the Ubuntu desktop). Device security evidence is not recorded. | 2 | 4 | 8 | Medium | Mitigate (record disk encryption, screen lock, key storage) | none yet: file one under MIP-2200 when Ken confirms the facts | 4 | A.8.1, A.7.9, A.7.14; CC6.7 |
| R-30 | **Railway (the only host) fails or leaves.** No failover host; recovery time unmeasured. | 2 | 4 | 8 | Medium | Accept (cost of a second host outweighs it today); review at the first enterprise contract | MIP-2248, MIP-773 | 6 | A.5.29, A.5.30, A.8.14; A1.1, A1.2 |

## 3. Accepted risks (need Ken's signature)

Each accepted risk is reviewed on the date below and re-opened if its
assumption changes. Ken records the acceptance as a dated comment on MIP-2275.

| Id | Why it is acceptable now | Reviewed again |
| --- | --- | --- |
| R-16 | Application-level encryption of content would break search, the agent and Yjs; the control is disk encryption plus access control. MIP-2245 must first get written attestation from Railway, then Ken decides again. | 2027-02-24 |
| R-26 | The source stays public by decision; security does not depend on secrecy. | 2027-02-24 |
| R-28 | No unguarded fetch exists; a regression is caught by review and the route guard. | at every new outbound fetch |
| R-30 | A second host is out of proportion for one customer base; BACKUP_RESTORE and policy 10 cover data loss, not host outage. | at the first enterprise contract |

## 4. Reading the register against the certifications

- **ISO 27001** wants every risk treated or accepted by the risk owner, and a
  plan: this table is both. The treatment plan is the *Task* column; its
  status lives on each task (the register does not copy it, so it cannot go
  stale).
- **SOC 2** looks for CC3.2 (risks identified, including vendors and fraud),
  CC3.3 (fraud and incentives, here: one person with every privilege, R-23,
  R-05) and CC3.4 (changes that affect risk, re-reviewed on every new vendor
  or service, as the policy review cycle requires).
- **Residual high risks at 2026-11-24:** R-01, R-02, R-05, R-06, R-03, R-04,
  R-07, R-09, R-12, R-15, R-23. These are the order to work in; the first
  three tasks to move the needle are MIP-791 (rotate), MIP-2239 (2FA) and
  MIP-2280 (record console MFA).

## 5. How this file stays current

- **Review dates** are in the header; a review is a dated comment on MIP-2275
  and moves the date. MIP-2276 (evidence job) should report an overdue review.
- **A new risk** gets the next free id, a score, a treatment and a linked task
  in the same PR as the change that created it (a new vendor, a new endpoint
  class, a new data category). A *finding* from the pen test, a security
  event or a customer question is added here first.
- **When a task closes**, re-score the risk (the Target column is the
  expectation, not a fact) and note the evidence in `CONTROLS.md`.
- **Never put** values, secrets, customer names or personal data in this file.
