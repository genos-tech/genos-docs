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
generated_by: cmo-channels (drafts only: Ken posts from his own account)
---
> hold: needs the free-try decision        <- only for hold channels, in the first 12 lines
> outline only: Ken writes this in his own voice   <- only for outline channels

# <channel>: <working title>

## Post            (or "## Outline" / "## Plan" / "## Issue")
Title: ...                                   <- Show HN: must start "Show HN: ", at most 80 characters
<the text, paste-ready, in Ken's voice>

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
- Post it himself from <his account>, on <suggested day and time, with the time zone>.
- <each placeholder to fill, each decision pending>

## Not checked
- <what this draft did not verify>
```

## Claims

Every product claim in the draft is a row in `## Claims` with evidence read **this run** from `origin/main` (code, `src/i18n`, manual, plans page), not from a note or an old post. Plan limits are quoted from `plans.md`. A claim not confirmed is removed from the post and listed under "Not checked". Numbers about other tools (stars, points) are only the ones in `channels.md` with their URL; never a Genos number (users, usage, revenue, AI cost): none may appear.

## Rules checklist

Every rule quoted in `channels.md` for the channel is a line `[x]` in the draft with a few words of the quote, the URL, the read date and how the draft keeps it. A draft that cannot keep a rule is not written: say why in "Not checked" and mark the file `status: plan`. A rule marked second-hand in `channels.md` becomes an unchecked line "Ken reads <page> before posting".
