# genos-sales plugin

Genos skills for sales (runbooks): `/genos-sales:account-brief`, `call-follow-up` and `pipeline-review`. The skills
are **generated** from `skills/genos-sales/<skill>/SKILL.md` plus `skills/_shared/*.md` by
`python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-sales --marketplace genos-tech/genos-claude-plugin
```

Those two work in a terminal. In VS Code, type `/plugins`, add `genos-tech/genos-claude-plugin` under
Marketplaces, then install genos-sales under Plugins.

(After `marketplace add`, `/plugin install genos-sales@genos` does the same.)

Meeting times in `account-brief` come from the calendar (`list_calendar_events`, Google connected in Genos);
`pipeline-review` uses `get_stale_tasks` from the core address.

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
