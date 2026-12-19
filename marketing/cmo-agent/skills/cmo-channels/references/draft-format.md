# A channel draft: file, voice, claims, checklist

One file per channel per week: `$CMO_DRAFTS/channels/<YYYY-MM-DD>/<channel-key>.md`. `scripts/channels.sh lint <file>` must print `OK` before the file is listed as done.

## Voice (all channels except the outlines)

- **Ken, the founder and CEO, first person singular.** "I built Genos" is true. Never invent a story, a user, a number of users, a quote, a weekly habit ("I use it every day") or a team size: if the draft needs a personal fact, write `[Ken: add one true sentence about why you built this]` and list it under "Ken does".
- Plain, specific, short. One idea per post. No hype words ("game-changing", "revolutionary", "10x"), no emoji (none at all on Hacker News and awesome-claude-code), no "excited to announce".
- Say what it **cannot** do in the same post (the three honest limits in `product-facts.md`).
- Name the alternatives people already use (`CLAUDE.md`, a markdown file, the tools people already have) fairly; say plainly that someone whose files already do the job does not need Genos. Never "use only Genos".
- Framing the research says lands: "a record Claude Code writes decisions and tasks into, and reads back next session". Not "a task tracker", not "AI memory".
- Always "Genos (genosai.dev)" on first mention: the name collides with other products.
- No ask for votes, stars, shares, or comments, anywhere (also not "let me know what you think": ask one real question instead, or none).
- **Japanese text:** an outline for Ken, never finished prose (Zenn's terms forbid machine-written text, and readers detect it). Outline files hold headings, 3 to 6 talking points per heading as short keyword lines (at most 400 characters a line), the facts to include with their evidence, and the line `outline only: Ken writes this in his own voice`.

## Assets in every post draft

- **A clip or a picture,** by file path in `genos-frontend/public/lp/clips/` (check it exists on `origin/main`: `git ls-tree origin/main public/lp/clips`). The "Two agents, one record" clip counts only when its PR (MIP-3312) is merged. No clip fits: say "no clip yet", name the one that would, and do not invent one.
- **The no-sign-up demo link** `https://genosai.dev/signin` (the sign-in form holds the demo button). Say in the same sentence what it shows (the app) and what it does not (it does not connect the reader's own Claude).
- **The install line** when the post is for Claude Code users: `/plugin marketplace add genos-tech/genos-claude-plugin`, then `/plugin install genos@genos`.

## File layout (exact headings; the lint checks them)

```markdown
---
channel: <key>
week: <YYYY-MM-DD>
status: draft | hold | outline | plan
generated_by: cmo-channels (drafts only: Ken posts it himself; X and LinkedIn as the Genos accounts)
---
> hold: needs the free-try decision        <- only for hold channels, in the first 12 lines
> outline only: Ken writes this in his own voice   <- only for outline channels

# <channel>: <working title>

## Post            (or "## Outline" / "## Plan" / "## Issue")
Title: ...                                   <- Show HN: must start "Show HN: ", at most 80 characters
<the text, paste-ready, in Ken's voice>      <- X and LinkedIn: see "X and LinkedIn: paste-ready posts" below (text in a code block, then Post as / Length / Image)

## First comment / replies prepared      <- Show HN, Reddit: the maker comment and answers to the 3 likeliest objections
...

## Asset
- Clip or picture: <path, exists on origin/main: yes/no>
- Demo link: https://genosai.dev/signin (shows the app; does not connect your Claude)
- Install line: ...

## Rules this draft obeys
- [x] <rule, quoted in a few words> ([<page>](<url>), read <date>): <how this draft keeps it>
- [ ] Ken reads <rules page> before posting (second-hand rule)      <- only for second-hand rules; the only kind of line allowed unchecked

## Claims
| Claim as the draft says it | Evidence (file path or URL, date read) |
| --- | --- |

## Ken does
- Post it himself from <his account; X: @genosaidev, LinkedIn: the Genos Company Page>, on <suggested day and time, with the time zone>.
- <each placeholder to fill, each decision pending>

## Not checked
- <what this draft did not verify>
```

## X and LinkedIn: paste-ready posts

Ken posts to X and LinkedIn **by hand, as the Genos accounts** and not from his own: X [@genosaidev](https://x.com/genosaidev), LinkedIn the [Genos Company Page](https://www.linkedin.com/company/genosaidev/) (both created 2026-12-19; no agent holds a login). He copies the text and pastes it, so it must paste cleanly. For `x-en`, `x-ja` and `linkedin` with status `draft`, `## Post` holds the text and three lines, and nothing else:

- **The text is in one fenced code block with no language** (an X thread: one block per post, at most four, in order). No `Title:` line.
- **Under the block(s), exactly these lines:**
  - `Post as: @genosaidev` (X) or `Post as: Genos Company Page` (LinkedIn).
  - `Length: <n> of <limit>`; for a thread the numbers separated by commas (`Length: 210, 180 of 280`). Limits: X 280, LinkedIn 3,000. **Run `scripts/channels.sh count x|linkedin <draft file>`: it prints one `<n> of <limit>` line per code block under `## Post`; copy the numbers into the line, and never count by eye.** The line always ends `of 280` (X) or `of 3000` (LinkedIn). X counts every link as 23 and each Japanese character or emoji as 2 (the twitter-text rules, config v3); LinkedIn counts characters.
  - `Image: <path under genos-frontend/public/lp/clips/ or a picture>, alt: <alt text>`, or `Image: none`.
- **Plain text only.** X and LinkedIn print Markdown as typed: no `**`, no `[text](url)`, no `#` heading, no backtick. Line breaks and bare links only.
- **Every link starts with `https://`**, so the count is exact. The first mention "Genos (genosai.dev)" (voice rule above) may stay bare; X counts it as a link of 23 as well.
- **First comment or replies** go under `## First comment / replies prepared`, each text in its own fenced block (LinkedIn: whether the link goes in the first comment is Ken's choice, see `channels.md`).
- **Voice: first person singular, "I"**, as for every channel above.
- **`## Ken does` names the account** to post as and never says "his own account".
- `scripts/channels.sh lint` fails a draft that breaks any line of this.

In the cloud weekly run no file survives: the same text goes into the report's draft entry (`body` is the first block's text only, plain; see `note-format.md`).

## Claims

Every product claim in the draft is a row in `## Claims` with evidence read **this run** from `origin/main` (code, `src/i18n`, manual, plans page), not from a note or an old post. Plan limits are quoted from `plans.md`. A claim not confirmed is removed from the post and listed under "Not checked". Numbers about other tools (stars, points) are only the ones in `channels.md` with their URL; never a Genos number (users, usage, revenue, AI cost): none may appear.

## Rules checklist

Every rule quoted in `channels.md` for the channel is a line `[x]` in the draft with a few words of the quote, the URL, the read date and how the draft keeps it. A draft that cannot keep a rule is not written: say why in "Not checked" and mark the file `status: plan`. A rule marked second-hand in `channels.md` becomes an unchecked line "Ken reads <page> before posting".
