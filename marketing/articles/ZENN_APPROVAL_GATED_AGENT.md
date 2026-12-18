# Zenn — 技術記事: AI Agentの書き込みをpause/resumeする (JA)

## Posting notes

- 既存Zenn記事とGraphRAG記事がread pathを扱うのに対し、これはwrite pathの
  state machineと承認境界に集中します。
- 実装上、transportは`POST`のresponse bodyをNDJSONとしてstreamしています。
  EventSourceを使うSSEではないため、本文でも区別しています。
- `approve once`を無条件に安全と表現しないでください。全体preview、
  server-side validation、今後のundo/partial acceptが論点です。

```yaml
---
title: "AI Agentの書き込みを即実行せず、NDJSON streamを止めて承認後に再開する設計"
emoji: "🛑"
type: "tech"
topics: ["ai", "django", "react", "設計"]
published: false
---
```

## 記事本文

---

## TL;DR

- AI Agentのread toolは即時実行、write toolは必ず承認待ちにする
- write toolを選んだ時点で、引数とfunction-call stateをDBへ保存し、streamを終了する
- UIはtoolごとのpreviewを表示する。承認はone-shot token付きの別request
- backendは保存したstepsからconversationを復元し、tool実行後にagent loopを再開
- 複数taskを作る計画は1回で承認できるが、JSONではなくtask tree全体を見せる
- 現在のtoken消費は論理的にはone-shotだが、並行requestを直列化するDB lockは
  まだなく、exactly-onceを保証する設計ではない

## 「AIが勝手に実行する」と「チャットするだけ」の間が欲しかった

Genosというワークスペースで、tool-calling型のAI Agentを作っています。

Agentには2種類のtoolがあります。

read系:

- workspace検索
- task / project / note / chat threadの取得
- 未完了taskやstale taskの集計
- GitHub PRやCalendar eventの参照

write系:

- taskの作成・更新・assign
- comment追加
- noteの作成・更新
- calendar eventの作成・変更・削除
- milestone + tasks + dependenciesの一括計画作成

readの前に毎回確認を出すと、Agentは使い物になりません。一方、writeを
自動実行すると、LLMの解釈ミスが共有データの変更になります。

そこで、境界を単純にしました。

```text
read tool  → inlineで実行
write tool → pendingとして保存し、streamを止める
```

承認ダイアログをfrontendだけで重ねるのではなく、Agent loopそのものを
pause/resume可能にしています。

## 通常のAgent loop

通常経路は、最大step数を持つfunction-calling loopです。

```text
LLMへ messages + tool declarations を渡す
  ├─ textが返る → answerをstreamして終了
  └─ function callが返る
       ├─ read tool  → 実行 → resultをmessagesへ追加 → 次step
       └─ write tool → pending化 → stream終了
```

backendはDjangoの`StreamingHttpResponse`を使い、`POST /agent/ask/`の
response bodyへnewline-delimited JSONを流しています。

EventSourceではありません。質問本文をquery stringへ置かずにPOSTでき、
browser側は`ReadableStream.getReader()`で1行ずつparseします。

イベント例は次のような形です。

```json
{"type":"tool_call_start","tool":"create_task_plan"}
{"type":"tool_call_pending_approval","run_id":"...","approval_token":"...","arguments":{}}
```

pending eventを受け取ると、frontendはstream終了を正常なpauseとして扱い、
approval cardを表示します。

## pause時に何を保存するか

「承認を待っている間、同じHTTP connectionを開き続ける」設計にはしませんでした。

人はpreviewを数秒で読むとは限りません。tabを閉じるかもしれません。
workerをapproval待ちで占有する理由もありません。

そのため、pause時点で次を永続化します。

- `AgentRun`: query、user/team、status、one-shot token、session参照
- `AgentStep`: pending tool、step index、raw arguments、tool results、
  provider固有のthought signature
- session: 過去turnとの関連

そしてresponse streamを終了します。

Agentの状態をprocess memoryに置かないので、承認requestは別workerへ届いても
再開できます。

`AgentStep.result_json`はserver-sideの再構築用で、clientへそのまま流すものでは
ありません。また、approval cardへ出すfriendly argumentsと、再実行に使うraw
argumentsを分けています。表示用に`project_id: 46`を`WRD`のような名前へ変えても、
実行時はserverが保存したcanonical IDを使います。

state transitionを単純化すると、次の形です。

```text
running
  ├─ final answer ───────────────→ done
  ├─ fatal error ────────────────→ error
  ├─ step budget exhausted ──────→ step_cap
  └─ requires_approval tool ─────→ awaiting_approval
                                      │
                    approve / reject │ tokenを消費してrunningへ
                                      ▼
                                   running
                                      ├─ final after approve → done
                                      ├─ final after reject  → rejected
                                      └─ another write       → awaiting_approval
```

`rejected`は「toolを実行せずloopへ拒否resultを返した後」のterminal statusです。
拒否buttonを押した瞬間に、conversationを捨てて終了する状態ではありません。

## 承認requestは「toolを直接叩くAPI」ではない

frontendは次のような別endpointへdecisionを送ります。

```json
{
  "run_id": "...",
  "approval_token": "...",
  "decision": "approve"
}
```

backend側では、少なくとも次を検証します。

1. `run_id`がrequest userのものか
2. runが本当にpending状態か
3. tokenが一致し、まだ使用されていないか

承認されたら、保存済みのrunとstepsからmessagesを再構築し、pending toolを
実行します。そのresultをfunction responseとして加え、Agent loopへ戻します。

拒否なら、toolは実行せず、「user rejected the action」に相当するresultを
conversationへ入れて再開します。Agentは拒否を受けて別案を返すことも、
そこで終了することもできます。

