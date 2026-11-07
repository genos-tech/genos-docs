# MIP-1124 part 3: the task graph's nodes, the Sprint Insights strip, the preview's id

Frontend PR: branch `MIP-1124-graph-nodes-strip-id-chip` (carries `MIP-1124`, so merging it closes the task). Parts 1 and 2 are documented in `MIP-1124.md` (docs PR #213, still open when this was written; this file is separate so the two do not conflict).

## What changed

`TaskCardFrame` (the family's surface) gained the graph's states as **typed props**, not a re-skin: `emphasis` (`current` / `new` / `assigned`), `ghost`, `stripe` (`danger` / `warning`), `prominent`, `width`, `clickable`. A highlight is a border and a 3px halo in a role color (`--g-accent`, `--g-info`, `--g-warning`); `data-emphasis`, `data-ghost`, `data-stripe` and `data-prominent` expose the state to tests and probes.

| Surface | before | after |
| --- | --- | --- |
| Task node | outlined monospace id chip, outlined priority chip ("Minimal"), soft red "Overdue 170d" pill, outlined "5d" chip, soft warning count chip, purple 12px card with a per-status tinted border and a colored glow | the family's quiet id, the priority icon, plain text (a clock and the due words in red / amber), plain "5d", an icon and a count for open blockers; flat surface, one border, no glow |
| Highlights | "current": a white / black lightness wash, a purple ring and a 22px glow; "new": cyan border, ring, wash; "assigned": amber color-mix border and ring | "current": accent border, halo and quiet accent fill; "new": **blue** (info) border, halo and fill (there is no cyan token: the cyan is gone); "assigned": amber border and halo; same precedence (current, then new, then assigned); a ghost or a dimmed card ignores all of them |
| Ghost / dimmed | dashed, 0.92 opacity, "External" soft chip | dashed, 0.92 opacity, a neutral outlined "External" label |
| Urgency stripe | left edge, physical `left`, hex colors | leading edge (logical, so it follows the card's direction), `--g-danger` / `--g-warning` |
| Milestone node | orange 1.5px frame, orange glow, a red-to-amber gradient strip, an orange flag tile, an orange "MILESTONE" chip, a soft "On track / Behind" chip, hex marker colors | flag, a stronger border, a neutral "Milestone" label, a dot in the verdict's color with neutral words, marker in the verdict's role color |
| Status menu | 10px hex dots, active item at weight 700 | the shared status label in every item (the table's icon and word) |
| Handles | purple and `#ff8c00` dots with a light ring | accent and the dependency edge's exact orange (one constant for both), a surface-colored ring |
| Sprint Insights strip | Joy card, 6px status dot, soft tinted status chip, soft count chip, purple flag | family card (flag, quiet id, title, the shared status label), the count as plain text, the flag in the milestone orange |
| Preview header id (task and milestone) | bold outlined chip on a hex fill | the quiet id; Tab then Enter / Space copies; "N/A" is a plain placeholder |
| Preview: Blocked by / Blocks rows, sub-task rows, parent row | outlined id chips | the quiet id (the parent row still copies) |

Node height grew by 8px (138 to 146 for a task, 190 to 198 for the root milestone: the frame's 12px padding and 6px gaps). The layout constants (`NODE_HEIGHT` 140, `RANK_GAP` 90) are unchanged and no cards overlap.

Performance: the nodes no longer subscribe to `useColorScheme` (the date editor, mounted only while open, owns that hook), so a light/dark change has no hook that re-renders them; render counts were not measured. Memo boundaries are unchanged; the status menu's open state is one `useState` per node, not a subscription.

Also changed, visibly, outside the graph: every `TaskCardFrame` is now `position: relative` (needed for the stripe and the handles); the due text's clock takes the date's color on the board, mobile list and dashboard cards too (it was gray beside red text); the schedule editor opened from a node date is restyled to tokens (role colors, `radius.lg`, `shadow.lg`, title weight 700 to 600, a subtle footer fill; same fields and z-index). The strip keeps its `AvatarWithStatus` avatars, so click-to-profile there is unchanged.

Added to `/workspace/design` next to the other card samples: ten task-node states (plain, root, current, new, assigned, dimmed, ghost, overdue, due soon, closed), one node per status, three milestone nodes.

## Bugs found by looking

- The clock icon of a due date stayed gray beside a red date (Joy icons take `--Icon-color`, not `color`). It affected the part-1 board cards as well; fixed in the family's `DueText`, read back from computed style (`rgb(185, 28, 28)` for text and icon).
- Escape in the inline title editor, and Escape on the status menu, closed the whole graph dialog (the key bubbles up the React tree to the modal). Both now stop at the control; the menu also closes on Escape (it is controlled now). Checked in the browser (graph stays open) and by tests.
- In `ar` the urgency stripe was drawn on the right edge of an otherwise left-to-right card (physical `left` flipped by the RTL cache while React Flow lays out left to right). It is on the leading edge now.

## Measured in a real browser (Chromium, 1440, local stack, Vite dev server)

- Node heights (React Flow zoom 0.253): task 35px to 37px, root milestone 48 to 50, i.e. 138 to 146 and 190 to 198 at 1x.
- Frame: radius `8px`, background `rgb(255,255,255)` (light), border from `--g-border`, cursor `default`, no pressed fill.
- The live "current preview" highlight (graph opened from the in-page preview of TP-2, a sub-task of the milestone): the node reads `data-emphasis="current"`, border `rgb(124, 58, 237)`, halo `0 0 0 3px rgba(124, 58, 237, 0.35)`, fill `rgba(124, 58, 237, 0.1)` in light and `0.2` in dark.
- Strip at 390 with a 90-character title injected into the real row: the card is 358px wide, the title truncates with an ellipsis (170px), the status shows as its icon only (the word is 0px wide, as the part-1 rule does), the page has no horizontal scroll (`scrollWidth` 390).
- Status menu above the diagram dialog: dialog z 9999, menu z 10000, `elementFromPoint` at the menu's center is inside the menu; the date editor is at z 10000 and on top too (host rule intact).
- Status icon colors read back (`rgb(29, 78, 216)` for Open); the five state attributes read from the DOM on the real graph.

Looked at: the task graph opened from the table (root milestone, ghost, the red-edge task, plain tasks, a blocked ghost), light, dark and `ar`; the graph opened from My Tasks, Assigned Milestones (assigned and dimmed states); the Sprint Insights strip; the task preview and milestone preview headers; the design page in light and dark; the status menu, the inline rename and the date editor.

## Tests

`TaskGraphNodesMIP1124.test.tsx` (63 tests): one status icon and color per status on the task node, the ghost and the milestone node (the same marks as the reference), the status menu (every status, same mark, picking one, picking the current one); each priority is the shared icon in its tone, none when unset, a ghost shows "External", a dimmed card keeps its priority; the highlight precedence, ghost / dimmed plainness, the stripe by schedule, prominent root and milestone; role colors for border, halo and fill; the node is not a control and is as wide as `NODE_WIDTH`; rename (Enter, Escape, blur, empty, unchanged), the date editor (Save with a blank as null, Cancel, fresh drafts each open), the open and add buttons, the ghost's read-only click, blockers, due words; the milestone node (flag, count, sprint, verdict, marker, buttons); the handles (ids, types, connectable, dimmed, edge-orange constant); memo names; no literal color, `isDark`, `useColorScheme`, gradient, Joy chip, `statusSolid` or `alpha()` in the node files; the strip (every status mark, click and Enter, sprint filter, no chip); the preview id (display id, `#id`, N/A, copy by click and keyboard); the other id chips; the three bugs above. `PreviewTaskIdChip.test.tsx` was kept and adapted (the chip is a `role=button` span).

Mutation-checked, each failing and then restored: the ghost's status hard-coded, current / new precedence swapped, the ghost keeping its stripe, the structure handles connectable on a ghost, a literal color in a node, the Escape guards on the rename and on the menu.

## Repo-wide check for task metadata still drawn as a filled Joy chip

Fixed in this PR: the graph nodes, the strip, the preview header id, and the three id chips in the preview body. Left, with where:

- `diagram/components/ModalTaskDiagram.tsx:299` (health "Behind" chip, `HEALTH_JOY_COLOR`) and `:371`, `:399`, `:420`, `:441` (overdue / due soon / blocked count chips in the graph's header).
- `components/contents/base/TaskMainBlock.tsx:549` ("Blocked" badge, a warning soft chip) and `:1096` (git branch links).
- `components/modals/ModalManageDependencies.tsx:95` (outlined id chip) and `:108`.
- `sprint-milestone/components/SprintManagerDialog.tsx:222` (milestone status chip tinted with `STATUS_FILL`), `SprintMilestonePicker.tsx:220` (sprint status) and `:292` (milestone status, `toneJoyColor`).
- `components/dashboard/TaskHomeContent.tsx:3807` (per-status count cells, `STATUS_COLORS`), `:2840` to `:2860` and the stat bars (`STATUS_COLORS`), `:2051` (a count chip).
- `components/sidebar/projects_subs/MilestonesListItem.tsx:380`, `:399`, `:411` (other agent's PR) and `components/sidebar/RecentProjectGroup.tsx:125` (`CopyableTaskIdChip`).
- Solid fills still feeding UI: `utils/taskMeta.ts` (`statusSolid` / `prioritySolid`, the legacy arrays), `sprint-milestone/utils/sortMilestones.ts:51` (`MILESTONE_STATUS_CHIP_COLORS`), `components/TaskStatusChip.tsx` (soft chip: Spotlight results, mention dropdowns), `board/SprintBoard.tsx:60` to `:93` (column header colors), `contents/TaskPreview.tsx:1129` (`STATUS_FILL`).

## Not seen / known limits

- "Just created" (the cyan-to-blue state) needs the "+" button, which writes to the database: seen only on the design page, not on the live graph. "Assigned" and dimmed were seen live (the Assigned Milestones path); "current" was seen live on a task node.
- A **milestone** node as the current preview was not reached: opening the graph from a milestone preview (TP-38) highlighted nothing on the live graph (`data-emphasis` absent), so the highlight there is covered by the design page and tests only. Whether the canvas should anchor on a milestone preview is a separate question I did not change.
- The Sprint Insights strip was looked at at 1440 light (real data) and at 390 (a long title injected into the DOM, since no milestone has one); dark was not looked at.
- The date editor still has English strings ("Edit schedule", "Start date", "Due date", "Cancel", "Save"); they were hard-coded before and are not in the locale tables. Not translated here (not new strings, and the dialog is in the modal lane).
- The dependency edge's own label chip ("BLOCKS") and its `#f97316` stroke are unchanged (SVG, not a task metadata chip).
- The milestone node ignores `isNewlyCreated` and `isAssignedToViewer`, as it always did.
- Light and dark were looked at on the graph; the preview headers in light only. `ar` was looked at on the graph only.
- Twice in a row, right after a stray click had opened the "new task" form on that dev database, opening the graph from an in-page preview threw "Maximum update depth exceeded" ("Something went wrong in Tasks"); four later runs of the same steps were clean. No component stack was captured and I did not run the same steps on `main`, so I do not know whether it is pre-existing or tied to that draft state. The stray click may also have left an empty draft task in the local dev database.
- Dragging a node, connecting handles and keyboard selection were not exercised in the browser (the handles' props are pinned by tests; the drag wrapper is React Flow's, untouched).
