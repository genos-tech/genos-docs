# Channel list: rules quoted, one block per channel

Source: the channel research, task MIP-3336 (Findings note, 2026-12-18), read in full. Rules were read on **2026-12-18** unless a line says otherwise; the run re-reads a rule page when its "read" date is older than 60 days and writes "rule page not re-read" in the draft checklist when it cannot. A rule marked **second-hand** was not read first-hand: the draft says so and Ken reads the page before posting.

Fields: **key** (used in the plan and the file name) · **audience** · **rules** (quoted, URL, read date) · **format** · **cadence** · **landed** (similar tools, public numbers) · **status** (`draft` / `hold: needs the free-try decision` / `outline` / `plan` / `listing` / `never`) · **Genos listed?**

A channel's `status` decides what the weekly step writes:
- `draft`: a full post draft.
- `hold: needs the free-try decision`: the mechanism stays for any channel whose rule the offer cannot meet. **No channel is held since 2026-12-18**: Ken's comment on MIP-3339 lifted it, because every new account gets the first 30 days of Core free (see `product-facts.md`). A held draft carries the hold line at its top and is never listed as ready.
- `outline`: talking points only, no sentences meant to be pasted (the channel forbids machine-written text).
- `plan`: a launch plan file (date, assets, checklist), no post text yet.
- `listing`: owned by the listings child (MIP-3340); this skill does not draft it.
- `never`: no draft, ever.

---

