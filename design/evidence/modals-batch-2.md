# Modals batch 2: the create / manage dialogs on `ModalFrame`

Frontend PR: genos-tech/genos-frontend, branch `ui-modalframe-batch-2` (batch 2 of MIP-1126; batch 1 was
fe #732, the last batch closes the task). Screenshots come from the local stack (purple theme, the dev user,
Vite dev server), the same script before and after; before = `origin/main` at `ea0bc429` (the branch was rebased onto `c54f82d6` afterwards; none of the 16 files or `ModalFrame` changed in between), after = this
branch. Dialogs are cropped to the dialog box (+24 px).

## 1. What moved

16 dialogs, one per row. `ModalManageTags` / `ModalCreateTag` are fe #740 and everything under
`features/tasks/components/table/` is fe #738 (the lead's); they are not in this batch.

| Dialog | Lines | `isDark ? "color" : "color"` ternaries |
| --- | ---: | ---: |
| `ModalTransferOwner` | 343 -> 207 | 1 -> 0 |
| `ModalInviteMembers` | 412 -> 283 | 1 -> 0 |
| `ModalManageProjectLabels` | 559 -> 513 | 5 -> 0 |
| `ModalAddMembers` | 580 -> 412 | 1 -> 0 |
| `ModalAssignGMTags` | 195 -> 148 | 4 -> 0 |
| `ModalCreateGM` | 645 -> 440 | 0 -> 0 |
| `ModalCreateMDM` | 470 -> 301 | 1 -> 0 |
| `ModalJoinGM` | 284 -> 178 | 0 -> 0 |
| `ModalManageGMTags` | 347 -> 291 | 4 -> 0 |
| `ModalManageTodoTags` | 337 -> 288 | 4 -> 0 |
| `ModalCreateProject` | 648 -> 484 | 0 -> 0 |
| `ModalCustomizeTaskFields` | 581 -> 469 | 9 -> 0 |
| `ModalJoinProject` | 407 -> 276 | 0 -> 0 |
| `ModalManageCustomFields` | 572 -> 542 | 3 -> 0 |
| `ModalManageDependencies` | 542 -> 436 | 12 -> 0 |
| `ModalManageTaskTemplates` | 547 -> 389 | 2 -> 0 |

Every export, prop and behavior is kept (Esc / backdrop / X close, initial focus and the focus trap come from the
frame; Invite members and Transfer ownership keep "no close while submitting" through `dismissible`).
**No new strings**, so no locale changes. Layers are unchanged (section 3).

The one shared change: `ModalFrame` gets a `wide` size, `{ sm: 550, md: 806 }`, because the dependencies dialog held two
side-by-side pickers and was 806 wide on purpose (its own comment says "user request"). Still no `sx` passthrough.

What a user sees, dialog by dialog:

- **Create project / group message / multi-user DM / add members**: were a dark gradient card in both color schemes
  (hard-coded white alphas; two of them forced a light input text to cope), radius 16, a purple glow, a gradient-clipped
  title and a gradient icon tile. Now the normal raised dialog in light and dark, the icon is a plain accent icon in the
  header, the title is the frame title, there is an X, and the buttons are in the footer. Checkboxes are outlined (the soft
  ones were invisible on a light surface). The DM picker's chips and checkboxes were green, now the accent like the other three.
- **Join project / request to join a group**: were a centered card with a big gradient project name. Now the frame with the
  privacy label and the name as text; buttons at the end.
- **Invite members / Transfer ownership**: the centered 56 px icon tile became the header icon, the subtitle is the frame
  description; the result list and chips use tokens; Transfer ownership's confirm is a solid danger button (was a hand-made
  gradient) and its rows use the stock list-item states (the old pinned hover/active variables are gone).
- **Project tags, group tags, assign tags, to-do tags**: radius 16 and the hand-built header row became the frame header
  (with the description under the title where there was one); lists unchanged.
