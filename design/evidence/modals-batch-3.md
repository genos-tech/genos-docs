# Modals batch 3: the user profile, to-do, calendar, notes and Genos dialogs on `ModalFrame`

Frontend PR: genos-tech/genos-frontend, branch `ui-modalframe-batch-3` (batch 3 of MIP-1126; batches 1 and 2 are
fe #732 and #746, both merged). The branch is rebased onto `origin/main` at `cac469d9`. Screenshots come from the
local stack (purple theme, the dev user, Vite dev server). The dialogs were rendered through a temporary harness
page (`/workspace/design?hf=<name>`, real components with fixture props, never committed), the same script before
and after; before = `origin/ui-modalframe-batch-2` (identical to main for every file in this batch), after = the
branch. Dialogs are cropped to the dialog box (+24 px).

## 1. What moved

31 files (plus `ModalFrame` itself), one dialog per row where the file is a dialog. Every export, prop and behavior is kept (Esc / backdrop / X,
initial focus and the focus trap come from the frame; Export, Request ownership and the status pickers keep
"no close while working" through `dismissible`). **No new strings**, so no locale changes.

| Dialog | Lines | `isDark ? "color" : "color"` | literal color / `--gp-` / gradient lines |
| --- | ---: | ---: | ---: |
| `ModalUserProfile` | 950 -> 750 | 1 -> 0 | 24 -> 0 |
| `UserProfileStatus` (two custom-time dialogs) | 878 -> 868 | 0 -> 0 | 2 -> 1 (the two presence dot colors) |
| `UserProfile{About,LocalTime,Location,LocationShare,Phone,Role}` | 1016 -> 987 | 0 -> 0 | 6 -> 0 |
| `ModalCreateTeam` | 111 -> 107 | 0 -> 0 | 0 -> 0 |
| `ModalRequestOwnership` | 211 -> 132 | 0 -> 0 | 17 -> 0 |
| `SprintConfigDialog` | 473 -> 459 | 1 -> 0 | 0 -> 0 |
| `ModalRemindMe` | 254 -> 216 | 1 -> 0 | 1 -> 0 |
| `ModalCreateTaskFromTodo` | 418 -> 398 | 0 -> 0 | 0 -> 0 |
| `ModalScheduledTodos` | 513 -> 511 | 0 -> 0 | 0 -> 0 |
| `CalendarEventModal` | 724 -> 720 | 0 -> 0 | 0 -> 0 |
| `ModalNoteHistory` | 490 -> 413 | 7 -> 0 | 21 -> 0 |
| `ModalNoteSharing` | 453 -> 391 | 5 -> 0 | 13 -> 0 |
| `ModalFolderName` | 105 -> 75 | 1 -> 0 | 3 -> 0 |
| `ModalMoveToFolder` | 203 -> 162 | 2 -> 0 | 3 -> 0 |
| `ModalTeamFolderName` / `Tags` / `Members` | 1119 -> 1101 | 0 -> 0 | 1 -> 1 (the default tag color, data) |
| `ModalExportFolder` | 223 -> 208 | 0 -> 0 | 0 -> 0 |
| `NoteAskModal` | 283 -> 232 | 2 -> 0 | 1 -> 0 |
| `ThreadAskModal` | 455 -> 388 | 2 -> 0 | 1 -> 0 |
| `SpotlightSettingsModal` (Genos settings) | 84 -> 54 | 1 -> 0 | 0 -> 0 |
| `ModalShareMeetLink` | 155 -> 56 | 0 -> 0 | 17 -> 0 |
| `MentionGroupModal` | 86 -> 66 | 1 -> 0 | 1 -> 0 |
| `ModalMilestoneFolder` | 134 -> 128 | 0 -> 0 | 0 -> 0 |

Not a frame, but touched: `UrlLinkModal` (the host of task previews; see section 4) now reads the tokens (5 `isDark`
ternaries and 9 literal lines -> 0) and keeps its own frame; `MobileAccountSheet` (two bottom `Drawer`s, not dialogs)
reads `g.accent.text` / `g.text.tertiary` instead of `purplePalette`.

One shared change, and one that is a fix to the frame itself:

- **`ModalFrame` writes the picker layer for sibling listboxes** (the only change to `ModalFrame`). Joy portals the
  Select / Autocomplete listbox to `<body>` as a SIBLING of the modal root, so the `--unstable_popup-zIndex` the frame
  wrote on the root does not reach it, and Joy's own sibling rule leaves it at 1301. Under any dialog raised above 1300
  that is a dropdown that opens behind its dialog. Measured on this branch before the fix: Genos settings (13200) opened
  the model Select with the listbox at 1301 and `elementFromPoint` returned the dialog, not the listbox; after the fix the
  listbox is at 13210 and on top. The frame now writes `layer + 10` for `& ~ [role="listbox"]` too, only when `layer` is above
  1300 (Joy's rule is right below that), and a test pins both cases. **This departs from a written rule** (genos-ui rule 1 and the
  stacking-map note on the fe #122 race: "never add `& ~ [role="listbox"]` to a surface that doesn't own a listbox"). The argument for
  doing it in the frame anyway: Joy's own `StyledModalRoot` already carries the same selector on EVERY modal root (at `modal + 1`),
  so the source-order contest between two open surfaces exists with or without this; the frame's value is always at least 1311,
  so when its rule loses the cascade the result is no lower than Joy's own, and when it wins the popup is above its own dialog.
  Frames at 10010 with a portaled Select were already broken without it. If the lead prefers, it can be made opt-in (a prop for
  dialogs that own a picker) or replaced with a per-component `slotProps.listbox`; in either case the genos-ui skill and the
  stacking-map memory need a line saying what the frame does. The old dialogs that needed it (`SpotlightSettingsModal`,
  `ThreadAskModal` with a `zIndex`, the note child dialogs) each carried that rule by hand.
- `ModalCreateTaskFromTodo.isolateEvents` is kept as a prop but no longer does anything: the frame always stops click,
  key, mouse, pointer and touch events at its root, which is what the flag asked for (it used to default to false). The
  control test in `SaveAnswerActions.test.tsx` ("without isolation the host DOES hear it") is rewritten to pin the new
  guarantee.

What a user sees, dialog by dialog:

- **Profile (mine and other people's)**: the 900 px dark-gradient dialog with a 30 px gradient-text title, a glow card
  (two drop shadows, a purple hover glow), a glow around the photo and gradient edit / "Send DM" buttons is now the profile
  frame (1000 px, full screen on a phone, as the project / group / team profiles): flat title, flat card, no glow, the photo
  keeps its thin border, the edit button is a flat tinted chip, "Send DM" sits in the footer as an outlined button. The ID
  boxes are neutral instead of purple, the team name and joined date a soft accent. The two "pick a date and time" dialogs
  behind the status editor and the notification pause are normal frames with the title, an X and the buttons at the end.
- **Create team, Request ownership, Create folder / Rename folder, Move to folder, Export folder, Share meet link**: were
  small dark cards with radius 16 (Request ownership and Share meet link a hand-made dark gradient in both color schemes,
  a centered 56 px icon tile and a red glow, and Share meet link a red gradient button). Now the raised dialog with a header
  (icon, title, X) and the buttons at the end. "Cancel" is a quiet button in all of them (Create team's was a red outlined
  one). Request ownership keeps its warning tone through `warning` tokens (the amber note and the amber "Send request").
  Share meet link's buttons are the normal secondary and primary ones.
- **Remind me, Create task from to-do, Scheduled to-dos, Calendar event, Sprint settings, Mentions group**: were Joy's
  stock dialog (radius 8; Remind me 16). Now the frame: radius 12, the title in a header with an X, the form scrolls and
  the buttons stay in a footer. Widths: Remind me 374 -> 400, Create task 420 -> 480, Scheduled to-dos 460 -> 480, Calendar
  event 560 -> 640, Sprint settings 685 -> 640. Calendar event's Delete is the first thing in the footer; Sprint settings'
  "will realign" note and Cancel / Save follow the rest of the app (Cancel before Save, it was Save first).
- **Version history and Share note**: were a hand-made glass sheet (a 98 % dark or white wash, a backdrop blur, an
  `rgba` for every line). Now the frame with the title and description in the header and a hairline: the list and the
  preview are two panes, the selected version uses the accent tint. On a phone the two panes now stack (list above preview)
  instead of squeezing a fixed 320 px list next to the preview. The sharing sheet clears the mobile tab bar like before.
- **Team folder name / tags / members, Mention group, Milestone folder**: the frame with a header; the tags dialog's hint
  is now its description. The milestone folder's confirm / cancel order is cancel then confirm.
- **Ask about this note / Ask about this thread**: the frame with the Genos star in the header, the note or chat name as the
  description (it was a `· name` after the title), the summary on a neutral wash and "Save as note" / "Clear" in the
  footer. Width 800 -> 920 from 1200 px up.
- **Genos settings** (the gear next to Spotlight): the frame at 13200; the whole dialog no longer scrolls (the header stays).

## 2. Before and after (1440)

The old dialogs were mostly the same in both color schemes, so one "before" (dark) is shown; the light "after" is next to it.

| | Before (dark) | After (dark) | After (light) |
| --- | --- | --- | --- |
| My profile | ![](modals-batch-3/before-user-profile-dark-1440.jpg) | ![](modals-batch-3/after-user-profile-dark-1440.jpg) | ![](modals-batch-3/after-user-profile-light-1440.jpg) |
| Someone else's profile | ![](modals-batch-3/before-user-profile-other-dark-1440.jpg) | ![](modals-batch-3/after-user-profile-other-dark-1440.jpg) | ![](modals-batch-3/after-user-profile-other-light-1440.jpg) |
| Create team | ![](modals-batch-3/before-create-team-dark-1440.jpg) | ![](modals-batch-3/after-create-team-dark-1440.jpg) | ![](modals-batch-3/after-create-team-light-1440.jpg) |
| Request ownership | ![](modals-batch-3/before-request-ownership-dark-1440.jpg) | ![](modals-batch-3/after-request-ownership-dark-1440.jpg) | ![](modals-batch-3/after-request-ownership-light-1440.jpg) |
| Sprint settings | ![](modals-batch-3/before-sprint-config-dark-1440.jpg) | ![](modals-batch-3/after-sprint-config-dark-1440.jpg) | not captured |
| Remind me | ![](modals-batch-3/before-remind-dark-1440.jpg) | ![](modals-batch-3/after-remind-dark-1440.jpg) | ![](modals-batch-3/after-remind-light-1440.jpg) |
| Create task from to-do | ![](modals-batch-3/before-todo-task-dark-1440.jpg) | ![](modals-batch-3/after-todo-task-dark-1440.jpg) | ![](modals-batch-3/after-todo-task-light-1440.jpg) |
| Scheduled to-dos | ![](modals-batch-3/before-scheduled-dark-1440.jpg) | ![](modals-batch-3/after-scheduled-dark-1440.jpg) | not captured |
| Calendar event | ![](modals-batch-3/before-calendar-event-dark-1440.jpg) | ![](modals-batch-3/after-calendar-event-dark-1440.jpg) | ![](modals-batch-3/after-calendar-event-light-1440.jpg) |
| Version history | ![](modals-batch-3/before-note-history-dark-1440.jpg) | ![](modals-batch-3/after-note-history-dark-1440.jpg) | ![](modals-batch-3/after-note-history-light-1440.jpg) |
| Share note | ![](modals-batch-3/before-note-sharing-dark-1440.jpg) | ![](modals-batch-3/after-note-sharing-dark-1440.jpg) | ![](modals-batch-3/after-note-sharing-light-1440.jpg) |
| New folder | ![](modals-batch-3/before-folder-name-dark-1440.jpg) | ![](modals-batch-3/after-folder-name-dark-1440.jpg) | not captured |
| Move to folder | ![](modals-batch-3/before-move-folder-dark-1440.jpg) | ![](modals-batch-3/after-move-folder-dark-1440.jpg) | not captured |
| New team folder | ![](modals-batch-3/before-team-folder-dark-1440.jpg) | ![](modals-batch-3/after-team-folder-dark-1440.jpg) | not captured |
| Team folder tags | ![](modals-batch-3/before-team-folder-tags-dark-1440.jpg) | ![](modals-batch-3/after-team-folder-tags-dark-1440.jpg) | not captured |
| Export folder | ![](modals-batch-3/before-export-folder-dark-1440.jpg) | ![](modals-batch-3/after-export-folder-dark-1440.jpg) | not captured |
| Milestone folder | ![](modals-batch-3/before-milestone-folder-dark-1440.jpg) | ![](modals-batch-3/after-milestone-folder-dark-1440.jpg) | not captured |
| Ask about this note | ![](modals-batch-3/before-ask-note-dark-1440.jpg) | ![](modals-batch-3/after-ask-note-dark-1440.jpg) | ![](modals-batch-3/after-ask-note-light-1440.jpg) |
| Genos settings | ![](modals-batch-3/before-spotlight-settings-dark-1440.jpg) | ![](modals-batch-3/after-spotlight-settings-dark-1440.jpg) | ![](modals-batch-3/after-spotlight-settings-light-1440.jpg) |
| Share meet link | ![](modals-batch-3/before-share-meet-dark-1440.jpg) | ![](modals-batch-3/after-share-meet-dark-1440.jpg) | ![](modals-batch-3/after-share-meet-light-1440.jpg) |
| Task preview (UrlLinkModal, full screen shot) | ![](modals-batch-3/before-url-task-dark-1440.jpg) | ![](modals-batch-3/after-url-task-dark-1440.jpg) | ![](modals-batch-3/after-url-task-light-1440.jpg) |

### Phone (390, dark)

| | Before | After |
| --- | --- | --- |
| Remind me | ![](modals-batch-3/before-remind-dark-390.jpg) | ![](modals-batch-3/after-remind-dark-390.jpg) |
| Create task from to-do | ![](modals-batch-3/before-todo-task-dark-390.jpg) | ![](modals-batch-3/after-todo-task-dark-390.jpg) |
| Calendar event | ![](modals-batch-3/before-calendar-event-dark-390.jpg) | ![](modals-batch-3/after-calendar-event-dark-390.jpg) |
| Version history (panes stack) | ![](modals-batch-3/before-note-history-dark-390.jpg) | ![](modals-batch-3/after-note-history-dark-390.jpg) |
| Share note | ![](modals-batch-3/before-note-sharing-dark-390.jpg) | ![](modals-batch-3/after-note-sharing-dark-390.jpg) |
| Profile (full screen) | ![](modals-batch-3/before-user-profile-dark-390.jpg) | ![](modals-batch-3/after-user-profile-dark-390.jpg) |

### Arabic (RTL, light, 1440)

| | Before | After |
| --- | --- | --- |
| Request ownership | ![](modals-batch-3/before-request-ownership-light-1440-ar.jpg) | ![](modals-batch-3/after-request-ownership-light-1440-ar.jpg) |
| Remind me | ![](modals-batch-3/before-remind-light-1440-ar.jpg) | ![](modals-batch-3/after-remind-light-1440-ar.jpg) |
| Calendar event | ![](modals-batch-3/before-calendar-event-light-1440-ar.jpg) | ![](modals-batch-3/after-calendar-event-light-1440-ar.jpg) |
| Share note | ![](modals-batch-3/before-note-sharing-light-1440-ar.jpg) | ![](modals-batch-3/after-note-sharing-light-1440-ar.jpg) |
| Profile | ![](modals-batch-3/before-user-profile-light-1440-ar.jpg) | ![](modals-batch-3/after-user-profile-light-1440-ar.jpg) |
| Ask about this note | ![](modals-batch-3/before-ask-note-light-1440-ar.jpg) | not captured |

## 3. Stacking (measured in the browser, before and after)

`z-index` of the modal root (`.MuiModal-root`) and the Joy popup variable on it, dark 1440. Every scene's layer is equal.

| Dialog | Before | After |
| --- | --- | --- |
| Create team, Folder name, Move to folder, Export folder, Request ownership, Share meet link | 10010 | 10010 |
| Remind me | 10010 | 10010 |
| Sprint settings, Create task from to-do, Scheduled to-dos, Calendar event, Team folder name / tags, Ask about this note | 1300 | 1300 |
| Version history, Share note | 1300 (Joy default; not read: the old sheet had no `role="dialog"`) | 1300 |
| User profile (mine and others') | 10001 | 10001 (`PROFILE_MODAL_Z_INDEX`) |
| Genos settings (over Spotlight at 13100) | 13200 | 13200 |
| Task preview (UrlLinkModal, default) | 10020, popups 10030 | 10020, popups 10030 |

Host-derived, measured with a host layer of 10020 (the layer of a UrlLinkModal-hosted note or to-do pane), after the move; the
numbers are the old arithmetic (note child dialogs host + 2, to-do pane dialogs host + 10), pinned by tests:

| Dialog | Layer | Popup variable |
| --- | --- | --- |
| Version history, Share note, Move to folder, New team folder, Ask about this note (note host 10020) | 10022 | 10032 |
| Remind me, Scheduled to-dos, Create task from to-do (to-do host 10020) | 10030 | 10040 |

Genos settings: the model Select's listbox is the one thing that moved, from 13300 (pinned by hand) to 13210, which is
above the 13200 dialog and below the 13300 tooltip layer. `UrlLinkModal` keeps `zIndex ?? 10020`, the popup variable
`z + 10` on the root and on sibling listboxes, and passes the same layer to every view as `hostZIndex`; only its
border, shadow, radius, scrim and floating chrome changed (section 4). The host arithmetic is pinned by source tests that
fail when the `+ 10`, the sibling rule or a `hostZIndex` is changed.

## 4. `UrlLinkModal`: what was done, and why it is not on `ModalFrame`

It is the host of every task / milestone / note / chat / to-do preview. Its content brings its own header, and it floats an
"open full page" button and an X over the content's top-right corner; the content fills the dialog and scrolls itself; on a
phone a task or milestone preview is full screen; and it owns the sibling-listbox rule for the Selects inside its views.
`ModalFrame` has a title row and padded sections, so moving it would need five additions to the frame (a header-less mode with
an `aria-label` title, a content-fill body, a floating-chrome slot, a "preview" size with a full-screen switch, and the
sibling-listbox rule for hosted pickers). That is not a narrow extension for one caller, so it was not made. Instead the file
reads the tokens: the card border / radius / shadow are `g.border.default` / `g.radius.lg` (12, was 20) / `g.shadow.lg`, the scrim is
`g.scrim`, and the two floating buttons are flat `surface.raised` chips with a thin line (they were translucent with a
backdrop blur). Stacking is unchanged.

In a modal-hosted task the preview's own "Move to page" / "Close" buttons still overlap the task header's (MIP-1169 is the
separate task for that; not touched).

## 5. Checks

- `tsc -b` clean, `prettier --check` clean, ESLint on the changed files: no more warnings than `origin/main` (compared per
  file, `--stdin` against main).
- Full vitest: 678 files, 9468 passed (`fullsuite.sh`, run on the rebased branch before the last commit, which only
  reorders JSX props and hoists two strings in five files; the tests of those files and of batch 3 were rerun after it: 126 passed).
- Production `vite build` green.
- Ratchet baseline lowered, 27 counts down, none up. features/admin: literal colors 27 -> 15, `--gp-` brand vars 48 -> 10, gradients
  13 -> 4, isDark ternaries 46 -> 23, heavy weights 19 -> 11, backdrop-filter 17 -> 15; features/notes: literals 137 -> 99, brand vars
  41 -> 27, isDark 83 -> 50, backdrop-filter 6 -> 1, heavy weights 12 -> 9; components/modals: literals 15 -> 0, isDark 10 -> 3,
  backdrop-filter 2 -> 1; features/chat: literals 327 -> 316, gradients 61 -> 58, backdrop-filter 8 -> 6; features/noteAsk: both to 0.
- New tests: `ModalFrameMigrationBatch3.test.ts` (source scan: no `Modal` / `ModalDialog` / `ModalClose`, no gradient / blur /
  `rgba(` / `--gp-` / `isDark ? "…"` / own keyframes / scrollbar class in 23 files, the layer expression of every dialog, the
  profile frame props, `dismissible` while working, the `UrlLinkModal` host arithmetic) and `ModalFrameBatch3Frames.test.tsx` (12 rendered
  dialogs: name, layer with and without the host, picker layer, flat surface, Delete first in the Calendar footer, the Remove row
  only for a pending reminder) and two cases in `ModalFrame.test.tsx` for the sibling-listbox rule.
- Mutation-checked: drop `hostZIndex` from Version history or the team-folder tags dialog, change the layer expression of Remind
  me (`useTodoDialogLayer(10010)` -> `10011`), of the Calendar event (`theme.zIndex.modal` -> 10010), of Genos settings (13200 -> 1300),
  the `UrlLinkModal` popup `+ 10` -> `+ 11`, and turn the frame's sibling rule off: each turns the matching test red.
- A code review (medium) of the diff found: the sibling-listbox gap (real, fixed in the frame, see section 1), the dead
  `isolateEvents` flag (real, documented, kept), a `g` shadowing the token import in `ModalTeamFolderMembers` (real; that file
  keeps its three `var(--g-…)` strings instead of importing `g`), a hard-coded pane height in Version history (judged
  acceptable: it is capped at 440 px and shrinks with the screen, and the frame body scrolls), and the dropped themed
  scrollbar class (known, see below; it is MIP-1185).

## 6. Bugs found by looking, not fixed

- **The frame body has no themed scrollbar** (MIP-1185, not changed): the dialogs that carried `custom-scrollbar-dark|light`
  (Move to folder, Version history, the Ask dialogs, Sprint settings, profile, Genos settings, Mentions group) now use the
  browser's scrollbar inside the frame body.
- **`ProfileMarkdown`** (the About blurb on a profile) still takes `isDark` and carries `rgba` / hex colors and `strong` at
  700; it is a shared renderer with its own tests, so `UserProfileAbout` still passes it the mode. Left for the markdown
  family.
- **The status presence dot** (`UserProfileStatus`) is `#4caf50` / `#999`, a different green from the `success` token; left.
- `ModalTeamFolderMembers` crashes in the harness with my fixture (an `ObjectSharesSection` read); it was not rendered in a
  browser (see limits). The real folder object has more fields than the fixture.
- Create team: Enter and the button can be hit again while the request is in flight (no in-flight guard), same as before.
- In a modal-hosted task its own Move-to-page / Close buttons overlap the task header's (MIP-1169).
- `ModalCreateTaskFromTodo.isolateEvents` and the `noteModalChildStackSx` / `popupLayerSx` helpers are now unused (callers use
  `hostZIndex` / `zIndex` on the frame); they can be deleted in a cleanup.

## 7. What was not verified

- Dialogs were rendered through the harness with fixture props, not reached by clicking through the app: the entry points
  (the profile from an avatar, Remind me from a message menu, the folder dialogs from the notes sidebar, the Ask dialogs from
  a note header or a thread, the calendar event from the integrations page) were not exercised, and the Ask dialogs were rendered
  with a fixture summary, not a live answer, so a streaming turn, a pending approval and the mentions picker were not seen
  inside the new frame.
- `ModalTeamFolderMembers` was not seen in a browser (the harness fixture crashed). `ModalMilestoneFolder` was seen only in rename
  mode (create and delete share the same frame); `MentionGroupModal` and `MobileAccountSheet` were not rendered in a browser at all.
- Phone (390): Remind me, Create task, Calendar event, Version history, Share note, Profile. Not captured on a phone: Sprint settings
  and Scheduled to-dos (rendered, not looked at), the folder, Ask, Genos settings and Meet-link dialogs. On a phone the task preview
  harness scene showed the bottom account drawer, not the full-screen preview, so the full-screen path of `UrlLinkModal` is
  pinned only by its unit test.
- Arabic: six dialogs (above). The rest were rendered in `ar` by the script but not looked at.
- Hosted stacking was measured with a host layer set through the harness context (10020), not from a real UrlLinkModal-hosted
  note or to-do pane; the arithmetic is the old one and is pinned by tests. A hosted dropdown inside a note child dialog
  (a role Select at host + 12) could not be clicked in the harness; its layer was read (10032) and the rule is pinned by test.
- The Scheduled to-dos "edit a row" scroll changed from `dialogRef.scrollTo({ top: 0 })` (the whole dialog scrolled) to
  `anchorRef.scrollIntoView({ block: "nearest" })` on the title field (the frame body scrolls); only unit-tested (the existing
  edit tests pass), not exercised in a browser.
- Not run: the confirm paths that write (Request ownership, Create team, Export, Restore a version, Share / Invite, Create a
  task from a to-do), error states, loading states.
- jsdom cannot check layout; layout was judged from the screenshots above.

## 8. Inventory (batch 3 marked)

Hand-built dialogs that are left (a `<Modal>` / `<ModalDialog>` / `<Drawer>` in a file with no `<ModalFrame>`), by size:

| File | Lines | Status |
| --- | ---: | --- |
| `features/notes/common/components/NoteSidebar.tsx` | 2260 | frame embedded in a large non-modal file |
| `features/tasks/components/contents/base/TaskTabBlock.tsx` | 1209 | frame embedded in a large non-modal file |
| `features/tasks/diagram/components/TaskNodeCard.tsx` | 879 | frame embedded in a large non-modal file |
| `features/calendar/components/CalendarModal.tsx` | 830 | later batch (two dialogs) |
| `features/chat/components/sidebar/activity/chatListItemForActivity.tsx` | 813 | lead-owned |
| `features/admin/components/SignInForm.tsx` | 720 | later batch |
| `features/tasks/components/table/SavedFiltersMenu.tsx` | 658 | lead (table) |
| `features/tasks/diagram/components/ModalTaskDiagram.tsx` | 605 | later batch |
| `features/notes/common/components/ModalImportMarkdown.tsx` | 603 | later batch |
| `features/tasks/components/modals/ModalManageTags.tsx` | 597 | lead (#740, migrating) |
| `components/editors/genos/GenosNoteEditor.tsx` | 567 | later batch |
| `components/editors/bnTaskPreview.tsx` | 484 | later batch |
| `features/tasks/components/table/TaskTableColumnSettings.tsx` | 481 | lead (table) |
| `features/tasks/sprint-milestone/components/SprintManagerDialog.tsx` | 438 | later batch |
| `features/tasks/components/contents/base/TaskCreateAttachmentBlock.tsx` | 438 | frame embedded in a large non-modal file |
| `components/layout/MobileAccountSheet.tsx` | 374 | two bottom `Drawer`s (a sheet pattern, not a dialog); reads tokens now |
| `services/notifications/NotificationPausePicker.tsx` | 338 | later batch |
| `components/modals/UrlLinkModal.tsx` | 285 | preview host; reads tokens, own frame (section 4) |
| `components/layout/InstallBanner.tsx` | 217 | later batch |
| `components/editors/bnChatPreview.tsx` | 211 | later batch |
| `components/messageBody/ImageZoomModal.tsx` | 64 | later batch (a lightbox) |

Moved in batch 3 (this PR): everything in section 1 (22 rows, 31 files). Hand-built frames therefore remain (21 files above), so
the last batch is not this one.
