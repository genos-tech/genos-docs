# 利用規約 / Terms of Service — DRAFT

> ⚠️ **DRAFT — 弁護士レビュー前。公開禁止。**
> This is a working draft for counsel review, NOT legal advice and NOT
> yet publishable. Decisions embedded here (Japanese operative text +
> English summary, the `/legal`・`/privacy` page pattern) follow the
> user decision of 2026-08-01. Placeholders marked 【…】 must be filled
> from the 特定商取引法 page (`/legal`) before publishing. Once
> approved, this becomes `src/lp/TermsPage.tsx` at `/terms`, linked from
> the landing footer and the signup form.
>
> **Grounding note for reviewers:** every operative claim below matches
> the shipped product — Stripe-hosted payment with subscription tiers +
> AI credits, team/project/channel roles (owner/editor/viewer), user
> content in chat/tasks/notes, AI features via business-tier third-party
> APIs (Gemini / Anthropic Claude; no training on customer data), web
> search via Tavily, hosting on Railway / Google Cloud, transactional
> and notification email via Resend. If the product changes, change the
> terms.

---

## 利用規約（正文・日本語）

本利用規約（以下「本規約」）は、【運営者名】（以下「当社」）が提供する
コラボレーションサービス「Genos」（ウェブサイト、アプリケーション及び
関連サービスを含み、以下「本サービス」）の利用条件を定めるものです。
利用者は、アカウントを登録し又は本サービスを利用することにより、本規約
に同意したものとみなされます。

### 第1条（適用）

1. 本規約は、本サービスの提供条件及び当社と利用者との間の権利義務関係を
   定めることを目的とし、利用者と当社との間の本サービスの利用に関わる
   一切の関係に適用されます。
2. 当社が本サービス上に掲載するプライバシーポリシー及び特定商取引法に
   基づく表記は、本規約の一部を構成します。

### 第2条（定義）

1. 「利用者」とは、本サービスのアカウントを保有する個人をいいます。
2. 「チーム」とは、本サービス上で複数の利用者が共同作業を行うために
   作成される単位をいいます。
3. 「ユーザーコンテンツ」とは、利用者が本サービスに投稿・保存する
   メッセージ、タスク、ノート、ファイルその他一切のデータをいいます。
4. 「AI機能」とは、本サービスに含まれる検索・要約・エージェント等の
   人工知能を用いた機能をいいます。

### 第3条（アカウント登録）

1. アカウント登録は、正確かつ最新の情報をもって行うものとします。
2. 未成年者は、法定代理人の同意を得た上で本サービスを利用するものと
   します。
3. 当社は、登録申請者が本規約に違反したことがある場合その他当社が
   不適当と判断した場合、登録を拒否することがあります。

### 第4条（アカウントの管理）

1. 利用者は、自己の責任においてアカウントの認証情報を管理するものとし、
   第三者への貸与・譲渡・共用をしてはなりません。
2. 認証情報の管理不十分による損害の責任は利用者が負うものとし、当社は
   当社に故意又は重過失がある場合を除き責任を負いません。
3. アカウントの不正利用を認知した場合、利用者は直ちに当社に通知する
   ものとします。

### 第5条（チームおよび権限）

1. チーム内のユーザーコンテンツへのアクセス権限は、チーム・プロジェクト
   ・チャンネル等に設定される役割（オーナー、エディター、ビューアー等）
   に従います。
2. チームのオーナー及びエディターは、当該チームのメンバー管理・コンテンツ
   管理について、チーム内の他の利用者に対する責任を負います。当社は
   チーム内部の紛争について関与する義務を負いません。
3. オーナーが長期間応答しない場合の権限移転（オーナーシップクレーム）は、
   本サービス所定の手続によります。

### 第6条（料金および支払い）

1. 本サービスには無料プラン及び有料プランがあり、各プランの内容・料金は
   本サービスの料金ページに表示するとおりとします。
2. 有料プランの決済は、当社が利用する決済代行事業者（Stripe）を通じて
   行われ、購読期間ごとに自動更新されます。解約・返金の条件は特定商取引法
   に基づく表記によります。
3. AI機能の利用量（クレジット等）はプランごとに定められ、当社は公正な
   利用の範囲を超える利用を制限することがあります。
4. 当社は、料金体系を変更する場合、相当な予告期間をもって通知します。

### 第7条（禁止事項）

利用者は、本サービスの利用にあたり、以下の行為をしてはなりません。

1. 法令又は公序良俗に違反する行為
2. 当社又は第三者の知的財産権、プライバシーその他の権利を侵害する行為
3. 本サービスのサーバー・ネットワークに過度の負荷をかける行為、不正
   アクセス、リバースエンジニアリングその他本サービスの運営を妨害する行為
4. 他の利用者の認証情報の使用、なりすまし行為
5. 迷惑メール送信、マルウェア配布その他第三者に損害を与える行為
6. AI機能を用いた違法・有害コンテンツの生成又は拡散
7. その他当社が合理的に不適切と判断する行為

### 第8条（ユーザーコンテンツの権利）

1. ユーザーコンテンツの知的財産権は、利用者又は正当な権利者に帰属します。
2. 利用者は当社に対し、本サービスの提供・維持・改善（バックアップ、
   検索インデックス作成、AI機能への入力を含む）に必要な範囲で、ユーザー
   コンテンツを使用する非独占的な権利を許諾します。
3. 当社は、ユーザーコンテンツを本サービスの提供目的以外に使用せず、
   AIモデルの学習（トレーニング）に使用しません。

### 第9条（AI機能）

1. AI機能の出力は自動生成されたものであり、当社はその正確性・完全性・
   有用性を保証しません。利用者は自己の判断と責任において出力を利用する
   ものとします。