重要なのは、承認endpointがclientから渡された任意のtool + argumentsを
実行する汎用APIではないことです。実行対象は、serverがpause時に保存した
pending actionです。clientのdecision payloadにはtool arguments自体を含めません。

### approvalはauthorizationの代わりではない

利用者がApproveしたからといって、対象entityへ書き込めるとは限りません。

- runを再開できるのは、そのrunを開始したuser
- 実行時のtoolはserver-sideの`ToolContext`からuser/team scopeを取る
- approvalを待っている間にplan downgradeやops kill-switchでtoolが無効になれば、
  保存済みcallでもvetoする
- toolごとのproject/task ACLとserver-side validationは承認後も必要

承認が保証するのは「このpreviewを見たuserが実行を選んだ」という意思です。
「その変更が有効」「現在も権限がある」「競合がない」は別の検証です。

## raw JSONを見せても、承認にはならない

最初のUIは、tool名とargumentsを並べればよいと思っていました。

```text
create_task_plan
project_id: 12
tasks: [...]
```

開発者には読めても、project memberが内容を判断するには不十分です。

現在はtoolごとにpreview rendererを分けています。

- `create_task_plan`: milestoneの下にtask / subtask / dependencyを並べる
- `update_tasks_bulk`: old value → new valueと変更理由
- `create_note` / `update_note`: markdownとして本文全体をrender
- calendar write: 日時、参加者、Meet linkの有無

「承認ボタンがある」ことではなく、**実行される変更を人間が短時間で
評価できること**が安全性です。

## 1 taskごとの承認が安全とは限らない

chat threadから、1 milestone + 6 tasks + 4 subtasksを作る場合を考えます。

write operationごとに承認すると、11回のdialogが出ます。これは一見安全ですが、
後半は内容を読まずにApproveするconfirmation fatigueを作ります。また、
途中で拒否すると半分だけprojectができあがります。

そこで複合toolの`create_task_plan`は、計画全体を1つのpending actionとして
扱います。

AIは実行前にtask treeとdependencyを完成させ、server-side validationを通し、
全体previewを1回表示します。Approve後にまとめて作成します。

もちろん、1回承認なら常に安全という意味ではありません。現在の
all-or-nothing previewに加えて、今後は次が必要だと考えています。

- task単位のpartial accept
- transaction全体のundo
- 実行前のdry-run validation結果
- 既存taskとのconflict表示

クリック数ではなく、変更単位とrollback可能性で安全性を考える必要があります。

## collaborative noteは、承認後も難しい

note更新には、さらに別の問題がありました。

GenosのnoteはYjs/Hocuspocusで同時編集します。AIがDjango側の保存済み本文だけを
更新しても、誰かがnoteを開いていれば、live Yjs documentには古い本文が
残ります。あとからlive stateが保存済み本文を上書きする可能性があります。

そのため`update_note`の承認後は、

1. persisted bodyを更新
2. version historyを追加
3. live collaborative documentへ新しいbodyをpush

までをwrite pathとして扱います。開いている複数tabにもYjs updateが届きます。

ただし、DBとcollaboration serviceをまたぐ完全なatomic transactionでは
ありません。collab service障害時の扱いは、現在の実装に残る課題です。

Agentのwrite設計では、「LLMが正しいか」だけでなく、書き込み先ごとの
consistency modelまで考える必要がありました。

## stream再開時の二重実行を避ける

pause/resumeには、再送の問題があります。

利用者がApproveを二度押す。network timeout後にclientがretryする。
同じtokenが別requestでほぼ同時に届く。

現在の実装は、`status == awaiting_approval`とtoken一致を確認し、tokenを`NULL`へ
してstatusを`running`へ変えてからresumeします。一度保存された後のretryは
`409`またはtoken mismatchで拒否されます。

ただし、ここは現状を強く言えません。検証と更新を`select_for_update()`付きの
transactionで囲んでいないため、ほぼ同時に来た2 requestがどちらも更新前の
`awaiting_approval`を読めるrace windowがあります。one-shot tokenという
データモデルだけでは、並行実行に対するexactly-onceにはなりません。

改善するなら、少なくとも次が必要です。

```text
transaction.atomic()
  → AgentRunをselect_for_update()
  → owner / status / tokenを再検証
  → token消費 + running遷移をcommit
  → 勝ったrequestだけがtoolを実行
```

さらに各write tool側でも、可能な範囲でidempotencyを持たせるべきです。
特に外部API（Calendarなど）は、「backendでtimeoutしたが外部では作成済み」
という状態が起こり得ます。Agent loopのexactly-onceだけでなく、
integration boundaryごとのretry設計が必要です。

## まとめ

AI Agentに操作権限を与えるとき、選択肢は

- 何もできないchatbot
- 何でも自動実行するautonomous agent

の2つではありません。

readは進める。write直前で状態を保存して止まる。人が変更内容を理解できる
形でpreviewする。承認後は別requestでloopを再開する。

このpause/resume境界を作ることで、AIに面倒な整理を任せながら、
共有データを変える決定は人に残せました。ただし、それはACL、validation、
transaction、idempotencyの代替ではありません。

Genosはまだ個人開発の開発途中のプロダクトで、Webブラウザ専用です。ログイン不要のデモは
[genosai.dev](https://genosai.dev)で試せます。

関連記事(同じテーマをブログで短くまとめています): https://genosai.dev/blog/ai-task-management-ja

Agentのapproval flowや、external APIを含むidempotencyを実装した経験があれば、
設計上の抜けをぜひコメントで教えてください。

---
