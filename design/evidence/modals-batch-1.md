# Modals batch 1: profile, history and settings frames on `ModalFrame`

Frontend PR: genos-tech/genos-frontend, branch `modals-batch-1-profile-history-settings`
(the first batch of MIP-1126; later batches follow, the last one closes the task).
Screenshots come from the local stack (purple theme, the dev user, Vite dev server),
the same scripts before and after; before = `origin/main` at `ed1b29fd`.

## 1. Inventory of hand-built modal frames (all of `src/`)

Found with `grep -rlE '<ModalDialog|<Modal\b|<Dialog\b|<Drawer' src --include=*.tsx`
(tests excluded): **67 files, 67 `<ModalDialog>` frames, 68 `<Modal>`**, besides
the dialogs already on `ModalFrame` / `ConfirmDialog` (4 + 26 files, MIP-1125).
The task text said "about 75": the 67 are the hand-built frames still in the tree;
the difference is the ones MIP-1125 already moved. A file can hold several frames
(`UserProfileStatus`, `CalendarModal` hold 2), and a few "frames" are one small
dialog inside a big non-modal file (`NoteSidebar` 2260 lines, `TaskTabBlock`,
`TaskNodeCard`). Three more (`ModalNoteHistory`, `ModalNoteSharing`,
`MobileAccountSheet`) are `<Modal>` with their own sheet and no `<ModalDialog>`.

*Own-surface lines* is a rough count of lines in the whole file matching
`linear-gradient|boxShadow|borderRadius|headerGradient|styles.bg|styles.shadow`.
It includes the body, so it overstates the frame; and a gradient that arrives
through a style object (`styles.bg`, `headerGradient`) is only caught by the last
three patterns. Read it as "where the weight is", not as a count of frames.

