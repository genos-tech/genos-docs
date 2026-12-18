# Zenn — 技術記事: 明示的グラフをhybrid searchへ融合する (JA)

## Posting notes

- Zenn CLIへ移すときは、下のfrontmatterをファイル先頭に置いてください。
- 「GraphRAGで精度が100%改善」のような一般化はしないでください。0 → 1.0は
  2-hop専用evalケースのrecallであり、プロダクト全体の精度ではありません。
- 既存のZenn記事が「なぜ関係を保存するか」を扱うのに対し、この記事は
  `TaskDependency`を検索順位へ入れる実装・安全策・失敗中の課題に絞ります。

```yaml
---
title: "Embeddingでは見つからない「2つ先のタスク」をGraphRAGで検索結果に入れる"
emoji: "🕸️"
type: "tech"
topics: ["rag", "opensearch", "ai", "django"]
published: false
---
```

## 記事本文

---

## TL;DR

- BM25とベクトル検索で起点タスクは見つかっても、本文に同じ単語がない
  「依存関係の2つ先」は見つからない
- 原因はEmbeddingの品質ではなく、関係が`TaskDependency`テーブルにしか
  存在しないこと
- hybrid searchの最後に、上位タスクを起点とする最大2-hopのグラフ探索を追加した
- ただし、誤ヒットからグラフ全体へノイズを広げないため、起点には
  lexical anchorを要求している
- cross-lingualなvector-only起点は、現在も意図的に未解決のまま
- ここでいうGraphRAGはtask dependency専用のretrieval overlayであり、
  workspace全体のknowledge graphやLLMによるedge抽出ではない

## Embeddingを改善しても、見つからないタスクがあった

個人開発しているワークスペースGenosでは、チャット・タスク・ノートを
OpenSearchへ入れ、BM25とkNNをRRF（Reciprocal Rank Fusion）で統合しています。

あるテストデータには、次の依存関係があります。

```text
framer-motion調査
  └─ blocks → ヒーロー画面の実装
                 └─ blocks → アクセシビリティ監査
```

ここで、次の質問をします。

> framer-motion調査の下流にあるタスクは？

BM25もベクトル検索も「framer-motion調査」は見つけます。しかし、
「アクセシビリティ監査」は見つかりません。

当然です。そのタスクのタイトルにも本文にも、`framer-motion`という単語は
ありません。意味が似ている必要もありません。関連性は
`TaskDependency`テーブルのエッジにだけ存在します。

検索インデックスへ平坦化した時点で、質問に必要な情報を捨てていました。

## hybrid searchの最後にグラフ探索を足す

既存の検索パイプラインは、概ね次の順番です。

```text
BM25 + dense kNN
  → RRFで統合
  → chunkをentity単位に集約
  → rerank / score調整
  → dependency graphを展開  ← 追加
  → limit件へ切り詰め
```

ここでいうGraphRAGは、LLMで文章から巨大なknowledge graphを抽出するものでは
ありません。アプリケーションがすでに持っている、明示的なタスク依存関係を
使うだけです。project membershipやnote referenceもデータとしては存在しますが、
このpathでは探索しません。

処理は次のとおりです。

1. 通常検索の上位に入ったtaskを、最大5件まで起点にする
2. `TaskDependency`を両方向へ最大2-hop探索する
3. 到達したtaskを、通常検索と同じACL filter経由でOpenSearchから取得する
4. まだ結果にないtaskを、距離に応じて減衰したscoreで注入する
5. `graph:dependency:upstream/downstream`を付け、由来を残す

起点のscoreを`s`、1-hopごとの重みを`w`、距離を`h`とすると、注入する
scoreは次の式です。

```python
graph_score = s * (w ** h)
```

現在のデフォルトは`w = 0.9`です。1-hopなら`0.9s`、2-hopなら`0.81s`。
同じtaskへ複数経路で到達した場合は、最も高いscoreを採用します。

### 同じdependencyでも、2つの経路がある

Genosには、この自動展開とは別に`get_task_blockers`というagent toolがあります。

```text
retrieval overlay:
  通常検索の上位task → dependencyを展開 → grounding候補へ追加

reactive tool:
  modelがdependency質問だと判断 → 指定taskのblocker / blocked taskを直接取得
```

前者は検索順位の仕組みで、後者はtool selectionの仕組みです。同じ
`TaskDependency`を読むため混同しやすいのですが、評価の失敗も異なります。
overlayが失敗すれば関連taskがtop-Nへ入らず、tool pathが失敗すればmodelが
toolを選ばない、または起点taskを誤ります。

## なぜvector検索の1位を、そのまま起点にしないのか

ベクトル検索は、意味の薄い文字列にも「一番近い結果」を返します。

もし偶然1位になったtaskから無条件にグラフを広げると、1件の誤ヒットが
関連taskを何件も連れてきます。互いに依存関係があるため、結果だけを見ると
妙に一貫していて、かえって正しそうに見えます。

そこで現在は、グラフ探索の起点に**lexical anchor**を要求しています。
具体的には、BM25 laneにも出現したtaskだけを起点にします。

`framer-motion`のような具体語ならBM25に当たる。意味不明なqueryでvectorだけが
何かを拾っても、グラフは展開しない。これは精度を上げる機能というより、
ノイズを増幅しないためのguardです。

