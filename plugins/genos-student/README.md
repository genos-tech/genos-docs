# genos-student plugin

Genos skills for students (runbooks): `/genos-student:assignment-plan`, `study-week` and `exam-prep`. The skills are
**generated** from `skills/genos-student/<skill>/SKILL.md` plus `skills/_shared/*.md` by
`python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

Install it next to the `genos` plugin, which carries the connector, then run `/genos:setup` once:

```
/plugin marketplace add genos-tech/genos-claude-plugin
/plugin install genos-student --marketplace genos-tech/genos-claude-plugin
```

Those two work in a terminal. In VS Code, type `/plugins`, add `genos-tech/genos-claude-plugin` under
Marketplaces, then install genos-student under Plugins.

(After `marketplace add`, `/plugin install genos-student@genos` does the same.)

If you have no project in Genos yet, `assignment-plan` and `exam-prep` make dated to-dos instead of tasks; they never
create a project. The skills plan your time; they do not write your assignment.

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes.