| File | Lines | `<Modal>` | `<ModalDialog>` | Own-surface lines* | Status |
| --- | ---: | ---: | ---: | ---: | --- |
| `features/notes/common/components/NoteSidebar.tsx` | 2260 | 1 | 1 | 1 | frame embedded in a large non-modal file |
| `components/layout/SettingsModal.tsx` | 2090 | 1 | 1 | 24 | **batch 1 (this PR)** |
| `features/admin/components/modals/ModalProjectProfile.tsx` | 1694 | 1 | 1 | 25 | **batch 1 (this PR)** |
| `features/chat/components/modals/ModalGMProfile.tsx` | 1332 | 1 | 1 | 27 | **batch 1 (this PR)** |
| `features/admin/components/modals/ModalTeamProfile.tsx` | 1260 | 1 | 1 | 27 | **batch 1 (this PR)** |
| `features/tasks/components/contents/base/TaskTabBlock.tsx` | 1209 | 1 | 1 | 23 | frame embedded in a large non-modal file |
| `features/admin/components/modals/ModalUserProfile.tsx` | 950 | 1 | 1 | 23 | later batch |
| `features/tasks/diagram/components/TaskNodeCard.tsx` | 879 | 1 | 1 | 20 | frame embedded in a large non-modal file |
| `features/admin/components/modals/sub/UserProfileStatus.tsx` | 878 | 2 | 2 | 4 | later batch |
| `features/calendar/components/CalendarModal.tsx` | 830 | 2 | 2 | 1 | later batch |
| `features/chat/components/sidebar/activity/chatListItemForActivity.tsx` | 809 | 1 | 1 | 0 | lead-owned, not touched |
| `components/layout/HistoryModal.tsx` | 756 | 1 | 1 | 3 | **batch 1 (this PR)** |
| `features/integrations/components/CalendarEventModal.tsx` | 726 | 1 | 1 | 0 | later batch |
| `features/admin/components/SignInForm.tsx` | 720 | 1 | 1 | 20 | later batch |
| `features/tasks/components/table/SavedFiltersMenu.tsx` | 707 | 1 | 2 | 9 | lead-owned, not touched |
| `features/tasks/components/modals/ModalCreateProject.tsx` | 648 | 1 | 1 | 17 | later batch |
| `features/chat/components/modals/ModalCreateGM.tsx` | 646 | 1 | 1 | 18 | later batch |
| `features/tasks/diagram/components/ModalTaskDiagram.tsx` | 605 | 1 | 1 | 13 | later batch |
| `features/notes/common/components/ModalImportMarkdown.tsx` | 603 | 1 | 1 | 1 | later batch |
| `features/tasks/components/modals/ModalCustomizeTaskFields.tsx` | 581 | 1 | 1 | 14 | later batch |
| `features/chat/components/modals/ModalAddMembers.tsx` | 580 | 1 | 1 | 17 | later batch |
| `features/tasks/components/modals/ModalManageCustomFields.tsx` | 572 | 1 | 1 | 4 | later batch |
| `components/editors/genos/GenosNoteEditor.tsx` | 567 | 1 | 1 | 0 | later batch |
| `features/admin/components/projectLabels/ModalManageProjectLabels.tsx` | 559 | 1 | 1 | 10 | later batch |
| `features/tasks/components/modals/ModalManageTaskTemplates.tsx` | 547 | 1 | 1 | 15 | later batch |
| `features/tasks/components/modals/ModalManageDependencies.tsx` | 542 | 1 | 1 | 14 | later batch |
| `features/chat/components/todo/ModalScheduledTodos.tsx` | 513 | 1 | 1 | 2 | later batch |
| `features/tasks/components/modals/ModalManageTags.tsx` | 503 | 1 | 1 | 12 | later batch |
| `features/notes/common/components/ModalNoteHistory.tsx` | 490 | 1 | 0 | 2 | later batch |
| `features/notes/team-notes/modals/ModalTeamFolderMembers.tsx` | 488 | 1 | 1 | 0 | later batch |
| `components/editors/bnTaskPreview.tsx` | 484 | 1 | 1 | 0 | later batch |
| `features/tasks/components/table/TaskTableColumnSettings.tsx` | 481 | 1 | 1 | 2 | lead-owned, not touched |
| `features/tasks/sprint-milestone/components/SprintConfigDialog.tsx` | 473 | 1 | 1 | 2 | later batch |
| `features/chat/components/modals/ModalCreateMDM.tsx` | 471 | 1 | 1 | 15 | later batch |
| `features/threadAsk/ThreadAskModal.tsx` | 456 | 1 | 1 | 2 | later batch |
| `features/notes/common/components/ModalNoteSharing.tsx` | 453 | 1 | 0 | 3 | later batch |
| `features/tasks/components/contents/base/TaskCreateAttachmentBlock.tsx` | 438 | 1 | 1 | 14 | later batch |
| `features/tasks/sprint-milestone/components/SprintManagerDialog.tsx` | 438 | 1 | 1 | 2 | later batch |
| `features/chat/components/todo/ModalCreateTaskFromTodo.tsx` | 418 | 1 | 1 | 0 | later batch |
| `features/admin/components/modals/ModalInviteMembers.tsx` | 412 | 1 | 1 | 13 | later batch |
| `features/tasks/components/modals/ModalJoinProject.tsx` | 407 | 1 | 1 | 15 | later batch |
| `features/notes/team-notes/modals/ModalTeamFolderTags.tsx` | 377 | 1 | 1 | 1 | later batch |
| `components/layout/MobileAccountSheet.tsx` | 375 | 0 | 0 | 1 | later batch |
| `features/chat/components/modals/ModalManageGMTags.tsx` | 347 | 1 | 1 | 4 | later batch |
| `components/ui/misc/ModalTransferOwner.tsx` | 343 | 1 | 1 | 13 | later batch |
| `services/notifications/NotificationPausePicker.tsx` | 338 | 1 | 1 | 0 | later batch |
| `features/chat/components/todo/ModalManageTodoTags.tsx` | 337 | 1 | 1 | 3 | later batch |
| `components/modals/UrlLinkModal.tsx` | 296 | 1 | 1 | 3 | later batch |
| `features/tasks/components/modals/ModalCreateTag.tsx` | 286 | 1 | 1 | 15 | later batch |
| `features/chat/components/modals/ModalJoinGM.tsx` | 284 | 1 | 1 | 12 | later batch |
| `features/noteAsk/NoteAskModal.tsx` | 284 | 1 | 1 | 2 | later batch |
| `components/ui/modal/ModalFrame.tsx` | 273 | 1 | 1 | 2 | later batch |
| `features/chat/components/modals/ModalRemindMe.tsx` | 254 | 1 | 1 | 6 | later batch |
| `features/notes/team-notes/modals/ModalTeamFolderName.tsx` | 254 | 1 | 1 | 0 | later batch |
| `features/notes/common/components/ModalExportFolder.tsx` | 223 | 1 | 1 | 1 | later batch |
| `components/layout/InstallBanner.tsx` | 217 | 1 | 1 | 5 | later batch |
| `features/admin/components/team/ModalRequestOwnership.tsx` | 211 | 1 | 1 | 8 | later batch |
| `components/editors/bnChatPreview.tsx` | 211 | 1 | 1 | 0 | later batch |
| `features/notes/my-notes/modals/ModalMoveToFolder.tsx` | 203 | 1 | 1 | 2 | later batch |
| `features/chat/components/modals/ModalAssignGMTags.tsx` | 195 | 1 | 1 | 3 | later batch |
| `features/chat/components/modals/ModalShareMeetLink.tsx` | 155 | 1 | 1 | 11 | later batch |
| `features/tasks/components/sidebar/projects_subs/ModalMilestoneFolder.tsx` | 134 | 1 | 1 | 1 | later batch |
| `features/admin/components/modals/ModalCreateTeam.tsx` | 111 | 1 | 1 | 0 | later batch |
| `features/notes/my-notes/modals/ModalFolderName.tsx` | 105 | 1 | 1 | 2 | later batch |
| `components/layout/MentionGroupModal.tsx` | 86 | 1 | 1 | 1 | later batch |
| `features/spotlight/SpotlightSettingsModal.tsx` | 84 | 1 | 1 | 1 | later batch |
| `components/messageBody/ImageZoomModal.tsx` | 64 | 1 | 1 | 0 | later batch |

