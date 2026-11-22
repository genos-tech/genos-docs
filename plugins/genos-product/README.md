# genos-product plugin

Genos skills for product managers (runbooks): `/genos-product:status-report`, `write-spec`, `release-notes` and
`reprioritize`. The skills are **generated** from `skills/genos-product/<skill>/SKILL.md` plus
`skills/_shared/*.md` by `python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-product --marketplace genos-tech/genos-claude-plugin
```

(After `marketplace add`, `/plugin install genos-product@genos` does the same.)

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
