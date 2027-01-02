# "Why was this decided?" AI search cannot tell you unless someone linked it

## Article body

```flow
The idea starts in a chat
It becomes a task
The plan changes in a reply
Later, someone asks why
```

The ticket says "shorter sign-up". The document still describes the long one. A chat thread cut two steps, and a later reply put one back for some customers. Search finds all four. None of them tells you what you are supposed to build.

## Finding is not explaining

Keyword search finds the words. Search by meaning finds related text. An AI can read all of it and write a smooth story. If nothing says that the reply changed the plan, that story is a guess, made from dates and similar words.

It may be a good guess. You cannot tell which, and that is the problem.

## Write down four links while you work

Each one takes seconds at the moment it happens, and much longer to rebuild later.

1. **Where a task came from.** Paste the link of the message into the task when you create it.
2. **What it waits for.** Record it as a link between tasks if your tool has one, not as a sentence in a comment.
3. **What a decision replaced.** In the new decision, link the old one. In the old one, add "replaced by" and the link. Software teams know this from [decision records](https://adr.github.io/).
4. **Which work a document belongs to.** Link the task from the top of the document.

## A note small enough to write

```text
Decided: keep the company-size step for business accounts.
Why: sales needs it to route the first call.
Replaces: the decision to remove it (link).
From: the thread (link). Task: (link).
```

More decisions to copy: [a decision log template with three examples](/blog/decision-log-template).

## Then let the AI use them

With links in place you can ask better questions: "Start from this task, follow its links, and tell me why it exists. Say which step you could not find." A missing link shows as a gap instead of being filled with a story.

## What you will not get

Nobody links it all. Talk in a call leaves no trace unless somebody writes it down. Link what would be expensive to lose: decisions that change scope, and work that blocks other work.

*[Genos](https://genosai.dev) is a workspace for chat, tasks and notes, where a task made from a thread keeps the way back and a dependency is a real link. It does not find links nobody made. It also works as advice for the tools you already use. Drafted with AI assistance.*
