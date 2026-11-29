# Security statement without a paid certification (wording approved by Ken and counsel on 2026-11-24)

> **Wording approved by Ken and counsel on 2026-11-24.** Written
> 2026-11-24 for MIP-2284 (security milestone MIP-2200, group MIP-2273).
> Ken and counsel approved the customer-facing wording as it stands.
> **Exception:** [`01-security-action-self-diagnosis.md`](01-security-action-self-diagnosis.md)
> stays provisional (facts only Ken can confirm), and the SECURITY ACTION line
> is not on the page until Ken declares.
> **Genos itself holds no certification.** No sentence in this folder or in the
> matching page draft may say or imply otherwise.

## Decision this folder carries out

Ken, 2026-11-24 (decision note "Decision: no paid certification for now…" on
MIP-2277): there is no budget for ISO 27001 or SOC 2 now. Genos says that it
uses government guidance and common security rules as references, self-declares IPA's
SECURITY ACTION, and states that its host, Railway, holds a SOC 2 Type II report
and encrypts data. This supersedes decision D10 (ISO 27001 first).

## What is in this folder

| File | What it is | Task step |
| --- | --- | --- |
| [`01-security-action-self-diagnosis.md`](01-security-action-self-diagnosis.md) | IPA's 25-item 自社診断 pre-filled from the repos and docs, with the answers Ken must confirm | Step 1 |
| [`02-basic-policy-public.md`](02-basic-policy-public.md) | The public 情報セキュリティ基本方針 in Japanese and English, built from IPA's appendix-2 sample and the policy drafts in this repo | Step 1 |
| [`03-framework-mapping.md`](03-framework-mapping.md) | What Genos already does, mapped to the 中小企業ガイドライン 4.0, OWASP ASVS 5.0 chapters and NIST CSF 2.0 categories, with evidence links | Step 2 |
| [`04-page-and-questionnaire-lines.md`](04-page-and-questionnaire-lines.md) | The exact lines proposed for `/security` and for the questionnaire pack, each with its source | Step 3 |

