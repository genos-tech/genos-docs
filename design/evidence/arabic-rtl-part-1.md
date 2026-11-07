# Arabic / RTL pass, part 1

Frontend PR: https://github.com/genos-tech/genos-frontend/pull/739. Branch `arabic-rtl-strings-part-1`.

## What changed

See the PR body. In short: 45 `tasks.*` keys that five locales lacked were filled (English was showing silently), 26 new keys replace literals in the task dashboard, layout, table empty states and board filter, `ResolvedUserName` and the other name renderers became a bidi island that truncates at its own end in RTL, and "(you)" is translated.

## Checked in a real browser

Chromium 1440 and 390, `ar`, light, local API, user "(DY) Ken Kamiya". Before = `origin/main`, after = this branch. Files in `arabic-rtl-part-1/`.

| What | Before | After |
| --- | --- | --- |
| Task dashboard | `dashboard-before.jpg`: English tabs, buttons, "CURRENT PROJECT" | `dashboard-after.jpg`: all Arabic |
| Table assignee | `table-before.jpg`: `...n Kamiya (DY)` and "Add tags +" | `table-after.jpg`: `(DY) Ken Kami...`, "إضافة علامات +" |
| Member list in new-project modal | `new-project-names-before.jpg`: name left, email right (the `dir="auto"` first attempt) | `new-project-names-after.jpg`: name and email on the same edge |
| Board cards | | `board-after.jpg`: `(DY) Ken Kam...` on task cards, `(DY) Ken Kamiya` on milestone cards |
| Chat and task preview | | `chat-and-task-preview-after.jpg` |

RTL pass of the components added in this milestone (nothing wrong found unless listed under bugs):

- `ConfirmDialog` / `ModalFrame`: `confirm-dialog-rtl.jpg` (delete project). Title and icon on the right, destructive confirm on the left of Cancel (the mirror of LTR), bullet list right-aligned.
- `EmptyState`: `note-and-inbox-rtl.jpg`, centered, button label Arabic.
- Toast host: the offline toast is visible at the bottom center in the table shots, text right-aligned, icon on the right.
- `FilterChipButton`: mirrored in the table/board filter bar ("الكل Sprint"; the English field name is in `TaskFilterMenu`, excluded).
- Avatars (`UserAvatar`/`BaseAvatar`) sit on the start edge in rows, chat bubbles and the member list.
- Bubble: the chat bubble header `(DY) Ken Kamiya` keeps its order; timestamps and the Edited label sit on the end side.
- 390 px: `phone-390-rtl.jpg` (task list, home, chat list, notes). The chat-list truncation seen there (`...DY) Ken Kamiya, Genos`) was fixed after that shot; the 1440 after-shot shows it fixed.

## Bugs found by looking

- `...n Kamiya (DY)` in the table assignee cell (fixed, shared `ResolvedUserName`).
- A plain `<bdi>` is not enough: inside a truncating RTL parent it still clips the start. `dir="auto"` on the block fixed that but flipped the name's alignment. The `.g-bidi-island` rule fixes both.
- Not fixed (listed in the PR): task-preview assignee / reporter input clips the start; inbox server-written English bodies have the period at the line start; row-expand chevron points right in RTL (`DraggableTaskRow`, excluded).

## Known limits

Dark mode and the other five locales were not screenshot; the note TabStrip with open tabs was not seen (empty state only); LTR was not pixel-diffed (the new CSS is `[dir="rtl"]`-scoped).
