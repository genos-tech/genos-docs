# genos-marketing plugin

Genos skills for marketing (runbooks): `/genos-marketing:campaign-plan`, `content-week`, `launch-checklist` and
`campaign-recap`. The skills are **generated** from `skills/genos-marketing/<skill>/SKILL.md` plus
`skills/_shared/*.md` by `python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-marketing --marketplace genos-tech/genos-claude-plugin
```

Those two work in a terminal. In VS Code, type `/plugins`, add `genos-tech/genos-claude-plugin` under
Marketplaces, then install genos-marketing under Plugins.

(After `marketplace add`, `/plugin install genos-marketing@genos` does the same.)

The skills plan and report; they never publish, schedule or send anything outside Genos. Results in `campaign-recap`
are the numbers you paste: the skill does not read analytics tools.

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
