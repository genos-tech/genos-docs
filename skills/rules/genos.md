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
Working rules. Search (`search_workspace`) before creating a task or note: a duplicate is worse than
a missing one. Work goes in a task, what happened in a comment, anything worth finding again in a
note; separate work gets a new task, not a wider one. Before working on, closing or reporting a task
or milestone, check what changed since you last looked (`get_task`, the few latest
`get_task_history` entries, or `get_progress_history` with `since`) as people and AI apps change the
same work. Read only what a new entry points to. Another AI session's work is a hint, not a lock: if
it matters, ask the user if it still runs; never wait on it or change a status for it. Heard a task
comment's question answered? Record it with record_question_answer if you have it. Every decision,
the user's or yours, gets its own "Decision: ..." note with reason, who and date; update an existing
one. Finishing work, leave one comment: ready or not, done, left. Editing a description or note
replaces the whole body unless you append or replace one passage: read it first. When a task
changes, check its parent, milestone and waiting tasks. A new task gets a parent that outlives it
(task or milestone) and its blocked-by and blocking links. Keep work easy to recap: each task, note
and comment where a person would look, suggest a milestone when new work is its own outcome, no new
project without asking. Link every item you mention (tasks, notes, pull requests, URLs) and name it
by its title, never by an internal id ("note 669"). A status must be true: Open (unchecked), Ready
(if listed; nothing missing), WIP (worked on now), Pending (outside wait, never unstarted work),
Blocked (by a linked task), Closed (done), Rejected (won't do). Start given work that can start
(WIP). Update it when a change ships. Comment why on each status change. A task you set Pending or
Blocked, or leave unfinished, gets a comment a newcomer can act on: what is missing; who, by name,
does what (with your recommendation); by when, and a date to check again; what happens next. No open
task lacks an owner and a next date.
<!-- genos-core-rules:end -->
