# Genos Claude plugin

This plugin connects Claude to your Genos workspace and teaches it how to work there. It bundles the
Genos connector (a remote MCP server hosted at `https://api.genosai.dev/api/public/v1/mcp/core`, not inside this
plugin) with three workflow skills: `genos-workflow` for day-to-day work on tasks, milestones and notes,
`genos-product-team` for software and product work, and `genos-setup` for a first-time workspace setup.
Each person signs in to Genos with their own account, so Claude can only read and change what that person
can already reach in Genos.

## Install

The public copy of this plugin lives in [genos-tech/genos-claude-plugin](https://github.com/genos-tech/genos-claude-plugin)
Install from there; this folder is the source, and `.github/workflows/publish-plugin.yml` copies it
to that repo on each change to `skills/` or this plugin.

- **Claude Code:** `/plugin marketplace add genos-tech/genos-claude-plugin`, then `/plugin install genos@genos`.
- **claude.ai or Claude Desktop:** download `genos-claude-plugin.zip` from the public repo's latest release.

The steps below are the same for every install.

### Three steps after install

1. **Add the plugin.** In claude.ai open **Customize → Plugins**, choose **Add** and upload the plugin
   (the `genos-claude-plugin` folder zipped). In Claude Code, load the folder with
   `claude --plugin-dir ./genos-claude-plugin`.
2. **Connect Genos.** Open the plugin's **Connectors** tab (claude.ai) or run `/mcp` (Claude Code), choose
   **Genos** and sign in. Genos shows its own consent page, which names the app asking for access and the
   permissions it requests. Allow access only if you recognize the app. The core address is shown in Genos
   under **Settings → Developer → Connect an AI app**, for any other client. Sign-in uses your Genos account
   and needs no API key.
3. **Ask for something.** For example: "Catch me up on my Genos tasks", or "Create a task in project PRJ
   for the login bug, after checking that no duplicate exists."

You need a Genos plan that includes the connector (the Core plan or above). On the Free plan the connector
refuses to list its tools, and upgrading makes the same connection start working.

## What you will see on first connect

- After step 1, the plugin lists its three skills. Claude loads a skill automatically when a request matches
  its description. You can also name one directly.
- After step 2, Genos asks you to sign in and approve access. This happens in Genos, in your browser. The
  plugin itself never sees your password, and it contains no API key or token.
- Claude's tool list then includes Genos tools such as searching the workspace, reading and updating tasks,
  adding comments and creating notes. Over this connector Genos does not pause a write for a confirmation
  card: the skills tell Claude to ask you before any change that cannot be undone, so check what Claude
  is about to do.

## Data and permissions

When you use the plugin, Claude sends your request and the Genos data it needs for that request to the
Genos MCP server, which runs the request with your permissions. Genos keeps tasks, notes, comments and chat
under the rules of your workspace, and it tags each change with the app it came through. You can review,
change or disconnect a connected app at any time in Genos under **Settings → Developer → Connected apps**.
Disconnecting revokes that app's access to your Genos account. The plugin stores no data of its own, and it does
not send anything to any service other than the Genos MCP server above and the Claude client you use.

For how Genos handles your data overall, see the Genos privacy policy and the connected-apps section of
the terms in the app.

## Versions and updates

The plugin version is in `.claude-plugin/plugin.json`. The skills in `skills/` are copies of the skills
maintained in the `genos-docs` repository under `skills/`; a script keeps the two in step. Users receive a change
only when the plugin version changes: bump `version` in `.claude-plugin/plugin.json` in the same PR, and the
public repo's release tag must match it (its release workflow checks that). To update the skills, reinstall or
update the plugin.

## For maintainers

- Edit skills in `skills/` only. Run `python3 scripts/sync_plugin_skills.py` to copy them here, then commit
  both. `python3 scripts/sync_plugin_skills.py --check` reports any difference without changing files.
- The MCP endpoint lives in `.mcp.json`: `core` (22 tools). It is a public URL, and must never contain a key or token.
  Tools the skills name that core lacks are on other addresses, which a person adds only if they need them: the pull
  request tools on `/mcp/github`, `list_my_unread` on `/mcp/me`, `restore_task_body` on `/mcp/tasks`,
  `get_note_history` and `restore_note_version` on `/mcp/notes`; the skills say so. The full address
  (`/api/public/v1/mcp`) is one connector with all of them. Each connector counts as one connected app on the plan.
- Upgrading from 0.1.1 moves the connection from the full address to core, which needs a new sign-in; revoke the old
  one under Settings > Developer > Connected apps.
- Publishing: merging a change here runs `publish-plugin.yml`, which copies this folder into the public repo
  (`plugins/genos/`, README excluded). It needs the `PLUGIN_REPO_TOKEN` secret; without it the job warns and does nothing.
  The public repo's README, LICENSE, `marketplace.json` and release workflow are maintained there, not here.
- Check the plugin with `claude plugin validate --profile directory ./plugins/genos-claude-plugin` before
  you submit it anywhere.