- **Templates / custom fields / customize task fields**: gradient and glow gone, header and footer from the frame, the
  "Close" / "Cancel" / "Save" buttons in the footer. Width: custom fields 560 -> 640, customize fields 720 -> 640 (it had
  640 to 760 depending on content), templates list 560 -> 640, templates authoring 760 -> 920 (xl; 700 from 900 to 1199 px,
  the old minimum was 760).
- **Dependencies**: the 3 px amber gradient bar and the icon tile are gone; same 806 width.

## 2. Before and after (1440)

| | Before (dark) | After (dark) | After (light) |
| --- | --- | --- | --- |
| Create project | ![](modals-batch-2/before-new-project-dark-1440.jpg) | ![](modals-batch-2/after-new-project-dark-1440.jpg) | ![](modals-batch-2/after-new-project-light-1440.jpg) |
| Create group message | ![](modals-batch-2/before-create-gm-dark-1440.jpg) | ![](modals-batch-2/after-create-gm-dark-1440.jpg) | ![](modals-batch-2/after-create-gm-light-1440.jpg) |
| New multi-user DM | ![](modals-batch-2/before-create-mdm-dark-1440.jpg) | ![](modals-batch-2/after-create-mdm-dark-1440.jpg) | ![](modals-batch-2/after-create-mdm-light-1440.jpg) |
| New multi-user DM, two members picked | ![](modals-batch-2/before-create-mdm-selected-dark-1440.jpg) | ![](modals-batch-2/after-create-mdm-selected-dark-1440.jpg) | ![](modals-batch-2/after-create-mdm-selected-light-1440.jpg) |
| Add members (chat header) | ![](modals-batch-2/before-add-members-dark-1440.jpg) | ![](modals-batch-2/after-add-members-dark-1440.jpg) | ![](modals-batch-2/after-add-members-light-1440.jpg) |
| Add members (from the project profile) | ![](modals-batch-2/before-proj-add-members-dark-1440.jpg) | ![](modals-batch-2/after-proj-add-members-dark-1440.jpg) | ![](modals-batch-2/after-proj-add-members-light-1440.jpg) |
| Invite guests (from the project profile) | ![](modals-batch-2/before-proj-invite-dark-1440.jpg) | ![](modals-batch-2/after-proj-invite-dark-1440.jpg) | ![](modals-batch-2/after-proj-invite-light-1440.jpg) |
| Transfer ownership (from the project profile) | ![](modals-batch-2/before-proj-transfer-dark-1440.jpg) | ![](modals-batch-2/after-proj-transfer-dark-1440.jpg) | ![](modals-batch-2/after-proj-transfer-light-1440.jpg) |
| Project tags (from the project profile) | ![](modals-batch-2/before-proj-tags-dark-1440.jpg) | ![](modals-batch-2/after-proj-tags-dark-1440.jpg) | ![](modals-batch-2/after-proj-tags-light-1440.jpg) |
| Customize task fields | ![](modals-batch-2/before-customize-fields-dark-1440.jpg) | ![](modals-batch-2/after-customize-fields-dark-1440.jpg) | ![](modals-batch-2/after-customize-fields-light-1440.jpg) |
| Manage custom fields | ![](modals-batch-2/before-custom-fields-dark-1440.jpg) | ![](modals-batch-2/after-custom-fields-dark-1440.jpg) | ![](modals-batch-2/after-custom-fields-light-1440.jpg) |
| Project templates, list | ![](modals-batch-2/before-templates-dark-1440.jpg) | ![](modals-batch-2/after-templates-dark-1440.jpg) | ![](modals-batch-2/after-templates-light-1440.jpg) |
| Project templates, authoring with the slash menu open | ![](modals-batch-2/before-templates-author-dark-1440.jpg) | ![](modals-batch-2/after-templates-author-dark-1440.jpg) | not captured |
| Manage dependencies | ![](modals-batch-2/before-deps-dark-1440.jpg) | ![](modals-batch-2/after-deps-dark-1440.jpg) | ![](modals-batch-2/after-deps-light-1440.jpg) |
| Join project (public) | ![](modals-batch-2/before-h-join-project-dark-1440.jpg) | ![](modals-batch-2/after-h-join-project-dark-1440.jpg) | ![](modals-batch-2/after-h-join-project-light-1440.jpg) |
| Request to join a group | ![](modals-batch-2/before-h-join-gm-dark-1440.jpg) | ![](modals-batch-2/after-h-join-gm-dark-1440.jpg) | ![](modals-batch-2/after-h-join-gm-light-1440.jpg) |
| Manage group tags | ![](modals-batch-2/before-h-gm-tags-dark-1440.jpg) | ![](modals-batch-2/after-h-gm-tags-dark-1440.jpg) | ![](modals-batch-2/after-h-gm-tags-light-1440.jpg) |
| Assign group tags | ![](modals-batch-2/before-h-assign-tags-dark-1440.jpg) | ![](modals-batch-2/after-h-assign-tags-dark-1440.jpg) | ![](modals-batch-2/after-h-assign-tags-light-1440.jpg) |
| Manage to-do tags | ![](modals-batch-2/before-h-todo-tags-dark-1440.jpg) | ![](modals-batch-2/after-h-todo-tags-dark-1440.jpg) | ![](modals-batch-2/after-h-todo-tags-light-1440.jpg) |

