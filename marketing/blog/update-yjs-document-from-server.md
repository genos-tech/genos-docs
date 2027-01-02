# Update a Yjs document from the server: why writing the database is not enough

## Article body

```flow
The API saves the new text
An open editor still holds the old text
Its next save puts the old text back
Change the live document instead
```

Your editor is collaborative: [Yjs](https://docs.yjs.dev) in the browser, a server that syncs it, and a database the rest of your app reads. Then something other than a person needs to edit: an API call, an import, an AI that rewrites a note.

The obvious code updates the database. It reports success. A minute later the old text is back.

## Why

An open Yjs document is not a view of your database row. It is its own copy with its own history. It never heard of your update, and the next time it saves, it writes what it holds.

## Three ways, in one program

Save this as `demo.mjs`, run `npm install yjs`, then `node demo.mjs`.

```js
import * as Y from "yjs";

// A copy of the document that only receives what another copy has and it lacks.
const sync = (from, to) =>
    Y.applyUpdate(to, Y.encodeStateAsUpdate(from, Y.encodeStateVector(to)));
const note = (text) => {
    const doc = new Y.Doc();
    if (text) doc.getText("body").insert(0, text);
    return doc;
};
const read = (doc) => doc.getText("body").toString();

// 1. Write the database only. The open editor never hears of it.
{
    const server = note("Launch on May 5.");
    const editor = new Y.Doc();
    sync(server, editor);
    let database = read(server);

    database = "Launch on May 12."; // the API call
    editor.getText("body").insert(read(editor).length, " QA first."); // a person types
    sync(editor, server);
    database = read(server); // the editor's autosave
    console.log("database only: ", database);
}

// 2. Delete the stored document and build a new one from the database.
{
    const old = note("Launch on May 5.");
    const editor = new Y.Doc(); // or a copy kept in the browser
    sync(old, editor);

    const rebuilt = note("Launch on May 12.");
    sync(editor, rebuilt);
    console.log("delete, rebuild:", read(rebuilt));
}

// 3. Change the live document.
{
    const server = note("Launch on May 5.");
    const editor = new Y.Doc();
    sync(server, editor);

    server.transact(() => {
        const text = server.getText("body");
        const at = read(server).indexOf("5");
        text.delete(at, 1);
        text.insert(at, "12");
    });
    editor.getText("body").insert(read(editor).length, " QA first."); // a person types
    sync(server, editor);
    sync(editor, server);
    console.log("live document:  ", read(server), "| editor:", read(editor));
}
```

It printed, with Yjs 13.6.33:

```text
database only:  Launch on May 5. QA first.
delete, rebuild: Launch on May 5.Launch on May 12.
live document:   Launch on May 12. QA first. | editor: Launch on May 12. QA first.
```

1. **Database only.** The new date is gone.
2. **Delete the stored document and rebuild it.** The two documents share no history, so Yjs [merges both](https://docs.yjs.dev/api/document-updates). You get the old text and the new text, in either order. A copy kept in a browser is enough to cause this.
3. **Change the live document.** The change is an ordinary Yjs update. Open editors receive it, and what a person typed meanwhile stays.

## Do it on the server that holds the document

With [Hocuspocus](https://tiptap.dev/docs/hocuspocus/introduction), open a direct connection and change the document there:

```js
const connection = await hocuspocus.openDirectConnection(documentName, {});
try {
    await connection.transact((doc) => applyYourChange(doc));
} finally {
    await connection.disconnect();
}
```

If your app is in another language, give the sync server one small internal endpoint for this. Protect it with its own secret and short-lived tokens, and accept only the document names it should edit.

Three details to get right:

- **Change only what differs.** Replacing the whole document breaks comment anchors and overwrites whatever a person is typing. With BlockNote we write the new blocks onto the existing Yjs fragment, which keeps unchanged blocks.
- **Send after your database commit.** A rolled-back write must not reach the editors.
- **Tell the caller what happened.** "Saved, but the open editor did not get it" is a real result. Do not report it as success.

## What this does not solve

The database write and the document change are still two writes, not one transaction. And if a person is typing inside the very block you replace, expect a mixed result. Test that case before your users find it.

*We built this for [Genos](https://genosai.dev), a workspace for chat, tasks and notes, where an AI can rewrite a note that is open on someone's screen. Drafted with AI assistance; the program was run before publishing.*
