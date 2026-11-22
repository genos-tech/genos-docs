# Genos skills

Skills for AI assistants (Claude, and other clients that read the same `SKILL.md` format)
that work in a Genos workspace through its connector. They teach **judgment**: when to
create a task, when to write a note, what a good comment says, when to ask first. Tool
syntax comes from the tool descriptions the connector already publishes.

These skills are written for **any Genos user**. They must stay general: no names, no
project or ticket ids of a particular workspace, no internal system details, no assumptions
about one company's process. Use `PRJ-123`-style placeholders in examples.

## How the skills fit together

Two layers:

1. **The base skill, for everyone:** [`genos-workflow`](genos-workflow/SKILL.md). The working
   loop, what goes where, statuses, when to ask. Every user installs it.
2. **Role skills, one per kind of work:** they **add to** the base skill and never repeat it.
   A role skill covers what is specific to a job: its vocabulary, its usual artifacts, the
   Genos features that job leans on, and the questions the assistant must ask first.

A role skill starts by saying "read `genos-workflow` first" and links to it. If a rule is
useful to everyone, it belongs in the base skill, not in a role skill.

### Naming

- The base skill is `genos-workflow`.
- A role skill is `genos-<group>`, where `<group>` is a **general name for a kind of team or
  work**, not one job title (`genos-product-team`, not `genos-backend-engineer`). People
  with different titles who work together share a skill; one person can use several.
- Keep the description specific enough that the assistant loads it only when the work
  matches (words a user of that job would say), and says "use together with genos-workflow".

### Adding a role skill

1. Interview or observe real users of that job: what they track in Genos, what they get wrong,
   what they ask the assistant to do each week.
2. Write `genos-<group>/SKILL.md` (short; judgment, not syntax) and put detail in
   `references/` (templates, one page per Genos feature the job leans on).
3. Grep it for names, ids and internal details. Keep examples generic.
4. Add a row below and a line to [`CHANGELOG.md`](CHANGELOG.md).

## v2 layout (runbooks users call; being filled in, see MIP-2029)

The old skills above stay until MIP-2035 retires them. New skills are runbooks, one job each, in packs:

| Folder | Plugin | For |
| --- | --- | --- |
| `skills/genos/<skill>/SKILL.md` | `genos` (`plugins/genos-claude-plugin/`) | Everyone: setup and the general pack |
| `skills/genos-engineering/<skill>/SKILL.md` | `genos-engineering` | Software engineers |
| `skills/genos-product/<skill>/SKILL.md` | `genos-product` | Product managers |
| `skills/_shared/*.md` | copied into every v2 skill's `references/` | Templates: completion comment, decision record, findings note, task body |
| `skills/rules/` | not built by the sync script | The rules template (MIP-2050) |

Rules the script enforces (`python3 scripts/sync_plugin_skills.py --validate`, run by CI and by the publish job):

- Frontmatter holds only `name` and `description` (claude.ai refuses any other key). `name` equals the folder
  name; names are unique across packs. The description is under 1536 characters.
- The body is up to 50 lines (`setup`: 80) and has a `## Never` section. Put detail in the skill's own `references/`.
- A skill's own `references/` file may not have the name of a `_shared` file.

