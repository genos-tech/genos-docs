# Genos skills

Skills for AI assistants (Claude, and other clients that read the same `SKILL.md` format)
that work in a Genos workspace through its connector. They teach **judgment**: when to
create a task, when to write a note, what a good comment says, when to ask first. Tool
syntax comes from the tool descriptions the connector already publishes.

These skills are written for **any Genos user**. They must stay general: no names, no
project or ticket ids of a particular workspace, no internal system details, no assumptions
about a company's process. Use `PRJ-123`-style placeholders in examples.

## Skills

| Skill | What it covers | Status |
| --- | --- | --- |
| [`genos-workflow`](genos-workflow/SKILL.md) | Day-to-day work: orient, plan, do, record, hand off. What goes in a task, a comment or a note; when to create a task; statuses; when to ask the user first. | v0.1, first draft |

Planned (not written yet):

- `genos-setup`: first-time setup (account and team come from the user; then the connector,
  projects, group chats, tags), and what the assistant may and may not set up on its own.
- A planning skill: breaking a goal into a milestone and tasks with an order of work.
- A weekly/daily review skill: the briefing, what changed, what to do next, wrap-up.

## Using a skill

- **Claude Code:** copy the skill folder (for example `genos-workflow/`) into a
  `.claude/skills/` folder of your project, or into `~/.claude/skills/` for all projects.
- **Claude (web/desktop):** zip the skill folder (the folder itself at the top of the zip,
  containing `SKILL.md`) and add it under Settings, Skills.
- Connect the Genos connector first; the skill only helps when the tools are there.

## Improving a skill

The skills are meant to be refined by using them in real work.

1. Use the skill for real tasks for a while. Note every time the assistant did the wrong
   thing, asked too much, asked too little, or left a record that was no use.
2. Fix the **instruction**, not the one instance: add the missing rule, or the reason that
   makes it generalize, to `SKILL.md`. If the rule needs an example or a template, put it in
   `references/` and point to it from `SKILL.md`.
3. Keep `SKILL.md` short. Move detail into `references/`. If a sentence does not change what
   the assistant does, delete it.
4. Keep it general (see above). A rule that came from one team's habit belongs in that
   team's own instructions, not here, unless it helps everyone.
5. Add a line to [`CHANGELOG.md`](CHANGELOG.md): what changed and what real situation caused it.

A change is good when, on the same situation, the assistant's behaviour gets better and
does not get worse on the others. When a skill grows a rule you cannot test with a real or
sample task, write the sample task down next to it in `references/`.