Lead-owned files (`SavedFiltersMenu`, `TaskTableColumnSettings`, the sidebar row
`chatListItemForActivity`) were not touched.

## 2. What changed (batch 1)

| Modal | Lines | What it was | What it is |
| --- | ---: | --- | --- |
| `ModalProjectProfile` | 1694 -> 1513 | own dialog: `styles.bg` surface, own border + `styles.shadow`, radius 20, sticky 1.875rem gradient-text title, glow card (radius 16, two drop shadows), hover glow on the avatar, gradient edit buttons | `ModalFrame size="profile"` (1000px, full-screen below md), flat title, flat card (`surface.default`, thin border, `radius.md`), no glow, flat tinted buttons |
| `ModalGMProfile` | 1332 -> 1169 | same | same; the External chip is the frame's `headerAccessory` |
| `ModalTeamProfile` | 1260 -> 1092 | same, and a literal `zIndex: 10001` | same, on `PROFILE_MODAL_Z_INDEX` |
| `HistoryModal` | 756 -> 739 | Joy dialog with radius xl and its own header row | `ModalFrame size="lg"`, icon + title + close, header hairline, "Clear history" as the footer action |
| `SettingsModal` | 2099 -> 2070 | Joy dialog with radius xl, the whole dialog scrolled (header too) | `ModalFrame size="xl"`: the header stays, only the panel scrolls; tabs, width ladder, phone padding and bottom-bar clearance as before |

Every export, prop and behavior is kept. Layers are kept exactly: the profile
modals stay on `PROFILE_MODAL_Z_INDEX` (10001), so everything they raise (add
members, user profile, confirms) still derives from it; Settings and History
passed no layer and sat at Joy's modal layer, which is now written as
`theme.zIndex.modal` (1300 in both, measured). Wording is unchanged (one new
string is not needed; History keeps its own close label through the new
`closeLabel` prop).