Build: `python3 scripts/sync_plugin_skills.py` (copies skills and `_shared` into each plugin's generated `skills/`).
Standalone zip for hand copies, every skill named `genos-<name>`: `python3 scripts/sync_plugin_skills.py --standalone out.zip`.
A plugin with no skills yet is not published; the marketplace lists each published plugin.

### v2 skills written so far (plugin `genos`)

| Skill | Does | Writes |
| --- | --- | --- |
| `/genos:setup` | Connect check, plan check, plugin, the rules text written to the memory file the person picks, first catch-up | A rules file, after a yes |
| `/genos:catchup` | Today on one screen and three next steps | Nothing |
| `/genos:wrapup` | What you did, true statuses, comments, tomorrow's first step | Status fixes, comments, to-dos, after a yes |
| `/genos:weekly-review` | Done, slipped, stuck, next week's top five | A personal note, after a yes |
| `/genos:plan-project` | A goal becomes a milestone with tasks and blockers | A milestone, tasks, a note, after a yes |
| `/genos:record-decision` | A "Decision: ..." note linked from the task | A note and a comment |
| `/genos:meeting-notes` | Minutes, one task per action, decision notes | A note, tasks, comments, after a yes |
| `/genos:triage` | Each inbox item and mention gets an outcome | Replies, tasks, to-dos you pick |
| `/genos:tidy-board` | Stale or untrue statuses, loose tasks, missing links | One batched fix, after a yes |
| `/genos:handoff` | Hand-off note, completion comment, true status | A note, a comment, a status, after a yes |

### v2 skills written so far (plugin `genos-engineering`, software engineers)

| Skill | Does | Writes |
| --- | --- | --- |
| `/genos-engineering:start-task` | Read the task and its blockers, check the branch link and the main branch, set in progress with a reason, plan comment | A status, a comment, maybe a note |
| `/genos-engineering:file-bug` | Duplicate search, repro / expected / actual, parent that outlives it, blockers wired | One task, after a yes |
| `/genos-engineering:open-pr` | Link the pull request to its task, comment what it does and how it was checked; task id only on the last pull request | A link, a comment |
| `/genos-engineering:ready-to-merge` | The "Ready to merge" comment: every pull request, order, checks, merge now yes or no | A comment, a status, drafts made ready after a yes |
| `/genos-engineering:close-out` | Merged-but-open tasks checked, true statuses with reasons, parents and waiting tasks | Statuses and comments, after a yes |

### v2 skills written so far (plugin `genos-product`, product managers)

| Skill | Does | Writes |
| --- | --- | --- |
| `/genos-product:status-report` | Report from the data: decisions needed, what changed, risks | A note, after a yes |
| `/genos-product:write-spec` | Goal, why, acceptance criteria a stranger can check, out of scope, open questions | A spec note, the task body, a comment, after a yes |
| `/genos-product:release-notes` | Notes from what really closed and merged in a milestone | A note, after a yes |
| `/genos-product:reprioritize` | A proposal with a reason per task, checked against blockers and workload | Priorities in one call, after a yes |

The pull request steps use `get_pr` and `list_pr_reviews` (the `github` address, or the full address) and `gh` for checks; a
skill without them says so and uses `gh`, or reports the state as unknown. Wave 2 adds `review-pr` to the engineer pack.

The rules text `setup` writes is `skills/genos/setup/references/rules-template.md` (a hand-kept copy until MIP-2050
moves the source to `skills/rules/`). A skill whose tool is not on the core address says so and skips that step; the
core address gets the 12 missing tools in MIP-2049.

## Skills

| Skill | Layer | For | Status |
| --- | --- | --- | --- |
| [`genos-workflow`](genos-workflow/SKILL.md) | base | Everyone: orient, plan, do, record, hand off; what goes in a task, comment or note; decisions and findings as notes; statuses and keeping parents and dependents in step; when to ask first | v0.8 |
| [`genos-product-team`](genos-product-team/SKILL.md) | role | Software engineers, product managers, designers, QA, data scientists: tasks and GitHub branches/PRs, bugs, sprints and milestones, releases, experiments | v0.6 |
| [`genos-setup`](genos-setup/SKILL.md) | setup (layered on `genos-workflow`) | Anyone setting Genos up for the first time, after creating their account and team: check the connection, ask what the work is, first project, milestone and tasks, first records and the decision-note habit, hand back | v0.2 |

Ideas for more role skills, in no order, **not written yet** (each needs the interview step
above before it is written):

| Possible skill | For |
| --- | --- |
| `genos-marketing-team` | Marketing, content, communications: campaigns, content calendars, launches, publishing checklists, approvals |
| `genos-research-team` | Scientists and researchers: literature, experiments, protocols, results, reproducibility |
| `genos-sales-team` | Sales, customer success, account teams: accounts, deals, follow-ups, customer requests |
| `genos-operations-team` | Operations, support, finance, HR: recurring processes, checklists, requests, handovers |
| `genos-student` | Students and learners: courses, assignments, study plans, project work |
| `genos-founder` | Founders and small teams doing several jobs: weekly planning, priorities, investor and customer updates |

Other setup-type skills (also not written): a daily and weekly review.

## Using a skill

- **Claude Code:** copy the skill folder (for example `genos-workflow/`) into a
  `.claude/skills/` folder of your project, or into `~/.claude/skills/` for all projects.
  Install `genos-workflow` plus the role skills that match your work.
- **Claude plugin (easiest):** the three `genos-*` skills ship in the public plugin
  [genos-tech/genos-claude-plugin](https://github.com/genos-tech/genos-claude-plugin): in Claude Code run
  `/plugin marketplace add genos-tech/genos-claude-plugin` then `/plugin install genos@genos`; for claude.ai or
  Desktop, upload the release zip under Customize, Plugins. Those copies are generated from this folder.
- **Claude (web/desktop), by hand:** zip the skill folder (the folder itself at the top of the zip,
  containing `SKILL.md`) and add it under Settings, Skills.
- Connect the Genos connector first; the skill only helps when the tools are there.
- To make the core rules apply in every session, paste the block in
  [`CLAUDE_MD_SETUP.md`](CLAUDE_MD_SETUP.md) into your standing instructions, and check it with
  the three steps there.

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
   When the line is under a new version heading, change that skill's version in the **Skills**
   table above to the same version in the same PR (the `SKILL.md` files carry no version of
   their own, so the CHANGELOG and this table are the only places it is written).
6. If you touched the marked core-rules block in `skills/rules/genos.md` (between `genos-core-rules:begin` and
   `genos-core-rules:end`), say "core rules changed: yes" in the CHANGELOG line. The Genos connector sends a
   copy of that paragraph to every AI client, including those that load no skills, so a genos-api PR must
   copy the new text and its pin (`WORKING_RULES_SHA256` in `origin/views/public/mcp/core_rules.py`). A
   warn-only check (`.github/workflows/core-rules-check.yml`) reports a difference; it blocks nothing.
   Any other change to a skill needs no genos-api change.
7. Then run `python3 scripts/sync_plugin_skills.py` to copy the change into the Claude plugin
   (`plugins/genos-claude-plugin/skills/`), and commit both. Merging it also publishes the plugin to the public
   repo `genos-tech/genos-claude-plugin` (`.github/workflows/publish-plugin.yml`). Users only get the change when the
   plugin `version` in `plugins/genos-claude-plugin/.claude-plugin/plugin.json` also changes, so bump it in the same PR. A warn-only check
   (`.github/workflows/plugin-skills-check.yml`) reports a copy that is out of step. Never edit the
   plugin's copy by hand.

A change is good when, on the same situation, the assistant's behaviour gets better and
does not get worse on the others. When a skill grows a rule you cannot test with a real or
sample task, write the sample task down next to it in `references/`.
