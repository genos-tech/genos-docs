# genos-designer plugin

Genos skills for designers (runbooks): `/genos-designer:design-review`, `design-handoff` and `ui-check`. The skills
are **generated** from `skills/genos-designer/<skill>/SKILL.md` plus `skills/_shared/*.md` by
`python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-designer --marketplace genos-tech/genos-claude-plugin
```

Those two work in a terminal. In VS Code, type `/plugins`, add `genos-tech/genos-claude-plugin` under
Marketplaces, then install genos-designer under Plugins.

(After `marketplace add`, `/plugin install genos-designer@genos` does the same.)

Answering and settling comment threads on a note (`reply_to_note_comment`, `resolve_note_comment`) uses the `notes`
Genos address (`/api/public/v1/mcp/notes`, one more connected app); without it `design-review` shows the replies to paste.

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
