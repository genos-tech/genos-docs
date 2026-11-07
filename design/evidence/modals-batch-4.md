# Modals batch 4 (the last): the remaining dialogs on `ModalFrame`

Frontend PR: genos-tech/genos-frontend, branch `ui-modalframe-batch-4` (batch 4 of MIP-1126). **It is stacked on batch 3
(fe #755, `ui-modalframe-batch-3`), which is not merged yet**: the first commits of the PR are batch 3's and the six on top are this
batch's; rebase onto `main` when #755 merges. Batches 1 and 2 are fe #732 and #746 (merged). Screenshots come from the local stack
(purple theme, the dev user, Vite dev server). Real flows where the dialog can be reached (calendar via the global shortcut, the task graph
from a task, Manage sprints from the task home, the sign-in page), and a temporary harness page (`/workspace/design?hf=<name>`, real
components with fixture props, never committed) for the rest; the same script before and after. Before = `origin/ui-modalframe-batch-3`,
after = this branch. 1440 shots are scaled to 1000 px wide, phone shots to 500.

## 1. What moved

Every export, prop and behavior is kept (Esc / backdrop / X, initial focus and the focus trap come from the frame). **One new string**
(`common.editor.imagePreviewTitle`, in all 7 locales: the lightbox title; the old `imagePreviewAlt` is "preview").

| Dialog | Where it lived | Lines | `isDark ? "color"` | literal / gradient lines |
| --- | --- | ---: | ---: | ---: |
| Image lightbox (`ImageZoomModal`, now the ONE copy) | was inlined 5 times: `bnChatPreview`, `bnTaskPreview`, `GenosNoteEditor`, `TaskTabBlock`, `TaskCreateAttachmentBlock` (+ the original) | 64 -> 101 (about -215 across the hosts) | 0 -> 0 | 0 -> 0 |
| `ModalImportMarkdown` | notes | 603 -> 594 | 0 -> 0 | 0 -> 0 |
| `CalendarModal` (the calendar and its "+N more" day popover) | calendar | 830 -> 803 | 1 -> 0 | 0 -> 0 |
| `NotificationPausePicker` (custom pause time) | services | 338 -> 340 | 0 -> 0 | 0 -> 0 |
| `SignInForm` (forgot-password dialog only) | admin | 720 -> 665 | 0 -> 0 | 5 -> 4 (the page's own card keeps its look) |
| `ModalTaskDiagram` (the task graph) | tasks | 605 -> 483 | 1 -> 0 | 3 -> 0 |
| `SprintManagerDialog` | tasks | 438 -> 415 | 1 -> 0 | 2 -> 2 (the milestone status fallback color) |
| `InstallBanner` (the iOS how-to dialog; the banner reads tokens, no gradient overlay) | layout | 217 -> 201 | 0 -> 0 | 1 -> 0 |
| `NoteSidebar` (the "can't delete a team folder" dialog) | notes | 2260 -> 2256 | n/a (host) | n/a |

`MobileAccountSheet` is two bottom `Drawer`s, not a dialog, and already reads the tokens (batch 3); left as is.
`UrlLinkModal` stays on its own frame (decided; batch 3, section 4).

Shared changes to `ModalFrame` (additive, no existing caller changes): three sizes and one flag.

- `size="fit"`: as wide as its content, up to the screen (the lightbox).
- `size="app"`: the 1340 px page-sized tool, built to be used with `fullScreenOnMobile` (the calendar).
- `size="canvas"`: 94vw x 90vh, a fixed-height dialog (the task graph).
- `fillBody`: the body does not scroll, it is a flex column that hands its children the room (a canvas, a grid with its own scroller).

What a user sees, dialog by dialog:

- **Image zoom** (a chat bubble, a note, a task body, the task tabs, the attachment strip): was a bare dark box with the picture and a
  translucent download button floating on its corner. Now a framed dialog with the title "Image preview", a download button and an X in the
  header, and the picture below, as wide as the picture (up to the screen). Download names are unchanged per surface.
- **Calendar**: the title row is now the frame header ("Calendar", X); the prev / month / next / Today / view buttons are the first row of the
  body. Radius 12 instead of 8, one more row of chrome (23 px). On a phone it is still full screen.
- **Task graph**: the dark card with a purple accent strip, a 16 px radius and a hand-made header is now the frame header: icon, title, root
  task as the description, then the schedule facts (health chip, sprint / span / overdue / blocked pill with progress, the hide-closed toggle)
  and the X. The accent strip is gone. On a phone the facts drop to a row of their own under the header (they would squeeze the title).
- **Manage sprints**: 640 px content-wide card became the wide frame (806 px), a hairline under the title; the list scrolls, the header stays.
- **Import Markdown**: the stock Joy dialog (radius 8, buttons inside the body) is the frame at 480 px, buttons in the footer. The folder mode
  keeps its panel's own buttons.
- **Custom pause time**, **install how-to**, **team folder can't be deleted**: the stock Joy dialog, now the frame with a header and an X; the
  how-to's "Done" is at the end of the footer instead of full width.
- **Sign-in, forgot password**: a custom card (16 px radius, gradient title text, bespoke input and button colors, a full-width send button and an
  outlined Close under it) is the frame: title and the sentence in the header, the email field, and Close / Send reset link at the end of the
  footer. The success state shows only Close.

## 2. Before and after (1440, dark)

| | Before | After |
| --- | --- | --- |
| Image lightbox (chat, note, task, attachment zoom) | ![](modals-batch-4/before-h-lightbox-dark-1440.jpg) | ![](modals-batch-4/after-h-lightbox-dark-1440.jpg) |
| Custom pause time | ![](modals-batch-4/before-h-pause-dark-1440.jpg) | ![](modals-batch-4/after-h-pause-dark-1440.jpg) |
| Import Markdown | ![](modals-batch-4/before-h-import-dark-1440.jpg) | ![](modals-batch-4/after-h-import-dark-1440.jpg) |
| Task graph | ![](modals-batch-4/before-diagram-dark-1440.jpg) | ![](modals-batch-4/after-diagram-dark-1440.jpg) |
| Manage sprints | ![](modals-batch-4/before-sprint-manager-dark-1440.jpg) | ![](modals-batch-4/after-sprint-manager-dark-1440.jpg) |
| Calendar | ![](modals-batch-4/before-calendar-dark-1440.jpg) | ![](modals-batch-4/after-calendar-dark-1440.jpg) |
| Sign-in: forgot password | ![](modals-batch-4/before-signin-forgot-dark-1440.jpg) | ![](modals-batch-4/after-signin-forgot-dark-1440.jpg) |

### Light (1440)

| | Before | After |
| --- | --- | --- |
| Image lightbox (chat, note, task, attachment zoom) | ![](modals-batch-4/before-h-lightbox-light-1440.jpg) | ![](modals-batch-4/after-h-lightbox-light-1440.jpg) |
| Custom pause time | ![](modals-batch-4/before-h-pause-light-1440.jpg) | ![](modals-batch-4/after-h-pause-light-1440.jpg) |
| Import Markdown | ![](modals-batch-4/before-h-import-light-1440.jpg) | ![](modals-batch-4/after-h-import-light-1440.jpg) |
| Task graph | ![](modals-batch-4/before-diagram-light-1440.jpg) | ![](modals-batch-4/after-diagram-light-1440.jpg) |
| Manage sprints | ![](modals-batch-4/before-sprint-manager-light-1440.jpg) | ![](modals-batch-4/after-sprint-manager-light-1440.jpg) |
| Calendar | ![](modals-batch-4/before-calendar-light-1440.jpg) | ![](modals-batch-4/after-calendar-light-1440.jpg) |
| Sign-in: forgot password | ![](modals-batch-4/before-signin-forgot-light-1440.jpg) | ![](modals-batch-4/after-signin-forgot-light-1440.jpg) |

### Phone (390, dark)

| | Before | After |
| --- | --- | --- |
| Install how-to (iOS) | ![](modals-batch-4/before-h-install-dark-390.jpg) | ![](modals-batch-4/after-h-install-dark-390.jpg) |
| Image lightbox | ![](modals-batch-4/before-h-lightbox-dark-390.jpg) | ![](modals-batch-4/after-h-lightbox-dark-390.jpg) |
| Custom pause time | ![](modals-batch-4/before-h-pause-dark-390.jpg) | ![](modals-batch-4/after-h-pause-dark-390.jpg) |
| Import Markdown | ![](modals-batch-4/before-h-import-dark-390.jpg) | ![](modals-batch-4/after-h-import-dark-390.jpg) |
| Calendar (full screen) | ![](modals-batch-4/before-calendar-dark-390.jpg) | ![](modals-batch-4/after-calendar-dark-390.jpg) |
| Task graph (harness, real canvas) | ![](modals-batch-4/before-h-diagram-dark-390.jpg) | ![](modals-batch-4/after-h-diagram-dark-390.jpg) |
| Sign-in, forgot password | ![](modals-batch-4/before-signin-forgot-dark-390.jpg) | ![](modals-batch-4/after-signin-forgot-dark-390.jpg) |

### Arabic (RTL, light, 1440)

| | Before | After |
| --- | --- | --- |
| Custom pause time | ![](modals-batch-4/before-h-pause-light-1440-ar.jpg) | ![](modals-batch-4/after-h-pause-light-1440-ar.jpg) |
| Import Markdown | ![](modals-batch-4/before-h-import-light-1440-ar.jpg) | ![](modals-batch-4/after-h-import-light-1440-ar.jpg) |
| Calendar | ![](modals-batch-4/before-calendar-light-1440-ar.jpg) | ![](modals-batch-4/after-calendar-light-1440-ar.jpg) |
| Manage sprints | ![](modals-batch-4/before-sprint-manager-light-1440-ar.jpg) | ![](modals-batch-4/after-sprint-manager-light-1440-ar.jpg) |
| Image lightbox | ![](modals-batch-4/before-h-lightbox-light-1440-ar.jpg) | ![](modals-batch-4/after-h-lightbox-light-1440-ar.jpg) |

## 3. Stacking (measured in the browser, before and after)

`z-index` of the modal root and the Joy popup variable on it, dark 1440 (the variable is `layer + 10` from the frame; the old dialogs left Joy's
`calc(modal + 1)`, or wrote their own).

| Dialog | Before | After |
| --- | --- | --- |
| Image lightbox (every host) | 10010, popups 10020 | 10010, popups 10020 |
| Custom pause time | 10020, popups 10030 | 10020, popups 10030 |
| Import Markdown (page) | 1300 | 1300 (popups 1310) |
| Import Markdown (host layer 10020) | 10021, popups 10030 | 10021, popups 10031 (the rule it wrote by hand is `ownsListboxPopups` now) |
| Calendar, Manage sprints, Sign-in forgot password, install how-to | 1300 | 1300 |
| Task graph (page-hosted) | 9999, popups 10000 | 9999, popups 10009 |
| Task graph (opened from a host at layer H) | H + 15 (`DIAGRAM_LIFT`), republished through `DiagramZIndexProvider` | the same: pinned by a test that renders it at 10035 and reads the canvas's `useDiagramZIndex()` |

The only number that moved is the graph's Joy popup variable (10000 -> 10009), because the frame always writes `layer + 10`. Nothing inside the
graph reads it: the node-card status menu and the date editor pin themselves to `useDiagramZIndex() + 1`, the canvas-node previews to
`max(10020, z + 15)`, and the dialog owns no listbox (it does NOT opt in to `ownsListboxPopups`; a test pins that, the fe #122 rule).
The graph's own contract (9999 default, host + `DIAGRAM_LIFT`, the context value) is unchanged and tested.

## 4. Checks

- `tsc -b` clean, `prettier --check` clean, `vite build` green. ESLint on every changed file: no more warnings than the base (host files were
  not reordered: a first `eslint --fix` pass had swapped `slashMenu` / `sideMenu` under the comments that explain them in `bnTaskPreview`; the
  code review caught it and the hosts are back to a minimal diff).
- Full vitest on the branch: 680 files, 9522 passed (`fullsuite.sh`, before the last commit, which only touches `ModalTaskDiagram`, the three
  editor hosts and `NotificationPausePicker`; the tests of those files and of this batch were rerun after it: 209 passed).
- New tests: `ModalFrameMigrationBatch4.test.ts` (source scan: no `Modal` / `ModalDialog` / `ModalClose` / `Dialog*`, no scrollbar class, tokens only
  in the dialog files, the layer expression of every dialog, who opts in to `ownsListboxPopups` (only Import Markdown) and an
  **inventory test that fails when a hand-built dialog frame appears anywhere outside the documented list**) and `ModalFrameBatch4Frames.test.tsx`
  (rendered: lightbox name / layer / host lift / download filename / custom download / Esc, Import Markdown on a page and hosted, custom pause time
  commits, task graph at 9999 and at an exact layer with the canvas reading the same value, Manage sprints, the install how-to, the sign-in forgot
  password dialog: submit tied to the form, success state, closes three ways). 51 tests.
- Mutation-checked (break the target, watch the matching test fail, restore): lightbox `hostZIndex` dropped; graph layer `effectiveZIndex - 1`; pause
  time layer 10020 -> 10010; Import Markdown `hostZIndex + 1` -> `+ 2`; the forgot-password close no longer resets `forgotSucceeded`; a `<Modal>`
  added to a file outside the list.
- Ratchet baseline lowered (10 counts down, none up): components/layout gradients 40 -> 39; features/admin backdrop-filter 15 -> 14 and heavy
  weights 11 -> 10; features/calendar isDark 20 -> 19; features/tasks backdrop-filter 9 -> 7, brand vars 246 -> 243, gradients 78 -> 77, heavy
  weights 78 -> 73, isDark 545 -> 537, literal colors 1028 -> 1012.
- Code review (medium) of the diff: 7 findings, 2 acted on (the prop reordering above; the graph header on a phone: the schedule row is now a row
  under the header below `sm`), 5 judged pre-existing or by design (see section 6).

## 5. Inventory: what is still hand-built after this PR

**Not zero.** A `<Modal>` / `<ModalDialog>` / `<Drawer>` remains in these files, all outside this batch's scope (the inventory test pins this list):

| File | Why it is left |
| --- | --- |
| `components/modals/UrlLinkModal.tsx` | the documented exception (preview host; batch 3, section 4); reads tokens |
| `components/layout/MobileAccountSheet.tsx` | two bottom sheets, not dialogs; reads tokens |
| `features/tasks/components/table/SavedFiltersMenu.tsx`, `TaskTableColumnSettings.tsx` | the table pilot (the lead's) |
| `features/tasks/components/modals/ModalManageTags.tsx` | the tag manager (fe #740, the lead's) |
| `features/tasks/diagram/components/TaskNodeCard.tsx` | the graph cards (Agent I's PR) |
| `features/chat/components/sidebar/activity/chatListItemForActivity.tsx` | the "you cannot open this note" dialog: a `<Modal>` around `NoteAccessRequestPanel`, which is itself a full-page card (gradient, glow, own heading) used in four places. A frame around it would show a card inside a card; the panel needs its own migration first. The file is also in the lead's polish PR. |

When the table, tag manager and node card PRs merge and the access-request panel is done, the only entries left are the two documented ones
and the inventory test list shrinks to them.

## 6. Bugs found, not fixed

- **Closing the forgot-password dialog while the request is in flight** (Close or Esc): the pending handler then sets `forgotSucceeded` on the closed
  dialog, so the next open shows "Check your inbox" without a form. Pre-existing (the old Close did the same reset); an auth surface, so not changed
  here. A fix is `dismissible={!forgotSubmitting}` or ignoring a stale result.
- **The image lightbox opens at 10010 from a surface hosted in a UrlLinkModal (10020)**: the zoom would sit behind its host. Pre-existing (every
  inlined copy was at 10010); `ImageZoomModal` now takes `hostZIndex` / `zIndex`, but the editors do not know their host's layer, so no caller passes
  it. Not reproduced in a browser (needs an image in a modal-hosted task body).
- Dead locale strings left behind: `tasks.tabs.downloadTooltip` and `tasks.tooltips.download` (used only by the removed copies), in all 7 locales.
- `TaskCreateAttachmentBlock` downloads a zoomed attachment as `image-<timestamp>` with no extension (its own `handleDownload`, kept through
  `onDownload` so the behavior is unchanged).
- The calendar's month title and weekday labels are dayjs English even in `ar` (visible in the Arabic shot).
- Calendar, popover and event editor are all on Joy's modal layer and rely on DOM order (as before).
- `BurndownSparkline` is imported and unused in `ModalTaskDiagram` (an old lint warning).

## 7. What was not verified

- Dialogs behind the harness (lightbox, Import Markdown, custom pause time, install how-to, graph on a phone) were rendered with fixture props, not
  reached by clicking through the app (the lightbox from a real image in a chat bubble / note / task body, Import Markdown from a notes menu, the
  pause time from the profile status editor, the install how-to from a real iOS device).
- Not seen in a browser at all: the **"+N more" day popover** of the calendar (no day had enough events; unit-pinned layer and source only), the
  **team-folder "cannot delete" dialog** in `NoteSidebar` (needs a team folder with colleagues' notes; source-pinned), the Import Markdown **folder**
  mode and the attachment mode inside the frame, a real zoom from `TaskTabBlock` and `TaskCreateAttachmentBlock`, the sign-in dialog's real
  request (the endpoint was not called; the success state is test-only).
- Phone: not reached for Manage sprints and the real-flow task graph (their entry points are hidden on this width); the graph on a phone was
  seen only through the harness with the real canvas and fixture props, so its health chip and sprint rows were absent. Arabic: the real-flow graph and the sign-in dialog were not captured (the sign-in "forgot" button is found by its English text).
- Hosted stacking (Import Markdown inside the note header, the graph above a UrlLinkModal-hosted task) was measured with a host layer set through a prop
  (10020 / 10035), not from a real hosted surface.
- Not run: any confirm path that writes (Import, Send reset link, Set pause).
- jsdom cannot check layout; layout was judged from the screenshots above.
