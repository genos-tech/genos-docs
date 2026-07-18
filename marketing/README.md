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
| [`MEDIUM_RETRIEVAL_ISNT_UNDERSTANDING.md`](MEDIUM_RETRIEVAL_ISNT_UNDERSTANDING.md) | Medium | EN | draft | — |
| [`NOTE_PERSONAL_DEV_STORY.md`](NOTE_PERSONAL_DEV_STORY.md) | note.com | JA | draft | — |
| [`ZENN_CONNECT_THE_WORK.md`](ZENN_CONNECT_THE_WORK.md) | Zenn | JA | draft | — |
| [`SHOW_HN.md`](SHOW_HN.md) | Hacker News (Show HN) | EN | draft | — |

Update the Status / URL columns as pieces go live.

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

## Facts the content may use (verified 2026-07-18)

- Genos = chat + tasks + notes in **one workspace, linked to each other**;
  Genos AI answers questions across all three **with links to the source**;
  one-click thread/note summaries.
- Solo-built by Kentaro Kamiya. MVP is live at genosai.dev; demo needs no
  login; free plan with no credit card; paid Pro (¥1,200/mo) and Max
  (¥2,500/mo) exist. Web browser only.
- Stack: Django 5 + DRF, React 19 + Vite, Flask + Socket.IO, Yjs/Hocuspocus
  collaborative notes, OpenSearch hybrid search + GraphRAG relational recall.
- Core argument: AI connected to Slack/Notion/Jira can *retrieve* pieces, but
  the **relationships** (which discussion created which task, which decision
  made which doc obsolete) exist only in people's heads — so retrieval isn't
  understanding. Genos stores those relationships, so AI doesn't have to
  reconstruct them.
