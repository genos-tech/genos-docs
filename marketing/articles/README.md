# marketing/articles

The older platform drafts (July and August 2026) are gone from this folder: they
described an earlier product and repeated each other. Their text is in git
history. The ones worth keeping were rewritten as blog posts in
[`../blog/`](../blog/), in English.

| Old draft | Now |
| --- | --- |
| `ZENN_YJS_INDEXEDDB_FAIL_OPEN` | [one-failed-cache-write-can-silence-yjs](../blog/one-failed-cache-write-can-silence-yjs.md) (published) |
| `ZENN_APPROVAL_GATED_AGENT` | [approve-button-is-not-a-lock](../blog/approve-button-is-not-a-lock.md) (published) |
| `ZENN_GRAPHRAG_TASK_DEPENDENCY`, `HN_GRAPHRAG_TECHNICAL_SUBMISSION` | [graphrag-vs-rag-dependencies](../blog/graphrag-vs-rag-dependencies.md) |
| `REDDIT_WEBDEV_WEBHOOK_FAILURES` | [webhook-best-practices-for-senders](../blog/webhook-best-practices-for-senders.md) |
| `REDDIT_WEBDEV_AI_YJS_APPROVAL` | [update-yjs-document-from-server](../blog/update-yjs-document-from-server.md) |
| `HN_CROSS_TEAM_AUTHORIZATION` | [share-a-project-between-tenants](../blog/share-a-project-between-tenants.md) |
| `MEDIUM_AI_ANSWERS_NEED_RECEIPTS` | [how-to-fact-check-ai-answers](../blog/how-to-fact-check-ai-answers.md) |
| `MEDIUM_AI_SHOULD_ASK_BEFORE_IT_ACTS`, `NOTE_AI_NI_KATTE_NI_SHIGOTO_SASENAI` | [human-in-the-loop-ai-agent-approval](../blog/human-in-the-loop-ai-agent-approval.md) |
| `MEDIUM_NOTIFICATIONS_ARE_FOR_WHAT_YOU_MISSED` | [notification-fatigue-what-you-already-saw](../blog/notification-fatigue-what-you-already-saw.md) |
| `MEDIUM_RETRIEVAL_ISNT_UNDERSTANDING`, `ZENN_CONNECT_THE_WORK` | [why-was-this-decision-made](../blog/why-was-this-decision-made.md) |
| `SHOW_HN`, `SHOW_HN_WORK_AGENT_UPDATE` | removed: Hacker News asks for text the author writes, so no draft is kept |
| `MEDIUM_WHY_I_BUILT_GENOS_EN`, `MEDIUM_HOW_GENOS_HELPS_EN`, `REDDIT_WHY_I_BUILT_GENOS_EN`, `REDDIT_SIDEPROJECT`, `NOTE_WHY_I_BUILT_GENOS_JA`, `NOTE_PERSONAL_DEV_STORY` | one founder story, which only the founder can write; not in this folder |
| `NOTE_MESSAGES_SHOULD_COME_BACK`, `REDDIT_PRODUCTIVITY_MESSAGES_COME_BACK`, `NOTE_NAGAI_THREAD_WO_SHIGOTO_NI_KAERU` | dropped: two live posts cover reminders, and the third was a feature tour |

## Rules for anything written for outside readers

- No invented numbers, users, quotes or stories.
- Say that you build Genos.
- The reader's problem first. The piece is useful without Genos.
- Never "use only Genos": it is used next to the tools people already have.
- Check every claim about Genos or another tool on the day, and state the limit.
- Publishing is the maintainer's call. Reddit, Hacker News and similar: the
  maintainer writes the text, under each site's rules.

A file in `../blog/` is not published until it is listed in genos-frontend's
`src/lp/blog/articles.json` (see [../blog/README.md](../blog/README.md)).
