# genos-teaching plugin

Genos skills for teachers (runbooks): `/genos-teaching:course-plan`, `lesson-prep` and `grading-tracker`. The skills
are **generated** from `skills/genos-teaching/<skill>/SKILL.md` plus `skills/_shared/*.md` by
`python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-teaching --marketplace genos-tech/genos-claude-plugin
```

Those two work in a terminal. In VS Code, type `/plugins`, add `genos-tech/genos-claude-plugin` under
Marketplaces, then install genos-teaching under Plugins.

(After `marketplace add`, `/plugin install genos-teaching@genos` does the same.)

Student names, grades and personal details stay out of Genos: `grading-tracker` keeps counts and checklists only.
Class times in `lesson-prep` come from the calendar (Google connected in Genos).

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