2. AI機能の提供にあたり、ユーザーコンテンツの一部が当社の委託先である
   AI事業者（Google Gemini、Anthropic Claude 等の法人向けAPI）により
   処理されることがあります。これらの事業者は当該データをモデルの学習に
   使用しません。詳細はプライバシーポリシーによります。
3. AI機能の仕様・提供範囲・利用量は、プラン及び当社の運用方針により
   変更されることがあります。

### 第10条（サービスの変更・中断・終了）

1. 当社は、利用者への事前通知なく本サービスの内容を変更し、又は保守・
   障害・不可抗力等のため一時的に中断することがあります。
2. 当社は、本サービスの全部又は一部の提供を終了する場合、相当な予告期間
   をもって通知し、利用者がユーザーコンテンツをエクスポートできる合理的な
   機会を提供するよう努めます。

### 第11条（保証の否認）

本サービスは「現状有姿」で提供され、当社は、本サービスに事実上又は法律上
の瑕疵（安全性、信頼性、正確性、完全性、特定目的への適合性、セキュリティ
等に関する欠陥、エラーやバグ、権利侵害等を含む）がないことを明示的にも
黙示的にも保証しません。

### 第12条（責任の制限）

1. 当社は、当社の故意又は重過失による場合を除き、本サービスに起因して
   利用者に生じた損害について、賠償責任を負いません。
2. 消費者契約法その他の強行法規の適用により当社が責任を負う場合であって
   も、当社の責任は、当社に故意又は重過失がある場合を除き、損害発生前
   12か月間に当該利用者が当社に支払った利用料金の総額を上限とし、
   逸失利益・間接損害・特別損害については責任を負いません。

### 第13条（利用停止・登録抹消）

1. 当社は、利用者が本規約に違反した場合その他本サービスの運営上不適切と
   判断した場合、事前通知なく、当該利用者による本サービスの利用を停止し、
   又はアカウントを抹消することがあります。
2. 利用者は、本サービス所定の方法により、いつでも自己のアカウントを
   解約できます。

### 第14条（個人情報）

当社による個人情報の取扱いは、プライバシーポリシーによります。

### 第15条（本規約の変更）

当社は、民法第548条の4の定めるところにより、本規約を変更することが
あります。変更後の規約は、効力発生日を定めて本サービス上で周知し、
効力発生日以降の利用に適用されます。利用者に重大な影響を及ぼす変更に
ついては、相当な予告期間をもって通知します。

### 第16条（準拠法・裁判管轄）

1. 本規約は日本法に準拠し、日本法に従って解釈されます。
2. 本サービスに起因又は関連する紛争については、【管轄裁判所名】を
   第一審の専属的合意管轄裁判所とします。

### お問い合わせ

本規約に関するお問い合わせ: genos.support@genosai.dev

制定日: 【日付】

---

## Terms of Service — English Summary

*The Japanese text above is the operative version. This summary is
provided for convenience; if they differ, the Japanese text governs.*

- **The service.** Genos is a collaboration service (chat, tasks, notes,
  and AI features) operated by 【Operator】. By creating an account or
  using Genos you agree to these terms, the Privacy Policy, and the
  commercial disclosure page.
- **Accounts.** Register with accurate information, keep your
  credentials to yourself, and tell us immediately about unauthorized
  use. Minors need parental consent.
- **Teams and roles.** Access to content follows the roles configured in
  the product (owner / editor / viewer at team, project, and channel
  level). Disputes inside a team are the team's to resolve; an absent
  owner can be replaced through the in-product ownership-claim process.
- **Fees.** Free and paid plans as shown on the pricing page. Paid plans
  renew automatically and are billed through Stripe; cancellation and
  refunds follow the commercial disclosure page. AI usage (credits) is
  plan-limited and subject to fair use.
- **Prohibited conduct.** No illegal activity, infringement,
  impersonation, abuse of the infrastructure, reverse engineering,
  malware, spam, or using the AI features to generate or spread illegal
  or harmful content.
- **Your content.** You own your content. You grant us only the license
  needed to run, back up, index, and improve the service — including
  feeding it to the AI features you invoke. **We do not use your content
  to train AI models**, and neither do the enterprise AI APIs we use
  (Google Gemini, Anthropic Claude).
- **AI output.** AI-generated output is provided as-is and may be wrong;
  verify before relying on it.
- **Availability.** The service is provided as-is, without warranties;
  we may change or suspend it, and if we ever discontinue it we will
  give reasonable notice and a reasonable chance to export your data.
- **Liability.** Except in cases of willful misconduct or gross
  negligence, our liability is capped at the fees you paid us in the 12
  months before the damage arose, and excludes indirect and
  consequential damages.
- **Termination.** We may suspend or delete accounts that violate these
  terms; you may cancel your account at any time.
- **Changes.** We may amend these terms per Article 548-4 of the Civil
  Code of Japan, with notice and an effective date; material changes get
  reasonable advance notice.
- **Law.** Japanese law governs; exclusive jurisdiction 【court】.
- **Contact:** genos.support@genosai.dev

---

## Open items before publishing (for the maintainer + counsel)

1. Fill 【運営者名 / Operator】,【管轄裁判所 / court】,【制定日 / date】 —
   operator identity should match the 特定商取引法 page exactly.
2. Counsel review of: the Article 12 liability cap (12-month fees),
   the Article 15 変更条項 (民法548条の4), and whether an EU/US user
   base requires a separate consumer-carve-out clause.
3. Decide whether signup requires an explicit checkbox ("I agree to the
   Terms and Privacy Policy") or link-plus-notice; the fe signup form
   currently has neither. The /terms page PR should add the footer link
   and the signup link at minimum.
4. Cross-check the pricing/cancellation references against the current
   `/legal` wording (they are referenced, not restated, on purpose).