`ModalFrame` got narrow typed props instead of an `sx` passthrough, so a migrated
modal cannot bring back its own gradient, shadow or radius: `size="xl"` (550 / 700 /
920) and `"profile"` (1000), `flush`, `headerDivider`, `headerAccessory`,
`fullScreenOnMobile`, `clearBottomBar`, `closeLabel`. Existing callers are unchanged.

Ratchet (`design-ratchet-baseline.json`, 13 counts lowered, none raised):
`features/admin` literals 66 -> 56, isDark ternaries 80 -> 52, gradients 27 -> 17,
brand vars 112 -> 64, heavy weights 25 -> 19, backdrop-filter 21 -> 19;
`features/chat` isDark 294 -> 279, gradients 95 -> 87, brand vars 359 -> 333,
heavy weights 18 -> 15, backdrop-filter 13 -> 12, literals 474 -> 471;
`components/layout` isDark 102 -> 100. The three profile files now contain 0
`isDark` and 0 literal colors / gradients (they had 15-16 and 24-29).

## 3. Before and after

### Settings

| | Before | After |
| --- | --- | --- |
| light 1440 | ![](modals-batch-1/before-settings-light-1440.jpg) | ![](modals-batch-1/after-settings-light-1440.jpg) |
| dark 1440 | ![](modals-batch-1/before-settings-dark-1440.jpg) | ![](modals-batch-1/after-settings-dark-1440.jpg) |

### History

| | Before | After |
| --- | --- | --- |
| light 1440 | ![](modals-batch-1/before-history-light-1440.jpg) | ![](modals-batch-1/after-history-light-1440.jpg) |
| dark 1440 | ![](modals-batch-1/before-history-dark-1440.jpg) | ![](modals-batch-1/after-history-dark-1440.jpg) |

### Team profile

| | Before | After |
| --- | --- | --- |
| light 1440 | ![](modals-batch-1/before-team-profile-light-1440.jpg) | ![](modals-batch-1/after-team-profile-light-1440.jpg) |
| dark 1440 | ![](modals-batch-1/before-team-profile-dark-1440.jpg) | ![](modals-batch-1/after-team-profile-dark-1440.jpg) |

### Project profile

| | Before | After |
| --- | --- | --- |
| light 1440 | ![](modals-batch-1/before-project-profile-light-1440.jpg) | ![](modals-batch-1/after-project-profile-light-1440.jpg) |
| dark 1440 | ![](modals-batch-1/before-project-profile-dark-1440.jpg) | ![](modals-batch-1/after-project-profile-dark-1440.jpg) |

### Group message profile

| | Before | After |
| --- | --- | --- |
| light 1440 | ![](modals-batch-1/before-gm-profile-light-1440.jpg) | ![](modals-batch-1/after-gm-profile-light-1440.jpg) |
| dark 1440 | ![](modals-batch-1/before-gm-profile-dark-1440.jpg) | ![](modals-batch-1/after-gm-profile-dark-1440.jpg) |


### Phone (390, dark)

| | Before | After |
| --- | --- | --- |
| Settings | ![](modals-batch-1/before-m-settings-dark-390.jpg) | ![](modals-batch-1/after-m-settings-dark-390.jpg) |
| Team profile | ![](modals-batch-1/before-m-team-profile-dark-390.jpg) | ![](modals-batch-1/after-m-team-profile-dark-390.jpg) |
| Group profile | ![](modals-batch-1/before-m-gm-profile-dark-390.jpg) | ![](modals-batch-1/after-m-gm-profile-dark-390.jpg) |

### Arabic (RTL, light, 1440)

