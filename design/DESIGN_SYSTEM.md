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
| `text` | Titles, body (AA). Dark lightness 0.97 since MIP-1388 (was 0.955), so the received dark bubble's body text can read as it did on its old hex |
| `text-secondary` | Labels, descriptions (AA) |
| `text-tertiary` | IDs, timestamps, placeholders: the quietest text. 4.5:1 on every resting surface, at least 3:1 while hovered |
| `text-disabled` | Disabled controls only |
| `accent`, `accent-hover`, `accent-fg` | Solid accent fill and the text on it |
| `accent-text` | Links, selected labels, accent icons (AA on every surface and on its own selected tint) |
| `link`, `link-visited`, `link-hover` | Links, quote bars and code ink inside chat bubbles and comments (MIP-1317). Dark 9.5:1 or more, light AA, on every bubble fill, per theme |
| `text-quote` | Quoted text in a bubble: dimmer than `text`, 7:1 (light) / 9.5:1 (dark) on every bubble fill |
| `text-code` | Inline code in a chat bubble, inbox preview or comment, over the `active` wash (MIP-1388, MIP-1454). Dark: the warning amber lightened until 7.4:1 on every bubble fill; light: a pink walked darker until it reads 4.5:1 on every bubble fill, per theme (it was the hex `#be185d` in `App.css`) |
| `text-code-sent` | Inline code in the viewer's own (sent) bubble (MIP-1454). Dark: `warning-text`; light: the accent family walked darker until it reads 4.5:1 on the chip over every bubble fill (it was 3.9-4.7:1 in purple, teal and emerald) |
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

## Loading feedback

A click or a wait never leaves the screen unchanged. Pick by what the person
is looking at:

| Moment | Feedback |
| --- | --- |
| A button or row was clicked | That control's own `loading` (or a small spinner in the row), disabled until the result is on screen. It answers at once. |
| A list or card is filling | Its frame at once, with `SkeletonRows` or `SkeletonLines` |
| A pane, dialog or page is loading | `Spinner` or the pulsing dots, with a caption |
| A wait with no visible control (team switch, a lazy dialog's first download, a menu item that fetches) | The top progress bar: `trackPending()` |
| A full-screen transition | `InitialLoad` / `LoadingIndicator` |

Everything except the clicked control waits 150 ms before it shows, so a fast
action never flashes. Reduced motion gets a slow fade instead of movement.
Announce the wait (`role="status"`, `role="progressbar"` or `aria-busy`). A
failure always ends the wait, with a toast or an inline error.

## Narrow screens and text size (MIP-1851)

A phone at 200% text size gives a layout about 195 CSS px wide (a 390 px
phone). The supported minimum for the **public pages** is that width: they do
not scroll sideways at 1440, 390, 320, 240 or 195 CSS px, in Japanese and
English, in light mode (dark mode was checked on the home and developers
pages). Measured in a browser on each public route: no horizontal overflow,
no header control outside the screen or overlapping another.

- Below 480 px the language switch moves from the header into the menu.
- Below 360 px the wordmark drops to the logo mark. The link keeps the name
  "Genos" for assistive technology.
- Header controls are at least 24 × 24 px; on a touch screen (`pointer: coarse`)
  they are 44 × 44 px.
- The app's body has a minimum width on phones (`index.css`). The public pages
  lift it while they are mounted (`body.lp-body`), so they reflow to 195 px.
  The **signed-in app** keeps its own floor: 320 CSS px, see the next section
  ([#MIP-1855](task:2904), [#MIP-1927](task:2976)).

Not measured: a real phone at 200% system text (only the layout width was
emulated), and screen readers at these widths.

## Signed-in app: supported minimum (MIP-1855)

The signed-in app is supported down to **320 CSS px** (the WCAG 1.4.10 reflow
width). The layout floor is `--min-width: 320px`, set once on `:root` in
`index.css` (the phone media rule that repeated it did nothing and is gone). The
body and the app shell both honour it, so a window narrower than 320 px gets
the whole 320 px layout and scrolls sideways as one piece, with no blank strip.

Measured in a browser, signed in on the demo workspace, chat screen
([#MIP-1927](task:2976)): at 320, 390 and 1440 px (English; 320 and 390 also in
Japanese) no page overflow and no control outside the screen. Before the fix,
on a touch phone (`pointer: coarse`, 44 px tabs) the chat sidebar's tab row
needed about 357 px, so its "More options" menu was clipped by the sidebar's
edge at 320 px. The row now wraps: the Unread chip and the menu move to a second
line, right-aligned. The chat row itself already fit (its trailing group
stays inside the row), so it was not changed.

- Earlier screens (home, tasks, notes, inbox, plans) were checked at 320 px in
  [#MIP-1855](task:2904); they were not re-measured here.
- At 280 CSS px the page scrolls sideways by 40 px (the shell is 320 px wide, the
  same as the body); every control is inside that 320 px layout and reachable by
  scrolling. At 195 px the same holds, with 125 px of sideways scroll (not
  re-measured).
- Not done: reflowing the app to a 195 px window. The notes folder label, the
  desktop-notification banner (its close button sits at 308 px) and the chat
  activity badge would need rework. That is a UI decision, not a fix.

## Verification

- `src/__tests__/designTokens.test.ts` checks every theme × mode:
  - text and secondary text reach 4.5:1 on every surface, also while hovered;
  - tertiary text reaches 4.5:1 on every resting surface, 3:1 while hovered, and stays quieter than secondary text;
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

## Guardrails (MIP-1137)

The migration is one-way. A test counts the old patterns per area and fails if any
count goes **up**, so each sweep keeps what it removed and new code cannot bring the
old look back. Counts that fall pass silently.

- Guard: `genos-frontend/src/__tests__/designRatchet.test.ts` (runs in the normal
  `frontend-test` job, about a second).
- Baseline: `genos-frontend/scripts/design-ratchet-baseline.json`.
- Counting and the update script: `genos-frontend/scripts/design-ratchet.mjs`
  (header lists every rule and known limit).

### Component rules

These are what the counts enforce, and what reviewers should ask for:

1. **Use the shared components** (`Button`, chips, modal shells, `UserAvatar`, menus,
   `EmptyState`, ...). Do not re-style a one-off copy. Joy UI, not `@mui/material`.
2. **Tokens only.** A component asks for a role (`g.text.secondary`,
   `g.surface.*`); it never writes a hex, an `rgba(<digits>)`, a numeric brand var
   or an `isDark ? a : b`. The token layer already switches with the mode.
3. **Density-aware.** Rows take their height and padding from the density token
   (`g.row.current`, when available), not a hard-coded size.
4. **Flat surfaces, quiet depth.** Gradient only on the primary `Button` and Genos
   moments, from tokens. No blur on regular surfaces. Weights 400 / 500 / 600.

### Settings need a manual entry (MIP-2332)

A new or changed setting (a Settings tab, or a row inside one) ships with its manual
entry **in the same PR**. The user manual is how people, the in-app guide notes and
Genos's help answers learn where a setting lives, so a setting without an entry does
not exist for them.

- **Where it lives:** `genos-frontend/src/manual/`. `settingsMap.ts` has one entry per
  tab and per row (who can change it, plan, default, server switch); the text is
  Markdown in `src/manual/en/*.md`, and a topic lists the map ids it explains in its
  `settings:` front matter. Labels are not copied: the map points at the i18n string
  the tab already shows.
- **What to do:** give a new `SettingRow` a guide id and add that id to
  `settingsMap.ts`; describe it in the topic that explains it; run
  `npm run manual:export` and commit the regenerated `manual.en.json`.
- **Who follows:** the generated JSON is the single copy. The genos-api guide notes use
  a vendored copy refreshed by a sync script (genos-api
  [#1237](https://github.com/genos-tech/genos-api/pull/1237), open at the time of
  writing), and the help tool reads the same copy, so never edit either by hand.
- **What enforces it:** `settingsGuideMapMIP2320` (a rendered setting with no map entry,
  or an entry nothing renders, fails), `manualSourceMIP2321` (the manual and the map
  agree) and `npm run manual:check` (the committed JSON is current). The tests catch a
  missing entry; this rule is why it is there and how to fix it.

Merged in [genos-frontend #1337](https://github.com/genos-tech/genos-frontend/pull/1337)
(the map and its test) and [genos-frontend #1339](https://github.com/genos-tech/genos-frontend/pull/1339)
(the manual source).

### What is counted

Occurrences in source with comments removed, per area. An area is `features/<name>`,
`components/<name>`, or `other` (App.tsx, hooks, services, utils, context,
`index.css`, and files directly in `src/components` or `src/features`).

| Metric | Counts | Does not count |
| --- | --- | --- |
| `literalColors` | `#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa`; `rgb(` / `rgba(` followed by a digit | `rgba(var(--x-rgb), .2)`, `rgba(${r}, ...)`, named colors, `hsl()`, `color-mix()` |
| `isDarkTernaries` | `isDark ? a : b` (also line-broken); `mode === "dark" ? a : b` (also `"light"`, `!==`) | `isDark?: boolean`, `isDark?.x`, `isDark ?? y`, `isDarkMode ? ...` |
| `gradients` | `linear-gradient`, `radial-gradient`, `conic-gradient` (and `repeating-`) | `var(--g-gradient-primary)` and other tokens |
| `brandVars` | `--gp-brand-NNN`, `--gp-brandalt-NNN`, with or without `var(` | the role tokens (`--g-*`) |
| `heavyFontWeights` | `fontWeight` / `font-weight` of 700, 800, 900, bold, bolder, also inside a ternary | 400 / 500 / 600; Joy's named `fontWeight="xl"` (= 700) is missed |
| `backdropFilter` | `backdropFilter` / `backdrop-filter` (the `-webkit-` twin never counts twice) | |
| `muiMaterial` | imports from `@mui/material` and its sub-paths | `@mui/icons-material` |

Scanned: `.ts .tsx .js .jsx .mjs .cjs .mts .cts .css` under `src/`. Not scanned:
`src/__tests__`, any `__tests__` / `__mocks__`, `*.test.*`, `*.spec.*`, `*.d.ts`,
`src/theme/**` (the token layer owns the literals), `src/features/designSystem/**`
(the gallery shows raw values on purpose), `src/lp/**` (marketing pages),
`src/i18n/locales/**`.

Comment stripping is a small scanner, not a parser. A color named in a comment does not
count. Known limits (each affects only the line involved): `/* */` comments inside a
css`...` template literal are template text to JS and are counted; `//` in JSX text
outside quotes is read as a comment.

### The baseline today

Taken on `main` after the token work (MIP-1118), 2026-11-07, 20 areas. These totals
are what sweeps push down; the numbers in `design-ratchet-baseline.json` are the source
of truth.

| Metric | Total | Files | Largest areas |
| --- | --- | --- | --- |
| `literalColors` | 3746 | 259 | `features/tasks` 1840, `features/chat` 634, `features/notes` 407 |
| `isDarkTernaries` | 2097 | 291 | `features/tasks` 921, `features/chat` 415, `features/notes` 238 |
| `brandVars` | 1255 | 125 | `features/tasks` 440, `features/chat` 430, `features/notes` 136 |
| `gradients` | 474 | 96 | `features/tasks` 140, `features/chat` 135, `features/notes` 67 |
| `heavyFontWeights` | 265 | 128 | `features/tasks` 125, `features/agentQA` 40, `features/admin` 25 |
| `backdropFilter` | 80 | 69 | `features/admin` 21, `features/tasks` 17, `features/chat` 14 |
| `muiMaterial` | 17 | 7 | `features/tasks` 16 |

Earlier hand counts were lower for `isDarkTernaries` because a single-line grep misses
the form prettier produces for long ternaries (`isDark` and `? a : b` on separate
lines): 947 on one line plus 891 broken across lines, plus 259 `mode === "dark"` forms.

### How to lower it

A sweep PR (or any PR that removes old patterns) does:

1. Replace the literals with roles / shared components.
2. `npm run ratchet:update` in `genos-frontend`. It rewrites the baseline with the
   current counts, prints the new totals, and **refuses to raise any number**.
3. Commit `scripts/design-ratchet-baseline.json` with the sweep, **unless** another open
   PR lowers the same area (see below).

The file is built for parallel PRs: sorted keys, one `"<area>:<metric>": count` per
line, zeros omitted (absent means 0), no totals or dates. Two sweeps lowering different
lines merge cleanly.

Two sweeps lowering the **same** line (a big area such as `features/tasks`) cannot merge
textually: each says "787 -> N", and the right answer is a third number (MIP-1303 and
MIP-1329 met on exactly this). Then take either side and run `npm run ratchet:update` on
the merged tree: it measures the real counts and refuses to raise any.

**Committing the lowered baseline is optional.** The guard only fails when a count
*rises*, so if you skip step 3 (or step 2) nothing breaks: it passes against the old,
higher baseline. It only means the slack is not locked in, so a later PR could spend it.
`npm run ratchet:slack` lists exactly what is unlocked (read-only, exit 0), and CI's
report-only `frontend-quality` job prints the same on every run. Lock it in with
`npm run ratchet:update` in a commit of its own, or with the next sweep.

### How to read a failure

```
Design ratchet: the old design patterns may only decrease, and these went up.

  features/inbox  literalColors: 102 -> 103  (+1)
    fix: use a role from the `g` tokens (theme/tokens), e.g. g.text.secondary / g.surface.*
    in files you changed:
      1x src/features/inbox/inboxResyncEvent.ts
    biggest in the area:
      54x src/features/inbox/components/InboxBubble.tsx
      ...
```

- The first line names the **area** and the **metric**, then the old and new count.
- `in files you changed` is read from git (working tree, the branch against
  `origin/main`, and on CI the PR's merge commit against its first parent); it can be
  empty when none of those exist. `biggest in the area` lists
  the top contributors. Counts are per area, so a file that is not listed can still be
  the one that pushed the area over.
- Fix it with a token or a shared component, not with the baseline.
- Raising a number on purpose (a deliberate exception) needs
  `npm run ratchet:update -- --allow-raise` and a reason in the PR description.
- Moving a file from one area to another shows up as a rise in the destination and
  needs `--allow-raise` once.
- `npm run ratchet:update -- --report` prints the current totals and writes nothing.
- `npm run ratchet:slack` lists the counts below the baseline (unlocked progress) and writes nothing.
