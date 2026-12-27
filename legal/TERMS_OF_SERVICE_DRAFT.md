# 利用規約 / Terms of Service — DRAFT

> **Status 2026-11-21:** the interim v1 is live at https://genosai.dev/terms (genos-frontend `src/lp/TermsPage.tsx`), approved by Ken; counsel review is due at the first paying user (MIP-1844). This file stays the counsel draft.

> **Status 2026-12-27 (MIP-3634):** the wording about reports, blocks, the check before sending, the
> minimum age and the Community Rules was read by counsel and approved by Ken. It is written into this
> draft below (1-2, 3-2, 第7条, 8-4, 8-5, 第13条 and 第13条の2). The live page has other article
> numbers; its text is in genos-frontend `src/lp/termsContent.ts` and `src/lp/communityRulesContent.ts`,
> and it wins. It takes effect on 2027-01-12.

> ⚠️ **DRAFT — 弁護士レビュー前。公開禁止。**
> This is a working draft for counsel review, NOT legal advice and NOT
> yet publishable. Decisions embedded here (Japanese operative text +
> English summary, the `/legal`・`/privacy` page pattern) follow the
> user decision of 2026-08-01. Placeholders marked 【…】 must be filled
> from the 特定商取引法 page (`/legal`) before publishing. Once
> approved, this becomes `src/lp/TermsPage.tsx` at `/terms`, linked from
> the landing footer and the signup form.
>
> **Grounding note for reviewers (refreshed 2026-11-14, task MIP-1117).**
> Checked against the code on `origin/main` (genos-api `c0cba1e6`,
> genos-frontend `a71696cf`; re-read at genos-api `9d34c831` and genos-frontend `836e5dac`
> for the owner's decisions of 2026-11-14, see below), not against production settings:
> Stripe-hosted payment (the only payment route) with tiers Free, Core,
> Pro, Max and Enterprise (Enterprise set by hand); per-plan AI limits
> (daily ask counts are enforced; monthly AI credits exist in the code
> but are not enforced while `AI_CREDITS_SHADOW` and
> `AI_CREDITS_AUTHORITATIVE` are off, their default; credit packs cannot
> be bought yet); team roles owner / editor / viewer and a project
> `guest` role; cross-team sharing of a group chat, project or note
> folder; user content in chat, tasks and notes; AI features through
> business APIs: Google Gemini (default model, through Google's API or
> Vertex AI on Google Cloud), Anthropic Claude and OpenAI models a member
> can pick in Settings, OpenAI embeddings for search (on by default),
> Cohere re-ranking only if configured, Tavily web search only for
> members who turn it on; hosting on Railway (all service data); email
> through Resend; analytics through PostHog; GIF search through GIPHY;
> Google sign-in and Calendar and GitHub as optional integrations;
> browser push services. The live list is `src/lp/privacyProcessors.ts`
> (the privacy page). **The "no training" sentences (8-3, 9-2) are only
> as true as each vendor's business terms; no contract was read.** If the
> product changes, change the terms.
>
> **Owner decisions of 2026-11-14, shipped in the code** (genos-api #821, #823, #825, #826,
> #827; genos-frontend #955): sign-up now asks for an explicit consent checkbox and records
> it (proposed 3-4); a password reset ends connected apps and API keys and a team's owner
> alone sees a member's email in the connected-apps list (both in the proposed 第9条の2 in
> the counsel brief); the vendors in 9-2 are named "for example" with the complete list in
> the privacy policy. Nothing here is approved by counsel.
>
> **Proposed additions of 2026-11-14** (3-4, 5-4, 9-4, 9-5, 第9条の3, 10-3,
> 13-2 to 13-5) are marked 【弁護士確認】: each is a proposal for counsel
> to rewrite or reject, not approved text. The connected-apps article
> (第9条の2) is proposed in
> [`COUNSEL_BRIEF_TERMS_AND_CONNECTED_APPS.md`](COUNSEL_BRIEF_TERMS_AND_CONNECTED_APPS.md)
> section 4 and is not repeated here.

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
2. 当社が本サービス上に掲載するプライバシーポリシー、特定商取引法に
   基づく表記及びコミュニティルールは、本規約の一部を構成します。
   コミュニティルールと本規約の内容が異なる場合は、本規約が優先します。

### 第2条（定義）

1. 「利用者」とは、本サービスのアカウントを保有する個人をいいます。
2. 「チーム」とは、本サービス上で複数の利用者が共同作業を行うために
   作成される単位をいいます。
3. 「ユーザーコンテンツ」とは、利用者が本サービスに投稿・保存する
   メッセージ、タスク、ノート、ファイルその他一切のデータをいいます。
4. 「AI機能」とは、本サービスに含まれる検索・要約・エージェント・
   ブリーフィング・定期レポート等の人工知能を用いた機能をいいます。
   【弁護士確認：2026-11-14 提案。「ブリーフィング・定期レポート」を追加】

### 第3条（アカウント登録）

1. アカウント登録は、正確かつ最新の情報をもって行うものとします。
2. 本サービスを利用できるのは、16歳以上の方です。お住まいの国や地域の
   法令で未成年に当たる方は、法定代理人の同意を得た上で本サービスを
   利用してください。
3. 当社は、登録申請者が本規約に違反したことがある場合その他当社が
   不適当と判断した場合、登録を拒否することがあります。
4. 登録申請者は、アカウントの登録に際し、本規約及びプライバシーポリシーに
   同意する旨を、本サービス所定の画面において明示的に表示するものとし、
   同意の表示がない場合、アカウントは登録されません。当社は、同意の日時及び
   同意の対象となった本規約等の版を、利用者のアカウントに紐づけて記録します。
   【弁護士確認：2026-11-14 提案。現在の製品では、登録画面の必須チェック
   ボックス「利用規約及びプライバシーポリシーに同意します」により、メール
   登録及び Google・GitHub による新規登録の双方で同意を取得し、同意の日時と
   版の名称（現在は「2026-11-draft」）を記録します。この機能の導入前に登録
   された利用者には記録がありません。本規約の公開後は、版の名称及び利用規約
   へのリンク先（現在は /legal）を更新します】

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
4. チームは、本サービス所定の手続により、他のチームとの間でグループチャット、
   プロジェクト又はノートフォルダを共有することができます。共有を申し出た
   チームのオーナー又はエディターは、共有先のチームの利用者が、設定された権限
   の範囲内で当該情報を閲覧し、又は編集できることについて責任を負います。共有は、
   いずれのチームのオーナー又はエディターもいつでも終了することができます。
   【弁護士確認：2026-11-14 提案。共有先の利用者の行為についての責任分担、
   共有元チームの他の参加者の情報が開示されることの扱い】

### 第6条（料金および支払い）

1. 本サービスには無料プラン及び有料プランがあり、各プランの内容・料金は
   本サービスの料金ページに表示するとおりとします。
2. 有料プランの決済は、当社が利用する決済代行事業者（Stripe）を通じて
   行われ、購読期間ごとに自動更新されます。解約・返金の条件は特定商取引法
   に基づく表記によります。
3. AI機能の利用量（1日あたりの利用回数、クレジット等）はプランごとに
   定められ、当社は公正な利用の範囲を超える利用を制限することがあります。
   【弁護士確認：2026-11-14 提案。現在はクレジットの消費は適用されておらず、
   1日あたりの回数が実際の上限です。クレジットの追加購入はまだ提供されて
   いません】
4. 当社は、料金体系を変更する場合、相当な予告期間をもって通知します。

### 第7条（禁止事項）

利用者は、本サービスの利用にあたり、以下の行為をしてはなりません。

1. 法令又は公序良俗に違反する行為
2. 当社又は第三者の知的財産権、プライバシーその他の権利を侵害する行為
3. 本サービスのサーバー・ネットワークに過度の負荷をかける行為、不正
   アクセス、リバースエンジニアリングその他本サービスの運営を妨害する行為
4. 他の利用者の認証情報の使用、なりすまし行為
5. 嫌がらせ、いじめ、脅迫、暴力の呼びかけ、又は出自、宗教、障害、性別、
   ジェンダー、性的指向などの属性を理由に人を攻撃する行為
6. 性的なコンテンツを共有する行為。本人の同意がない性的な画像や動画（AIで
   作成又は加工したものを含みます。）及び18歳未満の者を性的に扱うものを
   含みます
7. 正当な権利なく、他人の私的な情報を共有する行為
8. スパムや詐欺に当たるものの送信、又はマルウェアその他の危険なファイルの
   配布
9. AI機能を使って、違法又は有害なコンテンツその他この条で禁止するものを
   作成・拡散すること
10. 虚偽と知りながら通報する行為
11. その他当社が合理的に不適切と判断する行為

コミュニティルールは、この条の内容を分かりやすく説明するものです。

### 第8条（ユーザーコンテンツの権利）

1. ユーザーコンテンツの知的財産権は、利用者又は正当な権利者に帰属します。
2. 利用者は当社に対し、本サービスの提供・維持・改善（バックアップ、
   検索インデックス作成、AI機能への入力を含む）に必要な範囲で、ユーザー
   コンテンツを使用する非独占的な権利を許諾します。
3. 当社は、ユーザーコンテンツを本サービスの提供目的以外に使用せず、
   AIモデルの学習（トレーニング）に使用しません。
   【弁護士確認：委託先AI事業者による学習の有無は、各事業者との契約条件に
   依存します（第9条第2項）】
4. 本サービスは、メッセージ又はコメントが送信される前に、既知の詐欺ページ
   へのリンク、危険な種類のファイル及び短いリストに定めた語句が含まれて
   いないかを自動で確認します。確認は当社のサーバー上で行い、そのために
   他の事業者が本文を受け取ることはありません。該当するものがあった場合は
   送信されず、本文は入力欄に残ります。当社が保存するのは件数のみで、本文は
   保存しません。チームのオーナー及び編集者は、特定の語句を許可することが
   できます。
5. 第7条に反するコンテンツは、通報を受けて、第13条の2のとおり削除される
   ことがあります。

### 第9条（AI機能）

1. AI機能の出力は自動生成されたものであり、当社はその正確性・完全性・
   有用性を保証しません。利用者は自己の判断と責任において出力を利用する
   ものとします。
2. AI機能の提供にあたり、ユーザーコンテンツの一部が当社の委託先である
   AI事業者（例えば Google Gemini、Anthropic Claude、OpenAI の法人向け
   API。利用者が選択したモデル及び機能によります。委託先の一覧はプライバシー
   ポリシーに記載します。）により処理されることがあります。当社と当該事業者
   との契約条件上、これらの事業者は当該データをモデルの学習に使用しません。
   詳細はプライバシーポリシーによります。【弁護士確認：2026-11-14 提案。
   事業者は「例えば」とし、完全な一覧をプライバシーポリシーに記載することを
   オーナーが2026-11-14に決定しました。学習に関する表現は弁護士確認が必要です】
3. AI機能の仕様・提供範囲・利用量は、プラン及び当社の運用方針により
   変更されることがあります。
4. AI機能が本サービス上の情報の作成・変更等の操作を提案した場合、当該操作
   は利用者が承認したときに限り実行され、利用者が承認した操作は利用者自身の
   操作として扱われます。当社は、一定の期間及び条件の下で実行済みの操作を
   取り消す機能を提供することがありますが、取り消しができること及びその
   結果を保証しません。既に送信された通知、メールその他外部への送信は取り
   消されません。【弁護士確認：2026-11-14 提案。現在の製品では取り消しは
   7日以内かつその後に変更がない場合に限られ、取り消しできない操作は承認前
   に表示されます】
5. 利用者は、本サービス所定の設定により、AI機能が利用者の指定した日時に
   自動で作成するレポート（以下「定期レポート」）を受け取ることができます。
   定期レポートの作成にAI機能が用いられる場合、その利用量は当該レポートに
   表示され、プランに定める利用量の対象となることがあります。定期レポート
   は利用者がいつでも変更、停止又は削除できます。【弁護士確認：2026-11-14
   提案。現在、定期レポートは Core 以上のプランで提供され、初期状態で朝と
   夕方の2件が作成されます。クレジットの消費の有無は未確認です】

### 第9条の3（外部サービスとの連携）

1. 利用者は、本サービス所定の方法により、Google（カレンダー等）、GitHub
   その他の外部サービスのアカウントを本サービスに連携することができます。
   連携に伴い、当社は利用者が許可した範囲で当該外部サービスの情報を取得し、
   又は利用者若しくは利用者の承認したAI機能若しくは連携アプリの指示に基づき
   当該外部サービス上の情報を作成、変更又は削除することがあります。
2. 外部サービスの利用は、当該外部サービスの利用規約及びプライバシーポリシー
   に従います。当社は、外部サービスの提供、内容及び変更について責任を負い
   ません。
3. 利用者は、本サービス所定の方法により、いつでも連携を解除することができ
   ます。
【弁護士確認：2026-11-14 提案。GitHub 連携は非公開リポジトリを含む repo
権限を求め、Webhook を登録します。カレンダーの予定は保存せず都度取得します
（AI機能の実行記録に残るツール結果を除く）】

### 第10条（サービスの変更・中断・終了）

1. 当社は、利用者への事前通知なく本サービスの内容を変更し、又は保守・
   障害・不可抗力等のため一時的に中断することがあります。
2. 当社は、本サービスの全部又は一部の提供を終了する場合、相当な予告期間
   をもって通知し、利用者がユーザーコンテンツをエクスポートできる合理的な
   機会を提供するよう努めます。
3. 利用者は、本サービス所定の方法により、いつでも自己が作成したデータを
   エクスポートすることができます。【弁護士確認：2026-11-14 提案。現在の
   製品では「設定」の「アカウント」から JSON 形式でダウンロードでき、他の
   利用者が作成したチーム内のコンテンツは含まれません】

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
   判断した場合、当該利用者による本サービスの利用を停止し、又はアカウントを
   抹消することがあります。違反が重大でない場合は、その理由を事前にお知らせ
   します。
2. 利用者は、本サービス所定の方法により、いつでも有料プランを解約し、
   又は自己のアカウントを削除することができます。【弁護士確認：2026-11-14
   提案。「解約」をプランの解約とアカウントの削除に分けました】
3. 有料プランの解約は、当該購読期間の満了時に効力を生じ、以後は無料プラン
   が適用されます。無料プランで表示されない過去のメッセージ等は削除されず、
   有料プランへの変更により再び表示されます。【弁護士確認：2026-11-14 提案】
4. アカウントを削除した場合、当社は、利用者の氏名、メールアドレス及び
   プロフィールを匿名化し、利用者の個人的なノート、ToDo、定期レポート、AI
   機能の履歴、外部サービス及び連携アプリとの連携その他本サービス所定の
   データを削除します。他の利用者と共有されたチーム内のユーザーコンテンツは、
   削除されたユーザーによるものとして残ります。他のメンバーがいるチームの
   オーナーである利用者は、オーナー権限を移転した後でなければアカウントを
   削除できません。【弁護士確認：2026-11-14 提案】
5. アカウントの削除後も、セキュリティ監査の記録及び決済代行事業者が保持する
   顧客情報・請求履歴は、プライバシーポリシーに定めるところにより保持される
   ことがあります。【弁護士確認：2026-11-14 提案】

### 第13条の2（通報とブロック）

1. 利用者は、メッセージ、コメント、ノート、他の利用者又はGenosのAIアシスタント
   の回答を通報することができます。当社は、通報された時点の内容で判断できる
   よう、通報された内容の写しを保存します。
2. 通報には、まずチームのオーナー及び編集者が対応します。24時間以内に対応が
   ない場合、通報がオーナー若しくは編集者に関するものである場合、チーム内に
   他に対応できる者がいない場合、GenosのAIアシスタントの回答に関するもので
   ある場合、脅迫、属性を理由にした攻撃（ヘイト）若しくは性的なコンテンツに
   関するものである場合、又は通報した利用者がGenosサポートを選んだ場合は、
   Genosサポートが対応します。Genosサポートは、24時間以内に対応することを
   目標とします。
3. 通報に対応する者には、通報された内容の写しと、通報した利用者の名前が表示
   されます。通報された内容が非公開のチャットのものである場合も同じです。その
   チャットのその他の内容が、通報によって表示されることはありません。当社は、
   誰が通報したかを、通報された利用者に知らせません。
4. 通報を受けて、通報された内容が削除され、又は通報された利用者がチームから
   外されることがあります。通報した利用者には、結果をお知らせします。
5. 通報を受けてユーザーコンテンツが削除された場合は、その利用者に、削除された
   ものとその理由をお知らせします。ただし、法令で禁じられている場合又は誰かに
   危険が及ぶおそれがある場合を除きます。異議がある場合は、下記のお問い合わせ先
   へご連絡ください。担当者が改めて確認します。
6. 利用者は、他の利用者をブロックすることができます。ブロックの効果は、
   ブロックした利用者にのみ生じます。ブロックされた利用者には知らせません。
   ブロック中に送られたダイレクトメッセージは、ブロックした利用者に届かず、
   解除した後も届きません。一覧に表示される名前や、共有のノートに書かれた
   内容など、引き続き表示されるものもあります。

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
  use. You must be at least 16; minors need parental consent. *(Proposed 3-4, for counsel:)* sign-up
  needs an explicit tick of "I agree to the Terms of Service and the Privacy
  Policy", and Genos records when you agreed and to which version.
- **Teams and roles.** Access to content follows the roles configured in
  the product (owner / editor / viewer at team, project, and channel
  level). Disputes inside a team are the team's to resolve; an absent
  owner can be replaced through the in-product ownership-claim process.
  *(Proposed 5-4, for counsel:)* a team can share a group chat, project
  or note folder with another team; the sharing team's owner or editor
  answers for what the guests can see and do within the permissions set;
  either team can end the sharing.
- **Fees.** Free and paid plans as shown on the pricing page. Paid plans
  renew automatically and are billed through Stripe; cancellation and
  refunds follow the commercial disclosure page. AI usage (daily asks,
  credits) is plan-limited and subject to fair use.
- **Prohibited conduct.** No illegal activity, infringement,
  impersonation, abuse of the infrastructure or reverse engineering; no
  harassment, threats or attacks on people for who they are; no sexual
  content; no sharing of private information without a right to; no spam,
  scams, malware or dangerous files; no use of the AI features for any of
  this; no report you know is false. The Community Rules explain this in
  plain words and are part of the terms.
- **The check before sending.** A message or comment is checked on our own
  server for known scam links, dangerous types of files and listed words.
  If something is found it is not sent. Only a count is stored.
- **Reports and blocks.** You can report a message, comment, note, person
  or AI answer. The team's owner and editors answer first; Genos support
  answers after 24 hours, for reports about an owner or editor, about
  threats, hate or sexual content, or when you choose it. The reported
  person is not told who reported them. If your content is deleted we tell
  you what and why, and you can object. A block has an effect only for you.
- **Your content.** You own your content. You grant us only the license
  needed to run, back up, index, and improve the service — including
  feeding it to the AI features you invoke. **We do not use your content
  to train AI models**, and under our terms with them neither do the
  business AI APIs we use (for example Google Gemini, Anthropic Claude,
  OpenAI; the full list is in the Privacy Policy). *(Counsel: depends on
  each vendor's terms.)*
- **AI output.** AI-generated output is provided as-is and may be wrong;
  verify before relying on it.
- *(Proposed 9-4, 9-5, 第9条の3, for counsel:)* **AI actions and
  reports.** A change the AI proposes runs only if you approve it, and an
  approved change is yours; undo may be offered for a limited time but is
  not guaranteed, and notifications already sent cannot be recalled.
  Scheduled reports you set up may use AI; the usage is shown on each
  report and may count toward your plan's limits. **Integrations**
  (Google, GitHub) follow those services' terms; Genos reads or changes
  data there only as you or what you approved instruct; you can
  disconnect at any time.
- **Availability.** The service is provided as-is, without warranties;
  we may change or suspend it, and if we ever discontinue it we will
  give reasonable notice and a reasonable chance to export your data.
  *(Proposed 10-3:)* you can export the data you created at any time.
- **Liability.** Except in cases of willful misconduct or gross
  negligence, our liability is capped at the fees you paid us in the 12
  months before the damage arose, and excludes indirect and
  consequential damages.
- **Termination.** We may suspend or delete accounts that violate these
  terms; unless the breach is serious, we tell you the reason first. *(Proposed 13-2 to 13-5, for counsel:)* you may cancel a paid
  plan (effective at the end of the period, then the Free plan applies;
  hidden history is not deleted) or delete your account at any time.
  Deletion anonymizes you and deletes your private data; work shared with
  teammates stays as "Deleted user"; a team owner with other members must
  transfer ownership first; security audit records and the payment
  provider's records may be kept as the Privacy Policy says.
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
3. **Decided and shipped 2026-11-14:** signup requires an explicit checkbox ("I
   agree to the Terms of Service and the Privacy Policy"), and the server
   records the time and a version label (`TERMS_VERSION = "2026-11-draft"`)
   (genos-api #826, genos-frontend #955). Its Terms link opens `/legal` until
   `/terms` exists. Left: counsel's wording of 3-4; the /terms page PR must
   add the footer link, point the signup link (`TERMS_PATH`) at `/terms` and
   change the version label. Accounts made before this have no record (the
   owner's pre-launch testers consented to him directly). Stripe Checkout can
   also show a terms checkbox, but `STRIPE_TOS_CONSENT` defaults to off.
   `/support` now exists; `/terms` still has no route.
4. Cross-check the pricing/cancellation references against the current
   `/legal` wording (they are referenced, not restated, on purpose).
5. (2026-11-14) Counsel to accept, rewrite or drop each proposed
   addition marked 【弁護士確認】 (3-4, 5-4, 9-4, 9-5, 第9条の3, 10-3, 13-2 to
   13-5) and the connected-apps article 第9条の2 in the counsel brief.
6. (2026-11-14) Before publishing, re-check against production settings
   that the code facts in the grounding note hold: which AI vendors are
   enabled, whether credits are enforced, whether report AI sentences
   run (`REPORT_AI_SENTENCES`).
