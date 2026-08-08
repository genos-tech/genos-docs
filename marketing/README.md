# marketing/ — launch content drafts

Platform-native founder posts for getting Genos its first users organically (no
ad budget). Each piece is written **for its platform's culture** — they share
the same problem-based message as the landing page (genos-frontend `/home`),
but they are distinct works, not translations or cross-posts of one master
text.

**This folder is content drafts, not system documentation.** Publishing happens
manually, by the maintainer, per platform.

## The pieces

| File | Platform | Lang | Status | Published URL |
| --- | --- | --- | --- | --- |
| [`REDDIT_SIDEPROJECT.md`](REDDIT_SIDEPROJECT.md) | Reddit r/SideProject | EN | draft | — |
| [`REDDIT_PRODUCTIVITY_MESSAGES_COME_BACK.md`](REDDIT_PRODUCTIVITY_MESSAGES_COME_BACK.md) | Reddit r/productivity | EN | draft | — |
| [`REDDIT_WEBDEV_AI_YJS_APPROVAL.md`](REDDIT_WEBDEV_AI_YJS_APPROVAL.md) | Reddit r/webdev | EN | draft | — |
| [`MEDIUM_RETRIEVAL_ISNT_UNDERSTANDING.md`](MEDIUM_RETRIEVAL_ISNT_UNDERSTANDING.md) | Medium | EN | draft | — |
| [`MEDIUM_AI_SHOULD_ASK_BEFORE_IT_ACTS.md`](MEDIUM_AI_SHOULD_ASK_BEFORE_IT_ACTS.md) | Medium | EN | draft | — |
| [`MEDIUM_AI_ANSWERS_NEED_RECEIPTS.md`](MEDIUM_AI_ANSWERS_NEED_RECEIPTS.md) | Medium | EN | draft | — |
| [`NOTE_PERSONAL_DEV_STORY.md`](NOTE_PERSONAL_DEV_STORY.md) | note.com | JA | draft | — |
| [`NOTE_AI_NI_KATTE_NI_SHIGOTO_SASENAI.md`](NOTE_AI_NI_KATTE_NI_SHIGOTO_SASENAI.md) | note.com | JA | draft | — |
| [`NOTE_NAGAI_THREAD_WO_SHIGOTO_NI_KAERU.md`](NOTE_NAGAI_THREAD_WO_SHIGOTO_NI_KAERU.md) | note.com | JA | draft | — |
| [`ZENN_CONNECT_THE_WORK.md`](ZENN_CONNECT_THE_WORK.md) | Zenn | JA | draft | — |
| [`ZENN_GRAPHRAG_TASK_DEPENDENCY.md`](ZENN_GRAPHRAG_TASK_DEPENDENCY.md) | Zenn | JA | draft | — |
| [`ZENN_APPROVAL_GATED_AGENT.md`](ZENN_APPROVAL_GATED_AGENT.md) | Zenn | JA | draft | — |
| [`SHOW_HN.md`](SHOW_HN.md) | Hacker News (Show HN) | EN | draft | — |
| [`SHOW_HN_WORK_AGENT_UPDATE.md`](SHOW_HN_WORK_AGENT_UPDATE.md) | Hacker News (later Show HN update) | EN | draft | — |
| [`HN_GRAPHRAG_TECHNICAL_SUBMISSION.md`](HN_GRAPHRAG_TECHNICAL_SUBMISSION.md) | Hacker News (technical submission) | EN | draft | — |

Update the Status / URL columns as pieces go live.

## Content map

The drafts deliberately do not repeat one launch message:

- **Fragmented context / decision archaeology** — the original Reddit, Medium,
  note, Zenn, and Show HN drafts.
- **Safe AI actions** — Medium's product-design essay, note's personal design
  story, Zenn's pause/resume implementation, and the later Show HN Work Agent
  update. These share a theme but use different evidence and depth.
- **Inspectable AI answers** — the Medium citations/provenance essay.
- **Chat follow-through** — note's thread-to-work story and Reddit's narrow
  message-reminder discussion.
- **Engineering depth** — Reddit's Yjs consistency post and the Zenn/HN GraphRAG
  articles.

Do not publish same-theme pieces on every platform in the same week. Stagger them
and use the comments/questions from one platform to improve the next draft.

### Hacker News constraint

`SHOW_HN.md` is the initial launch. `SHOW_HN_WORK_AGENT_UPDATE.md` is only for a
later, material product update; it is not an alternate post to submit at the same
time. `HN_GRAPHRAG_TECHNICAL_SUBMISSION.md` is a standalone engineering article,
not a second product launch. Repeatedly submitting the same URL and pitch is likely
to be treated as spam.

## Shared guardrails (apply to every piece and every future one)

- **No invented numbers.** No user counts, no revenue, no testimonials, no
  "teams love it". The product is an MVP and the content says so plainly.
- **Always disclose being the creator.** Every post is openly "I built this".
- **Problem first, product second.** The reader should recognize their own
  pain before they ever see the product name.
- **Lived-experience voice.** Drafts are written in first person from the
  founder's experience. **Review the personal specifics in each draft before
  publishing and replace anything that doesn't match your actual story.**
- **One link**: https://genosai.dev (demo works without login; free plan, no
  credit card). Don't link-spam.
- **Platform culture wins.** Reddit/HN punish marketing-speak hard; note.com
  rewards personal narrative; Zenn expects technical substance. When editing,
  edit *within* the platform's voice.
- **LP blog is English-only.** The public site blog (`genos-frontend` `/blog`)
  syncs English drafts only. Japanese note/Zenn pieces stay on those
  platforms and are not mirrored on genosai.dev.

## Facts the content may use (verified 2026-08-08)

- Genos = chat + tasks + notes in **one workspace, linked to each other**;
  Genos AI answers questions across all three **with links to the source**;
  one-click thread/note summaries.
- Solo-built by Kentaro Kamiya. MVP is live at genosai.dev; demo needs no
  login; free plan with no credit card; paid Pro (¥1,200/mo) and Max
  (¥2,500/mo) exist. Web browser only.
- Stack: Django 5 + DRF, React 19 + Vite, Flask + Socket.IO, Yjs/Hocuspocus
  collaborative notes, OpenSearch hybrid search + GraphRAG relational recall.
- Genos AI streams answers with clickable inline citations and source chips.
  Read tools run immediately; write tools pause for explicit approval. Composite
  writes can preview a task plan, bulk task diff, or full note body for one
  approval.
- Thread AI can summarize and answer questions within one thread, save the result
  as a chat note, reuse an unchanged cached summary, and detect when new messages
  make it stale.
- Message reminders are shipped: a reminder flags the source message, completing
  or removing the flag cancels the pending reminder, and firing delivers Web Push
  plus an Inbox activity linked back to the message.
- GraphRAG currently expands task↔task dependency edges only, up to 2 hops by
  default. Broader note/chat/project graph traversal is roadmap work and must not
  be marketed as shipped.
- Eligible past AI answers can surface in typeahead for users who can read all of
  their sources. They are excluded from the agent's own grounding.
- Core argument: AI connected to Slack/Notion/Jira can *retrieve* pieces, but
  the **relationships** (which discussion created which task, which decision
  made which doc obsolete) exist only in people's heads — so retrieval isn't
  understanding. Genos stores those relationships, so AI doesn't have to
  reconstruct them.
