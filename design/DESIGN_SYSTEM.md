# Genos design system

Status: **P1 merged, P2 next** (MIP-1106). The tokens and the review page are in
`genos-frontend` (#709, #710); no other screen uses them yet. Live page:
`/workspace/design` (URL only, not in the navigation).

This document is the reference for the visual rules. The page shows them, and
the code in `genos-frontend/src/theme/tokens/` is what enforces them.

## Why

A survey of `genos-frontend` on 2026-11-07 (origin/main `87133450`) found:

- **Two color systems.** The Joy theme overrides only the `primary` ramp and
  one z-index. Type, radius, shadows, grays and backgrounds are Joy defaults,
  so each component restyles itself in `sx`. The Genos palette
  (`purplePalette.ts`, 7 themes) is imported by 63 of ~1,245 files.
- **Colors picked per mode in code.** 310 files branch on `isDark`. Of 2,875
  literal colors, 2,091 are black or white at some alpha: hand-made grays for
  surfaces, borders and text. The missing layer is **neutral roles**.
- **No scales.** About 65 text sizes (px, rem and bare numbers mixed), 37
  radii, 58 box-shadows, 65 transitions. 109 files use gradients and 69 use
  blur.
- **Visible result.** In the tasks table every cell competes: solid status
  pills, red-outlined tags, orange IDs, an orange flag on every row. The filter
  labels truncate to "Stat…". Chat, notes and inbox each have their own empty
  state.

![The tasks table today](img/today-tasks-table.jpg)

## Decisions (Ken, 2026-11-07)

1. **Mostly flat.** Solid surfaces and thin borders. The gradient survives only
   on the primary button and brand moments (Genos / Ask). Blur only on
   overlays.
2. **Real status colors.** Red, green, amber and blue for danger, success,
   warning and info, the same on every theme. This retires the old doctrine
   where purple's "danger" was magenta and its "success" was purple.
3. **All 7 color themes stay.** A contrast test covers every theme × mode;
   purple is checked by screenshot.
4. **References: Linear and Vercel Geist.** Quiet neutral chrome, a sparing
   accent, crisp contrast, dense layouts that work from the keyboard.

Decided at the P1 review (Ken, 2026-11-07):

5. **Typeface: Geist.** Chosen over Inter, which renders today only because
   BlockNote's stylesheet brings it. Japanese falls back to the system face.
6. **Density: 36px rows by default, switchable.** Settings offers Compact (32),
   Default (36) and Comfortable (44); the choice syncs across devices and
   re-points the row and control tokens.
7. **Tailwind is allowed** where it is the better tool. Its theme is built from
   the same tokens, so it can't drift from Joy components. App components stay
   on Joy.
8. **One shared component per family.** Task cards, editors, bubbles, sidebar
   rows, buttons, inputs, modals, menus: each becomes one token-based
   component, and every screen moves onto it.

## Principles

- **A component asks for a role, never a color.** `g.text.secondary`, not
  `#64748b` and not `isDark ? a : b`. Roles resolve per theme and mode in CSS.
- **Color carries meaning, so it is rare.** The accent marks the primary action,
  the selection and focus. Status hues mark status. Everything else is neutral.
- **One scale per property.** If a design needs a value that isn't on the
  scale, the scale gets a step; the call site doesn't get a literal.
- **Small things get small corners.** Radius follows component size.
- **Depth is quiet.** Surfaces are flat. Shadows sit under raised things only:
  buttons and inputs, menus, modals. No glow.
- **Motion answers an action.** One easing curve, three durations, none under
  reduced motion.

## Tokens

All tokens are CSS custom properties named `--g-*`. In code, use the `g`
object from `src/theme/tokens`:

```tsx
import { g, type, focusRing } from "../theme/tokens";

<Box sx={{ ...type("body-sm"), color: g.text.secondary, borderColor: g.border.default }} />
```

### How the colors are made

- **Neutrals** are generated in **OKLCH** from the accent's hue at very low
  chroma. Every theme's grays lean faintly toward its accent, and the steps look
  evenly spaced in every theme. This is the same idea as Linear's LCH theme
  generator, which derives a theme from a base color, an accent and contrast.
- **The accent** comes from the theme's Tailwind ramp. The stop is chosen **by
  contrast**: the brand stop is darkened until white text on it passes WCAG AA.
  Purple stays `#7c3aed`; amber, teal and emerald land one step darker than
  their 600.
- **Status colors** are fixed Tailwind red / green / amber / blue. Their text
  shade is chosen by contrast against every surface and against their own tint.
- **Translucent roles** (hover, borders, selected tint) stay translucent, so
  they work on any surface underneath.
- **Mode resolves in CSS.** Joy writes `data-joy-color-scheme` on `<html>` and
  the theme provider writes `data-theme`. Each theme × mode block keys on both.
  The same blocks match `[data-g-theme][data-g-mode]` on any element, which is
  how the review page previews a theme other than the active one.

![Every theme, light and dark](img/matrix.jpg)

### Color roles

| Role | Use |
| --- | --- |
| `bg` | Page canvas |
| `bg-subtle` | Sidebars, rails, insets |
| `surface` | Tables, cards, inputs |
| `surface-raised` | Menus, popovers, modals |
| `hover`, `active` | Hovered and pressed items (translucent) |
| `border-subtle`, `border`, `border-strong` | Row dividers; inputs, cards, chips; hovered inputs |
| `text` | Titles, body (AA) |
| `text-secondary` | Labels, descriptions (AA) |
| `text-tertiary` | IDs, timestamps, placeholders. 3:1, so it never carries the only copy of anything |
| `text-disabled` | Disabled controls only |
| `accent`, `accent-hover`, `accent-fg` | Solid accent fill and the text on it |
| `accent-text` | Links, selected labels, accent icons (AA on every surface and on its own selected tint) |
| `accent-subtle`, `accent-border` | Selected row or nav item |
| `focus` | The focus ring (`focusRing`) |
| `brand-gradient` | Primary button and Genos moments only |
| `danger` / `success` / `warning` / `info` + `-solid`, `-solid-fg`, `-text`, `-subtle`, `-border` | Status, the same on every theme |
| `scrim`, `shadow-sm/md/lg` | Overlay backdrop; depth |

![Color roles with their contrast ratios](img/color-roles.jpg)

### Scales

| Scale | Steps |
| --- | --- |
| Type | `h1` 32/40 · `h2` 24/32 · `h3` 20/28 · `h4` 17/24 · `title-lg/md/sm` 16, 14, 13 · `body-lg/md/sm/xs` 16, 14, 13, 12 · `caption` 11 |
| Weights | 400, 500, 600 (700 retired) |
| Radius | xs 4 (tags) · sm 6 (buttons, inputs, nav) · md 8 (cards, menus) · lg 12 (modals) · full |
| Spacing | 4px grid: 2, 4, 6, 8, 12, 16, 20, 24, 32, 40, 48 |
| Controls | sm 28 · md 32 · lg 36 |
| Rows | compact 32 · default 36 · comfortable 44 |
| Motion | fast 120ms (hover, press) · base 180ms (menus, tabs) · slow 260ms (modals); one curve `cubic-bezier(0.2, 0, 0, 1)` |

The type levels keep Joy's names, so `level="body-sm"` keeps its meaning when
P2 maps them. Lists, tables and sidebars read at 13px; messages and
descriptions at 14px.

![Type scale, English and Japanese](img/type.jpg)

## Components (first set)

The review page renders these from the tokens alone. They become Joy component
defaults (P2) and shared primitives (P3).

- **Task row:** 36px, status color in the icon only, quiet IDs, priority only
  when set.
- **Filter chip:** field plus value. The bar wraps instead of truncating. Only
  an active filter carries the accent.
- **Buttons:** primary (gradient), secondary, ghost, danger; sizes 28/32/36.
- **Input:** white field, one border, the accent only on focus.
- **Status label and tag:** tags are neutral chips with the tag's color as a dot.
- **Navigation item:** selected is the accent's quiet tint, not a filled pill.
- **Empty state:** one design for every surface: a neutral icon, one line of
  title, one line of direction, at most one action.

![Components, light](img/components-light.jpg)
![Components, dark](img/components-dark.jpg)

Phone width and Arabic (right-to-left) were checked by screenshot:

![Phone, 390px](img/phone.jpg)
![Arabic, right-to-left](img/rtl.jpg)

## Verification

- `src/__tests__/designTokens.test.ts` checks every theme × mode:
  - text and secondary text reach 4.5:1 on every surface, also while hovered;
  - tertiary text reaches 3:1;
  - text on the accent and on both gradients reaches 4.5:1;
  - accent text reaches 4.5:1 on every surface and on its selected tint;
  - the focus ring reaches 3:1;
  - status text and fills pass AA.

  It also checks that purple keeps `#7c3aed`, that status colors are identical
  across themes, and that every block defines every role.
- `src/__tests__/designSystemPage.test.tsx` checks the page wiring (sections,
  the 14 cells, preview without saving the theme, per-cell Joy bridge).
- Screenshots: purple light and dark at 1440 and 390, and `ar`.

## Rollout

| Phase | What | Visible change |
| --- | --- | --- |
| P1 | Tokens, contrast test, review page, this doc | None (new page only) |
| P2 | Install the tokens at boot; Joy theme takes type, radius, shadows, focus and component defaults from them; palette gradients flattened; chosen typeface loaded | The whole app at once, in one reviewed PR |
| P3 | One shared component per family (see below); one icon set (MUI Rounded); the task table moves off MUI Material | Where adopted |
| P4 | Pilot: tasks table and filter bar, approved by Ken before the sweeps | Tasks |
| P5 | Sweeps by area: shell, tasks, chat, notes, inbox, Genos, calendar, settings, mobile. Each removes literals and `isDark` branches | Per area |
| P6 | UX flows: empty, loading and error states, undo, shortcuts, density, mobile parity | Per flow |
| P7 | Guardrails: a ratchet test on literal colors per feature, skill and doc updates | None |

### Component families (from the 2026-11-07 inventory)

| Family | Today | Becomes | Task |
| --- | --- | --- | --- |
| Status / priority / tags | ~10 color maps, duplicate chips | one meta source + `StatusLabel`, `PriorityIcon`, `Tag` | MIP-1122 |
| Task representations | ~12 (table, board, mobile, dashboard, milestone, diagram, chat card, hover card) | `TaskCard` / `TaskListItem` variants | MIP-1123, MIP-1124 |
| Modals | 88 hand-built frames, ~10 copy-pasted delete modals, 3 confirm bases | `ModalFrame`, `ConfirmDialog` | MIP-1125, MIP-1126 |
| Sidebar rows | ~20 (heights 28–60, gradient vs tint selection) | `NavItem`, `SectionHeader` | MIP-1127 |
| Menus | MoreMenu, ~20 raw Joy menus, MUI Material menus | one menu | MIP-1128 |
| Buttons, inputs | gradient buttons, ~52 clickable boxes, 7 search boxes, hand-rolled title edits | Joy defaults, `SearchField`, `InlineTitleEdit` | MIP-1129 |
| Bubbles | 7+ renderers | `Bubble` | MIP-1130 |
| Editors | 13 BlockNote wrappers | `GenosEditor` factory, token-styled chrome | MIP-1131 |
| Feedback | 4 `EmptyState`s, 45 raw spinners, 13 toast placements, custom tab strips | `EmptyState`, `Skeleton`, one toast host, `TabStrip` | MIP-1132 |
| Avatars | good base, 29 raw Joy Avatars | the shared avatars only | MIP-1133 |

Related: MIP-1107 fixed a crash this work found. With the app in Arabic, any
`::placeholder` style threw, because the RTL Emotion cache used a stylis
prefixer from a different stylis version than Emotion's own.
