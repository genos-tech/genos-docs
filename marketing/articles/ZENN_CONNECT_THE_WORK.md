# Zenn — アイデア記事 (JA, dev向け)

## Posting notes

- Zennの記事frontmatter（下のyamlをそのまま使用）。`published: false` で
  下書き投入 → 最終確認して `true` に。
- 「すべての関係をGraphRAGしている」と読める表現は避ける。現在、検索順位へ
  自動融合しているedgeはtask dependencyだけ。
- 体験談の細部はドラフト。**実際と違う箇所は公開前に修正。**

```yaml
---
title: "AIに仕事の文脈を理解させたいなら、ツールではなく関係を繋ぐ"
emoji: "🧩"
type: "idea"
topics: ["個人開発", "ai", "rag", "productivity"]
published: false
---
```

## 記事本文

---

## TL;DR

- 複数の業務ツールをAIから読めるようにしても、ツール間の因果関係までは
  取得できない
- 足りないのは必ずしもEmbedding精度ではなく、
  **「どの議論から、どの仕事が生まれたか」という保存済みedge**
- そこでチャット・タスク・ノートを同じworkspace内に置き、生成元や依存を
  明示的なIDで結ぶプロダクトを個人開発した
- ただし、保存した関係と、現在retrievalで自動探索できる関係は同じではない

## 「接続できる」と「答えられる」は別だった

Slack、Notion、Jiraのような複数サービスをMCPやAPIでAIへ接続すれば、AIは
メッセージ、文書、チケットを取得できます。これは大きな前進です。

しかし、次の質問は取得APIを増やすだけでは解けません。

> このタスクは、なぜ始まったのか？

検索語に近いメッセージと仕様書とタスクは集められます。それでも、結果の中に
「このthreadがこのtaskの生成元である」という情報がなければ、モデルは時刻や
文章の類似から関係を推測するしかありません。

ここでは、3種類の情報を分けて考える必要があります。

1. **entity**: message、task、noteそのもの
2. **attribute**: status、assignee、更新日時
3. **relation**: `created_from`、`blocks`、`references`

Embeddingが表現するのは主に本文の近さです。`Task A blocks Task B`が本文に
書かれず、関係テーブルにしかなければ、BのEmbeddingを改善してもAからBへは
到達できません。保存されていない関係なら、なおさらです。

`Retrieval is not understanding`というより、実装上はもう少し限定的で、
**retrieverが見られない関係を、LLMの理解力で埋めない**という話でした。

## 関係を推定する前に、書き込み時に残す

そこで個人開発しているGenosでは、チャット、タスク、ノートを1つのworkspaceに
置き、操作時に関係を残す設計にしました。

```text
Channel → Message / Thread
                  └─ created_from → Task

Task A ── blocks ──> Task B

Task / Chat ← references → Note
```

重要なのは「同じDBに入れた」ことではなく、後から安定して辿れるIDを保存する
ことです。例えばthreadからtaskを作る経路なら、task側に元threadを識別できる
参照を持たせます。タスク依存はDjangoの`TaskDependency`として
`blocker_task → blocked_task`を保存します。

この時点で、AIの選択肢は変わります。

```text
推測:
  title/bodyが似ているものを並べ、関係らしさをモデルに判断させる

参照:
  検索で起点を見つけ、保存済みedgeを辿り、閲覧可能な到達先だけを渡す
```

後者でもモデルが誤答しないわけではありません。ただし、少なくとも
「関係がある」という根拠を、文章の雰囲気ではなくアプリケーションの状態へ
戻せます。

## 保存しているgraphと、検索しているgraphを混同しない

ここは製品説明で一番過大になりやすい部分です。

Genosの通常検索は、OpenSearch上のBM25とdense vectorをRRFで統合します。
その後、agent検索に限って、上位taskを起点に`TaskDependency`を最大2-hop
辿り、到達taskを検索結果へ追加します。

```text
BM25 + kNN
  → RRF
  → chunkをentityへ集約
  → rerank / score fusion
  → TaskDependencyを最大2-hop展開
  → result limit
```

現在、自動的に検索順位へ融合しているのはこの**task dependency edgeだけ**です。

- chatやnoteの全文は検索対象になる
- agentはtoolを選べばproject/channel membershipなども読める
- しかし、note↔chat↔taskのあらゆるrelationを汎用graph traversalしている
  わけではない
- 「どのdecisionがどのdocをobsoleteにしたか」という専用edgeも、現状はない

つまり、統合workspaceはgraphを作れる土台ですが、土台があることと全edgeが
retrievalへ実装済みであることは別です。

## ACLは「検索後にタイトルを隠す」では足りない

関係探索を追加すると、本文を返さなくても存在が漏れる可能性があります。

> 閲覧可能なTask Aには、閲覧不可のTask Bというblockerが存在する

これ自体が機密情報になり得ます。現在のdependency expansionでは、edge探索は
team内に限定し、到達したtaskの本文をOpenSearchから取り直す段階で、通常検索と
同じ`team_id + acl_user_ids` filterを通します。通らないtaskは結果へ注入しません。

ここにも境界があります。DB上でedge IDへ到達することと、そのentityを利用者へ
開示できることは別です。新しいgraph pathを作るたび、最終fetchに既存ACLを
継承させる必要があります。

## 評価も「AI全体の精度」ではなく、関係ごとに置く

2-hopを有効にした根拠は、広い意味での「回答精度が上がった」ではありません。
固定fixture上の専用retrieval caseです。

```text
framer-motion spike
  └─ blocks → Hero build
                 └─ blocks → Accessibility audit
```

1-hop設定では2-hop先を求めるcaseのrecallが`0.0`、2-hop設定では`1.0`に
なりました。これは**その1ケースのrecall**であり、一般的な検索品質の
100%改善ではありません。

さらに、日本語の言い換えから英語taskへ入るvector-only起点は、誤った起点から
graph noiseを増幅するため現在も無効です。専用caseを赤のまま残しています。

「relationごとに、失敗を再現するcaseを先に置く」。これをしないと、
GraphRAGという名前だけが大きくなり、何が解けたのか分からなくなります。

## 採用した構成

- API: Django 5 + DRF
- realtime messaging: Flask + Socket.IO
- collaborative note: Yjs + Hocuspocus
- frontend: React 19 + Vite
- retrieval: OpenSearch（BM25 + kNN + RRF）と限定的なdependency expansion

珍しい構成を選ぶことより、関係をどこで生成し、どのIDで保存し、どのACLで
再取得するかを決める方が難しい作業でした。

## 理想論ではなく、現在の制約

Genosは一人で開発しているWebブラウザ専用の、開発途中のプロダクトです。task dependency以外の
graph融合、event順序の理解、長い会話の完全な記憶などは未完成です。

ログイン不要のデモは[genosai.dev](https://genosai.dev)で公開しています。
無料プランもクレジットカードなしで使えます。

関連記事(同じテーマをブログで短くまとめています): https://genosai.dev/blog/one-note-for-scattered-links-ja

「関係を明示的に保存する」という方向性は正しくても、どのrelationを
product actionとして自然に記録できるかは別問題です。手入力を要求しすぎれば
graphは育ちません。この設計で詰まりそうな点があれば、ぜひコメントで
教えてください。

---