| | Before | After |
| --- | --- | --- |
| Settings | ![](modals-batch-1/before-settings-light-1440-ar.jpg) | ![](modals-batch-1/after-settings-light-1440-ar.jpg) |
| History | ![](modals-batch-1/before-history-light-1440-ar.jpg) | ![](modals-batch-1/after-history-light-1440-ar.jpg) |
| Project profile | not captured (the scene's click missed) | ![](modals-batch-1/after-project-profile-light-1440-ar.jpg) |

## 4. How it was checked

- Same Playwright scenes before and after, light and dark at 1440, dark and
  light at 390 for Settings / team / group profile, `ar` for Settings, History
  and the project profile. Not captured: History on a phone (I did not find its
  entry point in the mobile Account sheet), the team and group profile in `ar` (their entry
  clicks are localized/timing-sensitive in the script).
- Popups inside the frame (the new events fence at the portal): in Settings
  the theme Select opens, its first option is the top element, a click
  elsewhere in the dialog closes it, Escape closes the popup. In the team
  profile the member role Select opens above the dialog and closes on an outside
  click with the dialog staying open. Escape with a popup open also closes
  the dialog; that is the same on `origin/main` (measured), so it is not
  a regression.
- Tests: `ModalFrame.test.tsx` pins the new props (width ladders, full-screen,
  bottom inset, flush, divider, accessory, no gradient or second shadow);
  `ModalFrameMigrationBatch1.test.ts` pins that each migrated file renders through
  `ModalFrame`, has no `<ModalDialog>`/`<Modal>`/gradient/blur, and that the
  profile modals use `PROFILE_MODAL_Z_INDEX` and tokens; the group profile,
  History and Settings tests also assert the rendered layer (10001 / 1300 / 1300),
  the name, the flat surface (one `shadow-lg`, no gradient) and that a click
  inside does not reach the opener. Mutation-checked: replacing each
  `zIndex` with a literal turns the matching tests red.

## 5. Bugs found by looking, and limits

- The Owner name and email in the team and project profile are sometimes blank
  in the script's screenshots. It also happens on unmodified `origin/main`
  (measured: the owner's entry in `teamMemberProfiles` is not there yet when
  the modal opens). Not caused by this change; not fixed.
- The group profile's title is a hard-coded English string ("Group Message
  Profile - name"); the team and project ones are localized. Left as is (a new
  string would need all seven locales).
- On a phone the role chip (OWNER / VIEWER) in the member rows is clipped at
  the edge. Same before and after; not fixed.
- Settings on a phone: the header is inset 20px, the panel below 12px (the old
  dialog used 12px for both); the panel keeps the old width, which was the point.
- The frames are flat; the **bodies** of the five still carry old literals where
  they were not frame-related: `HistoryModal` rows (37 `isDark` ternaries, 16
  literals), `SettingsModal` sections (6, 4). The three profile modals' bodies
  are clean. A body pass for History and Settings is a follow-up.
- Stacking from the task diagram, the UrlLinkModal and the note modals was not
  re-verified: the five modals keep the layers they had, and none of them is
  opened from those hosts except through header avatars that open the profile
  modals at 10001 (behind a 13200 preview, as before).
- jsdom cannot check layout; layout was judged from the screenshots above.

## 6. Modals that remain (for the later batches)

Everything in the inventory table marked "later batch". In the order the task
asks: the create/manage modals (tags, labels, templates, members:
`ModalCreateProject`, `ModalCreateGM`, `ModalCreateMDM`, `ModalAddMembers`,
`ModalManageTags`, `ModalCreateTag`, `ModalManageProjectLabels`,
`ModalManageTaskTemplates`, `ModalManageCustomFields`,
`ModalCustomizeTaskFields`, `ModalManageDependencies`, `ModalInviteMembers`,
`ModalJoinProject`, `ModalJoinGM`, `ModalTransferOwner`, `ModalManageGMTags`,
`ModalAssignGMTags`, `ModalManageTodoTags`), then `ModalUserProfile` (950) and its
`UserProfile*` sub-files, then the calendar / notes / Genos dialogs. The
files in the "embedded" rows need their frame carved out of a big file.
