# genos-engineering plugin

Genos skills for software engineers (v2 runbooks). The skills are **generated** from
`skills/genos-engineering/<skill>/SKILL.md` plus `skills/_shared/*.md` by
`python3 scripts/sync_plugin_skills.py`; never edit `skills/` in this folder by hand.

The plugin is published to the public repo only once it has at least one skill
(`.github/workflows/publish-plugin.yml`). Bump `version` in `.claude-plugin/plugin.json` when the
content changes. Install it next to the `genos` plugin, which carries the connector.
