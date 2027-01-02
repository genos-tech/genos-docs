# genos-research plugin

Genos skills for researchers (runbooks): `/genos-research:experiment-log`, `literature-review`, `study-plan` and
`research-update`. The skills are **generated** from `skills/genos-research/<skill>/SKILL.md` plus
`skills/_shared/*.md` by `python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-research --marketplace genos-tech/genos-claude-plugin
```

Those two work in a terminal. In VS Code, type `/plugins`, add `genos-tech/genos-claude-plugin` under
Marketplaces, then install genos-research under Plugins.

(After `marketplace add`, `/plugin install genos-research@genos` does the same.)

The skills use the numbers and sources you give them: they never look up a citation or fill in a figure.

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
