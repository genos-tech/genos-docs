# Security page and questionnaire lines (approved by Ken and counsel on 2026-11-24)

> **Wording approved by Ken and counsel on 2026-11-24; goes live when the PRs merge. The SECURITY ACTION line (section 2) is NOT live until Ken declares.** Written 2026-11-24 (MIP-2284 step 3).
> Index: [`README.md`](README.md). **No line says or implies that Genos is
> certified.**

The `/security` page was shipped in genos-frontend #1081 (MIP-1248) with only
what the code proves; the facts that need Ken were deferred to MIP-1861. This
file is the change to that page that Ken's decision of 2026-11-24 allows. The
page copy is in the draft genos-frontend PR (`src/lp/copy/security.ts`, ja and
en; the marketing pages have only those two languages). The buyer-facing lines
are in [`../QUESTIONNAIRE.md`](../QUESTIONNAIRE.md), section "Public statement
lines".

## 1. Lines on the page

Each line, its source and its limit. English is shown; the Japanese is in the
page copy and says the same.

| # | Where on the page | Line (English) | Source (read 2026-11-24) | Limit |
| --- | --- | --- | --- | --- |
| P1 | "Where your data is kept" | "Railway states that it holds a SOC 2 Type II report and a SOC 3 report from an independent auditor, that all data stored on Railway is encrypted at rest with AES-256, and that its public endpoints require HTTPS with TLS 1.2 or 1.3. These are Railway's statements about its platform. Genos itself holds no certification." | [docs.railway.com/enterprise/security](https://docs.railway.com/enterprise/security): "Railway has a SOC 2 Type II report and a SOC 3 report from an independent auditor"; "All data stored on Railway is encrypted at rest with AES-256 in every region"; "public endpoints require HTTPS with TLS 1.2 or 1.3". [docs.railway.com/enterprise/compliance](https://docs.railway.com/enterprise/compliance) | It is Railway's attestation. We do not copy Railway's word "certified". The report period and issue date are not published in the docs (Ken's step 4). The TLS line is true of Railway's termination; the Cloudflare proxy was off for the app hosts on 2026-11-01 ([EDGE_TLS_POLICY](../../operations/EDGE_TLS_POLICY.md)): re-check before publishing |
| P2 | New section "Guidance we refer to" | "Genos is built and run with reference to public security guidance: the IPA guidelines for information security measures at small and medium-sized enterprises (version 4.0), the OWASP Application Security Verification Standard (version 5.0) and OWASP Top 10 (2025), and the NIST Cybersecurity Framework 2.0." | [IPA guideline page](https://www.ipa.go.jp/security/guide/sme/about.html), [OWASP ASVS](https://asvs.owasp.org/), [OWASP Top 10](https://top10.owasp.org/2025), [NIST CSWP 29](https://doi.org/10.6028/NIST.CSWP.29); the mapping in [`03-…`](03-framework-mapping.md) | "With reference to", never "compliant". No ASVS level is named |
| P3 | Same section | "This is the guidance we use as a reference when we design and review our work. It is not an audit, and Genos has not been assessed or certified against any of it." | [`03-…`](03-framework-mapping.md) "What this mapping supports" (a first pass, not a full check, so "use as a reference", not "check against") | Optional: counsel may prefer to drop it. Dropping it does not change the truth, only the clarity |
| P4 | New section "Information security basic policy" | The five-article policy | [`02-…`](02-basic-policy-public.md) | Needs the 制定日 line on approval. Required before the declaration |
| P5 | Same section, **only after the declaration** | See §2 | IPA | Not in the PR: added by a later one-line PR once the 自己宣言ID exists |

The page changes the existing `/security` page only: two new text sections
("Guidance we refer to", "Information security basic policy") and one added
paragraph in "Where your data is kept", each with a plain list of source links,
in the same layout and with the same styles (the page component only gained
a labelled list of links, opened in the same tab). The page's test file pinned "no SOC 2, no certification
words"; that pin is replaced by stricter ones: SOC 2, SOC 3 and AES-256 may
appear only in the hosting section and in a sentence that names Railway; the
words "certified", "compliant" and an ASVS level are refused; "SECURITY ACTION"
is refused until Ken has declared. New visible sections on a public page need
Ken's OK: this is the draft that asks for it.

## 2. The SECURITY ACTION line (not live until declared)

Use after Ken has received the 自己宣言ID, and not before.

- **日本語:** 「Genos は、IPA（独立行政法人情報処理推進機構）が運営する中小企業向けの自己宣言制度「SECURITY ACTION」の「★★二つ星」を宣言しています。この制度は IPA が認定するものではなく、事業者が自ら情報セキュリティ対策に取り組むことを宣言するものです。5分でできる！情報セキュリティ自社診断を実施し、情報セキュリティ基本方針を公開しています。」
- **English:** "Genos has declared SECURITY ACTION two stars (★★), the self-declaration scheme that Japan's IPA runs for small and medium-sized businesses. IPA does not certify the declaration: the company states that it has done IPA's self-diagnosis and published an information security basic policy."
- **Source:** IPA <https://www.ipa.go.jp/security/security-action/sa/> and
  `/entry/`: 「宣言しました」 is IPA's appropriate example; 「認定を受けました」 and
  「取得しました」 are its inappropriate ones.
- **Logo:** free; enlarge or shrink only proportionally; no recolouring,
  rotation, cropping or merging with other marks; IPA's registered trademark
  (ロゴマーク使用規約 §4). Download it from the 管理システム after the
  declaration.

## 3. Checks before any of this is published

1. The self-diagnosis answers are Ken's own ([`01-…`](01-security-action-self-diagnosis.md)).
2. The Railway SOC 2 report was opened: period, scope, date (README step 4).
3. Railway's two statements were re-read on the day (the docs may change).
4. Counsel has reviewed P1 to P4 and the questionnaire lines.
5. Decided by Ken on 2026-11-29 ([decision note](https://genosai.dev/workspace/notes/task/project/1/task/3292/note/464)): say plainly that
   Genos holds no certification (P3 stays, Q-NOTCERT), and a buyer reply may
   mention the Railway 2026-10-21 disclosure, with counsel's wording first
   (Q-DISCLOSE). **The page line P1 sits next to
   a fact Ken should weigh:** after that disclosure only the database
   password was rotated and the other keys are unrotated (MIP-791, MIP-733). P1
   is true as written, but a buyer who reads "SOC 2 Type II" will ask about it.

## 4. Where the claims stop

| We may say | Because | We must not say |
| --- | --- | --- |
| Railway holds SOC 2 Type II and SOC 3 reports | Railway's security and compliance pages | "Genos is SOC 2" or "our infrastructure is certified" |
| Railway encrypts stored data with AES-256 | Railway's security page | "Customer data is encrypted" without the second half: the app does not encrypt customer content itself |
| Genos uses the IPA guideline, OWASP and NIST CSF as references | The mapping | "Compliant", "conforms", "level 2" |
| Genos has declared SECURITY ACTION ★★ (after the declaration) | IPA's scheme | "Certified", "approved" or "recognised by IPA" |
| Genos publishes a security contact and a basic policy | `/security` and `/.well-known/security.txt` | "24/7 security team" (there is one person: the existing page test already forbids it) |