The old dialogs are one look in both color schemes, so only one "before" is shown; the light "before" of Create project
and Invite members and the dependencies is in the folder (`before-*-light-1440.jpg`) and identical to the dark one.

### Phone (390, dark)

Only the dialogs reachable without state were captured on a phone (see the limits): the join / tags dialogs through the
harness page.

| | Before | After |
| --- | --- | --- |
| Join project | ![](modals-batch-2/before-h-join-project-dark-390.jpg) | ![](modals-batch-2/after-h-join-project-dark-390.jpg) |
| Manage group tags | not captured | ![](modals-batch-2/after-h-gm-tags-dark-390.jpg) |
| Request to join a group | not captured | ![](modals-batch-2/after-h-join-gm-dark-390.jpg) |
| Manage to-do tags | not captured | ![](modals-batch-2/after-h-todo-tags-dark-390.jpg) |

### Arabic (RTL, light, 1440)

| | Before | After |
| --- | --- | --- |
| Create project | ![](modals-batch-2/before-new-project-light-1440-ar.jpg) | ![](modals-batch-2/after-new-project-light-1440-ar.jpg) |
| Create group message | ![](modals-batch-2/before-create-gm-light-1440-ar.jpg) | ![](modals-batch-2/after-create-gm-light-1440-ar.jpg) |
| Request to join a group | not captured | ![](modals-batch-2/after-h-join-gm-light-1440-ar.jpg) |
| Manage to-do tags | not captured | ![](modals-batch-2/after-h-todo-tags-light-1440-ar.jpg) |

## 3. Stacking (measured in the browser, before and after)

`z-index` of every open dialog, read from the DOM (`.MuiModal-root`), before / after. All 21 scenes are equal.

| Dialog | Opened from | Before | After |
| --- | --- | --- | --- |
| Create project | project sidebar | 10010 | 10010 |
| Create group message / multi-user DM | chat list menu | 10000 | 10000 |
| Add members | chat header | 10000 | 10000 |
| Add members | project profile (10001) | 10002 | 10002 |
| Project tags | project profile (10001) | 10002 | 10002 |
| Invite guests / Transfer ownership | project profile (10001) | 10010 | 10010 |
| Customize task fields | project header menu | 1300 | 1300 |
| Project templates | create-task form | 1300 | 1300 |
| Manage custom fields | create-task form | 10010 | 10010 |
| Manage dependencies | task panel | 10010 | 10010 |
| Manage dependencies | task preview opened from the task diagram (diagram 9999, preview 10020) | 10022 | 10022 |
| Manage custom fields | the same preview | 10030 | 10030 |
| Join / tags / to-do tags dialogs | harness page | 10010 | 10010 |

