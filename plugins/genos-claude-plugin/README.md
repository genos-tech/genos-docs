# Genos Claude plugin

This plugin connects Claude to your Genos workspace and gives it eighteen runbooks you call by name. It bundles the
Genos connector (a remote MCP server hosted at `https://api.genosai.dev/api/public/v1/mcp/core`, not inside this
plugin) with the general skill pack: `/genos:setup` (run it once), `/genos:sync` (after a plugin update), `/genos:catchup`, `/genos:wrapup`,
`/genos:weekly-review`, `/genos:create-task`, `/genos:plan-project`, `/genos:record-decision`, `/genos:meeting-notes`, `/genos:triage`,
`/genos:tidy-board`, `/genos:handoff`, `/genos:html-page`, `/genos:dashboard-page`, `/genos:unread-summary`, `/genos:comments-waiting-on-me`, `/genos:write-summary` and `/genos:write-html-summary`. Each skill is one job: it says which Genos tools it calls, what it leaves
behind, and it asks before a write that touches other people. Role packs are separate plugins that install next to
this one: `genos-engineering`, `genos-product`, `genos-designer`, `genos-sales`, `genos-marketing`, `genos-support`,
`genos-research`, `genos-teaching`, `genos-student` and `genos-founder`.
Each person signs in to Genos with their own account, so Claude can only read and change what that person
can already reach in Genos.

**Connect once, then run `/genos:setup`; after a plugin update run `/genos:sync`.** The standing working rules are not in the skills any more: `/genos:setup`
writes them to your memory file (after your yes). The skills `genos-workflow`, `genos-product-team` and `genos-setup`
of earlier versions are retired; if you copied them by hand, delete them. Details:
[`skills/CLAUDE_MD_SETUP.md`](../../skills/CLAUDE_MD_SETUP.md) and [`skills/README.md`](../../skills/README.md).

## Hooks (on by default, suggestions only)

The plugin also ships small hooks (`hooks/hooks.json`), so Genos gets used without anyone calling a
skill. Four run on your machine, read no Genos data and never block a tool call: each script ends with exit 0.
One of them makes one network request a day, to see whether a newer plugin version is published (below); everything
else is local. The other two read Genos, with your own sign-in: one after `/compact` or `/clear`, one with each prompt
(the last two rows below).

