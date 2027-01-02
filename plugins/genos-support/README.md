# genos-support plugin

Genos skills for customer support (runbooks): `/genos-support:ticket-to-task`, `support-digest` and `escalate`. The
skills are **generated** from `skills/genos-support/<skill>/SKILL.md` plus `skills/_shared/*.md` by
`python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-support --marketplace genos-tech/genos-claude-plugin
```

Those two work in a terminal. In VS Code, type `/plugins`, add `genos-tech/genos-claude-plugin` under
Marketplaces, then install genos-support under Plugins.

(After `marketplace add`, `/plugin install genos-support@genos` does the same.)

The skills keep customers' personal data out of Genos: a task carries the ticket reference from your support tool,
never a name, email or the customer's own words.

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
