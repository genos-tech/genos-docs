# genos-engineering plugin

Genos skills for software engineers (runbooks): `/genos-engineering:start-task`, `file-bug`, `open-pr`,
`ready-to-merge` and `close-out`. The skills are **generated** from
`skills/genos-engineering/<skill>/SKILL.md` plus `skills/_shared/*.md` by
`python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-engineering --marketplace genos-tech/genos-claude-plugin
```

Those two work in a terminal. In VS Code, type `/plugins`, add `genos-tech/genos-claude-plugin` under
Marketplaces, then install genos-engineering under Plugins.

(After `marketplace add`, `/plugin install genos-engineering@genos` does the same.)

The pull request steps use the `github` Genos address (`/api/public/v1/mcp/github`, one more connected app) and `gh`.

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