## show-hn: Hacker News, Show HN
- **Audience:** engineers and founders; sceptical.
- **Rules:** "Show HN is for something you've made that other people can play with." "Please make it easy for users to try your thing out, ideally without barriers such as signups or emails." "Don't post landing pages or fundraisers." "Please don't ask friends to upvote or comment." "New features and upgrades… generally aren't substantive enough" ([Show HN rules](https://news.ycombinator.com/showhn.html), read 2026-12-18). "Please don't use HN primarily for promotion." ([guidelines](https://news.ycombinator.com/newsguidelines.html), read 2026-12-18)
- **Format:** title `Show HN: <name> – <what it is>`; the URL goes to something people can try; a first comment from the maker that says who built it, why, and answers "why not CLAUDE.md or a markdown file?" with fair mention of the alternatives people already use.
- **Cadence:** one shot; Ken posts on a weekday 08:00-10:00 US Eastern (22:00-24:00 JST) and answers for 4 to 6 hours.
- **Landed:** Claude-memory tools: [Recall, Claude memory](https://news.ycombinator.com/item?id=45516584) 171 points; [Recall, local memory for Claude Code](https://news.ycombinator.com/item?id=48622590) 138; [Total Recall](https://news.ycombinator.com/item?id=46907183) 67. MCP task boards: [GSD Task Manager MCP](https://news.ycombinator.com/item?id=50039633) 7, [Cueit](https://news.ycombinator.com/item?id=45416156) 4, [Buildable](https://news.ycombinator.com/item?id=44332103) 2.
- **Status:** `draft`. The demo needs no sign-up; connecting Claude needs an account and Core, free for the first 30 days (the offer is stated exactly as the pricing FAQ words it, in the first comment). The rule says "ideally" without barriers: the draft says plainly where the barrier is.
- **Genos listed?** no.

## reddit-claudecode, reddit-claudeai: r/ClaudeCode and r/ClaudeAI
- **Audience:** Claude users (r/ClaudeAI is large; the count is third-party).
- **Rules (second-hand, not read first-hand: reddit.com refuses our fetch):** r/ClaudeAI sidebar: "Showcase your project in a way that helps educate and inspire others"; one founder reports a permanent ban in 2026-02 for "AI-generated self-promotion" ([write-up](https://thedecipherist.com/articles/claudeai_banned_on_reddit/), read 2026-12-18). **Ken reads each subreddit's rules page and flair list before posting.**
- **Format:** a showcase post in Ken's words: what it does, the clip, how to install (`/plugin marketplace add genos-tech/genos-claude-plugin`), honest limits. Separate posts some days apart, never the same text twice.
- **Cadence:** at most one post per subreddit per fortnight (our cap, because the rules are unread); never two subreddits on the same day.
- **Landed:** one r/ClaudeAI MCP "Task Orchestrator" thread: commenters asked how it differs from Claude Code's own task list. Scores not seen.
- **Status:** `draft` (a post that shows the plugin on Claude Code is not blocked by the Core plan, but the post states the Core requirement). Ken posts from an account that already takes part.
- **Genos listed?** not checked.

## reddit-other: r/mcp, r/SideProject, r/SaaS, r/productivity
- **Rules (second-hand):** r/productivity "No Advertising"; r/SaaS reportedly one plug per 60 days or a weekly thread; r/SideProject sources disagree. Not read first-hand.
- **Status:** `plan` (the weekly step only writes a one-line note "Ken reads the rules first"; no draft until Ken says which subreddit).
- **Genos listed?** not checked.

## product-hunt: Product Hunt
- **Audience:** early adopters.
- **Rules:** "Never ask for upvotes." "Don't pay for upvotes or comments." "Communities you've never posted in before are not the place to drop a link." Breaking this can "get your launch removed and your account banned" ([promote your launch](https://help.producthunt.com/en/articles/17734384-5-how-to-promote-your-launch-and-what-to-avoid), read 2026-12-18). Self-hunting is allowed; a launch goes live at "12:01 AM Pacific" (17:01 JST); company accounts "can't submit launches" ([how it works](https://help.producthunt.com/en/articles/17734306-1-how-product-hunt-works), read 2026-12-18).
- **Format:** tagline, description, gallery, maker comment.
- **Cadence:** once. Planned for January 2027, after the first listings and posts exist.
- **Landed:** [OpenMemory MCP](https://www.producthunt.com/posts/openmemory-mcp-2) 368 points; [PMB](https://www.producthunt.com/products/pmb-local-first-memory-for-ai/awards) 202; [Kangentic, Kanban for Claude Code](https://www.producthunt.com/products/kangentic-kanban-for-claude-code) 0; [Arcade for Claude Code](https://www.producthunt.com/posts/arcade-for-claude-code) 2.
- **Status:** `plan` (a launch checklist with the day, the assets and the maker comment outline; no launch text yet: visitors will try the product, so the offer and the demo must be settled first).
- **Genos listed?** no.

## x-en, x-ja: X (English and Japanese)
- **Audience:** Claude Code and MCP builders.
- **Account:** [@genosaidev](https://x.com/genosaidev), the Genos brand account (created 2026-12-19). Ken posts by hand as this account; no agent holds the login. If an agent ever posts for it, X's rules on automated accounts are read first (not read yet).
- **Rules:** x.com is not readable by our tools; the platform's general spam rules apply, nothing channel-specific was read. Never reply to strangers with a link; never mention an account to get attention.
- **Format:** a short post with the clip (muted autoplay works) and one link; a thread of at most four posts; the Japanese post is its own text, not a translation. Paste-ready layout (code block, Post as, Length, Image): `draft-format.md`, "X and LinkedIn: paste-ready posts". Limit 280, counted by `scripts/channels.sh count x`.
- **Cadence:** at most three posts a week per language.
- **Landed:** unverified. Do not quote a number.
- **Status:** `draft` for x-en; `outline` for x-ja only if Ken wants the Japanese post in his own voice (default: a Japanese draft marked "Ken edits in his own voice"). X has no machine-text ban we read, so a Japanese draft is allowed.
- **Genos listed?** not checked.

## linkedin: LinkedIn
- **Audience:** B2B, team leads.
- **Account:** the [Genos Company Page](https://www.linkedin.com/company/genosaidev/) (created 2026-12-19), managed from Ken's own profile. Ken posts by hand from the Page's admin view; a post made from his own feed goes out as Ken, not as Genos. No agent holds a login.
- **Rules:** no official rule read. Vendor blogs say external links cut reach by 30 to 60 percent: unverified, so the draft keeps the link in the first comment as a choice Ken makes, not as a claim.
- **Format:** a founder post with a native clip; plain words; one idea. Paste-ready layout (code block, Post as, Length, Image): `draft-format.md`, "X and LinkedIn: paste-ready posts". Limit 3,000, counted by `scripts/channels.sh count linkedin`.
- **Cadence:** at most one post a week.
- **Status:** `draft`.
- **Genos listed?** not checked.

## devto: dev.to
- **Rules:** supports `canonical_url` in the front matter; at most four tags ([editor guide](https://dev.to/p/editor_guide), read 2026-12-18).
- **Format:** a cross-post of a genosai.dev blog post with the canonical link back; `tags:` at most four.
- **Cadence:** one cross-post per published blog post.
- **Landed:** ["your agent can think. it can't remember."](https://dev.to/ghostbuild/your-agent-can-think-it-cant-remember-5e1o) 142 reactions; [claude-mem post](https://dev.to/kanta13jp1/adding-persistent-memory-to-claude-code-with-claude-mem-plus-a-diy-lightweight-alternative-4gha) 38; product pitches (Orchestro, Todo4you MCP) 0 comments.
- **Status:** `draft`, only from a blog post that is already published on genosai.dev (the canonical link must exist).
- **Genos listed?** no.

## zenn: Zenn (Japanese)
- **Rules:** 「製品や採用の宣伝が主目的の投稿は避けてください。」 and 「宣伝は記事末尾の固定メッセージ程度が望ましい」 ([guideline](https://zenn.dev/guideline), read 2026-12-18). Terms 4-1-15 forbids content mainly for advertising; 4-1-11 forbids 「機械により自動生成された文章の投稿」 ([terms](https://zenn.dev/terms), read 2026-12-18).
- **Format:** a technical or lesson article; Genos named only in a closing line.
- **Landed:** product intros: [MCP task tool](https://zenn.dev/lasimban/articles/a56f74c994739b) 2, [Offhand MCP](https://zenn.dev/offhandapp/articles/2f63a692da1839) 1; lessons: [Claude Code plugin, 2 months in](https://zenn.dev/ubie_dev/articles/5c510ab1d7e6f3) 71, [nobody used my OSS](https://zenn.dev/ikuraikura/articles/2025-08-02-oss) 151.
- **Status:** `outline`. **This skill never writes Zenn article text.** It writes an outline and talking points in English and short Japanese keywords; Ken writes the article in his own voice. The nine existing Japanese drafts wait on MIP-2745 ("do not start until Ken asks"): do not touch them.
- **Genos listed?** no.

## qiita: Qiita (Japanese)
- **Rules:** 「宣伝や販売を主目的とした記事投稿は…行わないでください。」 but 「自社や自作の技術的な解説等を主目的としている記事は、宣伝や販売には当たりません。」 ([guideline](https://help.qiita.com/ja/articles/qiita-community-guideline), read 2026-12-18).
- **Format:** a technical explanation of how the plugin and a decision record work.
- **Landed:** ["second brain" with Claude Code](https://qiita.com/yamapiiii/items/cc2450f410b64329d275) 193; [HTML共有くん](https://qiita.com/minorun365/items/320b4230c0b0c169ba13) 162; [AI-operable task app](https://qiita.com/GpAraki/items/6aa0ff0c287486e82960) 4.
- **Status:** `outline` (Ken writes it; the research did not read a ban on machine text for Qiita, so this is cautious on purpose).
- **Genos listed?** no.

## note-com: note.com (Japanese)
- **Rules:** the guidelines page returned 403; search snippets only: no spam, no misleading advertising (景品表示法). No rule against introducing your own product was found. Not first-hand.
- **Format:** a story post in Ken's voice: the problem, what he built, what it cannot do.
- **Landed:** [MCP for posting to note](https://note.com/musicflow/n/n7bdc8299c643) 184; [saving Claude chat logs with MCP](https://note.com/toka_tonton/n/n1a5fea4f077b) 88; a typical app announcement 6. The Genos account's own posts got 4 and 5 likes.
- **Status:** `outline` (story posts are Ken's own; the existing Japanese drafts under `marketing/articles/NOTE_*` are the older positioning: do not reuse their sentences).
- **Genos listed?** yes, an account exists.

## awesome-claude-code: hesreallyhim/awesome-claude-code
- **Rules:** issue form only, "Do not open a PR"; "if your project requires any form of signup or payment, this is a blocker for reviewing it"; "not a sales pitch… one line… no emojis" ([CONTRIBUTING](https://github.com/hesreallyhim/awesome-claude-code/blob/main/CONTRIBUTING.md), read 2026-12-18).
- **Format:** the issue form's fields; one plain line, no emoji.
- **Cadence:** once.
- **Status:** `draft`, with an unchecked line for Ken: the rule calls "any form of signup or payment" a blocker, and the plugin needs an account (Core, first 30 days free, no card). Ken decides whether to file it; the draft states the offer exactly.
- **Genos listed?** no.

## ja-events: Japanese lightning talks and meetups
- **Options (dates not checked):** [個人開発LT祭 2026年末](https://yumenosora.connpass.com/event/413111/); Claude Code Meetup Tokyo on [Luma](https://luma.com/odebilso) (takes talk proposals).
- **Status:** `plan` (a talk outline and the proposal text; Ken decides whether to speak and the date).
- **Genos listed?** no.

## cursor-forum: Cursor forum, Showcase › Built for Cursor
- **Rules:** category page only ([Built for Cursor](https://forum.cursor.com/c/showcase/built-for-cursor/19), read 2026-12-18); reach is low (Errata 8 replies / 95 views).
- **Status:** `plan` (low value; only if Ken asks).

## listing (not drafted here: the listings child, MIP-3340)
Official MCP Registry, Glama, awesome-remote-mcp-servers, mcpservers.org, Anthropic connector and plugin directories (Genos is listed in the last two). Smithery, PulseMCP and the paid directories are skipped by decision of the research.

## never
- **MCP Contributor Discord:** "Do not market products or services on the server" ([communication](https://modelcontextprotocol.io/community/communication), read 2026-12-18). No draft, no mention.
- Paid newsletters and directories: money is Ken's.
- Any reply that asks a person to vote, star, share or "check it out" on an account Genos does not own.

## Not checked (carry into every run's report)
reddit.com rules first-hand; x.com; the note.com guideline text; Discord rules that show after joining; whether Core has a free trial today; connpass event dates.