The page copy itself is a separate draft PR in genos-frontend
(`src/lp/copy/security.ts`, Japanese and English: the marketing pages have only
those two languages, a deliberate subset of the app's seven). The questionnaire
pack was updated in place ([`../QUESTIONNAIRE.md`](../QUESTIONNAIRE.md), the
section "Public statement lines").

## Words we use and words we never use

| Say | Never say |
| --- | --- |
| "SECURITY ACTION 二つ星を宣言しました" (IPA's own appropriate example) | "二つ星の認定を受けました", "二つ星を取得しました" (IPA lists both as inappropriate) |
| "built with reference to" the IPA guideline, OWASP ASVS and NIST CSF | "compliant with", "certified to", "meets ASVS level 2" |
| "Railway states that it holds a SOC 2 Type II report" | "Genos is SOC 2", "we are SOC 2 certified", "SOC 2 compliant hosting" without naming Railway |
| "SOC 2 report, SOC 3 report" | "SOC 2 certified" (Railway's own page says "certified"; a SOC 2 is an attestation report, so we do not copy the word) |
| "Railway states that all data stored on Railway is encrypted at rest with AES-256" | "All Genos data is encrypted at rest" (customer content is not encrypted by the application: policy 04 §2, CEK-03) |

IPA states: 「SECURITY ACTION」は情報セキュリティ対策状況等を、IPAが認定するものではありません
(<https://www.ipa.go.jp/security/security-action/sa/>, read 2026-11-24).

## Ken's steps, in order

1. **Answer the 25 diagnosis items yourself**
   ([`01-…`](01-security-action-self-diagnosis.md)). Genos must have done the
   diagnosis before it declares, and IPA may ask for the result. The draft score
   is provisional: 8 items have no evidence in the repos (your devices,
   workplace, mail habits and contracts). Items 21, 24 and 25 also need the
   policy set approved ([MIP-2274](../README.md)).
2. **Approve the policy set** (MIP-2274) if you want items 21, 24 and 25 to read
   "implemented". The public basic policy is built from it.
3. **Counsel reviews** the public basic policy, the page lines and the
   questionnaire lines (they are listed in `04-…`). Ken decided on 2026-11-29:
   say plainly that Genos holds no certification, and a reply to a buyer may
   mention the Railway 2026-10-21 disclosure with counsel's wording first
   (Q-NOTCERT and Q-DISCLOSE in the questionnaire pack). He will declare
   SECURITY ACTION ★★, but not now (Q-DECLARE).
4. **Open Railway's SOC 2 report** through the Trust Center (request access;
   the SOC 3 summary is public). Check the report **period**, the **scope**
   (does it cover the infrastructure Genos runs on?) and the date. The docs do
   not state the period, and the page line must not outlive the report.
5. **Merge the page PR** (genos-frontend): it publishes the basic policy at
   `https://genosai.dev/security#policy`. IPA needs the policy published before
   the declaration. Add the 制定日 line with the approval date at that time.
6. **Get a GビズID プライム account** (法人 or 個人事業主). Since 2026-04-01 it is
   required to apply
   (<https://www.ipa.go.jp/security/security-action/entry/>, read 2026-11-24).
7. **Declare** in the SECURITY ACTION 管理システム
   (<https://sme-security.ipa.go.jp/login>): choose 二つ星, say that the policy
   is published on the company website (give the URL) and that the diagnosis
   was done. IPA publishes the business name, prefecture, city, industry and
   level; IPA may check the publication and ask for the diagnosis result.
8. **Only then** add the SECURITY ACTION line to the page (text in `04-…`) and
   use the logo under IPA's terms (free, not altered, not combined with other
   marks: ロゴマーク使用規約 §4). The line must say "宣言", never "認定" or "取得".

## Sources (every claim in this folder traces to one of these)

All read on **2026-11-24**; pages change, so re-read at every review (yearly
and whenever a linked task closes).

| Source | URL | What we took from it |
| --- | --- | --- |
| IPA, SECURITY ACTION overview | <https://www.ipa.go.jp/security/security-action/sa/> | 二つ星 steps (自社診断 → basic policy → publish → declare); logo free; not an IPA certification; appropriate and inappropriate wording |
| IPA, 二つ星 | <https://www.ipa.go.jp/security/security-action/twostar/> | Requirements; publication methods (own website, brochure, other); the policy is a 「方針書」「宣言書」 of principles, guidelines and goals |
| IPA, how to apply | <https://www.ipa.go.jp/security/security-action/entry/> | GビズID プライム or メンバー required from 2026-04-01; application steps; what IPA publishes |
| IPA, 中小企業の情報セキュリティ対策ガイドライン | <https://www.ipa.go.jp/security/guide/sme/about.html> | 第4.0版, published 2026-03-27 (page last updated 2026-09-30); appendix list |
| IPA, 付録2 情報セキュリティ基本方針（サンプル） | `sme_guideline_v4.0_app_2.docx` on the page above | The five-article sample the public policy follows |
| IPA, 付録3 5分でできる！情報セキュリティ自社診断 | `sme_guideline_v4.0_app_3.pdf` on the page above (2026.6 Version 6.0) | The 25 items, answer scale (4 / 2 / 0 / -1) and the 解説編 |
| IPA, ロゴマーク使用規約（自己宣言事業者） | <https://www.ipa.go.jp/security/security-action/download/SA_logopolicy-selfdecralation.pdf> | Logo terms (改定 令和8年4月1日): free use, no alteration, applicant states how the policy was published and that the diagnosis was done; IPA may verify |
| Railway, Security | <https://docs.railway.com/enterprise/security> | SOC 2 Type II and SOC 3 reports from an independent auditor; AES-256 at rest; TLS 1.2 or 1.3; reports on the Trust Center; quarterly penetration test |
| Railway, Compliance | <https://docs.railway.com/enterprise/compliance> | SOC 2 Type II and SOC 3 (the page says "certified"; see the wording table); NDA and DPA routes |
| Railway, Trust Center | <https://trust.railway.com/> | Lists the SOC 2, SOC 3, HIPAA and pentest reports; no period or issue date shown |
| OWASP ASVS | <https://asvs.owasp.org/> and <https://github.com/OWASP/ASVS/tree/master/5.0/en> | Version 5.0.0, published 2025-05-30, stable; the 17 chapters |
| OWASP Top 10 | <https://top10.owasp.org/2025> | The 2025 edition and its ten categories |
| NIST CSF 2.0 | <https://doi.org/10.6028/NIST.CSWP.29> | CSWP 29, 2024-02-26: six Functions, 22 Categories |

**Not found and not claimed:** the period and issue date of Railway's SOC 2 and
SOC 3 reports; any Railway ISO certification; OWASP's ASVS level
definitions (not read for this task, so the mapping claims no level, see `03-…`).

## Review

Owner: Ken. Next review: 2027-11-24, and after any change to a linked source,
to Railway's attestations, or to the policies.