## vector-only起点の閾値を作ったが、OFFにした

このguardには欠点があります。

日本語の言い換えから英語タイトルのtaskを見つけるようなcross-lingual queryは、
ベクトル検索だけに当たり、BM25には当たらないことがあります。本物の強い
vector hitなら、そこからグラフを展開したい。

そこで`RAG_GRAPH_VECTOR_FLOOR`という閾値を実装しました。しかし、現在は
OFFです。

理由は、RRF後のscoreでは、強いvector hitと「ノイズだけれどvector laneで
1位」の結果を区別できなかったからです。RRFは順位を統合する仕組みなので、
元のcosine similarityの差が潰れます。

閾値を下げるとcross-lingualケースは通る一方、gibberishからもグラフが
展開される。上げると両方落ちる。

実装した設定値を有効にすることより、「今のscoreでは安全に調整できない」と
判断してOFFにしておく方を選びました。

次に必要なのは閾値調整ではなく、raw kNN similarityをfusion後まで保持する
ことです。

## コストをグラフサイズから切り離す

探索はfrontier方式ですが、無制限には歩きません。

- 起点: 最大5 task
- 深さ: 最大2-hop
- 注入: 最大5 task
- DB query: 1-hopにつき1回
- OpenSearch: 選ばれたneighborをまとめて1回取得

ワークスペース全体のグラフが大きくなっても、1回の検索コストには上限が
あります。

また、グラフ処理全体をbest-effortにしています。DBまたはneighbor取得が
失敗したら、グラフ展開前の検索結果をそのまま返します。GraphRAGの失敗で
通常検索まで落とさないためです。

キー入力ごとに走るtypeaheadでは、この処理自体をskipします。数百ms以内の
検索UIと、AIが関係を辿って答える経路では、使えるlatency budgetが違います。

## ACLはエッジにも必要

「閲覧できるtask Aが、閲覧できないtask Bをblockしている」という事実も、
情報漏えいになり得ます。

現在の実装では、DBのedge walk自体は`team_id`で絞ります。これはtenant境界ですが、
entityごとの閲覧可否をedge queryで判定しているわけではありません。

グラフ探索でIDへ到達しても、そのまま結果には入れず、neighborの取得時に
通常検索と同じ`team_id + acl_user_ids` filterを必ず通します。
権限のないtaskは、タイトルを隠すのではなく、存在自体を検索結果へ注入しません。

つまり「edgeを辿れた」と「結果として開示できる」を分離しています。現在の
出力経路ではACLを継承できますが、将来edge provenanceや到達件数をUIへ出すなら、
それらも不可視nodeの存在を漏らさないか再設計が必要です。

## 1-hopから2-hopへ変えた根拠

評価には、1-hop用と2-hop用を分けて用意しました。どちらも通常の検索品質全体を
代表するbenchmarkではなく、固定fixture上のretrieval-nativeな回帰caseです。

- 直接blockされる「ヒーロー画面の実装」が出るか
- さらに下流の「アクセシビリティ監査」が出るか

最大1-hopでは、2-hop targetのrecallは`0.0`。最大2-hopにすると、そのケースは
`1.0`になりました。1→2-hopでfrontier queryが最大1回増えるため、探索全体では
最大2回の`TaskDependency` queryになります。

この狭い測定結果を根拠に、デフォルトを2-hopにしています。
「深く歩けば歩くほどよい」とは考えていません。3-hopは、先に専用の赤い
evalケースを作り、ノイズを増やさないと確認できるまで追加しません。

cross-lingual + 2-hopのケースは、今も意図的に赤いまま残しています。
未解決の境界を見えなくするより、次に解くべき問題として固定するためです。

もう1つ重要なのはeval modeです。通常の`eval`検索はBM25 + vector + RRFの
deterministic coreを測るため、rerankerやgraph overlayを既定でOFFにしています。
GraphRAG専用caseだけが`overlays: true`でopt-inします。GraphRAGの効果を測る
ケースと、raw retrievalのCI floorを同じ母集団として扱わないためです。

agentのbehavior evalには、別途`get_task_blockers`を選べるかを見るcaseがあります。
retrieval recallが緑でも、modelが正しいtoolを使う保証にはなりません。逆も同じです。

## まとめ

RAGの失敗を見ると、Embedding modelやrerankerを変えたくなります。

しかし、質問が`A blocks B`、`X supersedes Y`、`この議論からこのタスクが
生まれた`という**関係**を求めているなら、text similarityだけでは原理的に
足りません。

まず確認すべきなのは、

> その関係は、retrieverが見られる場所に存在しているか？

でした。

Genosはチャット・タスク・ノートをつなげて保存するワークスペースとして
個人開発しています。ログイン不要のデモは
[genosai.dev](https://genosai.dev)で公開中です。

関連記事(同じテーマをブログで短くまとめています): https://genosai.dev/blog/claude-mcp-task-management-ja

まだ開発途中で、現在自動展開するedgeはtask dependencyだけです。さらに、注入した
neighborはLLM rerankerを再通過せず、target taskの本文freshnessはOpenSearchの
最終index時点に依存します。dependency edgeはDBから最新を読めても、本文まで
同じ時点とは限りません。

もっと良いfusion方法や、vector-only起点のnoise guardに経験がある方がいれば、
ぜひコメントで教えてください。

---
