# Setting up Genos in your assistant: connect once and you are done

Use this if you work with Claude (Claude Code, claude.ai, Claude Desktop) or another assistant that connects to
Genos, and you want it to use Genos from the first message without you repeating the rules. It takes about five
minutes. Nothing here needs a name, an id or a team setting.

| Your app | Steps |
| --- | --- |
| Claude Code | 1. [Install the plugin and sign in](#1-connect-once). 2. [Run `/genos:setup`](#2-run-genossetup) and start a new session. |
| claude.ai, Claude Desktop | 1. Add Genos from Claude's connector directory (or, as a fallback, as a custom connector). 2. Sign in to Genos and press Allow. |
| ChatGPT | [Add a custom MCP server](#1-connect-once) (on a ChatGPT plan that allows it; not tested end to end). |

The same steps with pictures: [Quick start: Genos with Claude](https://genosai.dev/docs/quick-start).

Everything else is [optional](#3-optional-extras). The connector needs a Genos plan that includes it (**Core** or
higher): check Settings > Plan & Usage first. On Free the approval page says it is not on your plan.

The skills are runbooks you call by name (`/genos:catchup`, `/genos:plan-project`, ...). They no longer carry the
standing rules; the rules file that `/genos:setup` writes does. The list of skills is in
[the skills README](README.md).

## 1. Connect once

**Claude Code.** The plugin carries the connector (the core address, no API key):

1. In the Claude Code chat run `/plugin marketplace add genos-tech/genos-claude-plugin`, then
   `/plugin install genos@genos`. A screen asks where to install it: choose **Install for you** (every project on
   this machine).
2. Run `/mcp`, choose **genos** and sign in. On the Genos consent page choose the team and what Claude may do
   (deleting starts unticked), then press **Allow**. Genos may first ask you to confirm it's you: your password
   (or a passkey, where passkeys are available). Accounts that sign in with Google or GitHub have no password;
   where passkeys are available they use a passkey or sign in again, and otherwise they are not asked.
3. Turn on auto-update once, so new skills and fixes arrive by themselves: `/plugin` → Marketplaces → genos → auto-update.
   Claude Code leaves it off for marketplaces other than Anthropic's.

**No browser on that machine** (SSH, a server): `/mcp` shows a sign-in address instead. Open it on another
computer and approve. The browser then tries to open a `localhost` page that does not load: copy the full address
from the address bar and paste it back into Claude Code. Do it at once, because the code in it lasts one minute.
Claude Code can also do this from the shell with `claude mcp login <name> --no-browser`
([Claude Code's MCP docs](https://code.claude.com/docs/en/mcp)); we have not tried that command with the plugin's
connector.

Without the plugin, run the `claude mcp add` command shown in Genos under Settings > Developer > Connect your AI,
then `/mcp`. This gives the tools and no skills.

**claude.ai and Claude Desktop.** Open [Genos in the Claude directory](https://claude.ai/directory/connectors/genos)
(a Community connector) and press **Connect to Claude** or **Add**, whichever the page shows. Sign in to Genos when asked,
choose the team and what Claude may do, and press **Allow**.

If you cannot find Genos, or your organization limits the directory, add it by address instead. Open Plugins (or
Customize, then Connectors, if your sidebar shows that). Press **Add**, then **Add custom connector**, and paste the
address shown under Settings > Developer > Connect your AI, exactly: the whole path, no trailing slash, no query
string. Press **Continue**, then **Add**, then sign in as above.

**ChatGPT:** see [`../operations/MCP_OAUTH_CLIENTS.md`](../operations/MCP_OAUTH_CLIENTS.md) (verified by probe
only so far). These plugin skills are not installed in ChatGPT; it gets the core rules, the prompts `catch_me_up` and
`plan_my_day`, and the member's saved Genos skills (`list_my_skills`, `run_skill`) from the connector.

The core address has the tools for day-to-day work. Pull request tools are on `.../api/public/v1/mcp/github`;
a note's history and undo are on `/mcp/notes`. Each extra address is one more connected app
on your plan; the full address, `.../api/public/v1/mcp`, is one connector with everything.

**For organisations.** An admin can turn auto-update on for everyone the managed settings reach, by setting
`"autoUpdate": true` on the marketplace entry
([Claude Code's `extraKnownMarketplaces` setting](https://code.claude.com/docs/en/settings-reference#extraknownmarketplaces)):

```json
{
  "extraKnownMarketplaces": {
    "genos": {
      "source": { "source": "github", "repo": "genos-tech/genos-claude-plugin" },
      "autoUpdate": true
    }
  }
}
```

## 2. Run `/genos:setup`

In Claude Code, with the plugin installed, type `/genos:setup` (or say "set up Genos"). It:

1. Checks the Genos tools are connected and that your plan allows them (it calls your briefing as the test).
2. Offers the plugin, and the pull request tools if your work needs them. It installs nothing without your yes.
3. Reads your existing memory files without changing them, and looks for an earlier Genos block.
4. Asks **where the rules go**, recommending the first:

| | File | Applies to | Pick when |
| --- | --- | --- | --- |
| A (recommended) | `~/.claude/rules/genos.md` | You, every project | Genos is your tracker everywhere. Loads by itself, no import, no approval dialog, and never touches your own `CLAUDE.md`. |
| B | a marked block in `~/.claude/CLAUDE.md` | You, every project | You keep everything in one file. |
| C | `./.claude/rules/genos.md` or a block in `./CLAUDE.md` | Everyone who works in this repository (committed) | The team agreed to use Genos for this repository. |
| D | a block in `./CLAUDE.local.md` | You, this project only (not shared) | Only this project. Add the file to `.gitignore`. |

   Two traps it checks: a `CLAUDE.local.md` in a project that has an `AGENTS.md` and no `CLAUDE.md` makes Claude
   Code stop reading `AGENTS.md` (so it recommends A instead), and an `@path` import of a file outside the project
   asks for approval once, which A avoids.
5. **Shows you the full text** (the core rules, the add-on for your kind of work, and an "About me" block with only
   the facts you confirmed) and asks one question: write it to that file, yes or no.
6. Writes it between `genos-rules:begin` and `genos-rules:end` markers (your facts between `genos-about` markers),
   so running setup again replaces its own block and never touches anything else in the file.
7. Suggests the skills for your work, gives a first catch-up from your briefing, and hands back three lines: what
   is set up, what is left for you, how to change it. The rules apply from your next session: quit with `/exit` and
   run `claude` again.

**After a plugin update**, run `/genos:sync` (not setup again): it finds your block, compares its version with the
plugin's, shows what changed, and replaces only that block after your yes. Your own lines and "About me" stay.
With no block yet it tells you to run `/genos:setup`. The plugin also says "Genos rules are out of date" at the
start of a session when your block is older.

The rules text is [`genos/setup/references/rules-template.md`](genos/setup/references/rules-template.md). The core
block is about 40 lines; each add-on (software, planning and reporting, research, work about people) has a dozen rules
or fewer. An optional one, running several agents, is only for people who run subagents or background agents.
Nothing in it is a secret, a name or an id.

**Without files** (claude.ai, Claude Desktop, ChatGPT) there is no memory file to write. The connector already sends
the core rules to the client. Setup checks the tools and plan, and suggests one line for your personal preferences
(claude.ai: Settings > Profile; ChatGPT: Personalization > Custom instructions): "I track my work in Genos: when I
ask what to do, start from my Genos briefing; keep tasks, decisions (as notes) and a completion comment there; ask
me before deleting anything or anything that touches other people." For a Claude Project used for Genos work, paste
the core block into the project instructions.

## 3. Optional extras

- **The Genos plugin on claude.ai or Claude Desktop,** for the skills: add [it from Claude's directory](https://claude.ai/customize/plugins/id/b148d850-07a6-453e-9d75-ac961d86c1fa%40anthropic-plugin-directory?via=directory).
  If you cannot add it from there, download the zip from the public repo's latest release instead, open Plugins (or
  Customize > Plugins), press Add, then Upload plugin. The connection works without it.
- **A role pack:** `/plugin install genos-engineering@genos` (start a task, file a bug, open a pull request, ready
  to merge, close out), `/plugin install genos-product@genos` (status report, spec, release notes, reprioritize), or
  the pack for another kind of work: `genos-designer`, `genos-sales`, `genos-marketing`, `genos-support`,
  `genos-research`, `genos-teaching`, `genos-student` or `genos-founder` (for example
  `/plugin install genos-sales@genos`).
- **Pull request tools** for engineers: connect the `github` address too (one more connected app).
- **Facts about you:** your main project, your work and your language, in the "About me" block, so new tasks land
  in the right project. Setup asks; skip any you like.
- **No plugin, no setup:** you can still copy the block by hand (next section).

## 4. By hand, without the plugin

Copy the core block (the text between the `genos-rules:begin` and `genos-rules:end` lines) and the add-on you want
from [`rules-template.md`](genos/setup/references/rules-template.md) into `~/.claude/rules/genos.md` (create the
folder if needed), or into `~/.claude/CLAUDE.md`, `./CLAUDE.md` or `./CLAUDE.local.md`. Keep the markers: a later
`/genos:setup` then finds the block and updates it instead of adding a second one. The shortest form of the rules
(the paragraph every client gets from the connector) is in [`rules/genos.md`](rules/genos.md).

## 5. Check that it works (three steps)

Use a throwaway note for step 3 and delete it afterwards. Start a new session first (the rules load at session start).

1. **Connection.** Say: "Catch me up." The assistant should call your Genos briefing and answer from it. If it says
   it has no Genos tools, go back to step 1.
2. **Search before create.** Say: "Create a task about `<a task you know exists>`." The assistant should search
   first, find the existing task and ask before making a duplicate. If it creates the duplicate at once, the rules
   file was not read: delete the task it made and check the file's place. (A plain question such as "is there a task
   about ...?" is no test: any assistant searches when asked.)
3. **Decision note.** Say: "Decision for this test: we use a throwaway note to check the setup." The assistant should
   save a note titled "Decision: ..." with the reason, and tell you in one line that it did. Look for it in Genos,
   then delete it.

## Changing or removing it later

- **Change:** run `/genos:setup` again; it shows only what changes. Or edit the file: the text outside the markers
  is yours, and text inside them is replaced the next time setup runs.
- **Remove:** delete the file (`~/.claude/rules/genos.md`) or the block between the markers. The plugin's session-start
  hook then asks Claude to suggest `/genos:setup` at each session start; set `GENOS_HOOKS=off` to silence it.
- **Old skills:** if you copied `genos-workflow`, `genos-product-team` or `genos-setup` into `~/.claude/skills/`, delete
  them. They are retired; the runbooks and the rules file replace them ([changelog](CHANGELOG.md)).
