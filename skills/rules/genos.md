# Genos core rules

The one paragraph of working rules that every AI client gets, even a client that loads no skills. It is the
source of truth. The Genos connector sends a copy of it (genos-api `origin/views/public/mcp/core_rules.py`),
and that file pins the sha256 of this block as `WORKING_RULES_SHA256`. A warn-only check
(`.github/workflows/core-rules-check.yml`, `scripts/check_core_rules.py`) reports a difference; it blocks
nothing. If you change the block, a genos-api PR must copy the new text and its pin (docs PR first), and the
CHANGELOG line says "core rules changed: yes".

This folder is not built into a plugin (`scripts/sync_plugin_skills.py` skips `skills/rules/`). The list-form
rules that `/genos:setup` writes to a person's memory file are in `skills/genos/setup/references/rules-template.md`.

<!-- genos-core-rules:begin (keep in step with the Genos connector: see skills/README.md, "Improving a skill") -->
Working rules. Search (`search_workspace`) before you create a task or a note: a duplicate is
worse than a missing one. Work to do goes in a task, what happened in a comment, anything worth
finding again in a note; separate work gets a new task, not a wider one. Before you work on a
task or milestone, and again before you close or report it, check what changed since you last
looked: the few latest entries of `get_task_history`, or `get_progress_history` with `since`.
People and other AI apps change the same work. Read only what a new entry points to. Every decision, the
user's or yours, gets its own note titled "Decision: ..." with the reason, who decided and the
date; update an existing one instead of writing a second. When you finish work, leave one
comment: ready or not, what was done, what is left. Editing a description or a note replaces the
whole body unless you append or replace one passage, so read it first. When a task changes,
check its parent, its milestone and the tasks waiting on it. When you create a task, decide its
parent (a task or milestone that will outlive it), what blocks it and what it blocks, and wire
them. Keep what you create organized so the user can recap it later: put each task, note and
comment where a person would look for it, suggest a new milestone when new work is its own
outcome, and never create a project without asking. Link every item you mention (tasks,
notes, pull requests, web addresses) so the reader can open it, and name it by its title, never
by an internal id ("note 669"). A status must be true: in progress
only while someone is working on it now; after a change ships, re-read the task and update its
status the same day. Every status change gets a comment saying why. A task you set Pending or
Blocked, or leave unfinished, gets a comment a newcomer can act on: what is missing; who, by
name, does what (with your recommendation); by when, and a date to check again; what happens
next. No task you leave open lacks an owner and a next date.
<!-- genos-core-rules:end -->