The host rule still holds: dependencies derive host + 2 and custom fields host + 10, both from the task-diagram host.
The templates dialog stays on Joy's modal layer (1300) on purpose: it hosts a BlockNote editor whose floating menus are lifted to
1400 by an `App.css` rule; the slash menu was opened in the authoring view and measured on top of the dialog (`elementFromPoint`
inside the menu) before and after. The only number that moved is the Joy popup variable on the modal root (the frame writes
layer + 10, the dependencies dialog wrote layer + 1: 10023 -> 10032 in the diagram); the pickers that portal to `body` take their
layer explicitly.
Tests pin the same numbers (`ModalFrameBatch2Frames.test.tsx`, `ModalFrameMigrationBatch2.test.ts`, the dependencies test).

## 4. Checks

- `tsc -b` clean, `prettier --check` clean, ESLint on the 16 files and the tests: no more warnings than `origin/main`
  (fewer: the sort-props and unused-import warnings the old files had).
- Full vitest: 672 files, 9309 passed; `GenosSettingsSurface` failed once under load (MIP-844, known) and passes alone (8/8).
- Production `vite build` green.
- Ratchet: baseline lowered, 21 counts down, none up. features/tasks: literal colors 1266 -> 1150, isDark ternaries
  645 -> 615, gradients 103 -> 78, brand vars 341 -> 259, heavy weights 93 -> 88; features/chat: literals 434 -> 327, brand vars 300 -> 206,
  gradients 77 -> 61, isDark 250 -> 232; features/admin: literals 56 -> 27, brand vars 64 -> 48, gradients 17 -> 13;
  components/ui: literals 153 -> 136, gradients 23 -> 20. The 16 files have 0 `rgba(` / `--gp-` / gradients; four literals are left that are data
  (the default tag / field color) and two `alpha(optionColor, isDark ? ...)` blends of a priority color in the customize dialog.
- Mutation-checked: put a gradient or a `ModalDialog` back into a file, change the layer expression of to-do tags, group join,
  project tags, custom fields (host offset) or templates, change the dependencies size: each turns the matching test red.

## 5. Bugs found by looking, not fixed

- Create project and Create group: Enter (and the button) can be hit again while the request is in flight, so two projects with the same name can be
  created (no in-flight guard). Same on `origin/main`. The dialogs also stay dismissible while a create / add request runs (Esc / X / backdrop close them and an
  error then has nowhere to show); the old dialogs did the same, so behavior is kept.
- In light mode the `UserAvatar` / `AvatarWithStatus` initials circle is almost the same color as the white dialog, so the pickers show a bare letter
  (a shared-component question, not this batch). The unselected checkbox next to it had the same problem and is fixed here (outlined).
- The dialog bodies are scrolled by the frame, which has no themed scrollbar class (the old dialogs carried `custom-scrollbar-dark` / `-light`); nested lists
  (project tags, the picker lists) keep their own inner scroll. Same for batch 1. Not changed.
- The slash / formatting menu of the templates editor is clipped by the editor's own rounded box (it was before too, see
  `before-templates-author-dark-1440.jpg`).
- `ModalJoinProject` has an unused `useCM` prop and `ProjectProps` import (ESLint warnings that were already there).

## 6. What was not verified

- Join project, request to join, group tags, assign tags and to-do tags were rendered through a temporary harness page (real components, fixture props)
  and not reached by clicking: the dev data has no joinable project or group, and the group-tag dialogs sit behind a tag filter row. Their entry points and
  `ModalCreateGM` / `MDM` flows beyond opening (Create, picking members in a real search) were not exercised.
- Not reached: dialogs hosted by a `UrlLinkModal` or a note modal (no seeded link). The task-diagram host was measured; the host arithmetic for the
  `hostZIndex` paths is pinned by tests.
- Phone (390): only the harness dialogs; the create / add members / dependencies / templates dialogs were not captured on a phone (the scene could not
  reach the sidebar entries at that width). Their layout is the frame's (24 px inset, body scrolls).
