# LP blog posts (genosai.dev/blog)

The source of the public blog: English posts here, Japanese posts in `ja/` (same
file name). The frontend copies these with `npm run blog:sync`
(`genos-frontend/src/lp/blog/README.md`).

Rules (maintainer, 2026-11-28):

- **Visual first.** A real app screenshot (from the demo workspace) or a small
  ```` ```flow ```` diagram comes first.
- **Say why it matters**, not only that the feature exists: a real situation a
  team member is in, why it is hard today (`## Why it is hard`), how the feature
  helps in that moment, what they get, and how to start (`## How to start`).
- About 300 to 600 words (Japanese: 800 to 2400 characters), in short paragraphs
  under headings. (The earlier 150-word limit is gone.)
- A Japanese post is written in natural Japanese with the app's Japanese labels,
  not translated line by line. Its headings are `## 何が難しいのか` and `## 始め方`.
- Put the phrase people search for in the title.
- Every product claim is checked against the code and the running app, with the
  plan it needs. No invented customers, numbers or quotes.
- Publishing is the maintainer's call.
