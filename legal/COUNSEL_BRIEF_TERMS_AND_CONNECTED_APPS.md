# Brief for counsel: Terms of Service and connected AI apps — DRAFT

> ⚠️ **DRAFT — 弁護士レビュー前。公開禁止。**
> **DRAFT — NOT FOR PUBLICATION. A cover note for the lawyer, not legal advice.**
> Prepared by Claude for Ken (the maintainer) on 2026-11-07, task MIP-1117 (parent
> MIP-1108). It states facts about the product and asks questions. Every sentence of
> proposed contract wording is a **proposal for counsel to rewrite or reject**, marked
> 【弁護士確認】 where the point is a legal judgment. It changes no live page.

## 1. What we are asking for

Review, and tell us what to change in, three documents, so that the terms can go live
at `/terms` and the privacy policy can cover a new feature:

| # | Document | Where | State |
| --- | --- | --- | --- |
| 1 | Terms of Service (Japanese operative text, English summary) | [`TERMS_OF_SERVICE_DRAFT.md`](TERMS_OF_SERVICE_DRAFT.md) | Draft, 16 articles, never reviewed |
| 2 | A new privacy-policy section on connected AI apps | [`PRIVACY_CONNECTED_APPS_DRAFT.md`](PRIVACY_CONNECTED_APPS_DRAFT.md) | Draft with 13 questions for counsel (section 4 of that file) |
| 3 | The 特定商取引法 page | live at `https://genosai.dev/legal` | Live; the terms refer to it rather than restate it |

**Why now:** the terms are a prerequisite for listing Genos in OpenAI's ChatGPT
directory (which requires working terms, privacy and support URLs) and are needed for
the paid product regardless. No submission date is set; this is not urgent, but it is
the slowest step, so it should start early.

**What we need back:** a marked-up Terms draft that is safe to publish; approved wording
for the privacy section; an answer to each question below; and, if you want it, the
clause in section 4 rewritten.

## 2. The facts you need (as of 2026-11-07, from the code)

- **The service.** Genos is a collaboration product (tasks, notes, chat) sold as
  subscriptions through Stripe, with tiers Free, Core, Pro, Max and Enterprise. Operator
  identity is on the `/legal` page.
- **Genos's own AI.** Features that use AI send parts of the member's content to AI
  vendors under business terms (Google Gemini, Anthropic Claude). Terms article 8-3 and
  9-2 say content is not used for training.
