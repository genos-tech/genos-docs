# Human in the loop for AI agents: which actions should wait for you

## Article body

```flow
Reading runs at once
A change waits
The person sees what will change
One yes for one plan
```

"Move the blocked work to next sprint." The agent understands, acts, and fourteen cards move. One belongs to another project. Two could not slip. You spend the afternoon moving them back.

The request was fine. The agent's reading of it became the team's plan before anyone saw it.

## Sort actions by what a mistake costs

For each tool your agent has, ask three things: can it be undone completely, does somebody else see it, and does it leave your system or spend money?

- **Run at once:** reading and searching what the person may already see.
- **Run, and record it:** changes only the person sees and can undo.
- **Wait for a yes:** changes to shared work, anything sent to other people, anything deleted, anything that costs money.

Check this list again when you add a tool. The default for a new tool should be to wait.

## Undo is not permission

"It can act, I can undo it" sounds fine. By the time you undo, the notification has gone out, a teammate has started, another automation has fired. Undo helps after a mistake. Approval stops it before.

## Show what will change

"The agent wants to update 14 tasks. Allow?" cannot be judged. Show each task with the old value and the new one. For a plan, show the tree of tasks. For a document, show the text that will be saved. Link the reason: the message or the blocking task the agent relied on.

## Ask once per decision

If a plan has eleven items, do not ask eleven times. By the fifth dialog people press yes without reading. Let the agent prepare the whole change without writing anything, then ask once for all of it.

## Know who is doing the asking

Approval can live in the AI app or in the system being changed, and they are not the same. [Claude Code's permissions](https://code.claude.com/docs/en/permissions), for example, let it read inside your working folder without asking and, in Manual mode, ask before it edits files; other modes change what is asked.

That protects the person running the app. A server that receives the write cannot assume anyone was asked. So it should check permissions itself, record which app made each change, and keep an undo where it can.

If you build the approval yourself, there is a trap in the mechanics: two clicks can run one approval twice. [An Approve button is not a lock](/blog/approve-button-is-not-a-lock) shows it and the fix.

## A checklist

- Every tool is marked "reads" or "changes".
- A change shows old and new before it runs.
- One request, one approval, for the whole plan.
- A "no" goes back to the agent so it can offer something else.
- Afterwards you can see what was done and by whom.

*[Genos](https://genosai.dev) is a workspace for chat, tasks and notes. Its own AI [asks before it changes anything](/blog/ai-should-ask-before-it-acts). An AI app you connect to Genos yourself writes within the access you gave it, and whether it asks you first depends on that app's settings. Drafted with AI assistance.*
