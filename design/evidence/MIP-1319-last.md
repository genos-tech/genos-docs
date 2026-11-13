# MIP-1319, last part: the remaining header controls are 44px on a phone

Follows MIP-1319 (header icon buttons, To-Do chips: fe #857), MIP-1385 (#873) and MIP-1394 (#884),
all on `main`. Frontend PR: branch `MIP-1319-touch-targets-last`, off `main`. Everything is inside
`@media (pointer: coarse)`: nothing changes with a mouse. The list below is the "Not covered" list of
[MIP-1394.md](MIP-1394.md), measured again.

## What changed

The shared helpers are in `src/components/ui/touchTargets.ts` (two new: `chipHitAreaSx`,
`tallHitAreaSx`).

| control                                                                      | how                                                                                                                                                                         |
| ---------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| note Back (`MyNoteMain`, `TaskNoteMain`, `NoteOpenFailure`)                  | `touchTargetSx("&")`: min 44 x 44                                                                                                                                           |
| editor toggles at the top right of a note (wrap, code, comments)             | `headerTouchTargetsSx` on both boxes; the row is 44px tall (top 8, centred on the 44px comments toggle) and clears it (right 60, was 52)                                    |
| members pill avatars (note header)                                           | `tallHitAreaSx`: 44px high, exactly as wide as the avatar (see "Pill")                                                                                                      |
| phone overlay Close (`MobileOverlay`: task preview, create form, task notes) | `headerTouchTargetsSx` on its bar: the bar grows with the button                                                                                                            |
| Close of every `ModalFrame` dialog (the graph dialog's too)                  | `touchTargetSx("&")`                                                                                                                                                        |
| Start / Complete Task, Start / Complete Milestone                            | `touchTargetSx("&")` on the four buttons                                                                                                                                    |
| chat list header: section tabs, More                                         | `touchTargetSx("&")` on the tabs, `headerTouchTargetsSx` on the action stack; the unread count badge takes no taps under a coarse pointer (a tap on it is a tap on the tab) |
| chat list header: Unread chip                                                | `chipHitAreaSx(26)`: a 44px-high band, chip drawn the same                                                                                                                  |
| graph node actions: open, "+"                                                | `invisibleHitAreaSx` inside `NodeIconButton`                                                                                                                                |
| graph node status label                                                      | `invisibleHitAreaSx` on a wrapper inside the menu button (the button is a bare `button` slot: it drops `sx`)                                                                |
| graph zoom / fit                                                             | 44px buttons under a coarse pointer, and the stack moves from the bottom-left to the top-left corner                                                                        |

The graph zoom stack needed the move: bottom-left it sat under the expanded legend on a phone
(`elementFromPoint` on Zoom In hit the legend, 0/9), so before this change it was not just small but
unreachable.

## How it was measured

Playwright against the Vite dev server and the local API, 390 x 844, `hasTouch` / `isMobile`.
`elementFromPoint` on the 9 points of a 44 x 44 box around the control's centre (centre, 4 corners,
4 edge midpoints). Rounded buttons (radius 8 to 10) miss at the exact corners by definition, so the
table gives "rounded" (corners pulled in 2px) where it differs. The harness hides the "connection
lost" banner (the local socket never connects) and aborts every non-GET request.

| control                               | before                                            | after                                                                     |
| ------------------------------------- | ------------------------------------------------- | ------------------------------------------------------------------------- |
| note Back                             | 32 x 32, 1/9                                      | 44 x 44, rounded 9/9                                                      |
| editor toggles (3)                    | 32 x 32, 1/9                                      | 44 x 44, rounded 9/9                                                      |
| members pill avatar                   | 26 x 26, 1/9                                      | 26 x 44 band, 3/9 (the three points in its own column)                    |
| overlay Close (task preview)          | 32 x 32, 1/9                                      | 44 x 44, rounded 9/9; bar 36 -> 48px, the header below it moves down 12px |
| Start Task / Start Milestone          | 106 x 32 / 138 x 32, 3/9                          | 106 x 44 / 138 x 44, own box 9/9                                          |
| chat list tabs (5)                    | 36 x 36, 1/9                                      | 44 x 44, rounded 9/9                                                      |
| chat list Unread chip                 | 54 x 24, 3/9                                      | 54 x 24 drawn, 44 high band, rounded 9/9                                  |
| chat list More                        | 32 x 32, 1/9                                      | 44 x 44, rounded 9/9                                                      |
| chat list header height / first row y | row 36, list starts at y 127                      | row 44, list at y 135 (+8px)                                              |
| graph status label                    | 64 x 19, 3/9                                      | 64 x 19 drawn, 44 high, 9/9                                               |
| graph open icon / "+"                 | 27 x 27 / 29 x 29, 1/9                            | 9/9                                                                       |
| graph dialog Close                    | 32 x 32, 1/9                                      | 44 x 44, rounded 9/9                                                      |
| graph zoom in / out / fit             | 26 x 26 at the bottom left, under the legend, 0/9 | 44 x 44 at the top left, rounded 9/9                                      |

`ar` (RTL): the chat list header mirrors and fits (Arabic "Unread" is 65 wide, tabs at x 126 to 378,
the More button at x 11, no sideways overflow, tabs and chip rounded 9/9); the note header, toggles
and Start Task were 44 and rounded 9/9 in dark `ar`. Light and dark were looked at on the chat list,
note, task overlay and graph.

### Pill

The avatars overlap by 8px, so a 44px-wide area per avatar would cover the next one, and widening
the pill by up to 54px would take the room the title ellipsizes into. The avatar is therefore a
26 x 44 target (a thumb misses a short control far more often than a narrow one). Deliberately not
44 x 44.

### Desktop

At 1440 and at 390 without touch (`pointer: fine`), computed style of every control above is what it
was: tabs 36 x 36, Unread chip 56 x 26 with a 54 x 24 action, More 32, toggles 32, pill avatars 26,
overlay Close 32, graph Close 32, node open / "+" 27 / 29, status label 64 x 19, zoom 26 x 26 at the
bottom left; `::after` computed content is `none` on all of them.

## Known limits / not covered

- The graph's tap areas are CSS inside the React Flow canvas, so they scale with the canvas zoom:
  zoomed out on a big tree the on-screen target is smaller than 44px.
- Not in the list and still under 44 at 390: the graph's "Click to edit dates" (87 x 20), the legend's
  collapse (18 x 18) and toggle (182 x 28), the chat list rows' pin / more buttons and avatar (32),
  the search box's "Open" arrow (24), the note tab strip's tab (132 x 32) and its close (1 x 1).
- The note's editor toggles now overlay 44px of the top-right of the page: a long title shrinks
  (the title slot gives way first), as it did for 32px.

## Screenshots (390)

Chat list `MIP-1319-last/chatlist-390-light-before.jpg` / `...-after.jpg`; note
`note-390-light-before.jpg` / `note-390-light-after.jpg`, dark `ar` `note-390-dark-ar-after.jpg`; task
overlay `task-overlay-390-light-before.jpg` / `...-after.jpg`, Start Task in dark `ar`
`task-start-390-dark-ar-after.jpg`; graph `graph-390-light-before.jpg` / `graph-390-light-after.jpg`.
