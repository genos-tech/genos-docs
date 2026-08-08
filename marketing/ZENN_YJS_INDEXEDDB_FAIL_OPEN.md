# Zenn — 技術記事: Yjsのlocal cacheをfail-openにする (JA)

## Posting notes

- Zenn CLIへ移すときは、下のfrontmatterをファイル先頭に置いてください。
- genos-frontend PR #415で修正済みのincidentに基づく。
- 「Yjsがデータを消した」ではなく、appのorphan sweepと`y-indexeddb` observerの
  組み合わせがlive updateを止めた、と責任境界を明記する。

```yaml
---
title: "IndexedDBの失敗でYjs同期まで止めない：local cacheをfail-openにする"
emoji: "🗃️"
type: "tech"
topics: ["yjs", "indexeddb", "react", "typescript"]
published: false
---
```

## 記事本文

---

## TL;DR

- Yjs documentごとのIndexedDBを掃除する処理が、作成途中taskのlive databaseを
  orphanと誤判定して削除した
- browserがopen connectionを閉じた後、`y-indexeddb`のupdate observerが
  `InvalidStateError`をthrowした
- そのobserverはHocuspocus側より先に登録されていたため、後続observerが走らず、
  以降の入力はlocal cacheにもcollab serverにも届かなかった
- 修正は、(1) open document registryでlive DBを削除対象から外す、
  (2) cache write失敗をYjs transaction外へ漏らさずobserverをdetachする、の2段
- cache failure時はoffline replayを諦め、online editingを継続する

## 症状: taskは作れたが、descriptionが空だった

個人開発しているGenosでは、task descriptionとnoteをYjsで編集しています。
Hocuspocusへ同期しつつ、`y-indexeddb`でdocumentごとにlocal replicaを持ちます。

```text
task-body:4242
my-note:10
chat-note:20
task-note:30
```

発生した症状は単純でした。

1. 新規task formを開く
2. descriptionを書く
3. Createを押す
4. task自体は作られるが、descriptionは空
5. consoleには次のerrorが出る

```text
InvalidStateError:
Failed to execute 'transaction' on 'IDBDatabase':
The database connection is closing.
```

最初はsubmit時に古いReact stateを読んだのだと思いました。しかし、live editor
bodyをsubmit直前にsnapshotしても直りませんでした。入力が「保存処理で落ちた」
のではなく、もっと前からYjs documentへ反映されていなかったためです。

## 再現するdata flow

### 1. 作成formにはscaffold task IDがある

editorを開くにはdocument名が必要なので、新規task formにも一時的なtask IDが
あります。description editorは`task-body:<id>`というIndexedDBを開きます。

ただし、そのtaskはまだserverへ作成成功しておらず、通常のtask cacheである
`taskMeta`にもまだ入りません。

```text
live editor registry（修正前は存在しない）
  task-body:4242 is open

cached taskMeta
  4242 is absent
```

### 2. 30秒後のorphan sweepがkeep-listを作る

appは認証後に30秒timerで、documentごとの古いYjs databaseを掃除します。
`indexedDB.databases()`で一覧を取り、`taskMeta`やnote cacheに存在しないIDを
orphanとみなして削除します。

```text
activeIds.taskIds = Set(taskMeta IDs)

for db in indexedDB.databases():
  if db.name startsWith "task-body:":
    if id not in activeIds.taskIds:
      indexedDB.deleteDatabase(db.name)
```

作成途中の`4242`はcacheにまだないので、実際には編集中でもorphan判定されます。

### 3. live IndexedDBの削除でconnectionが閉じる

open中のdatabaseへdelete requestが来ると`versionchange`が発生します。
この構成では下位libraryがconnectionをcloseし、そのhandleで次のtransactionを
開始すると`InvalidStateError`になります。

ここまでなら、「offline cacheだけが壊れた」と考えたくなります。しかし、
実際の更新経路はそう分離されていませんでした。

### 4. cache observerのthrowが後続observerを止める

単純化した登録順は次のようになっていました。

```text
Y.Doc "update"
  1. y-indexeddb observer   → IndexedDBへupdate保存
  2. Hocuspocus observer   → WebSocketでserverへ送信
  3. editor-side observer  → ProseMirror側へ反映
```

`y-indexeddb`はYjsの`update` observer内でIndexedDB transactionを作ります。
閉じかけたconnectionではここが同期的にthrowします。Yjsのobserver通知から
例外が外へ出ると、後ろのobserverまで進みません。

```text
keystroke
  → Yjs update
      → IndexedDB write throws
      ✕ Hocuspocus send
      ✕ editor sync
```

結果として、その後のkeystrokeは、

- local IndexedDB cacheへ保存されない
- collab serverへ送られない
- editorがsubmit時に読むdocumentにも揃わない

という状態になりました。cacheの障害がsource of truthへの同期を止めていました。

## 設計原則: cacheは必ずdegradationに閉じ込める

この構成でlocal IndexedDBに期待しているのは、主に次回open時の高速表示と
offline replayです。server syncより上位の整合性境界ではありません。

したがって優先順位は次です。

```text
1. in-memory Y.Docを更新できる
2. Hocuspocusへ送れる
3. local cacheへ保存できる
```

3が失敗したときに1と2まで止めるべきではありません。修正では原因の誤削除を
防ぐだけでなく、別のIndexedDB障害が起きても同じdata-loss pathへ入らないよう、
2つの防御を入れました。

## 防御1: open documentを参照カウントする

Yjs persistence providerを作るとき、document名をregistryへ登録します。
destroy時に解除し、sweepはopen documentを無条件でskipします。

```ts
const openDocuments = new Map<string, number>();

export const registerYjsDocument = (name: string) => {
    openDocuments.set(name, (openDocuments.get(name) ?? 0) + 1);
};

export const isYjsDocumentOpen = (name: string) =>
    (openDocuments.get(name) ?? 0) > 0;
```

