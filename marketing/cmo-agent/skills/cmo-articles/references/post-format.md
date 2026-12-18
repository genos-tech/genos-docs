# How a post is made

Source of truth for the rules: `marketing/blog/README.md` (this repo) and `genos-frontend/src/lp/blog/README.md`. This is the working summary, learned from the December 2026 posts.

## Files
- EN: `marketing/blog/<slug>.md`. JA: `marketing/blog/ja/<slug>.md` (same file name; the published JA slug later gets `-ja`).
- First line `# <title with the phrase people search>`, then `## Article body`, which is what gets published.

## Picture first
Directly under `## Article body`, before any text, one of:
- **A user-guide or shot screenshot that already exists** in `genos-frontend/public/lp/guide/<lang>/` or `public/lp/shots/<lang>/` (for example `connect`, `tasks`, `note`, `inbox`, `graph`, `schedules`, `skills`, `message-menu`, `record`, `approval`, `ask`). Use `![alt text that says what the picture shows](/lp/guide/en/tasks.webp)`; the JA post uses the `ja` folder. Look at the picture file before choosing it: it must show the feature. Demo workspace data only.
- **A flow block** when no screenshot fits (new feature, no demo picture yet): a fenced block with the language `flow`, one short box label per line, 2 to 4 lines.
  ````
  ```flow
  Open the task
  See who else is here
  Read what changed
  ```
  ````
- Do not create screenshots in the weekly run. If a post needs a new picture, say so in the PR body ("needs a screenshot of X") and ship it with the flow block.

## Shape (about 300 to 600 words; JA about 800 to 2400 characters)
1. Picture.
2. A real situation in two or three sentences (a person, a moment; no invented customer, quote or number).
3. `## Why it is hard` (JA: `## 何が難しいのか`): why that moment hurts today.
4. `## How Genos helps` (JA: `## Genos でできること`): the feature in the order a person meets it; the flow block may go here if the picture is a screenshot.
5. `## What you get`: two to four bold-lead bullets, then the honest limit (what it does not do).
6. Plan note when it applies, written as the app says it ("Connected AI apps need the Core plan or above").
7. `## How to start` (JA: `## 始め方`): numbered steps with the real menu path.

Short paragraphs. Short sentences. Put the search phrase in the title and in the first paragraph. The excerpt (for `articles.json`) is one sentence that includes it.

## Internal links
Link two or three related published posts with `/blog/<slug>` (JA: `/blog/<slug>-ja` only if the JA post exists; otherwise the English slug is wrong for a JA reader, so leave the link out and say so in the PR body).

## Japanese
Write natural Japanese, not line-by-line translation. Take every UI word from `genos-frontend/src/i18n/locales/ja/` and `src/manual/ja/*.md` (for example リマインドする, 受信箱, タスクを開く, ステータス, ノート). If the app has no Japanese word for something, keep the English word as the app does. Keep `Genos`, product names and slash commands in Latin letters. Check the Japanese label of every menu you name.

## Proposed articles.json entries (in the PR body, not in the repo)
Per language: `slug`, `source`, `bodyHeading` `## Article body`, `language`, `translation`, `category`, `title`, `excerpt`, and `cover` or `coverFlow` (2 to 4 short labels). Leave `publishedAt` out: the publish step sets it.
