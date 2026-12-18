# Product facts a channel draft may use

Only these facts, plus anything the run re-checks in code the same day (`references/draft-format.md`, "Claims"). Re-check each against `origin/main` of genos-frontend before a draft uses it; the date column is when it was last read.

| Fact (as a draft may say it) | Evidence | Read |
| --- | --- | --- |
| Genos is a work app (chat, tasks, notes) whose Claude plugin lets Claude Code read and write tasks, decision notes and comments. | `genos-frontend/src/manual/en/connecting.md`, blog `claude-code-memory` | 2026-12-18 |
| Install in Claude Code: `/plugin marketplace add genos-tech/genos-claude-plugin` then `/plugin install genos@genos`, then `/mcp` to sign in, then `/genos:setup`. | `genos-frontend/src/utils/mcpConnect.ts` (`PLUGIN_COMMANDS`), manual `connecting.md` | 2026-12-18 |
| Plugin skills named in posts: `/genos:setup`, `/genos:catchup`, `/genos:record-decision`, `/genos:handoff`. | blog `claude-code-memory` (published 2026-11-30); the plugin repo | 2026-12-18 |
| The plugin repo is public: https://github.com/genos-tech/genos-claude-plugin (MIT per the research of 2026-12-18; re-check the LICENSE file). | `PLUGIN_REPO_URL` in `mcpConnect.ts` | 2026-12-18 |
| Genos is listed in Anthropic's connector directory (approved 2026-12-13) and plugin directory (live 2026-12-14). | Genos tasks MIP-1842 and MIP-3127 (see research note) | 2026-12-18 |
| **Free trial (Ken's comment on MIP-3339, 2026-12-18; FAQ wording read 2026-12-18):** "Yes, for now. The first 30 days of the Core plan are free, once per account, and no card is needed to start. When the 30 days end, the account goes back to Free unless you choose a paid plan. We may end this offer once many people have signed up." Every draft that mentions it uses this wording (at least: "for now", "the first 30 days of the Core plan are free, once per account, and no card is needed to start") and links https://genosai.dev/plans. | `genos-frontend/src/lp/copy/billingFaq.ts` (id `first-month`, shown on the pricing page once the switch is on; the master states it is on in production, 2026-12-18) | 2026-12-18 |
| **Connected AI apps (MCP) need the Core plan or above.** Free has "no connected AI apps or MCP". | `genos-frontend/src/manual/en/plans.md` lines 21-22, 37 | 2026-12-18 |
| A no-sign-up demo exists: "No signup, no password. Genos creates a private demo team just for you." The demo link is https://genosai.dev/signin (the sign-in form holds the demo button); the guide is https://genosai.dev/demo-guide. | `genos-frontend/src/lp/kit/links.ts` (`DEMO_URL`), `src/i18n/locales/en/demoPage.ts` | 2026-12-18 |
| The demo shows the app (chat, tasks, notes, search, Genos AI). It does **not** let a visitor connect their own Claude: say so, never imply it does. | same; plans.md | 2026-12-18 |
| Genos keeps what the agent writes, not the whole conversation. | `genos-frontend/src/lp/copy/home.ts` header rules | 2026-12-18 |
| Clips that exist in genos-frontend: `public/lp/clips/claude-records.mp4`, `claude-catchup.mp4`, `claude-connect.mp4`, `teammate-finds.mp4`. "Two agents, one record" (14 s, MIP-3312) counts only once its PR is merged. | `git ls-tree origin/main public/lp/clips` | 2026-12-18 |

## Words never used (the landing page's own rules, `home.ts`, MIP-1611 / MIP-2311)

"AI memory", "remembers everything", "always written down", "automatic" (for what Claude records), "Secretary", "MCP-native", "pick up where you left off", "no special prompts", "see everything in one place", any first-month-free offer worded differently from the pricing FAQ, any number, logo or quote that is not real. ChatGPT is "planned", never "supported".

The research's framing "memory and decisions for Claude" is used as: **"a record Claude Code writes decisions and tasks into, and reads back next session"**. The word "memory" may appear in a title or hook only with that clarification in the same post. Whether to relax the landing page rule for outside posts is Ken's call (listed in the skill's questions).

## Honest limits every post states in one line

- Needs Claude Code (or claude.ai) and the Core plan or above for the connection (the first 30 days of Core are free for now, no card, once per account: exact wording above); the demo does not connect to the reader's Claude.
- The rules the plugin installs are guidance Claude follows, not a lock: glance at what it recorded.
- Not a replacement for `CLAUDE.md` or a markdown file when that already does the job (decision of 2026-12-18, "public writing presents Genos next to the tools people already use").
