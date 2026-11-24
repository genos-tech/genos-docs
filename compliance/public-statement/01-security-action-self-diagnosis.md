# SECURITY ACTION 二つ星: 5分でできる！情報セキュリティ自社診断, pre-filled (DRAFT)

> **Stays PROVISIONAL (not part of the 2026-11-24 wording approval).** Its answers are facts only Ken can confirm, not wording, and the SECURITY ACTION line is still NOT on the page until Ken declares. Provisional answers, not a declaration. Written 2026-11-24
> (MIP-2284). The diagnosis is **Ken's to answer**: Genos must have done it
> before it declares ★★, and IPA may ask for the result
> (ロゴマーク使用規約 §5(1)). This file only pre-fills what the repos and docs
> can prove and lists what Ken must confirm. Index: [`README.md`](README.md).

**The form.** IPA, 中小企業の情報セキュリティ対策ガイドライン 第4.0版, 付録3
「5分でできる！情報セキュリティ自社診断」 (2026.6 Version 6.0, 25 items; source
in the [README](README.md#sources-every-claim-in-this-folder-traces-to-one-of-these)).
Each item is answered **実施している (4)**, **一部実施している (2)**,
**実施していない (0)** or **わからない (-1)**. The maximum is 100. IPA's
解説編 asks organisations to aim for 100. ★★ does not require a score; it
requires that the diagnosis was done and the policy published.

**How the draft answers were chosen.** An answer is 実施している only when a
control is written down **and** evidenced in code, CI or a runbook. A rule that
exists only as a draft policy, or a fact that lives in a console or on Ken's
devices, is not upgraded: it is 一部実施している, or **Ken to answer** (counted
0 in the provisional score, never -1, because a 0 here means "no evidence yet",
not "not done"). "Genos" is one person (Ken) plus AI agents that run on Ken's
machines ([`../README.md`](../README.md)), so the form's 従業員 means Ken and
those agents.

## Provisional result

| | Items | Points |
| --- | --- | --- |
| 実施している (written and evidenced in code or CI) | 9, 19 | 8 |
| 一部実施している | 1, 3, 4, 5, 6, 7, 11, 13, 15, 18, 20, 21, 23, 24, 25 | 30 |
| Ken to answer (no evidence in the repos) | 2, 8, 10, 12, 14, 16, 17, 22 | 0 |
| **Provisional total** | 25 items | **38 of 100** |
| If Ken confirms every "to confirm" below | | up to 100 |

Do not publish a score. IPA does not ask for one on the public page and the
number would date within weeks.

## The 25 items

"Draft" is the answer the evidence supports today. "Confirm" is what only Ken
can say. Policy numbers (`P01`..`P13`) are the draft set in
[`../`](../README.md); operations files are in [`../../operations/`](../../operations/).

### Part 1 基本的対策

| No | 診断内容 (IPA wording, shortened) | Draft | Pts | Evidence | Ken confirms |
| --- | --- | --- | --- | --- | --- |
| 1 | OS・ソフトウェアを常に最新に | 一部 | 2 | Software we ship: lockfiles, Dependabot (pip, npm, Docker, Actions), `pip-audit` and `npm audit` as required checks ([P06 §2](../06-vulnerability-management.md)). Railway runs the platform. Devices: P13 §2.4 requires updates, state not recorded | Automatic updates are on for the OS and browser on every machine that touches Genos |
| 2 | ウイルス対策ソフトを導入し最新に | Ken to answer | 0 | Policy requires a "malware check" on the device (P13 §2.4); no record of the product or its state ([P06 §4](../06-vulnerability-management.md) "evidence is `TBD (operator)`") | The product (or the OS's built-in protection) and that definitions update automatically |
| 3 | 長く複雑なパスワード | 一部 | 2 | Rule: own named account with MFA on every console, secrets in a password manager ([P13 §2](../13-acceptable-use.md), [P02 §3](../02-access-control.md)). MFA state of each console is `TBD (operator)` ([ASSET_INVENTORY](../../operations/ASSET_INVENTORY.md), MIP-2280, MIP-771) | Password manager in use; MFA (passkey, hardware key or TOTP) on Railway, GitHub, Cloudflare, Stripe, Resend and the model vendors |
| 4 | 共有設定を必要な人に限定 | 一部 | 2 | Product: `scope_guards` on every route, CI fails an unguarded route, ACL audit of 208 endpoints closed ([P02 §2](../02-access-control.md)). Company side: Ken is meant to be the only member of Railway, GitHub org and the vendors, verified by a quarterly review ([P02 §3](../02-access-control.md)); the member lists were not read (MIP-2280); private repos have no ruleset (MIP-2272) | The member lists of Railway, the GitHub org, Cloudflare, Stripe, Resend |
| 5 | 定期的にバックアップ | 一部 | 2 | Postgres: Railway volume backups, daily (from 2026-11-23) and weekly; uploads weekly; restore from a dump rehearsed 2026-10-19 ([P10](../10-backup-and-recovery.md), [BACKUP_RESTORE](../../operations/BACKUP_RESTORE.md)). Not yet: a timed restore from a Railway backup (MIP-2248), a copy outside Railway (MIP-773) | The schedules are live in the Railway console (no console was read, so this is not upgraded to 実施 yet) |
| 6 | 新たな脅威を知り対策する仕組み | 一部 | 2 | Dependabot and the audit checks on every PR; yearly threat-model review (last 2026-11-24); vendor disclosures read the day they arrive (Railway's 2026-10-21 notice was handled) ([P06 §2](../06-vulnerability-management.md)) | You read IPA or JPCERT/CC alerts (a mailing list or feed), so "know new attack methods" is a habit and not only tooling |

### Part 2 従業員としての対策

| No | 診断内容 | Draft | Pts | Evidence | Ken confirms |
| --- | --- | --- | --- | --- | --- |
| 7 | 身に覚えのないメールに注意 | 一部 | 2 | Rule: report a phishing mail at once ([P13 §2.8](../13-acceptable-use.md), [P12](../12-incident-response.md)); no mail filtering setting recorded | Your mail provider's spam and phishing filtering is on; how you treat unexpected attachments and links |
| 8 | 宛先の送信ミスを防ぐ | Ken to answer | 0 | The product sends mail through fixed templates ([EMAIL_NOTIFICATIONS](../../operations/EMAIL_NOTIFICATIONS.md)); how support replies are sent and checked is not written down | How you send support mail (single recipient, BCC for groups) and whether a send-delay or address check is on |
| 9 | 重要情報を安全な手段で受け渡し | **実施** | 4 | HTTPS everywhere with HSTS ([EDGE_TLS_POLICY](../../operations/EDGE_TLS_POLICY.md)); secrets never in chat, tickets or files ([P04 §3](../04-cryptography-and-key-management.md), [P13 §2.3](../13-acceptable-use.md)); the `gitleaks` check blocks a secret in a commit | None (re-check if you send an important file by e-mail) |
| 10 | 無線LANを安全に | Ken to answer | 0 | Nothing in the repos | The Wi-Fi at the place you work: WPA3 or WPA2-AES, router admin password changed, firmware current |
| 11 | インターネット利用・SNSのトラブル対策 | 一部 | 2 | Rule: work only on TLS-protected services, no public shared computers ([P13 §2.7](../13-acceptable-use.md)); the same rule limits customer content on private chat | Browser protection is on; you do not post confidential or personal data to social media |
| 12 | 重要情報を机上に放置しない | Ken to answer | 0 | Genos holds customer data in the cloud only ([DATA_MAP](../../operations/DATA_MAP.md)); whether any paper or removable media with important information exists is not recorded | Whether any paper or media holding customer or business secrets exists, and where it is kept |
| 13 | 重要情報の持ち出し対策 | 一部 | 2 | Rule: no customer content or personal data on a personal device or USB drive beyond what the task needs; disk encryption and screen lock required ([P13 §2.4 to 2.5](../13-acceptable-use.md)); device state is `TBD (operator)` | Disk encryption (for example FileVault or LUKS) and a screen lock on every laptop and phone |
| 14 | 重要情報を復元できないよう廃棄 | Ken to answer | 0 | Product data deletion is in [P09](../09-retention-and-deletion.md). Disposal of laptops, phones, USB drives and paper is not written down | How you wipe or destroy a device or medium before disposal or resale |
| 15 | 離席時の画面ロック | 一部 | 2 | Rule: lock the screen when you leave it ([P13 §2.4](../13-acceptable-use.md)); the setting is not recorded | Auto-lock after a short idle time on every machine |
| 16 | 関係者以外の立ち入り制限 | Ken to answer | 0 | The offices are Ken's home or workplace, not described in any repo (policy README, Annex A.7 "to be justified") | Where you work and who else has physical access to the machines |
| 17 | 退社時にノートPC等を施錠保管 | Ken to answer | 0 | As item 16 | Where the laptops and devices are kept when you are away |

### Part 3 組織としての対策

| No | 診断内容 | Draft | Pts | Evidence | Ken confirms |
| --- | --- | --- | --- | --- | --- |
| 18 | 内部ネットワークの不正アクセス対策 | 一部 | 2 | Hosting: internal traffic between the services uses Railway's private network, with signed internal calls ([P04 §2](../04-cryptography-and-key-management.md)); the exposed hosts are listed in [EDGE_TLS_POLICY](../../operations/EDGE_TLS_POLICY.md). Open: WebSocket connections already open survive a password reset or an operator cutoff (MIP-2241). The network at your workplace is item 10 | The router or OS firewall is on at the place you work |
| 19 | ウェブサイトで公開すべきでない情報を公開していない | **実施** | 4 | Both public repos are written assuming an attacker reads the source ([P06 §1](../06-vulnerability-management.md)); `gitleaks` blocks secrets; production refuses to boot on development keys; the marketing and app copy are reviewed per PR; the security contact is published (`/.well-known/security.txt`). Known gap: MIP-2231 (PII keyring present in the frontend build environment, not published) | None |
| 20 | 従業員への教育・注意喚起 | 一部 | 2 | One person: Ken reads the runbooks when they change and runs a yearly incident exercise (not yet run: MIP-2262, MIP-775); every agent brief carries the standing security rules ([P01 §6](../01-information-security-policy.md)) | You keep up with the IPA 情報セキュリティ6か条 and the 解説編, and the yearly exercise is scheduled |
| 21 | 個人所有機器の業務利用のルール | 一部 | 2 | P13 §2.4 and §2.5 state the rules for any device (disk encryption, lock, updates, no customer content on a personal device). They are **drafts** until Ken approves MIP-2274 | Approve the policy set. Then this reads 実施している |
| 22 | 取引先との契約に秘密保持条項 | Ken to answer | 0 | Customer terms and the data-processing addendum are drafts with counsel ([`../../legal/`](../../legal/)). Vendor DPAs were read, and **none is recorded as accepted** (Q-DPA in [SUBPROCESSORS](../../operations/SUBPROCESSORS.md)) | That the published terms contain a confidentiality clause, and which vendor DPAs you accepted |
| 23 | 外部サービスを安全・信頼性を把握して選定 | 一部 | 2 | Vendor register with what each vendor receives, where it runs, retention and DPA status, read from the vendors' own pages on 2026-11-24 ([SUBPROCESSORS](../../operations/SUBPROCESSORS.md), [P07](../07-vendor-management.md)); Railway states that it holds a SOC 2 Type II report ([README sources](README.md)). Not 実施 yet: no vendor DPA is recorded as accepted (item 22) and several vendor facts are still "Ken to confirm" (MIP-2246) | Which vendor DPAs you accepted, and the register's open questions |
| 24 | 事故に備えた体制・手順 | 一部 | 2 | Incident runbook and policy: roles, severity, kill switches, who to tell ([INCIDENT_RESPONSE](../../operations/INCIDENT_RESPONSE.md), [P12](../12-incident-response.md)). Not yet: an exercise (MIP-2262), a second operator (MIP-2248, MIP-773), a named legal advisor (P12 §7) | Run the exercise once. Then this reads 実施している |
| 25 | 対策をルール化し明示 | 一部 | 2 | The 13-policy set, written to match what is true today, is the rule book; it is **draft** until Ken approves MIP-2274 ([`../README.md`](../README.md)). Items 1 to 24 are each covered by a policy or runbook except 2, 8, 10, 12, 14, 16 and 17 (device and workplace) | Approve the policy set (MIP-2274) and add the device and workplace rules (items 2, 10, 12, 14, 16, 17) to P13 |

## What would move the score

In order of effort: confirm the eight "Ken to answer" items (each is a fact
about Ken's devices, network or workplace, so up to +32 once true); approve
the policy set (+2 each on 21 and 25); run the yearly exercise (+2 on 24
and +2 on 20); record MFA and member lists (+2 each on 3 and 4); confirm
device encryption, locking and updates (+2 each on 1, 13, 15); read IPA's
alerts (+2 on 6); sort out mail and social media habits (+2 each on 7
and 11); the firewall at your workplace (+2 on 18); check the backup
schedules in the Railway console (+2 on 5); record the vendor DPAs you
accepted (+2 on 23). Total: 32 + 30 = 62, which takes 38 to 100.

## Findings this exercise surfaced

- **Evidence file out of date.** P06 §2 and P12 §7 say there is no published
  security contact or `security.txt`. Both exist now (genos-frontend
  `public/.well-known/security.txt`, shipped with the `/security` page). Not
  fixed here (the policy PRs are separate): re-read P06 and P12 at the next review.
- **Railway's own documentation changes two policy statements.** P04 §2, P10 §6
  and CEK-03 say disk and backup encryption at rest is attested only by a
  forum answer (MIP-2245, MIP-756). Railway's security page now states "All
  data stored on Railway is encrypted at rest with AES-256 in every region",
  covering volumes and volume backups (read 2026-11-24). That is a vendor
  statement, not a Genos control, but it replaces the forum answer as the source.
  Update those three lines when Ken approves MIP-2274.
