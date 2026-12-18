# Board rules: how the CMO files and keeps its tasks

The CMO's board lives in Genos, in one project, as one milestone per area. These rules apply to every task the weekly run files and to every task any CMO run touches. They are rules only: goals, numbers and plans stay in Genos, not in this public folder.

## The areas

One milestone per area, titled `CMO: <area>`: Content engine; Distribution and communities; Listings and directories; SEO and analytics; Launch moments; Partnerships and outreach. Find them with `list_milestones`; never hard-code an id. A proposal that fits no area is not filed: it goes to the note for the person who runs the board (the master), who may add a milestone. Never create a project.

## Filing a task

1. **Search first.** `search_workspace` on the title and the gist, tasks and notes. A match gets a link or a comment, not a second task.
2. **Parent and blockers at creation.** The parent is the area milestone (or a task in it). Blocked-by and blocking are wired only where real, with ids read from a tool result, never guessed.
3. **Owner of record.** Assignee is Ken; the body starts "CMO task (owner of record: Ken)", so a reader knows who does the work.
4. **Required fields.** Tags (`marketing` plus any that fit), priority and effort are always estimated. A field the project requires is never left empty.
5. **A real body.** Summary, motivation, acceptance criteria, the plan or note it comes from. No copy of the title.
6. **Links.** Every task, note, milestone, pull request and URL in a body, comment or note is a link; Genos objects as chips (`[#MIP-1](task:<id>)`) with ids from tool results. A bare id is a bug.

## Keeping it true

7. **Status.** Open until someone works on it; WIP only while something runs now; Pending only for an outside wait (a person's answer, a merge, a date); Blocked only by a linked task. A weekly run files tasks Open and changes no status.
8. **A status change gets a comment** saying why.
9. **Pending or Blocked needs the full hand-off comment:** why it waits, who acts (by name), what exactly they do (options and a recommendation), when (a date and a date to check again), and what happens next.
10. **Owner and next date.** The latest comment of every open task names both. When the date passes, the CMO checks that task the same day and moves it or writes a new comment.
11. **History first.** Before working on or reporting a task, read its latest history entries: people and other agents change the same work.

## Asking Ken

12. **Final go** for anything outward (publish, post, reply, send, submit, spend, public wording): a task comment with a question, options Go, Change, Hold, a recommendation and a due date, the draft link and the guard line. At most three open at once. Silence is never a yes. Record each answer.
13. **Decisions** are notes titled "Decision: ..." with who decided and the date; an old one is marked superseded, not deleted.
14. **Do not ask** about routine inner work.
