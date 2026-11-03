# UX ベースのプラン設計 — 実装計画

**English version:** [`UX_TIER_MODEL_PLAN.md`](UX_TIER_MODEL_PLAN.md)
（EN が原本です。内容が食い違った場合は EN を正とします）

**ステータス:** ✅ 2026-08-01 **全 5 本柱 + フェアユース切替を実装・マージ済み**
（本番稼働中）。ダイジェスト（§8）と適応エフォート（§5.3）はコードは入っており、
前者は Railway cron サービス未作成、後者は `AGENT_AUTO_EFFORT` 未設定のため
意図的に停止中です。デプロイ手順は
[`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md) §4.15。
PR 一覧・実装時の差分は EN 版冒頭を参照 — この JA 版は計画時点の記録です。
**置き換え対象:** `SUBSCRIPTION_TIERS.md` §1 の「量」ベースの上限表。
（同ドキュメントはティア*解決ロジック*・Stripe・運用手順のリファレンスとして
そのまま有効です。変わるのは上限表だけです）

**2026-08-13 追記 — MEMORY 行の*ラベル*を変更しました。** 柱 C の行は
「何を覚えているか」として出荷しましたが、frontend #466 で
**「何を参照するか」** に書き換えました。エンタイトルメント（レーン構成、
ティアごとの値）は一切変わっていません。動いたのは料金ページの文言だけです
— 「覚えている」はユーザーが確認・編集できる記憶ストアの存在を示唆しますが、
そのような UI はありません。**本ドキュメントは当時のまま残しています** ので、
§1.2 の表と §6 は旧ラベルのままです。現行の表記は
`SUBSCRIPTION_TIERS.md` §1.1 側が保持しています。経緯は
[`GENOS_CAPABILITY_ROADMAP.md`](../spotlight/GENOS_CAPABILITY_ROADMAP.md) §3.5。

**2026-11-03 追記 — MIP-891 で MEMORY 柱に「見る・共有をやめる・消す」が加わり、
§6 の読み方に訂正が入りました。** 出荷したもの: genos-api #553（会話を 1 件、または
チーム内の自分の会話をすべて削除。インデックスは削除の確定直後に消去）、genos-api #554
（`share_answers_with_team` 設定、回答 1 件ずつの取り下げ、共有中の一覧）、
genos-frontend の「What Genos remembers」ページ。実装後の事実が §6 と 2 点異なります
（§6 自体は当時のまま残しています）。

1. **`search_knowledge_base` の `exclude_lanes` は「ティアから」決まりません。**
   §6.2 は 2 つの入口でティアから設定するとしていますが、実装では `SearchView` だけ
   がそうで、エージェントの `search_knowledge_base` は全プランで **両方** のレーンを
   常に除外します（グラウンディング・ガード）。つまり `agent_memory` は回答の根拠
   づけを変えません。`none` と `own` の差は `search_past_conversations` が宣言されるか
   どうかで、これはエージェントの回答を **変えます**。
2. **ティアが制御するのは読み取りだけで、書き込みではありません。** どのプランの
   完了済みの実行もインデックスされ（チーム向けレーンは共有ルールの範囲で）、チーム
   向けレーンに回答を集めるときも質問者のプランは確認しません。オプトアウトと削除が全プランに必要なのは
   このためです。

履歴ウィンドウ（§6.3）は引き続き「隠す」だけです。ユーザー自身の削除、運用側の保持
期間、アカウント削除は別の仕組みです。挙動・API 契約・既知の制約は
[`GENOS_MEMORY.md`](../spotlight/GENOS_MEMORY.md)（EN のみ）を参照してください。

---

## 0. このドキュメントの使い方

読者はおそらく、文脈を持たない新しいセッションです。次の順に読んでください。

1. **§1** — 決定内容と目標の表。ユーザーが求めているものです。
2. **§2** — 検証済みの事実。1 週間以上経過したものは、依拠する前に再検証してください。
3. **§3** — 接続点（seam）。すべての強制ポイントとパス。
4. **§4〜§9** — 柱ごとに 1 節。各節は独立して読めます。
5. **§10** — PR シリーズとマージ順序。コードを書き始めるならここから。
6. **§11** — 落とし穴。最初のバグの後ではなく、最初の PR の前に読んでください。

本リポジトリ内の前提資料: `operations/SUBSCRIPTION_TIERS.md`（§3 ティア解決、
§8 Stripe）、`operations/AI_CREDIT_ENGINE.md`、`operations/EFFORT_LEVELS.md`。

**リポジトリ規約:** 変更 1 件につき `main` から 1 ブランチ + 1 PR
（先に fetch すること。マージ済みブランチは削除されるためローカル参照が陳腐化します）。
マージはメンテナが行います。テストは docker コンテナ内で実行します。
⚠️ genos-api に対して `manage.py test` を**同時に 2 つ実行しないでください**。
2 つ目が `test_origin` を drop し、1 つ目の結果を無効化します。

---

## 1. 決定内容

### 1.1 原則（ユーザー、2026-07-27）

> *「ティアは UX で分けたい。どれだけデータを保持できるかでも、どれだけクレジットを
> もらえるかでもなく。ユーザーには**体験**に対して支払ってほしい。良い体験は高い
> ティアで手に入るべきだ」*

当初の案は「量」を並べた 9 行の表（クレジット、保持期間、作成上限、アップロード
サイズ）でした。あの表が売っているのは**許容量**です。承認された案が売るのは
**能力**、すなわち Genos が何をしてくれるか、どれだけ深く考えるか、何を覚えて
いるか、何を見られるか、そして頼まなくても向こうから来てくれるか、です。

量的な上限がなくなるわけではありません。**製品の売り文句であることをやめる**だけです。
不正利用を止めるために必要な水準に設定された、目に見えないフェアユースの
下支え（§9）になります。

**なぜ量的上限を完全に撤廃できないか:** AI のコストは変動費であり、利用量に比例
します。`LLM_TIER_COST_OPTIMIZATION.md` に記録されているとおり、現行の上限は
最悪ケースの月次 COGS が価格の 20〜29 倍になる水準で、これは収益化前の投資として
**意図的に**そう設定されています。UX が優れていて上限のないティアは、最も安い
プランにおける青天井の負債です。フェアユースの行は、見出しを体験の話に保ったまま、
この投資額を有限に保つための仕組みです。

### 1.2 目標の表

| 行 | Free | Core ($10) | Pro ($20) | Max ($40) | Enterprise |
|---|---|---|---|---|---|
| **Genos が何をするか** | 答える | 実行する | 整理する | 整理する | 整理する |
| **どれだけ深く考えるか** | 高速 | 十分 | 深い | 深い + 自動調整 | 深い + 自動調整 |
| **何を覚えているか** | この会話のみ | 自分の履歴 | + チームの履歴 | + チームの履歴 | + チームの履歴 |
| **何を見られるか** | ワークスペース | + Web、+ Calendar | + GitHub | + GitHub | + カスタム |
| **向こうから来てくれるか** | — | — | 週次ダイジェスト | 日次ダイジェスト + アラート | カスタム |
| **サポート** | コミュニティ | メール | 優先 | 優先 | 専任 |
| *フェアユース* | *5 Cr · 50/月 · 6ヶ月 · 5MB* | *30 Cr · 200/月 · 1年 · 25MB* | *70 Cr · 500/月 · ∞ · 50MB* | *150 Cr · ∞ · ∞ · 100MB* | *個別* |

### 1.3 当初の 9 行からの対応関係

失われた行はありません。4 行が柱に昇格し、5 行がフェアユースに降格します。

| 当初の行 | 移行先 |
|---|---|
| AI Web 検索の可否 | §7 Reach（「何を見られるか」） |
| AI 回答をノートとして保存 | §4 Agency — 実質「Core の Genos はノートを書ける」 |
| プレミアム AI モデル / "High" effort | §5 Depth（「どれだけ深く考えるか」） |
| Genos 回答の再利用 | §6 Memory（「何を覚えているか」） |
| Genos 履歴の保持期間 | §6 Memory |
| 月間 AI クレジット | §9 フェアユース（脚注） |
| メッセージ保持期間 | §9 フェアユース（脚注） |
| 月間タスク/ノート作成数 | §9 フェアユース（脚注） |
| ファイルアップロードサイズ | §9 フェアユース（脚注） — **コードは既に目標値どおり。変更不要** |
| — *新規* — | §4 Agency の段階 ⭐ |
| — *新規* — | §8 能動的ダイジェスト ⭐ |

### 1.4 全体を縛る設計ルール

Wave 1 のフィードバック（2026-07-10、
`mvp_roadmap/23_agent_bau_work_agent_implementation.md` に記録）より:

> **エージェント機能に固定 UI ボタンを置かないこと — 会話のみ。**
> ユーザーは機能ごとの UI アフォーダンスを嫌い、実際に削除させました。

したがってティア制御は、**鍵アイコンの壁になってはいけません**。以下のエージェント
側のゲートはすべて、*モデルにツールを宣言しない*ことで実現します。Free ユーザーの
Genos は、実行する代わりに単に答えるだけであり、持っていない能力に言及することも
ありません。鍵アイコンが許容されるのは、純粋な設定画面（Integrations ページ、
effort ピッカー）だけで、会話の中では決して使いません。

---

## 2. 検証済みの事実（2026-07-27 時点）

依拠する前に再検証してください。いずれもある時点のスナップショットです。

| 事実 | 検証方法 | なぜ重要か |
|---|---|---|
| 本番フラグ: `AGENT_EFFORT_LEVELS=true`, `AI_CREDITS_AUTHORITATIVE=true`, `AI_CREDITS_SHADOW=true`, `AI_COST_METER=true` | `railway ssh --service backend-django` | `resolve_user_effort` が**実際に通る経路**なので §5 は実装可能。クレジットが**実際の**顧客上限。 |
| 🔴 **プレミアムモデルは現在ノーガード。** `llm_models.yaml` は `free: {highend: 0}` と宣言しているが、クレジットが authoritative のとき `agent_views.py:958` はモデル単位の `check_remaining` を丸ごとスキップする。 | コード確認 + フラグ確認 | **現時点で Free ユーザーは Opus を使えます。** §5 は単に柵を足すのではなく、実在するコスト漏れを塞ぎます。 |
| クラス上限では "High" を制御できない。Gemini の 3 段は class light/light/**middle** なので、gemini の High は `highend` ではない。 | `llm_models.yaml` の rung コメント | 上限は**コストクラスではなく effort の段（rung）**に掛ける必要があります。 |
| `ensure_monthly_grant` に `delta = target - already; if delta <= 0: return` がある | `credit_ledger.py:96` | 付与量を減らしても、遡及回収もマイナス残高も発生しません。 |
| アップロード上限は既に目標値と完全一致（5/25/50/100/200 MB） | `settings.py` TIER_QUOTAS + `upload_limits.py` | 作業不要。 |
| ツールレジストリ: **57 ツール — 書き込み 13（`requires_approval=True`）、読み取り 44** | `agent/tools/*.py` から列挙 | Agency の段階を作る材料。 |
| `SUBSCRIPTION_TIERS.md` §8.2 が扱うのは**価格**の据え置きのみ（Stripe price id、`tier_for_price()`）。付与内容の据え置き機構は存在しない | ドキュメント確認 | §12 未決事項 3 を参照。 |

---

## 3. 接続点（seam）— 強制ロジックの置き場所

ティア解決はすべて **`get_effective_tier(user_id)`** を通ります。これは
max(個人の `CustomUser.tier`, 所属中の全チームの `plan`)、序列は
free < core < pro < max < enterprise、Redis に 60 秒キャッシュ
（`origin/search_engine/quota.py:135`）。以下のゲートはすべてこれを継承するため、
**有料チームに属する Free ユーザーは、その全項目で有料チームの体験を得ます**。

| 柱 | 強制の接続点 | パス |
|---|---|---|
| Agency (§4) | `disabled_tools` の union → ツール宣言 | `agent/controller.py:238` `_build_tool_declarations()`／組み立ては `agent_views.py:1155` |
| Depth (§5) | effort 解決 | `llm/choice.py:194` `resolve_user_effort()` |
| Memory (§6) | OpenSearch フィルタの除外 | `search.py:808` `_build_filter()`／履歴は `AgentSessionsListView` / `AgentSessionDetailView` |
| Reach (§7) | Agency と同じ `disabled_tools` の union | `controller.py:238` |
| Proactive (§8) | *新規* — cron + ダイジェストコマンド | 新規 |
| フェアユース (§9) | 既存のクォータエンジン | `quota.py`, `credit_policy.yaml`, `upload_limits.py` |

**ペイロード契約 — 3 箇所そろえないと必ず食い違います。** すべての能力は次の
3 箇所に現れる必要があります。

1. `AgentFeaturesView`（`GET /api/v2/agent/features/`）— アプリ内 UI が適応するため。
2. `origin/views/common/billing_views.py` の `_PLAN_LIMIT_KEYS` — 料金表が描画するため。
   ⚠️ `BillingPlansView` は公開マーケティングページ用に `AllowAny` +
   `authentication_classes=[]` です。新しいキーは**ティア設定であってユーザー
   データではない**ため、この状態のままで安全です。
   **このビューにユーザー固有データを絶対に追加しないでください。**
3. genos-frontend の `planBenefits.ts` — `/workspace/plans`（`PlansHome.tsx`）と
   公開 `/plans`（`lp/PlansPage.tsx`）が共有しています。

加えて FE 側の型: `services/billingApi.ts` の `PlanLimits`、
`services/agentApi.ts` の features 型。

### 3.1 新しい `TIER_QUOTAS` キー（全柱ぶん）

`genos-api/apis/settings.py` の `SEARCH_ENGINE["TIER_QUOTAS"]` に追加します。

```python
"agent_tool_level":   "read" | "act" | "organize",     # §4
"max_effort":         "low" | "medium" | "high",       # §5
"auto_effort":        bool,                            # §5b
"agent_memory":       "none" | "own" | "team",         # §6
"agent_history_retention_days": int | None,            # §6
"integrations":       ["web", "google_calendar", "github"],  # §7
"digest_cadence":     None | "weekly" | "daily",       # §8
```

目標値:

| キー | free | core | pro | max | enterprise |
|---|---|---|---|---|---|
| `agent_tool_level` | `read` | `act` | `organize` | `organize` | `organize` |
| `max_effort` | `low` | `medium` | `high` | `high` | `high` |
| `auto_effort` | `false` | `false` | `true` | `true` | `true` |
| `agent_memory` | `none` | `own` | `team` | `team` | `team` |
| `agent_history_retention_days` | `30` | `180` | `365` | `None` | `None` |
| `integrations` | `[]` | `["web","google_calendar"]` | `+["github"]` | `+["github"]` | すべて |
| `digest_cadence` | `None` | `None` | `weekly` | `daily` | `daily` |

アクセサは `origin/search_engine/quota.py` の `get_message_retention_days` /
`get_upload_max_bytes` の隣に置き、同じ**フェイルオープン**契約にします。すなわち
インフラ障害時は*緩い側*の値を返します。Redis が一瞬詰まっただけで、誰かの
プランを黙って格下げしてはいけません。

---

## 4. 柱 A — AGENCY（自律度）の段階 ⭐

**表の行:** *Genos が何をするか* — 答える / 実行する / 整理する。
**本計画で最も価値が高く、最もコストが低い項目です。** 接続点は既に存在します。

### 4.1 段階

| レベル | ティア | Genos ができること | 追加されるツール |
|---|---|---|---|
| `read` | Free | **答える。** ワークスペースを検索し、出典を示し、スレッドやノートを要約する。 | 読み取り 44 ツール |
| `act` | Core | **実行する。** 承認を挟んで 1 件ずつ。 | + 単発書き込み 11 ツール |
| `organize` | Pro, Max, Ent | **整理する。** マイルストーン + タスクツリーを丸ごと 1 回の承認で。30 件のタスクを一括で優先度付け直し。 | + `create_task_plan`, `update_tasks_bulk` |

書き込みツールの分類（全 13 件）:

- **複合 / `organize` 専用（2 件）:** `create_task_plan`, `update_tasks_bulk`
- **単発 / `act`（11 件）:** `create_task`, `create_note`, `update_task`,
  `update_note`, `add_comment`, `assign_task`, `create_todo_item`,
  `update_todo_item`, `create_calendar_event`, `update_calendar_event`,
  `delete_calendar_event`

カレンダー書き込み 3 件は §7 Reach でも**同時に**制御されます。2 つの集合は
union されるため、これが正しい合成です（Free はカレンダー自体を持たず、Core は
カレンダー**かつ** `act` を持つのでイベントを作成できます）。

### 4.2 実装

新規モジュール `origin/search_engine/agent/tool_tiers.py`:

```python
# `act` が解放する SINGLE 書き込みツール。ここだけ手で維持し、
# 他はすべて導出する。導出の「向き」が肝 — docstring 参照。
SINGLE_WRITE_TOOLS = frozenset({
    "create_task", "create_note", "update_task", "update_note",
    "add_comment", "assign_task", "create_todo_item", "update_todo_item",
    "create_calendar_event", "update_calendar_event", "delete_calendar_event",
})

def disabled_tools_for_level(level: str) -> set[str]:
    """このレベルでモデルから隠すツール。

    書き込み集合も複合集合も DERIVED（導出）なので、未分類の新ツールは
    どのレベルでも CLOSED 側に倒れる:
      * requires_approval=True の新ツールは自動的に `read` から隠れる。
      * SINGLE_WRITE_TOOLS に誰も追加しなかった新しい書き込みツールは
        複合側の余りに落ちるので `act` からも隠れ、`organize` だけが得る。
    COMPOSITE ではなく SINGLE の側を手で維持することが、この 2 つ目の
    性質を生む — 逆向き（手書きの複合集合から単発を導出）にすると、
    書き忘れたツールが黙って Core に渡ってしまう。llm_models.yaml から
    `model_daily` を導出しているのと同じ構造的理由。
    """
    if level == "organize":
        return set()
    writes = {t.name for t in REGISTRY.values() if t.requires_approval}
    if level == "read":
        return set(writes)
    return writes - SINGLE_WRITE_TOOLS   # level == "act"
```

`agent_views.py:1155` の既存 union に接続します。

```python
disabled_tools = _persisted_disabled_tools(request.user) | _tier_disabled_tools(user_id)
```

`_build_tool_declarations`（`controller.py:238`）が運用キルスイッチをこの上に
union するので、それより下流の変更は不要です。

⚠️ **`/decide/` の再開経路にも必ず配線してください。** 承認待ちで一時停止した
run は別のコードパスで再開します。そこに同じゲートを適用しないと、ダウングレード
**前**に出された承認がダウングレード**後**に実行されてしまいます。
`controller.py` 内の `disabled_tools=` 呼び出し箇所を grep してください
（複数あります: 概ね 1374, 1397, 1410, 2582, 2618, 2741 行）。

### 4.3 Free は「制限されている」と感じるべきで、「壊れている」と感じてはいけない

「できません」としか言わない読み取り専用の Genos は、安い製品ではなく劣った製品です。
`read` レベル用のシステムプロンプト分岐を追加し、ユーザーが書き込みを求めたときは
Genos が**内容そのものを生成し、貼り付け用として提示する**ようにします。そのうえで
「直接作成する機能は有料プランで使えます」と一度だけ添えます。素の拒否は禁止です。

これには `cases.yaml` の eval が必要です — §11 参照。

### 4.4 分類をテストで強制する

**すべての** `requires_approval` ツールが {複合, 導出された単発} のちょうど一方に
属することを表明するテストを追加します。これにより、書き込みツールを分類せずに
追加すると、間違ったティアに黙って着地する代わりに CI が落ちます。

---

## 5. 柱 B — DEPTH（思考の深さ）の段階

**表の行:** *どれだけ深く考えるか* — 高速 / 十分 / 深い / 深い + 自動調整。

当初の「プレミアム AI モデル込み」の行を置き換えます。モデル名を売るのは筋が
悪い。購入者は名前を知らないうえ、プロバイダが新モデルを出すたびに陳腐化します。
`apis/llm_models.yaml` の `efforts` は、既に一貫した体験を束ねています。

| 表示 | effort | 実体 |
|---|---|---|
| **高速な回答** | `low` | rung 0、6 ステップ、リライト 1 variant、`thinking_budget: 0` |
| **十分な回答** | `medium` | rung 1、10 ステップ、3 variants、リランカーあり |
| **深い推論** | `high` | rung 2、10 ステップ、3 variants、自己批評あり |

### 5.1 実装

`resolve_user_effort`（`llm/choice.py:194`）に上限を追加し、**上限側に丸めます**。

```python
def resolve_user_effort(preferred_provider, preferred_effort, preferred_model,
                        max_effort: str = "high") -> LlmChoice:
```

⚠️ **クランプすること。403 を返してはいけません。** 保存済みの
`preferred_llm_effort="high"` はダウングレード後も残ります（設定は `CustomUser` の
カラム、サブスクリプションは Stripe 側の状態）。ユーザーは壁にぶつかるのではなく、
自分の上限で作業を続けられるべきです。既存の stale-model フォールバックと同じ考え方です。

`AgentModelsView` は `efforts[]` をフィルタ／マークし、サーバーが拒否するものを
ピッカーが提示しないようにします。FE 側は `useLlmModelPreference` +
`SettingsModal` で、使えない段をアップグレード導線つきのロック表示にします
（ここでの鍵アイコンは許容範囲です。会話ではなく設定コントロールなので。§1.4 参照）。

あわせて `llm_models.yaml` の `tier_caps.core.highend` を `0` に設定します
（現在は `2`）。クラス上限を新しい表と一致させ、クレジットを無効化した場合の
ロールバックに備える二重化です。

### 5.2 ⚠️ Free が medium から low に下がる — これは既存 Free ユーザーにとって実質的な劣化です

現在は**全員**が `medium`（`DEFAULT_EFFORT`）で、`llm_models.yaml` の
MEDIUM INVARIANT は medium を従来のデフォルト体験とバイト等価であるとして固定して
います。Free を `low` に制限すると、今日の Free ユーザーが得ているものは実際に
劣化します（ステップ数の減少、リライト variant 1 本、最安の rung）。

これは意図したトレードオフです（「体験に対して支払う」とはそういうことです）。
ただし既存ユーザーに対する引き締めであり、副作用ではなく明示的な判断であるべきです。
§12 未決事項 1 を参照。

### 5.3 自動 effort（§5b）— Pro/Max の差別化要素

現在、effort は**設定作業**です。ユーザーが Settings で選びます。プレミアムな
体験とは、Genos が質問ごとに選ぶことです。単純な参照は low で走り、
「これはなぜブロックされていて、どうすべきか」は high で走ります。

設計:
- ピッカーに新しい effort 値 `"auto"` を追加。ティアの `auto_effort` が true の
  ときだけ提示します。
- `resolve_user_effort` の手前にルーターを置きます。rung 0 のモデルで小さな分類
  プロンプトを 1 回呼び、`low|medium|high` を得て、`max_effort` でクランプします。
- 新フラグ `SEARCH_ENGINE["AGENT_AUTO_EFFORT"]`、デフォルト off。
- ルーターのエラーやタイムアウト時は **`medium` にフェイルオープン**。
- ルーターのコストは無視できる水準であること（rung 0、出力上限を厳しく）。
  有効化前に A/B で実測してください。手法は `AGENT_COST_OPTIMIZATION.md` にあります。

これは §1.4 に完全に適合します。コントロールを*増やす*のではなく*減らす*からです。

---

## 6. 柱 C — MEMORY（記憶）の段階

**表の行:** *何を覚えているか* — この会話のみ / 自分の履歴 / + チームの履歴。

コードは当初案の行 5+6 と同じですが、物語がまったく違います。「チームが使うほど
Genos が賢くなる」は、「回答履歴の保持期間: 1 年」よりはるかに良い Pro の売り文句です。

### 6.1 2 つのレーン

- **`conversation`** — ユーザー個人の記憶レーン、非公開。
  `search_past_conversations` ツールがこれをオプトインします。
- **`spotlight_answer`** — 収集されたチームの回答（「以前の回答」カード）。Spotlight
  のタイプアヘッドに出ますが、**エージェントのグラウンディングからは意図的に除外**
  されています（回答→グラウンディングのループ防止）。`spotlight/` 配下のドキュメントと
  `agent/source_visibility.py` を参照。

| `agent_memory` | ティア | レーン |
|---|---|---|
| `none` | Free | どちらもなし。`search_past_conversations` は無効 |
| `own` | Core | `conversation` のみ |
| `team` | Pro+ | 両方 |

### 6.2 実装

`search.py:808` の `_build_filter()` に明示的なパラメータを追加します。

```python
def _build_filter(..., exclude_lanes: frozenset[str] = frozenset()):
```

⚠️ **現在の除外は `else` 分岐にしか存在しません。** `entity_types` を明示した
リクエストは除外を丸ごとバイパスします。新しいパラメータは**無条件に**適用される
必要があり、これがユーザーの言う「除外するためのパラメータ」に相当します。

⚠️ **無言で空になる故障モード。** `search_past_conversations` は
`entity_types=["conversation"]` でオプトインします。同じフィールドへの無条件な
`must_not` とこの `terms` 句が組み合わさると、**ヒット 0 件・エラーなし**になります。
したがって `exclude_lanes` はデフォルト空とし、2 つのエントリポイント
（`SearchView`、エージェントの `search_knowledge_base`）でティアから**のみ**設定し、
一律には適用しません。配線を間違えると、Pro ユーザーのツールがログに何も残さず
永久に空を返し続けます。**テストで必ず担保してください。**

非公開データへの影響はありません。ACL フィルタ（`acl_user_ids`）は独立しており、
すべてのレーンで既に適用されています。

### 6.3 Genos 履歴の保持期間

`agent_history_retention_days`: 30 / 180 / 365 / None / None。

- `AgentSessionsListView` → `last_active_at__gte=cutoff` でフィルタ。
- `AgentSessionDetailView` → 期間外のセッションは 404。
- `conversation` レーンも同じ期間で切ること。さもないと、ユーザーが*見られない*
  質問をエージェントは*思い出せて*しまいます。
- **基準は run ではなくセッション**（`last_active_at`）です。期間内のセッションが
  cutoff より古い run を含むことはあり、それらは見えたままになります。単純で説明が
  つく選択なので、レビューでバグとして再発見されないよう明記します。
- **隠すだけ。削除しない。** 行は一切削除しないので、アップグレードで全履歴が
  復活します。これは恒久的なプロダクトルール（Slack 方式）です —
  `SUBSCRIPTION_TIERS.md` §5 を参照。

---

## 7. 柱 D — REACH（到達範囲 / 連携）

**表の行:** *何を見られるか* — ワークスペース / + Web、+ Calendar / + GitHub。

連携ツールは 10 個が既に実装済みで、**完全にノーガード**です
（`features/integrations/featureFlags.ts` の `OAUTH_INTEGRATIONS_ENABLED = true`）。

| 連携 | ツール |
|---|---|
| `web` | `search_web` |
| `google_calendar` | `list_calendars`, `list_calendar_events`, `create_calendar_event`, `update_calendar_event`, `delete_calendar_event` |
| `github` | `fetch_pr`, `list_pr_comments`, `list_pr_commits`, `list_pr_files`, `list_pr_reviews` |

強制方法は §4 と同じ `disabled_tools` の union です。ティアの `integrations` リストを
ツール名へマップし、その補集合を無効化します。**ツールは削除すること。エラーを
返させないこと。** 常に失敗するツールはエージェントのステップを 1 つ消費し、モデルを
リトライへ誘導して混乱させます。

多層防御として、`web_search.py::_run` でもティアが `web` を持たない場合は
`ToolError` を送出し、`disabled_tools` を渡さない経路をカバーします。

既存の `web_search_daily` 上限には手を触れません。クレジットが authoritative の
ときは既にスキップされているため、これは**転用ではなく別のゲート**です。

FE 側では Integrations ページ（`features/integrations/IntegrationsHome.tsx`）で、
使えないコネクタをアップグレード導線つきのロック表示にします。§1.4 に照らして
許容される鍵アイコンです。

---

## 8. 柱 E — 能動的な Genos ⭐⭐（唯一の本格的な新規実装）

**表の行:** *向こうから来てくれるか* — — / — / 週次ダイジェスト / 日次ダイジェスト + アラート。

現状、**Genos は話しかけられたときにしか話しません。** 頼んでいないのに届く
定期実行 —「3 件のタスクが遅延、API マイルストーンは Kenta 待ちでブロック、この
ノートは古い」— こそが、最上位ティアを Free の 4 倍の価値に見せるものです。
そして、現在の表の中で他社が触れていない唯一の行でもあります。

### 8.1 インフラ面の前例（すべて既に存在）

- `genos-platform/infra/gcp/jobs.tf` の Cloud Run Job 7 本 + Cloud Scheduler
- バックグラウンド実行と完了通知（fe #219 / api #142）
- Web push（`services/webpush_dispatch.py`, `webpush_gating.py`）
- `item_type` マップを持つ Inbox アイテム

### 8.2 設計（v1 — 意図的に最小限）

**モデル.** v1 ではスケジュール用テーブルを作りません。`CustomUser` に追加します:
`digest_enabled: bool`（デフォルト true）、`digest_last_sent_at: datetime`、
（タイムゾーン列があればそれも）。頻度はユーザー設定ではなく**ティア**
（`digest_cadence`）から決めます。ノブが減り、ティアそのものが体感差になります。

**コマンド.** `manage.py agent_digest --cadence weekly|daily`:

1. 対象ユーザーを解決: 実効ティアの `digest_cadence == <cadence>`、
   `digest_enabled`、かつ期限到来（`digest_last_sent_at` が頻度より古い）。
   ⚠️ **ティア解決はバッチで行うこと。** `get_effective_tier` は 1 ユーザーあたり
   Redis 読み取り + 場合によってはチームの JOIN です。全ユーザーテーブルに対して
   ループ内で呼ぶのは、現在の約 12 ユーザーなら問題ありませんが、後々は問題になります。
   ティア→ユーザーの対応を一括で解決し（個人ティアを 1 クエリ、チームプランを
   1 JOIN）、そこから絞り込んでください。
2. ユーザーごとに、固定のダイジェストプロンプトでスクリプト実行の ask を走らせる。
3. Inbox アイテムを書き、Web push を送る。
4. `digest_last_sent_at` を更新。**冪等であること** — 再実行で二重送信してはいけません。

**内容.** 既存の me-scoped 読み取りツールを再利用します: `get_my_focus_tasks`,
`get_my_blockers`, `get_stale_tasks`, `get_my_throughput`, `list_my_mentions`,
`list_my_inbox`。新しいツールは不要です。

**コスト.** ダイジェストは実際のエージェント実行です。ユーザーのクレジットを
**消費してはいけません** — その瞬間にユーザーが頼んだものではない、プラン側の
機能だからです。これは自動的に達成できます。`digest` を新しい surface として
追加し、`credit_policy.yaml` の `billable_surfaces` に**載せない**だけです。
未掲載の surface は構造上 billable になりません。ただし*当社にとっての*コストは
実在するので、有効化前に見積もってください（1 ユーザー・1 周期あたり ask 1 回。
Max の日次なら 30 ask/ユーザー/月）。

**配信時の落とし穴**（過去の事故より）:
- `POST /inbox/` は過去に **`item_optionals` を落としていました**。ライブの
  `send()` は POST のペイロードと厳密に一致させる必要があります。
- Web push には `PUSH_COVERED_CATEGORIES` のゲートがあります。新カテゴリを
  追加しないと push は黙って破棄されます。
- エージェント通知には `source` がないため、フロントエンドは `intent.onOpen` を
  呼ぶ必要があります。

**プラットフォーム.** `jobs.tf` に Cloud Run Job + Scheduler エントリを追加。
⚠️ Railway では cron の `startCommand` が Dockerfile の `CMD` を**置き換えます**。
cron ごとに専用のエントリポイントが必要です。
⚠️ ターゲット指定なしの `terraform apply` は既存 cron を `:latest` に戻します。
plan を全文読み、`-target` を使ってください。

**品質リスク.** 中身のないダイジェストは、ダイジェストがないより悪いです。
リリース前に eval での確認が必要です。ダイジェストのプロンプトも他のエージェント
変更と同様に扱い、eval スイートを実行してください。

---

## 9. 柱 F — フェアユース（脚注）

もはや売り文句ではなく、単に上限を有界に保つための下支えです。すべて既存の強制
ロジックであり、**数値の変更のみ**です。

| 項目 | free | core | pro | max | ent | 変更場所 |
|---|---|---|---|---|---|---|
| 月間 AI クレジット | 5 | 30 | 70 | 150 | ∞ | `apis/credit_policy.yaml` の `entitlements:`（現在 10/40/100/200） |
| `task_create_monthly` | 50 | 200 | 500 | None | None | `TIER_QUOTAS`（現在 100/500/1500） |
| `note_create_monthly` | 50 | 200 | 500 | None | None | `TIER_QUOTAS`（現在 50/300/1000） |
| `message_retention_days` | 180 | 365 | None | None | None | `TIER_QUOTAS`（core は現在 None） |
| `upload_max_mb` | 5 | 25 | 50 | 100 | 200 | ✅ **既に正しい — 変更不要** |

**決定（2026-07-27）:** 月間の数値はタスクとノートに**それぞれ別々に**適用します
（Free ならタスク 50 件*かつ*ノート 50 件）。既存の 2 カウンタ方式を維持します。
合算上限ではありません。

**クレジット減額のタイミング — 検証済みで安全です。** `ensure_monthly_grant` は
その期間の付与をプランごとにちょうど 1 回だけ遅延生成し、`delta <= 0: return` の
ガードを持ちます。したがって、当月分の付与が既に生成済みのユーザーは古い（多い方の）
値を保持し、当月まだ残高を読んでいないユーザーは新しい（少ない方の）値を即時に
受け取ります。減額が効くのは*翌期間、または当期間の最初の残高読み取り時の
いずれか早い方*です。遡及回収なし、マイナス残高なし、特別な処理も不要です。
**ロールアウトは一律に「翌月から」ではない点に注意してください。**

`entitlements:` の編集は `plan_entitlement_version` のフィンガープリントを変えます。
これは**意図どおり**です。旧付与内容の下で書かれた台帳行を区別可能に保つ仕組みです。

### 9.1 タスク/ノートの保持期間 — 明確にスコープ外

当初の表には「メッセージ/タスク/ノートの保持期間」という 1 行がありました。
**実装されているのはメッセージだけであり、ここでのスコープもメッセージだけです。**

タスク/ノートの保持期間は別プロジェクトです。ビューモジュール約 15 本
（`origin/views/task/` × 5、`origin/views/note/` × 9）、OpenSearch の保持フィルタは
現状チャット系チャンク専用、フロントエンドにはチャットにしかない
退避／再同期の仕組み（`v3:retn:*`）が必要になります。さらに、誰もまだ決めていない
判断が必要です。隠されたタスクは、ダッシュボード・ベロシティ・マイルストーン
進捗・チームキャパシティの集計に**数え続ける**のか？
（着手時の推奨: 集計には数え、リストからは隠す — 集計値はデータそのものではない
ため。また基準は `updated_at`（2026-07-27 に確定）なので、2 年前に作られたタスクでも
昨日更新されていれば見えます。つまり項目が期間内に*再入*しうるので、FE は
「無かったものが現れる」を正常系として扱う必要があります）

---

## 10. PR シリーズ

全体を通じてダークシップ規律を守ります。**新しいキーはすべて緩い値で出荷**
（`organize`, `high`, `team`, 全連携有効, 保持期間 `None`）し、どの強制ポイントでも
無効な状態にします。これにより PR は任意の順序でマージでき、ユーザー影響はゼロです。
実値を設定するのは**最後にマージする 1 本**の PR だけです。当初のティアシリーズと
同じ手順です（api #88〜#93 をダークで、その後 #94 で切り替え）。

⚠️ 新しいペイロードキーを読む変更については **api を fe より先に**マージします。
そうしないと、サーバーがまだ返していない上限をページが描画します
（api #118 → fe #173 の罠）。

| # | リポジトリ | 内容 | 依存 |
|---|---|---|---|
| **A1** | api | 新 `TIER_QUOTAS` キー（すべて緩い値）+ `quota.py` アクセサ + `/agent/features/` と `_PLAN_LIMIT_KEYS` への追加。挙動変化なし。 | — |
| **A2** | api | §4 Agency: `tool_tiers.py`、`disabled_tools` union への配線（**`/decide/` 再開経路をすべて含む**）、分類テスト | A1 |
| **A3** | api | §4.3 read レベル用システムプロンプト分岐 + `cases.yaml` eval | A2 |
| **A4** | api | §5 Depth: `max_effort` 上限と `resolve_user_effort` のクランプ、`AgentModelsView` ペイロード、`tier_caps.core.highend: 0` | A1 |
| **A5** | api | §6 Memory: `_build_filter` の `exclude_lanes` + `search_past_conversations` ゲート | A1 |
| **A6** | api | §6.3 履歴保持: セッション一覧/詳細 + conversation レーンの cutoff | A1 |
| **A7** | api | §7 Reach: 連携→ツールのマップを同じ union へ + `web_search.py` の多層防御 | A2 |
| **F1** | fe | 型（`billingApi.ts`, `agentApi.ts`）+ effort ピッカーのロック + Integrations ページのロック + アップグレード導線 | A1, A4, A7 |
| **F2** | fe | 料金 UI: 新規 `planComparisonRows.ts` + `PlansHome.tsx` **と** `lp/PlansPage.tsx` の ✓/✗ マトリクス + i18n（en+ja） | A1 |
| **B1** | api | §5.3 自動 effort: ルーター + `AGENT_AUTO_EFFORT` フラグ（デフォルト off） | A4 |
| **B2** | api | §8 ダイジェスト: `CustomUser` フィールド + マイグレーション + `agent_digest` コマンド + プロンプト | A1 |
| **B3** | api | §8 配信: Inbox アイテム + Web push カテゴリ | B2 |
| **B4** | platform | §8 `jobs.tf` の Cloud Run Job + Scheduler（+ Railway cron エントリポイント） | B2 |
| **B5** | fe | Inbox でのダイジェスト表示 + `digest_enabled` の設定トグル | B3 |
| **★ Z1** | api | **最後にマージ — 切り替え。** `TIER_QUOTAS` を §3.1 の値に。クレジット 5/30/70/150、作成上限 50/200/500、core の `message_retention_days: 365` | すべて |
| **D1** | docs | `SUBSCRIPTION_TIERS.md` §1/§4 を新モデルに合わせて改稿し、本ドキュメントへリンク | Z1 |

**マージ順序:** A1 →（A2〜A7 は任意順、ただし A3 は A2 の後）→ F1, F2 →
（B1〜B5 は任意のタイミング）→ **Z1** → D1。

時間が限られる場合の推奨スライス: **A1 → A2 → A4 → A5 → A7 → F1 → F2 → Z1**。
これで 5 本の柱のうち 4 本が出荷できます。ダイジェスト（B2〜B5）は次の週末が自然です。

### 10.1 テスト

拡張すべき既存スイート: `test_creation_caps.py`, `test_message_retention.py`,
`test_quota_monthly.py`, `test_spotlight_answer_visibility.py`,
`test_llm_effort_resolution.py`, `test_stripe_billing.py`（plans ペイロード）,
`test_credit_enforcement.py`。

新規に必要なテスト:
- すべての `requires_approval` ツールがちょうど 1 回だけ分類されていること（§4.4）
- `exclude_lanes` が一律適用されないこと → `team` ティアの
  `search_past_conversations` が依然としてヒットを返すこと（§6.2）
- Free ティアで保存済み `high` に対し、effort が**クランプ**され例外を投げないこと（§5.1）
- ダイジェストコマンドが同一ウィンドウ内の 2 回実行に対して冪等であること（§8.2）

A3 と B2 についてはエージェント挙動の eval（`agent_eval`）を実施します。どちらも
システムプロンプトを変えるため、有効化前に `agent_eval_compare` を実行してください。

---

## 11. 落とし穴

1. **`/decide/` の再開経路。** §4.2。ダウングレード前に出された承認が、ユーザーが
   もう持っていないツールを実行してはいけません。
2. **フェイルオープンとフェイルクローズの使い分け。** クォータのアクセサは
   **オープン**に倒します（インフラ障害 → 緩い側）。Redis が瞬断しただけで誰かを
   格下げしてはいけません。一方、ツールの*分類*は**クローズ**に倒します
   （未分類の新しい書き込みツールは `read` から隠す）。どちらも意図的です。
   統一しないでください。
3. **無言で空になる検索。** §6.2。一律の `must_not` は、Pro ユーザーの記憶ツールを
   ログに何も残さず永久に空にします。
4. **`BillingPlansView` は公開エンドポイント。** §3。ティア設定のみ。ユーザー固有
   データは決して置かない。
5. **effort はクランプ。403 にしない。** §5.1。保存済み設定はサブスクリプションより
   長く残ります。
6. **実効ティアの 60 秒キャッシュ。** ティア変更は 1 分以内に伝播します。
   CLI/webhook 経路では `invalidate_effective_tier` がこれを短縮します。テスト中に
   ティアを切り替える場合はキャッシュを破棄してください。
7. **plans の描画面は 2 つ。** `/workspace/plans` と公開 `/plans` は
   `planBenefits.ts` を*意図的に*共有しています。この共有だけが、マーケティングと
   プロダクトの整合を保っています。分岐させないでください。
8. **料金 UI は行の追加ではなく「形」の変更。** `planBenefits.ts` はティアが
   *持っているもの*を描画します。目標は ✓/✗ のマトリクスです。false の能力を
   *非表示*として描くと、まさに差別化しているはずの行で Free のカードが Core と
   同じに見えます。✗ の行は明示的なバツとして描画する必要があります。
9. **安全性は決してティアで制限しない。** 承認プレビュー、引用、ソースチップ、
   取り消し、フィードバックは全ティアで同一に保ちます。Free ユーザーが劣った
   プレビューで一括変更を承認するのは、アップセルではなくサポート事故です。
10. **人為的な速度制限はしない。** 速度差は effort の段から生じるべきで
    （low は実際に速く返ります）、遅延の挿入から生じてはいけません。
11. **dev サーバーの陳腐化。** api の dev サーバーの stat リローダーは、ブランチ
    切り替え後に古いコードを返し続けることがあります。ゲートが「効いていない」
    ときは、api の再起動だけで直る場合があります。genos-sockets にはリローダーが
    そもそもありません。
12. **`manage.py test` を同時に 2 つ実行しない。** 2 つ目が `test_origin` を drop し、
    1 つ目を無効化します。別のコードツリーから実行した場合でも同じです。

---

## 11.1 ロールバック

Z1 は 1 本の PR で 5 つの柱にまたがる 7 つのキーを切り替えます。ある柱だけが
うまくいかなかった場合 — たとえば Agency の段階のせいで Free が壊れて見える場合 —
クレジット減額を巻き戻さずに**その柱だけ**を戻せる必要があります。独立した
レバーが 3 つあります。安い順に:

1. **`TIER_QUOTAS_JSON`** — §3.1 のすべてに対する、デプロイ不要・環境ごとの
   全置換オーバーライド。問題のキーを緩い値に戻して再起動します。
   ⚠️ これは**全置換**であり、`llm_models.yaml` からの `model_daily` 注入の*後*に
   走ります。したがって `model_daily` を含めないオーバーライドは、そのティアの
   全モデルの上限を外します。表を丸ごとコピーして 1 箇所だけ編集してください。
2. **`AGENT_DISABLED_TOOLS`** — 既存の運用キルスイッチ。同じ合流点
   （`controller.py:238`）で union されます。ツールを*戻す*ことはできませんが、
   あるティアに渡すべきでないものが渡ってしまった場合に即座に取り上げられます。
3. **柱ごとのフラグ** — `AGENT_AUTO_EFFORT`（§5.3）とダイジェストの cron スケジュール
   （§8）は、ティア設定に一切触れずに独立して切り替えられます。

各柱の緩いデフォルト値は §10 のダークシップの記述にあります: `organize`, `high`,
`team`, 全連携有効, 保持期間 `None`。柱を戻すとは、コミットを revert することでは
なく、そのキーをこの値に戻すことです。

---

## 12. 未決事項 — Z1 の前に決めること

1. **Free が `medium` から `low` に下がる（§5.2）。** 今日 Free ユーザーが得ている
   ものが実測で劣化します。意図どおりか、それとも Free は `medium` のままにすべきか。
   ⚠️ **medium/medium/high を選ぶ場合、Depth の行は作り直すか削除する必要があります。**
   Free と Core がその行で同一になり、見出し行で 2 つのティアを区別できない
   5 ティアの表は、行が 1 つ少ない表より劣ります。その場合の代案は、Depth を
   §4 Agency に畳み込み、5 行の表にすることです。
2. **Free の Genos は完全に読み取り専用にするか（§4.3）。** それとも純粋な
   チャットボットにならないよう `create_task` だけは残すか。読み取り専用のほうが
   物語としては綺麗で、書き込み 1 つを残すほうが獲得面では安全です。
3. **既存契約の据え置き。** `SUBSCRIPTION_TIERS.md` §8.2 が扱うのは**価格**の据え置き
   のみです。既存の Core 契約者は無制限のメッセージ保持とプレミアムモデルを失い、
   既存の Pro ユーザーは月間タスクが 1500→500 に下がります。受け入れるか、レガシー
   ティア名を設計するか。付与内容の据え置き機構は現状存在しません。
4. **ダイジェストはオプトインかオプトアウトか。** §8.2 は `digest_enabled` の
   デフォルトを **true** と仮定しています。オプトアウトのほうが利用は伸び、
   オプトインのほうが礼儀正しいです。
5. **サポートの行**（コミュニティ / メール / 優先 / 専任）はコードではなく約束です。
   表に印刷する前に、提供可能かを確認してください。
