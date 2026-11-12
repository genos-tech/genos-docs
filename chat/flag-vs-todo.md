# Flag for later, or Add to To-Do?

Status: **the rule, as decided** (Ken, 2026-11-12, MIP-1433). Two actions on a message look alike and are
for different things. Keep the line between them clear everywhere they are named.

|                  | Flag for later                                                                       | Add to To-Do                                              |
| ---------------- | ------------------------------------------------------------------------------------ | --------------------------------------------------------- |
| It is for        | a message you want to **read again**, to remember what it says                       | a message that **needs you to act**                       |
| After you use it | you re-read it, then Mark done (or Remove flag)                                      | you do the thing, then tick the to-do                     |
| Where it lives   | the **Flagged** list in the chat sidebar                                             | the **To-Do** pane                                        |
| Glyph            | the flag (`FlagRounded`)                                                             | the To-Do list's own checklist (`ChecklistRounded`)       |
| A time on it     | **Remind me** (a flag with a time, see [message-reminders.md](message-reminders.md)) | a to-do reminder ([todo-reminders.md](todo-reminders.md)) |

Nobody is made to use them "properly": a flag can end up as a to-do and the other way round. The point is
that the product states the difference in the same words wherever it names the two.

## Wording rules

- **"Later" belongs to the flag only.** "Flag for later" says the message is kept to come back to. "Add to
  To-Do" has no "later" in it, and neither does its definition.
- **The To-Do glyph is the To-Do list's own** (the checklist the rail uses). It is not a flag, not a bell
  and not the check-circle that Mark done uses on a flag.
- **In a menu they are two groups**: Flag for later and Remind me together, a rule, then Add to To-Do.
- **In Settings → Message actions each has a one-line definition** under its name. The English:
  "A message to read again later, to remember what it says." / "A message that needs you to do something."
  All 7 locales have both (`settings.messageActions.flagHint`, `addToTodoHint`), and a test pins that they
  are present and differ.
- A new action that touches either list (a task comment's flag or to-do, MIP-1434) reuses these labels,
  glyphs and definitions, not new ones.

## Where the items are

`BubbleMoreMenu` (a message) and `BubbleThreadMoreMenu` (a thread reply) in `genos-frontend`. Both can be
pinned to the hover toolbar (`PINNABLE_BUBBLE_ACTIONS`, ids `flag`, `remindMe`, `addToTodo`). The menu shows
Add to To-Do whether or not the double-click setting is on: that setting exists because a double-click can
be an accident, and a menu click cannot.