booleanではなくcountにしたのは、同じdocumentを2 paneで開く場合や、
access token refreshでproviderを作り直すhandoff中に、新旧handleが一時的に
共存するためです。片方のdestroyだけで「closed」にすると、まだ開いている
もう片方をsweepが消せます。

sweep側はcache rowより先にregistryを見ます。

```ts
for (const { name } of databases) {
    if (!name) continue;
    if (isYjsDocumentOpen(name)) continue;
    // prefixとactiveIdsを確認して削除
}
```

これで、作成前taskのように`taskMeta`が現実より遅れていても、live editorの
databaseは消しません。editorを閉じて参照数が0になれば、次のsweepで通常どおり
削除できます。

### なぜactiveIdsだけを直さなかったか

scaffold IDを`taskMeta`へ先に入れる方法もあります。しかし、serverでcreateが
失敗したときにphantom taskを掃除する別問題が生まれます。また、cache rowと
open resourceは意味が違います。

- `activeIds`: domain entityが存続しているか
- `openDocuments`: browser processがresourceを使用中か

削除可否には両方が必要でした。

## 防御2: cache observerをguardし、最初の失敗でdetachする

live DBを守っても、quota、private mode、browser bugなどでIndexedDB writeが
失敗する可能性は残ります。そこで`IndexeddbPersistence`を直接作らず、
wrapper経由にしました。

```ts
const persistence = new IndexeddbPersistence(documentName, doc);
const store = persistence._storeUpdate;

const guarded = (update: Uint8Array, origin: unknown) => {
    try {
        store(update, origin);
    } catch (err) {
        markYjsPersistenceFailed(documentName);
        doc.off("update", guarded);
        console.error("local Yjs cache detached", err);
    }
};

doc.off("update", store);
doc.on("update", guarded);
persistence._storeUpdate = guarded;
```

重要なのはcatchしてlogを出すことだけではありません。最初の失敗後にobserverを
detachします。connection closingのようなhandle-level failureは、同じhandleへ
次の文字を保存しても回復しません。毎keystrokeで例外とlogを増やすより、
このsessionのoffline cacheを諦めます。

`_storeUpdate`を書き換えるのはupstream libraryのinternal fieldへ依存する
tradeoffです。`destroy()`が実際に登録されているobserverを解除できるよう、
fieldもguarded functionへ差し替えています。library update時に壊れ得るため、
unit testでこの契約を固定しています。

## 「online editing継続」と「完全に安全」は違う

guard後のfailure modeは次です。

```text
IndexedDB write fails
  → failure flagを立てる
  → cache observerをdetach
  → exceptionをYjsへ戻さない
  → 後続Hocuspocus observerは実行
  → online editingは継続
```

失うのは、そのsession以降のlocal offline replayです。networkも同時に切れて
いれば、serverへ送れず、cacheにも残らないので耐久性はありません。
fail-openは「必ず保存できる」ではなく、
**cacheだけの障害でonline syncまで壊さない**という選択です。

また、新規task/milestoneのsubmit pathではcache failure flagを1回consumeし、
最初のcreateを止めて再入力・retryを促します。incident直後の不完全なbodyを
黙って作成しないためです。

flagを読んだ後にclearするのは、guarded observerがすでにdetach済みだからです。
flagを永続的に残すと、回復したonline editorでもformが永久にsubmitできません。

## testで固定した境界

追加したtestは、実装詳細ではなくfailure boundaryを検証します。

1. allow-listにないdocumentでも、editorがopen中ならsweepしない
2. editorを閉じた後は、同じdatabaseを次回sweepで削除できる
3. IndexedDB transactionがthrowしても、後から登録したupdate observerが走る
4. cache failure後の3文字で、壊れたtransactionを試すのは最初の1回だけ
5. failure flagは1回reportした後にclearされる
6. create UIはfailure flagがあるとAPIを呼ばない

特に3はHocuspocusそのものをmockするのではなく、cache observerの後ろに
test observerを登録します。「前段の例外が後段を止めない」という順序の契約を
小さく再現するためです。

## 残る制約

この修正で解決していないこともあります。

- open document registryは同一tabのmemoryです。別tabとの共有lockではありません
- `indexedDB.databases()`がない古いbrowserではsweep自体をno-opにするため、
  orphan DBが残る可能性があります
- wrapperは`y-indexeddb`のinternal `_storeUpdate`に依存します
- cacheをdetachしたsessionではoffline durabilityが下がります
- IndexedDB failureとnetwork disconnectが同時に起きた場合の永続化は保証しません
- provider lifecycleとReact unmountの競合を完全に形式検証したわけではありません

## まとめ

今回の原因は「IndexedDBを削除した」だけでも、「observerがthrowした」だけでも
ありませんでした。

```text
lagしたkeep-list
  → live DBをorphanとして削除
  → connection closing
  → cache observerがthrow
  → 後続のcollab syncが走らない
  → descriptionが欠落
```

修正も、誤削除を防ぐだけでは不十分です。cache cleanupの判定にresource
livenessを加え、さらにcache writeを主経路からfailure-isolateしました。

local-firstな構成では、cacheが便利なほどsource of truthに見えてきます。しかし、
cacheの可用性をcollaboration pathの前提にすると、補助層の障害が入力損失へ
昇格します。

**cache failureは機能低下で止める。編集停止にはしない。**

この原則を、例外処理ではなくobserver順序とlifecycleまで含めて実装する必要が
ありました。

この修正は、チャット・タスク・ノートをまとめたワークスペース
Genosの開発中に入れたものです。ログイン不要のデモは
[genosai.dev](https://genosai.dev)で公開しています。

---