| When | What it does |
| --- | --- |
| Session start (`SessionStart`) | Once `/genos:setup` has written the Genos rules (it looks for the `genos-rules:begin` marker in your memory files, locally), **one line only**: Genos tools may be listed only by name (deferred), so load them before deciding Genos is not connected, and start given work from its Genos task. Until then it adds a short note to Claude's context: when Genos tools are connected, start from `get_my_briefing` (or `get_task` for a named task), keep tasks, decisions, progress and a completion comment in Genos, and organize what is created; and "run /genos:setup once". When the block is older than the plugin's rules, one more line says to run `/genos:sync`. Claude ignores it when no Genos tools are connected. |
| Session start, at most once a day (new version), only for a copy installed from our own marketplace | Reads the latest release of [genos-tech/genos-claude-plugin](https://github.com/genos-tech/genos-claude-plugin/releases) from `api.github.com` (1.5 second limit, without your `curl` settings). When it is higher than your installed version, shows you one line: "Genos plugin X is available (you have Y). Update: /plugin -> Installed -> genos -> Update now (or turn on auto-update), then run /genos:sync." Offline, blocked or the same version: nothing. No Genos data, account or version of yours is sent; GitHub sees your IP address, as for any web request. It needs `curl`. `GENOS_HOOKS=off` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` turns it off. |
| Session start, once after an update | Shows you one line: "Genos plugin updated from X to Y. New: /genos:…" (the skills that were not there before). Local only. |
| After `git commit` or `gh pr create` (`PostToolUse`, `Bash`) | Adds one line suggesting to link the work to its Genos task (`add_task_delivery`, or the task id in the branch or PR title). It reads the command only, never its output, so a command that merely mentions them is silent, as is every other command. |
| After a page is written to disk (`PostToolUse`, `Write`; and `cat > page.html <<EOF` in `Bash`) | When the file is a whole HTML page (`.html`, `.htm`) outside a git repository, adds one line: if a person will open the page, save it with `save_html_note` and give the Genos link, not the file path. Once per file and session. Silent for a page inside a git repository (that is source code), for a fragment and for any other file. It looks at the file on your machine only. A page written by a script (Python, Node), by `curl` or to a path in a variable is not noticed. |
| When Claude finishes a turn (`Stop`) | Shows you one line (leave the completion comment and keep the task status true) when something is left to wrap up in the session, its subagents included: a task it set in progress, or moved without saying why, and neither commented on nor closed since; or a commit or PR with no comment, closing status or note in Genos after it. Reading, a saved note, a task filed and not started, and a changed priority or date get no line. That line is a message to you and appears once per new piece of work (a commit or PR) per session. **Once per session it can instead give Claude one more turn** (non-error feedback on the stop, `additionalContext`, shown to you as "Stop hook says"), only when the Genos rules are installed and the session has a Genos connection that can write: a file change or commit is not written in Genos (nothing was written at all, or the change came after the last write), or a task is still In progress (`WIP`) as the last status the session set on it (that status only, not a project's own name for it). A call that failed or that you declined does not count. Claude then records it, or says in one line why not. It does nothing when `stop_hook_active` is set, so it cannot loop. Changes made inside a subagent are only checked for "nothing written at all". Files under your Claude settings folder (memory) and the session scratch folder do not count; a file changed by a shell command without a commit is not noticed. |
| After `/compact` or `/clear` (`SessionStart`, an MCP tool hook) | Asks Genos, through this plugin's own Genos connection and your own sign-in, for **your tasks in progress** (In progress in Genos, the status `WIP`, assigned to you, in projects you belong to): up to eight, each with its id, title, link and the newest comment cut to one line, under about 1,000 tokens. Claude gets it as context, so after a long chat is compacted it works from the true statuses instead of an old summary. **Sent to Genos:** the session id and the word `compact` or `clear`, nothing you typed and nothing from your files. It changes nothing in Genos, does not move your `/genos:catchup` window, and uses no AI credits. It says "your tasks in progress" because Genos cannot know which tasks this chat worked on. Not signed in, Genos down or slow (it gives up after 4 seconds): the hook is skipped and the chat goes on as usual. It does not run when a session starts, only after those two. |
| With each prompt (`UserPromptSubmit`, an MCP tool hook), and after `add_comment` (`PostToolUse`) | When Claude asked you a question in a Genos task comment and you answered it (on the web or the phone), gives Claude the answer with your next prompt: the task, the question, your answer and a link, up to three at a time, marked as data from a person. Genos then shows "Picked up by Claude" with the time on that answer. A new session gets answers nobody has picked up with its first prompt; another session that is already running leaves an answer to the session that asked. Nothing to say: it adds nothing. **Sent to Genos:** the session id (kept only as a hash) with each prompt, never the prompt's text; and after an `add_comment` that asked a question, that question's words, so Genos knows which session asked (after any other comment, the session id and an empty text). It uses no AI credits. Genos slow (it gives up after 2 seconds): skipped, and the next prompt asks again. A plan without the connector gets nothing. Not signed in or Genos unreachable: Claude Code shows a one-line hook error and the prompt goes through. |

**Turn them off**

- The four local hooks: set `GENOS_HOOKS=off`, in your shell or in the `env` block of `~/.claude/settings.json`
  (`{"env": {"GENOS_HOOKS": "off"}}`).
- **`GENOS_HOOKS=off` does not stop the two Genos reads**: Claude Code starts that kind of hook itself, and a
  plugin cannot give it an off switch. To stop them, set `"disableAllHooks": true` in your Claude Code settings (this
  turns off every hook of every plugin, ours included), or remove the plugin: `/plugin uninstall genos@genos`.
  Signing out of the Genos connection (`/mcp`) also stops them, but Claude Code then shows the hook error line with
  each prompt.

Hooks need `bash` (macOS and Linux have it). Change them in `plugins/genos-claude-plugin/hooks/` in
`genos-docs` and run `bash scripts/test_plugin_hooks.sh`.

## The window name (not a hook)

`mcp-headers.sh` is the `headersHelper` of the connector in `.mcp.json`: Claude Code runs it each time it connects
to Genos and adds what it prints as headers. It prints one, `X-Genos-Session`: a checksum of the Claude Code process's
id and start time (on Linux also the boot id). Claude Code sends no session id, so without it two windows on
one sign-in cannot be told apart, and Genos then shows neither of them to the other (MIP-4240). With it, each sees
the other in `agents_recently_on_it` and no window is told about itself. It must never print `Authorization`
(that would replace the sign-in). When it fails (no `bash`, native Windows), the connection is made as before.
Known limit: a session that goes on in a new process (the window closed and opened again, `--resume`,
`--continue`) has a new name, so for 30 minutes it sees its own earlier work as another session of yours. The directory edition and the upload zips leave it out.
Test: `bash scripts/test_plugin_mcp_headers.sh`.

## Install

The public copy of this plugin lives in [genos-tech/genos-claude-plugin](https://github.com/genos-tech/genos-claude-plugin)
Install from there; this folder is the source, and `.github/workflows/publish-plugin.yml` copies it
to that repo on each change to `skills/` or this plugin.

- **Claude Code in a terminal:** `/plugin marketplace add genos-tech/genos-claude-plugin`, then `/plugin install genos@genos`.
- **Claude Code in VS Code** (no `/plugin` there): type `/plugins`, add `genos-tech/genos-claude-plugin` under
  Marketplaces, then under Plugins install genos (from genos).
- **claude.ai or Claude Desktop:** add [the Genos plugin from Claude's directory](https://claude.ai/customize/plugins/id/b148d850-07a6-453e-9d75-ac961d86c1fa%40anthropic-plugin-directory?via=directory).
  If you cannot add it from there, download `genos-claude-plugin.zip` from the public repo's latest release instead and
  upload it (Plugins, or Customize then Plugins; Add, then Upload plugin). One or the other, not both.

The steps below are the same for every install.

### Connect once and you are done

**Claude Code**, after the two install commands above (choose **Install for you** when asked where):

1. **Sign in.** Run `/mcp`, choose **Genos** and sign in. Genos shows its own consent page, which names the app
   asking for access and the permissions it requests. Allow access only if you recognize the app. Sign-in uses
   your Genos account and needs no API key. On a machine without a browser, open the address `/mcp` shows on
   another computer and paste the redirect address back within a minute of pressing Allow.
2. **Turn on auto-update once**, so new skills and fixes arrive by themselves: `/plugin` → Marketplaces → genos → auto-update.
   Claude Code leaves it off for marketplaces other than Anthropic's.
3. **Run `/genos:setup`**, then start a new session. It writes the Genos rules to the memory file you choose, after
   your yes, and gives a first catch-up. Then ask for something: "Catch me up", `/genos:catchup`, or "Create a task
   in project PRJ for the login bug, after checking that no duplicate exists."

**claude.ai and Claude Desktop:** the connection alone is enough. Open [Genos in the Claude directory](https://claude.ai/directory/connectors/genos)
(a Community connector) and press Connect to Claude or Add, whichever the page shows. If you cannot find it, or your
organization limits the directory, add it by address instead (Plugins, or Customize then Connectors; Add, then Add
custom connector, with the address under Genos **Settings → AI apps → Connect your AI**). With the plugin added, open its
**Connectors** tab: **Connected** means there is nothing more to do; otherwise connect **Genos** there and sign in.
"set up Genos" then checks the connection and suggests a one-line preference.

To try a local copy of the plugin in Claude Code, load the folder with `claude --plugin-dir ./genos-claude-plugin`.

Optional extras: a role pack (`/plugin install genos-engineering@genos`, `/plugin install genos-product@genos`, or
`genos-designer`, `genos-sales`, `genos-marketing`, `genos-support`, `genos-research`, `genos-teaching`,
`genos-student`, `genos-founder` the same way).

You need a Genos plan that includes the connector (the Core plan or above). On the Free plan the connector
refuses to list its tools, and upgrading makes the same connection start working.

## What you will see on first connect

- After install, the plugin lists its eighteen skills (seventeen from Claude's directory: that edition has no
  `sync`). Claude loads a skill automatically when a request matches
  its description. You can also name one directly.
- When you connect, Genos asks you to sign in and approve access. This happens in Genos, in your browser. The
  plugin itself never sees your password, and it contains no API key or token.
- Claude's tool list then includes Genos tools such as searching the workspace, reading and updating tasks,
  adding comments and creating notes. Over this connector Genos does not pause a write for a confirmation
  card: the skills tell Claude to ask you before any change that cannot be undone, so check what Claude
  is about to do.
- Notes and folders: Claude can find or create a folder (`list_note_folders`, `manage_note_folder`) and file a note in it.
  Deleting a note or a folder (`delete_note`, `delete_note_folder`) is shown only when you tick,
  on the approval page when you connect the app, "Also allow actions that can't be undone or that change who has access"
  (off by default; to add it later, disconnect the app and connect it again; it also covers deleting
  calendar events, milestones and sprints, and sharing notes). A delete takes effect at once and cannot be undone: Genos does not ask a second time, so tick the box only on a connection you want to allow it for.

## Data and permissions

When you use the plugin, Claude sends your request and the Genos data it needs for that request to the
Genos MCP server, which runs the request with your permissions. Genos keeps tasks, notes, comments and chat
under the rules of your workspace, and it tags each change with the app it came through. You can review,
change or disconnect a connected app at any time in Genos under **Settings → AI apps → Connected apps**.
Disconnecting revokes that app's access to your Genos account. The plugin keeps no Genos data on your machine; its
own data folder holds only the time of the last version check, the plugin version you had and the names of its skills. Besides the Genos MCP
server above and the Claude client you use, it contacts one service: the once-a-day version check on
`api.github.com` described under Hooks, which sends no Genos data and no account details.

For how Genos handles your data overall, see the Genos privacy policy and the connected-apps section of
the terms in the app.

## Versions and updates

The plugin version is in `.claude-plugin/plugin.json`. The skills in `skills/` are copies of the skills
maintained in the `genos-docs` repository under `skills/`; a script keeps the two in step. Users receive a change
only when the plugin version changes: bump `version` in `.claude-plugin/plugin.json` in the same PR, and the
public repo's release tag must match it (its release workflow checks that). To update the skills, reinstall or
update the plugin.

## For maintainers

- The hooks are hand-written source in `hooks/` here (not generated). Changing them changes the plugin content, so bump
  `version` in `.claude-plugin/plugin.json`. Test with `bash scripts/test_plugin_hooks.sh` and, for a real run,
  `claude -p --plugin-dir ./plugins/genos-claude-plugin --output-format stream-json --verbose --include-hook-events`.
- Edit skills in `skills/` only. Run `python3 scripts/sync_plugin_skills.py` to copy them here, then commit
  both. `python3 scripts/sync_plugin_skills.py --check` reports any difference without changing files.
- The MCP endpoint lives in `.mcp.json`: `core` (45 tools). It is a public URL, and must never contain a key or token.
  Tools the skills name that core lacks are on other addresses, which a person adds only if they need them: the pull
  request tools on `/mcp/github`,
  `get_note_history` and `restore_note_version` on `/mcp/notes`; the skills say so. The full address
  (`/api/public/v1/mcp`) is one connector with all of them. Each connector counts as one connected app on the plan.
- Upgrading from 0.1.1 moves the connection from the full address to core, which needs a new sign-in; revoke the old
  one under Settings > AI apps > Connected apps.
- Eleven plugins are published from this repository (`plugins/genos-claude-plugin/` as `genos`, and the role packs
  `plugins/genos-<role>/`) and listed in the public marketplace. Each has its own `version`; bump the one whose content
  changed (shared templates in `skills/_shared/` change every plugin). 0.5.0 retired the rule-book skills
  (`genos-workflow`, `genos-product-team`, `genos-setup`): the skills folder now holds only the runbooks.
- Publishing: merging a change here runs `publish-plugin.yml`, which copies this folder into the public repo
  (`plugins/genos/`; this README stays here, and `README.public.md` is published as `README.md`). The `preview` job (no secret) runs the gates and writes the outgoing diff to the run summary; the `publish` job runs only when the owner starts the workflow by hand on `main` (a push never publishes) and uses the repository secret `PLUGIN_REPO_TOKEN` (a fine-grained token for the plugin repo only, with an expiry; see `operations/SECRETS_INVENTORY.md`). Without the secret the job warns and does nothing.
  The public repo's README, LICENSE, `marketplace.json` and release workflow are maintained there, not here (its
  README still describes the three retired skills until the v0.5.0 release is prepared there).
- Check the plugin with `claude plugin validate --profile directory ./plugins/genos-claude-plugin` before
  you submit it anywhere.
