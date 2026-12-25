# Genos risk register

> **DRAFT. Not approved.** Written 2026-11-24, **re-scored 2026-11-29**, for [MIP-2275] (milestone [MIP-2200]).
> Rows R-04, R-15, R-25 and R-31 were re-worded later on 2026-11-29, after the
> incident-drill fixes merged ([MIP-2634]); **their scores were not re-set**
> (Ken's call), and whether those fixes are deployed was not checked.
> Detail of open items is kept in Genos (2026-12-11); scores were not re-set.
> Internal document. Ken approves the scoring and the accepted risks; the
> approval is a dated comment on [MIP-2275], and only then does the status line
> below change. Nothing here is published to customers; anything a customer,
> auditor or buyer will read is a draft for Ken and counsel.

| | |
| --- | --- |
| Status | Draft |
| Owner of every risk | Ken (sole operator; no second person exists) |
| Written | 2026-11-24; updated 2026-11-29 |
| Next review | 2027-02-28 (quarterly while the open items below are being closed), then yearly |
| Seeded from | the findings note "Findings: security and data posture, 2026-11-24" on [MIP-2200] (§2 threat table, §4 ranked gaps), [`../operations/THREAT_MODEL.md`](../operations/THREAT_MODEL.md), [`../operations/DATA_MAP.md`](../operations/DATA_MAP.md), the policies in this folder, and the incident tabletop of 2026-11-29 (`operations/IR_DRILL_2026-11-29.md` ([genos-docs #529](https://github.com/genos-tech/genos-docs/pull/529))) |
| Not read | Production values and console settings. Where a line says a switch is on, it relies on a dated task comment; anything else about console state is kept in Genos |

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
the evidence in the findings note; an external review ([MIP-2267], [MIP-2278])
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
| R-01 | **Secrets exposed** by the Railway disclosure of 2026-10-21. Closed: contained 2026-11-24, production secrets rotated 2026-11-29 (`SECRETS_INVENTORY.md`).                                                                                                                                                                  | 3 | 5 | 15 | High | Mitigate | [MIP-791], [MIP-733] | 3 | A.8.24, A.5.17; CC6.1, CC6.7 |
| R-05 | **Operator and vendor consoles taken over** (Railway, GitHub, Stripe, email, DNS, vendors). Status per console is kept in Genos.                                                                                                                                                                                                 | 3 | 5 | 15 | High | Mitigate | [MIP-2645], [MIP-2272], [MIP-2280] | 5 | A.5.15, A.8.2, A.8.15; CC6.1, CC6.3, CC7.2 |
| R-07 | **No proof of security to a buyer.** Policies, this register and a local red-team exist; Ken decided on 2026-11-24 not to buy a certificate now. A lost deal is the realised impact. Open items are tracked in Genos. | 4 | 3 | 12 | High | Mitigate | [MIP-2276], [MIP-2278], [MIP-2284], [MIP-2277] | 6 | A.5.35, A.5.36; CC4.1, CC2.3 |
| R-15 | **Bulk exfiltration** with a leaked key or hijacked app. Plan limits slow it (enforced since 2026-11-24, per task comment), a burst pauses the key or app (since 2026-12-06), and an operator report gives ids and counts of what a credential did. Residual risk accepted (2026-12-11); detail in Genos.                                                                                                                                       | 3 | 4 | 12 | High | Mitigate | [MIP-2652], [MIP-2637], [MIP-2259] | 6 | A.8.12, A.8.16; C1.1, CC6.7, CC7.2 |
| R-23 | **AI coding and operations agents act beyond their brief**, with no second human. Compensating: owner-decided merges, required CI on every repo, briefs, operator-command audit. Open items are tracked in Genos.                                | 3 | 4 | 12 | High | Mitigate | [MIP-2272] | 6 | A.5.3, A.8.30, A.8.32; CC5.2, CC8.1 |
| R-31 | **A poisoned public skill** makes members' agents send data out. The publish scan covers other languages and scheme-less addresses (a net, not a proof), holds, reports and auto-hides alert the operator, people who installed or ran a skill taken down as harmful are told, and a copy keeps its outside origin (confirmed before it runs, off with the public switch). Open items are tracked in Genos.                                                                                                           | 3 | 4 | 12 | High | Mitigate | [MIP-2647], [MIP-2654] | 6 | A.8.28, A.8.16, A.5.26; CC7.2, CC7.4 |
| R-10 | **Backup loss or unusable restore.** A fresh dump restored in the 2026-12-11 drill. Open items are tracked in Genos.                              | 2 | 5 | 10 | Medium | Mitigate | [MIP-2248], [MIP-773] | 4 | A.8.13, A.5.30; A1.2, A1.3, CC9.1 |
| R-16 | **Customer content at rest relies on the host's encryption** (messages, tasks, notes, AI history, collaborative documents). Railway's documentation states disk and backup encryption. Residual risk; detail in Genos.                             | 2 | 5 | 10 | Medium | Accept | [MIP-2284] | 5 | A.8.24, A.5.12; C1.1, CC6.1 |
| R-24 | **One person is a single point of failure.** Residual risk accepted (2026-11-24, recorded on [MIP-2280]). A break-glass procedure is written ([`BUSINESS_CONTINUITY.md`](BUSINESS_CONTINUITY.md)). Open items are tracked in Genos.                                                     | 2 | 5 | 10 | Medium | Accept | [MIP-2280], [MIP-773] | 6 | A.5.2, A.5.30; A1.2, CC9.1 |
| R-13 | **Prompt injection through stored content** steering the Genos agent or a connected app. Fences, approval cards; one eval run followed none of 17 planted instructions (one repetition). Open items are tracked in Genos.        | 3 | 3 | 9 | Medium | Mitigate | [MIP-2295], [MIP-2303] | 6 | A.8.28, A.8.29; CC6.1, CC7.1 |
| R-17 | **Personal data copied to vendors** (model calls, embeddings, email, billing, search, GIFs). A register exists. Open items are tracked in Genos.        | 3 | 3 | 9 | Medium | Mitigate | [MIP-2246] | 6 | A.5.19 to A.5.23, A.5.34; CC9.2 |
| R-25 | **Slow or fumbled incident response.** One paper tabletop (2026-11-29); the connected-app cut-off and the AI-agent playbooks have since merged; alerts can wake the operator at night since 2026-12-11. Open items are tracked in Genos. | 3 | 3 | 9 | Medium | Mitigate | [MIP-2262], [MIP-2637] | 4 | A.5.24 to A.5.27; CC7.3, CC7.4, CC7.5 |
| R-02 | **Account takeover without a second factor.** Two-step verification shipped as opt-in (Ken's decision D1, 2026-11-24); Google and GitHub sign-ins rely on the provider. A team-wide requirement is an open item in Genos. | 2 | 4 | 8 | Medium | Mitigate | [MIP-2292] | 4 | A.5.17, A.8.5; CC6.1, CC6.2 |
| R-09 | **Supply chain**: npm, pip, Actions, images, and the pack of skills published to customers' agents. Digest-pinned production base images, SBOMs, install scripts off, manual publish. Open items are tracked in Genos.                                          | 2 | 4 | 8 | Medium | Mitigate | [MIP-2635], [MIP-2270], [MIP-2272] | 6 | A.5.21, A.8.8, A.8.30, A.8.32; CC7.1, CC8.1, CC9.2 |
| R-12 | **One missed ownership check harvested at machine speed.** The local red-team found tenant isolation held; a refused burst emails and pauses the key or connection (since 2026-12-06); its owner re-enables it with the password or a passkey (accounts without a password: policy 02 §4).                 | 2 | 4 | 8 | Medium | Mitigate | [MIP-2259], [MIP-2278] | 4 | A.8.3, A.8.16; CC6.1, CC7.2 |
| R-19 | **A stolen or forged token.** Access tokens live 30 minutes, reuse ends the family, sockets drop; session signing moved to RS256 on 2026-11-29.                                | 2 | 4 | 8 | Medium | Mitigate | [MIP-2243] | 4 | A.8.5, A.5.17; CC6.1, CC6.2 |
| R-26 | **Automated reconnaissance of public source.** genos-api and genos-frontend are public. | 4 | 2 | 8 | Medium | Accept | [MIP-2278] | 6 | A.8.8, A.8.29; CC7.1 |
| R-29 | **Loss or theft of Ken's devices.** Device status is kept in Genos.    | 2 | 4 | 8 | Medium | Mitigate | [MIP-2645] | 4 | A.8.1, A.7.9, A.7.14; CC6.7 |
| R-30 | **Railway, the only host, fails or leaves.** The data restore time is measured (2026-12-11). Residual risk; detail in Genos. | 2 | 4 | 8 | Medium | Accept | [MIP-2248], [MIP-773] | 6 | A.5.29, A.5.30, A.8.14; A1.1, A1.2 |
| R-32 | **Affected customers cannot be told properly** after a breach. Open items are tracked in Genos.                                 | 2 | 4 | 8 | Medium | Mitigate | [MIP-2641] | 4 | A.5.24, A.5.26, A.5.31; CC2.3, CC7.4 |
| R-03 | **Credential stuffing and spraying.** Per-account backoff, a spray alert, per-IP throttle, a breached-password check and a human check on the forms (since 2026-12-06) are in place. | 2 | 3 | 6 | Medium | Mitigate | [MIP-2294], [MIP-2235] | 4 | A.8.5, A.8.16; CC6.1, CC7.2 |
| R-04 | **Footholds survive a takeover.** New keys, webhooks and app connections ask for the password or a passkey again and email the owner; a reset ends keys and connections and shows recent webhooks for review. The operator can cut off a connected app.                    | 2 | 3 | 6 | Medium | Mitigate | none open | 4 | A.5.18, A.8.2; CC6.2, CC6.3 |
| R-14 | **Injected or bulk writes over MCP.** Write-volume alert, restore for task bodies and notes, delete needs an opt-in. Open items are tracked in Genos. | 2 | 3 | 6 | Medium | Mitigate | [MIP-2266] | 4 | A.8.3, A.8.28; CC6.1, CC6.6 |
| R-27 | **Leaked API key** (keys are hashed, scoped, 90-day default). Open items are tracked in Genos.             | 3 | 2 | 6 | Medium | Mitigate | [MIP-2271] | 3 | A.5.17, A.8.12; CC6.1 |
| R-08 | **A build or service holds secrets it does not need.** The PII keyring was removed from the frontend and the OAuth secrets from sockets (`genos-platform` `railway.ts`, read 2026-11-29); an allowlist check fails a new one. Production secrets were rotated 2026-11-29 (R-01).                          | 1 | 5 | 5 | Low | Mitigate | [MIP-2231] | 3 | A.8.4, A.8.25, A.5.21; CC6.1, CC8.1 |
| R-06 | **Data kept longer than stated.** The retention jobs run daily since 2026-11-28. The privacy page states the main periods ([MIP-2289]). Open items are tracked in Genos.                             | 2 | 2 | 4 | Low | Mitigate | [MIP-2281], [MIP-2289] | 2 | A.8.10, A.5.33, A.5.34; C1.2 |
| R-20 | **Weak passwords and account enumeration.** Validators and breach check at signup; enumeration closed. | 2 | 2 | 4 | Low | Mitigate | [MIP-2294] | 2 | A.5.17, A.8.5; CC6.1 |
| R-21 | **Flood or abuse** of real-time services or signup. Server-side limits shipped; human check on the forms since 2026-12-06. Open items are tracked in Genos. | 2 | 2 | 4 | Low | Mitigate | [MIP-2235], [MIP-2294] | 2 | A.8.6, A.8.20; A1.1, CC6.6 |
| R-28 | **SSRF** through webhooks, link titles or provider fetches; every outbound fetch goes through one guarded helper. | 1 | 4 | 4 | Low | Accept | none | 4 | A.8.20, A.8.26; CC6.6 |
| R-11 | **Erasures return after a restore.** An ids-only erasure log and a replay command exist; dry run on a restored copy 2026-12-11. Open items are tracked in Genos. | 1 | 3 | 3 | Low | Mitigate | [MIP-2248] | 2 | A.8.10, A.5.34 |
| R-18 | **Billing continues or billing data outlives deletion.** Deletion and team closure cancel the subscription; the Stripe customer is kept (decision 2026-11-02, [MIP-874]) and the deletion dialog and privacy page say a paid plan ends. | 1 | 2 | 2 | Low | Mitigate | [MIP-2287] | 2 | A.8.10, A.5.34 |
| R-22 | **Location and metadata about members.** Images are re-encoded on upload and event IP/user agent are blanked after 90 days. Residual risk; detail in Genos.                                                                           | 1 | 2 | 2 | Low | Accept | none | 2 | A.5.34, A.8.10 |

## 3. Accepted risks (need Ken's signature)

Only R-24's backup-person part has been recorded by Ken; the rest are not signed. Ken records each acceptance as a dated comment on
[MIP-2275]; each is re-opened if its assumption changes.

| Id | Why it is acceptable now | Reviewed again |
| --- | --- | --- |
| R-24 | Residual risk accepted (2026-11-24); detail in Genos; revisit when someone joins                    | 2027-02-28 |
| R-16 | Residual risk; detail in Genos ([MIP-2284])                                                                                                                                                       | 2027-02-28 |
| R-22 | Residual risk; detail in Genos                                     | 2027-02-28 |
| R-26 | The source stays public by decision; security does not depend on secrecy | 2027-02-28 |
| R-28 | No unguarded fetch was found; review and the route guard catch a regression | at every new outbound fetch |
| R-30 | A second host is out of proportion for one customer base; detail in Genos                            | at the first enterprise contract |

Two further residual risks (A.8.7, A.5.32) are recorded in
[`CONTROLS.md`](CONTROLS.md) with no task, for Ken to confirm; detail in Genos.

## 4. Reading the register against the certifications

- **ISO 27001** wants every risk treated or accepted by the risk owner, and a
  plan: this table is both. The treatment plan is the *Task* column; status
  lives on each task, so it is not copied here.
- **SOC 2** looks for CC3.2 (risks identified, including vendors and fraud),
  CC3.3 (fraud: one person with every privilege, R-05, R-23) and CC3.4
  (changes re-reviewed on every new vendor or service).
- **Residual High risks on 2026-11-29:** R-01, R-05, R-07, R-15, R-23, R-31.
  Closed or much reduced since 2026-11-24: second factor, sign-in throttling,
  footholds, retention, build secrets, refresh tokens, passwords, floods and
  image metadata. Production secrets were rotated 2026-11-29 ([MIP-791],
  [MIP-733]). Open items are tracked in Genos.

## 5. How this file stays current

- **Review dates** are in the header; a review is a dated comment on [MIP-2275]
  and moves the date. [MIP-2276] (evidence job) should report an overdue review.
- **A new risk** gets the next free id, a score, a treatment and a linked task
  in the same PR as the change that created it (a new vendor, a new endpoint
  class, a new data category). A *finding* from the pen test, a security
  event or a customer question is added here first.
- **When a task closes**, re-score the risk (the Target column is the
  expectation, not a fact) and note the evidence in `CONTROLS.md`.
- **Never put** values, secrets, customer names or personal data in this file.

[MIP-733]: https://genosai.dev/workspace/tasks/project/1/task/1602
[MIP-773]: https://genosai.dev/workspace/tasks/project/1/task/1642
[MIP-791]: https://genosai.dev/workspace/tasks/project/1/task/1697
[MIP-874]: https://genosai.dev/workspace/tasks/project/1/task/1841
[MIP-2200]: https://genosai.dev/workspace/tasks/project/1/task/3292
[MIP-2231]: https://genosai.dev/workspace/tasks/project/1/task/3323
[MIP-2235]: https://genosai.dev/workspace/tasks/project/1/task/3327
[MIP-2243]: https://genosai.dev/workspace/tasks/project/1/task/3335
[MIP-2246]: https://genosai.dev/workspace/tasks/project/1/task/3338
[MIP-2248]: https://genosai.dev/workspace/tasks/project/1/task/3340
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
[MIP-2287]: https://genosai.dev/workspace/tasks/project/1/task/3379
[MIP-2289]: https://genosai.dev/workspace/tasks/project/1/task/3381
[MIP-2294]: https://genosai.dev/workspace/tasks/project/1/task/3386
[MIP-2295]: https://genosai.dev/workspace/tasks/project/1/task/3387
[MIP-2303]: https://genosai.dev/workspace/tasks/project/1/task/3395
[MIP-2634]: https://genosai.dev/workspace/tasks/project/1/task/3738
[MIP-2635]: https://genosai.dev/workspace/tasks/project/1/task/3739
[MIP-2636]: https://genosai.dev/workspace/tasks/project/1/task/3740
[MIP-2637]: https://genosai.dev/workspace/tasks/project/1/task/3741
[MIP-2638]: https://genosai.dev/workspace/tasks/project/1/task/3742
[MIP-2639]: https://genosai.dev/workspace/tasks/project/1/task/3743
[MIP-2640]: https://genosai.dev/workspace/tasks/project/1/task/3744
[MIP-2641]: https://genosai.dev/workspace/tasks/project/1/task/3745
[MIP-2642]: https://genosai.dev/workspace/tasks/project/1/task/3746
[MIP-2643]: https://genosai.dev/workspace/tasks/project/1/task/3747
[MIP-2644]: https://genosai.dev/workspace/tasks/project/1/task/3748
[MIP-2645]: https://genosai.dev/workspace/tasks/project/1/task/3749
[MIP-2646]: https://genosai.dev/workspace/tasks/project/1/task/3750
[MIP-2292]: https://genosai.dev/workspace/tasks/project/1/task/3384
[MIP-2647]: https://genosai.dev/workspace/tasks/project/1/task/3751
[MIP-2652]: https://genosai.dev/workspace/tasks/project/1/task/3756
[MIP-2654]: https://genosai.dev/workspace/tasks/project/1/task/3797
[MIP-756]: https://genosai.dev/workspace/tasks/project/1/task/1625
