# genos-founder plugin

Genos skills for founders and small teams (runbooks): `/genos-founder:weekly-priorities`, `investor-update` and
`feedback-to-tasks`. The skills are **generated** from `skills/genos-founder/<skill>/SKILL.md` plus
`skills/_shared/*.md` by `python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-founder --marketplace genos-tech/genos-claude-plugin
```

Those two work in a terminal. In VS Code, type `/plugins`, add `genos-tech/genos-claude-plugin` under
Marketplaces, then install genos-founder under Plugins.

(After `marketplace add`, `/plugin install genos-founder@genos` does the same.)

`weekly-priorities` reads the workload counts from the `analytics` Genos address when it is connected (one more
connected app) and counts the tasks itself when it is not. `investor-update` only ever writes a draft note: it never
sends or shares anything.

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