- **New: connected AI apps.** A member can connect an outside AI app (Claude, ChatGPT,
  or a developer's own tool) to their Genos account. The app then works **as that
  member**: it can read what the member can read, and, if the member allows it, make
  changes, and, only if the member separately allows it, delete or change who has access.
  The member approves each connection on a Genos consent page, chooses which of their
  teams the app may use, and can narrow or revoke it at any time under
  Settings → Developer → Connected apps. Revoking ends the app's access from its next
  request.
- **What the member's content does next.** Whatever the app reads is sent to that app's
  AI provider (for example Anthropic or OpenAI) because the member asked their app to
  look at it. From then on it is under **that provider's** terms, not Genos's.
- **Who can connect.** Core, Pro, Max and Enterprise members; Free members cannot
  (decision of 2026-11-07, shipping in genos-api #639).
- **What Genos records about it.** A security-log row when a member connects, changes or
  disconnects an app, when an app is used (at most once per hour per connection and
  address) and when it is refused; plus, once built (task MIP-1140), a row for each
  destructive call (tool name and identifiers only, never content or results). Rows are
  kept 365 days. The log shows the IP address and user agent, and **a team's owner can
  read the connection rows of members of that team** (Ken: intended).
- **Lifetimes.** An app's access credential lasts one hour, its renewal credential 60
  days, both stored hashed. A password reset does **not** currently end connections
  (a known gap, not yet decided).

## 3. Open items already in the Terms draft

From the draft's own list ("Open items before publishing"); we repeat them so you have
one list:

1. Fill 【運営者名】, 【管轄裁判所】 and 【制定日】; the operator name must match the
   特定商取引法 page exactly. *(Ken fills these; which court is your advice.)*
2. Review the **Article 12 liability cap** (12 months of fees), the **Article 15
   change clause** (Civil Code 548-4), and whether an **EU or US user base** needs a
   separate consumer carve-out.
3. Whether **signup** should require an explicit "I agree to the Terms and Privacy
   Policy" checkbox or a link with a notice (the signup form has neither today).
4. Cross-check the pricing and cancellation references against the `/legal` wording.

## 4. New: the terms say nothing about connected AI apps

Article 9 covers Genos's own AI only. Nothing yet says who is responsible for an app a
member connects. Questions:

1. **Responsibility for the app's acts.** Should the terms say a connected app's
   operations are treated as the member's own, as far as Genos is concerned? How far can
   that go against a consumer member (Consumer Contract Act)? 【弁護士確認】
2. **Third-party AI providers.** Is a sentence that content sent to a connected app is
   governed by the provider's terms, and that Genos is not responsible for the provider,
   enough? Should articles 8-3 and 9-2 (no training, vendors) be stated not to apply to
   connected apps, since there the member chose the provider?
3. **Liability.** Does Article 12 already cover harm caused by a connected app (for
   example an app deleting content the member allowed it to delete), or does this need
   its own limit?
4. **Suspension.** May Genos restrict or cut off a particular app or client (for
   abuse, security, a vendor's own breach) without notice, and how does that sit with
   Article 13?
5. **Teams.** A team owner can read the connection log of the team's members, including
   IP address and user agent. Does that need to be stated to members in the terms or in
   the privacy policy, and in which?
6. **Prohibited acts.** Does Article 7 reach what a member does through a connected app
   (for example mass automated actions, or an app that evades limits), or should that be
   explicit?
7. **Plan and availability.** Is "available on the Core plan and above" best placed in
   the terms, or only in the product, given that article 9-3 already lets Genos change
   what each plan includes?

### Proposed clause — a new article 9-2 (**for counsel to rewrite**)

**第9条の2（外部AIアプリとの連携）**

1. 利用者は、Core 以上のプランにおいて、Claude、ChatGPT その他の外部のAIアプリ
   （以下「連携アプリ」）を、本サービス所定の承認画面により、自己のアカウントに
   接続することができます。連携アプリは、利用者が承認した権限（閲覧、変更、削除
   及びアクセス権の変更）及びチームの範囲内で、利用者として本サービス上の情報を
   閲覧し、又は操作します。
2. 利用者は、連携アプリの選択、接続の承認、承認する権限及びチームの範囲について
   責任を負います。連携アプリが利用者の承認した範囲内で行った操作は、当社との
   関係では利用者自身の操作として扱われることがあります。【弁護士確認：消費者
   との関係での有効性、表現】
3. 利用者が連携アプリを通じて提供させた情報は、利用者の指示に基づき、当該連携
   アプリの提供事業者（AI事業者を含みます。）に送信され、当該事業者の利用規約
   及びプライバシーポリシーに従って取り扱われます。当社は、当該事業者による
   取扱いについて責任を負いません。第8条第3項及び第9条第2項は、連携アプリに
   提供された情報には適用されません。【弁護士確認】
4. 利用者は、本サービスの「設定」の「Developer」の「接続済みアプリ」において、
   連携アプリの権限をいつでも変更し、又は接続を取り消すことができます。取り消し
   後、連携アプリは次のリクエストから本サービスを利用できなくなります。取り消し
   は、連携アプリが既に取得した情報の回収を意味しません。
5. 当社は、不正利用の防止、安全の確保その他運営上必要と判断した場合、特定の
   連携アプリ又は接続を、事前の通知なく制限し、又は停止することがあります。
   【弁護士確認：第13条との関係】
6. 連携アプリの利用には、第7条（禁止事項）が適用されます。
7. 連携アプリを接続できるプランは、本サービス上に定めるところによります。

**Article 9-2 (Connected AI apps) — English summary of the proposal**

1. On Core and above, a member may connect an outside AI app (for example Claude or
   ChatGPT) to their account on Genos's consent page. The app acts as the member,
   within the permissions (read, change, delete and change who has access) and the
   teams the member approved.
2. The member is responsible for choosing the app, approving it, and the permissions
   and teams approved. Operations the app performs within what was approved may be
   treated, as between the member and Genos, as the member's own. *(Counsel: validity
   against consumers, wording.)*
3. Information the member has an app fetch is sent, on the member's instruction, to the
   app's provider (including AI providers) and handled under that provider's terms and
   privacy policy. Genos is not responsible for that handling. Articles 8-3 and 9-2 do
   not apply to information given to a connected app. *(Counsel.)*
4. The member can change an app's permissions or revoke it at any time under Settings →
   Developer → Connected apps. After revocation the app cannot use Genos from its next
   request. Revoking does not recall information the app already received.
5. Genos may restrict or suspend a particular app or connection without prior notice
   for abuse prevention, security or operation. *(Counsel: relation to Article 13.)*
6. Article 7 (prohibited acts) applies to use of connected apps.
7. Which plans may connect apps is as stated on the service.

## 5. What Ken fills in or decides

| Item | Who |
| --- | --- |
| Operator name, court, effective date (the 【】 placeholders) | Ken, with counsel's advice on the court |
| Checkbox at signup, or link with notice | Ken, on counsel's advice |
| Whether a password reset should end connected-app connections | Ken (a product decision; counsel may have a view on the privacy side) |
| Publishing: terms at `/terms`, footer link, signup link, privacy section | Claude builds it once counsel has approved the wording |

## 6. What this brief does not claim

- Product facts above come from the code and docs at 2026-11-07 (genos-api `main`,
  with #639 and the destructive-call log pending). Nothing was run against a live
  ChatGPT. The live retention value and per-tier overrides were not read from
  production.
- Statements about Anthropic, OpenAI and Google are descriptions of how the product
  sends data, not a reading of their contracts.
- No part of the proposed clause has been reviewed by a lawyer.