- Arabic: create project, create group, request to join, to-do tags; project tags in `ar` did not open in the script.
- Not run: the post-send result view of Invite members (it sends mail), the confirm of Transfer ownership, error alerts, loading states.
- jsdom cannot check layout; layout was judged from the screenshots above.

## 7. Inventory (batch 2 marked)

Same table as batch 1 (`modals-batch-1.md`); the status column is updated.

| File | Lines | `<Modal>` | `<ModalDialog>` | Own-surface lines* | Status |
| --- | ---: | ---: | ---: | ---: | --- |
| `features/notes/common/components/NoteSidebar.tsx` | 2260 | 1 | 1 | 1 | frame embedded in a large non-modal file |
| `components/layout/SettingsModal.tsx` | 2090 | 1 | 1 | 24 | batch 1 (fe #732, merged) |
| `features/admin/components/modals/ModalProjectProfile.tsx` | 1694 | 1 | 1 | 25 | batch 1 (fe #732, merged) |
| `features/chat/components/modals/ModalGMProfile.tsx` | 1332 | 1 | 1 | 27 | batch 1 (fe #732, merged) |
| `features/admin/components/modals/ModalTeamProfile.tsx` | 1260 | 1 | 1 | 27 | batch 1 (fe #732, merged) |
| `features/tasks/components/contents/base/TaskTabBlock.tsx` | 1209 | 1 | 1 | 23 | frame embedded in a large non-modal file |
| `features/admin/components/modals/ModalUserProfile.tsx` | 950 | 1 | 1 | 23 | later batch (3) |
| `features/tasks/diagram/components/TaskNodeCard.tsx` | 879 | 1 | 1 | 20 | frame embedded in a large non-modal file |
| `features/admin/components/modals/sub/UserProfileStatus.tsx` | 878 | 2 | 2 | 4 | later batch |
| `features/calendar/components/CalendarModal.tsx` | 830 | 2 | 2 | 1 | later batch |
| `features/chat/components/sidebar/activity/chatListItemForActivity.tsx` | 809 | 1 | 1 | 0 | lead-owned, not touched |
| `components/layout/HistoryModal.tsx` | 756 | 1 | 1 | 3 | batch 1 (fe #732, merged) |
| `features/integrations/components/CalendarEventModal.tsx` | 726 | 1 | 1 | 0 | later batch |
| `features/admin/components/SignInForm.tsx` | 720 | 1 | 1 | 20 | later batch |
| `features/tasks/components/table/SavedFiltersMenu.tsx` | 707 | 1 | 2 | 9 | fe #738 (lead) |
| `features/tasks/components/modals/ModalCreateProject.tsx` | 648 | 1 | 1 | 17 | **batch 2 (this PR)** |
| `features/chat/components/modals/ModalCreateGM.tsx` | 646 | 1 | 1 | 18 | **batch 2 (this PR)** |
| `features/tasks/diagram/components/ModalTaskDiagram.tsx` | 605 | 1 | 1 | 13 | later batch |
| `features/notes/common/components/ModalImportMarkdown.tsx` | 603 | 1 | 1 | 1 | later batch |
| `features/tasks/components/modals/ModalCustomizeTaskFields.tsx` | 581 | 1 | 1 | 14 | **batch 2 (this PR)** |
| `features/chat/components/modals/ModalAddMembers.tsx` | 580 | 1 | 1 | 17 | **batch 2 (this PR)** |
| `features/tasks/components/modals/ModalManageCustomFields.tsx` | 572 | 1 | 1 | 4 | **batch 2 (this PR)** |
| `components/editors/genos/GenosNoteEditor.tsx` | 567 | 1 | 1 | 0 | later batch |
| `features/admin/components/projectLabels/ModalManageProjectLabels.tsx` | 559 | 1 | 1 | 10 | **batch 2 (this PR)** |
| `features/tasks/components/modals/ModalManageTaskTemplates.tsx` | 547 | 1 | 1 | 15 | **batch 2 (this PR)** |
| `features/tasks/components/modals/ModalManageDependencies.tsx` | 542 | 1 | 1 | 14 | **batch 2 (this PR)** |
| `features/chat/components/todo/ModalScheduledTodos.tsx` | 513 | 1 | 1 | 2 | later batch |
| `features/tasks/components/modals/ModalManageTags.tsx` | 503 | 1 | 1 | 12 | fe #740 (lead): migrated, now also creates tags |
| `features/notes/common/components/ModalNoteHistory.tsx` | 490 | 1 | 0 | 2 | later batch |
| `features/notes/team-notes/modals/ModalTeamFolderMembers.tsx` | 488 | 1 | 1 | 0 | later batch |
| `components/editors/bnTaskPreview.tsx` | 484 | 1 | 1 | 0 | later batch |
| `features/tasks/components/table/TaskTableColumnSettings.tsx` | 481 | 1 | 1 | 2 | fe #738 (lead) |
| `features/tasks/sprint-milestone/components/SprintConfigDialog.tsx` | 473 | 1 | 1 | 2 | later batch |
| `features/chat/components/modals/ModalCreateMDM.tsx` | 471 | 1 | 1 | 15 | **batch 2 (this PR)** |
| `features/threadAsk/ThreadAskModal.tsx` | 456 | 1 | 1 | 2 | later batch |
| `features/notes/common/components/ModalNoteSharing.tsx` | 453 | 1 | 0 | 3 | later batch |
| `features/tasks/components/contents/base/TaskCreateAttachmentBlock.tsx` | 438 | 1 | 1 | 14 | later batch |
| `features/tasks/sprint-milestone/components/SprintManagerDialog.tsx` | 438 | 1 | 1 | 2 | later batch |
| `features/chat/components/todo/ModalCreateTaskFromTodo.tsx` | 418 | 1 | 1 | 0 | later batch |
| `features/admin/components/modals/ModalInviteMembers.tsx` | 412 | 1 | 1 | 13 | **batch 2 (this PR)** |
| `features/tasks/components/modals/ModalJoinProject.tsx` | 407 | 1 | 1 | 15 | **batch 2 (this PR)** |
| `features/notes/team-notes/modals/ModalTeamFolderTags.tsx` | 377 | 1 | 1 | 1 | later batch |
| `components/layout/MobileAccountSheet.tsx` | 375 | 0 | 0 | 1 | later batch |
| `features/chat/components/modals/ModalManageGMTags.tsx` | 347 | 1 | 1 | 4 | **batch 2 (this PR)** |
| `components/ui/misc/ModalTransferOwner.tsx` | 343 | 1 | 1 | 13 | **batch 2 (this PR)** |
| `services/notifications/NotificationPausePicker.tsx` | 338 | 1 | 1 | 0 | later batch |
| `features/chat/components/todo/ModalManageTodoTags.tsx` | 337 | 1 | 1 | 3 | **batch 2 (this PR)** |
| `components/modals/UrlLinkModal.tsx` | 296 | 1 | 1 | 3 | later batch |
| `features/tasks/components/modals/ModalCreateTag.tsx` | 286 | 1 | 1 | 15 | fe #740 (lead): deleted, folded into Manage tags |
| `features/chat/components/modals/ModalJoinGM.tsx` | 284 | 1 | 1 | 12 | **batch 2 (this PR)** |
| `features/noteAsk/NoteAskModal.tsx` | 284 | 1 | 1 | 2 | later batch |
| `components/ui/modal/ModalFrame.tsx` | 273 | 1 | 1 | 2 | later batch |
| `features/chat/components/modals/ModalRemindMe.tsx` | 254 | 1 | 1 | 6 | later batch |
| `features/notes/team-notes/modals/ModalTeamFolderName.tsx` | 254 | 1 | 1 | 0 | later batch |
| `features/notes/common/components/ModalExportFolder.tsx` | 223 | 1 | 1 | 1 | later batch |
| `components/layout/InstallBanner.tsx` | 217 | 1 | 1 | 5 | later batch |
| `features/admin/components/team/ModalRequestOwnership.tsx` | 211 | 1 | 1 | 8 | later batch |
| `components/editors/bnChatPreview.tsx` | 211 | 1 | 1 | 0 | later batch |
| `features/notes/my-notes/modals/ModalMoveToFolder.tsx` | 203 | 1 | 1 | 2 | later batch |
| `features/chat/components/modals/ModalAssignGMTags.tsx` | 195 | 1 | 1 | 3 | **batch 2 (this PR)** |
| `features/chat/components/modals/ModalShareMeetLink.tsx` | 155 | 1 | 1 | 11 | later batch |
| `features/tasks/components/sidebar/projects_subs/ModalMilestoneFolder.tsx` | 134 | 1 | 1 | 1 | later batch |
| `features/admin/components/modals/ModalCreateTeam.tsx` | 111 | 1 | 1 | 0 | later batch |
| `features/notes/my-notes/modals/ModalFolderName.tsx` | 105 | 1 | 1 | 2 | later batch |
| `components/layout/MentionGroupModal.tsx` | 86 | 1 | 1 | 1 | later batch |
| `features/spotlight/SpotlightSettingsModal.tsx` | 84 | 1 | 1 | 1 | later batch |
| `components/messageBody/ImageZoomModal.tsx` | 64 | 1 | 1 | 0 | later batch |
| `ModalProjectProfile` | 1694 -> 1513 | own dialog: `styles.bg` surface, own border + `styles.shadow`, radius 20, sticky 1.875rem gradient-text title, glow card (radius 16, two drop shadows), hover glow on the avatar, gradient edit buttons | `ModalFrame size="profile"` (1000px, full-screen below md), flat title, flat card (`surface.default`, thin border, `radius.md`), no glow, flat tinted buttons |
| `ModalGMProfile` | 1332 -> 1169 | same | same; the External chip is the frame's `headerAccessory` |
| `ModalTeamProfile` | 1260 -> 1092 | same, and a literal `zIndex: 10001` | same, on `PROFILE_MODAL_Z_INDEX` |
| `HistoryModal` | 756 -> 739 | Joy dialog with radius xl and its own header row | `ModalFrame size="lg"`, icon + title + close, header hairline, "Clear history" as the footer action |
| `SettingsModal` | 2099 -> 2070 | Joy dialog with radius xl, the whole dialog scrolled (header too) | `ModalFrame size="xl"`: the header stays, only the panel scrolls; tabs, width ladder, phone padding and bottom-bar clearance as before |

## 8. For batch 3 and later

`ModalUserProfile` (950) and `UserProfileStatus`, then the calendar, notes and Genos dialogs (`CalendarModal`, `CalendarEventModal`, `ModalImportMarkdown`,
`ModalNoteHistory`, `ModalNoteSharing`, `ModalTeamFolder*`, `ModalMoveToFolder`, `ModalFolderName`, `ModalExportFolder`, `GenosNoteEditor`, `ThreadAskModal`,
`NoteAskModal`, `SpotlightSettingsModal`), `ModalScheduledTodos`, `ModalCreateTaskFromTodo`, `ModalRemindMe`, `ModalShareMeetLink`, `ModalCreateTeam`,
`ModalRequestOwnership`, `ModalMilestoneFolder`, `SprintConfigDialog`, `SprintManagerDialog`, `NotificationPausePicker`, `InstallBanner`, `MentionGroupModal`,
`ImageZoomModal`, `UrlLinkModal`, `SignInForm`, `bnTaskPreview` / `bnChatPreview`; the frames embedded in `NoteSidebar`, `TaskTabBlock`, `TaskNodeCard`,
`TaskCreateAttachmentBlock` need carving out of their files. The picker bodies (`ACTaskSelector`, `AvatarWithStatus`) and `HistoryModal` / `SettingsModal`
bodies still carry their own literals.
