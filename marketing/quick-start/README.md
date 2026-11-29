# The quick start page (`/docs/quick-start`)

"Quick start: Genos with Claude" (MIP-2692) is the public page that takes a new person from no connection to the
first piece of work: connect, `/genos:setup`, what Claude then keeps in Genos, skills, troubleshooting. The home page
("Connect Claude", "See how to connect"), Settings > Developer > Connect your AI, the manual's Connecting topic, the
docs hub and the "Start here" note of a new account link to it.

## Where it lives

| Part | Place |
| --- | --- |
| Page | genos-frontend `src/lp/QuickStartPage.tsx`, drawing in `src/lp/quickstart/QuickStartDiagram.tsx`, styles at the end of `src/lp/kit/lp.css` |
| Words, English and Japanese | `src/lp/copy/quickStart.ts` (the public pages have only these two languages) |
| The rules text it shows | `src/lp/quickstart/rulesText.ts`: the file a real setup wrote, without the rules' version number |
| Pictures | `public/lp/quickstart/` (`term/` for Claude Code, `en/` and `ja/` for Genos, light and dark), sizes in `src/lp/quickstart/shotSizes.json` |
| Checks | `src/__tests__/lpQuickStartMIP2692.test.tsx` |
| Link in the app guide | genos-api `origin/services/start_here_note.py` and the vendored manual |

## Keep it in step

When one of these changes, change the page in the same batch:

- `skills/genos/setup/SKILL.md` (the steps setup takes) or `references/rules-template.md` (replace `rulesText.ts` with
  the file a new setup run writes);
- the install or sign-in steps (Claude Code's own screens, Settings > Connect your AI, the approval page);
- a skill or a role pack is added, renamed or removed.

The words name no plugin version on purpose. The install picture does show the version that was published when it was
taken (it is Claude Code's real screen): retake it when that looks old.

## Taking the pictures again

Nothing in a picture is invented.

- **Claude Code, install and `/mcp`:** `claude_code_screen.py` drives the real Claude Code in an empty home, at two
  widths. It stops before Authenticate (pressing it would register an app with production).
- **Claude Code, setup and first request:** `scenes.py` takes lines from the fresh-user runs' transcripts and refuses a
  line that is not in them. Check the transcripts for personal data first: a session log can contain the account's email
  address even when the run was redacted.
- `render.mjs` draws both with xterm.js (88 columns, and 46 for a phone).
- **Genos screens:** a local stack with an empty team and one project. Connect a client named
  `Claude Code (plugin:genos:genos)` through the local OAuth, asking for every scope the server lists (as Claude Code does), send the run's own `create_task`, `create_note`,
  `add_comment` and `update_task` calls to the local MCP address, and photograph the approval page, the password
  question, the task, the note, the comments and the task list (1440 px, and 390 px for the list), in English and
  Japanese, light and dark.
- **claude.ai and ChatGPT:** need a person's sign-in, so the page shows a drawing of the steps and says so.
