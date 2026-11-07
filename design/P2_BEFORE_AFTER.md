# P2 before and after: the design tokens reach the whole app (MIP-1118)

Screenshots of the same screens from `origin/main` (before) and the MIP-1118
branch (after), local stack, purple theme unless the heading says otherwise.
Taken by the same script, so only the code differs.

**Read this first: what P2 does not change.** P2 changes what is defined
centrally: the typeface, Joy's type scale and palettes, the `--gp-*` palette
and the shared shell styles. It does not touch individual screens, so a lot
still looks old on purpose. Judge these screenshots against what P2 claims,
not against the finished design:

| Still old after P2 | Size today | Removed by |
| --- | --- | --- |
| Purple-tinted borders and fills hand-written as `var(--gp-brand-NNN)` | 1,254 refs | the area sweeps (MIP-1123 and after) |
| Hand-styled `sx` gradients (an `sx` beats a theme default) | 480 literals in 98 files | the area sweeps |
| Hard-coded `isDark ? a : b` colors | 952 in 250 files | the area sweeps |
| Black / white alpha literals standing in for neutrals | 2,093 | the area sweeps |
| Hard-coded dark modals inside a light page (Create Project) | about 40 modals | MIP-1125, MIP-1126 |
| The task table and filter menus (MUI Material, own theme) | 7 files | MIP-1121, MIP-1123 |
| Solid status pills, orange IDs, red tag outlines | the table | MIP-1122, MIP-1123 |
| BlockNote editor chrome (`.bn-` rules) | 186 rules | MIP-1131 |
| Text sizes written as `fontSize: …` in `sx` | 922 | the area sweeps |
| Weight 700 written at call sites | 185 | the area sweeps |

## What did change

- **Typeface:** Geist everywhere: Joy, BlockNote's editors and composers
  (which shipped their own Inter) and the task table's Material theme (which
  fell back to Roboto, never loaded). Japanese falls to Noto Sans JP.
- **Type scale:** Joy's levels come from the token scale. `body-sm` went from
  14px to 13px and `body-md` from 16px to 14px; Joy's own `fontSize.sm/md` moved
  with them so buttons and chips match the text beside them. Weights are
  400 / 500 / 600.
- **Color:** neutrals (page, surfaces, text, borders) are generated from each
  theme's accent hue; purple's accent is still `#7c3aed`. Status colors are
  real red / green / amber on every theme. The 263 sites that used the
  magenta "danger" tint are red now.
- **Flat:** surfaces are one solid color, borders and hover fills are neutral
  ink, shadows are quiet, page titles are plain text, the ambient glows are
  gone. The brand gradient is left on the primary button only.

## Tasks table, light

| Before | After |
| --- | --- |
| ![](img/p2/tasks-light-before.jpg) | ![](img/p2/tasks-light-after.jpg) |

## Tasks table, dark

| Before | After |
| --- | --- |
| ![](img/p2/tasks-dark-before.jpg) | ![](img/p2/tasks-dark-after.jpg) |

## Chat, light

| Before | After |
| --- | --- |
| ![](img/p2/chat-light-before.jpg) | ![](img/p2/chat-light-after.jpg) |

## Chat, dark

| Before | After |
| --- | --- |
| ![](img/p2/chat-dark-before.jpg) | ![](img/p2/chat-dark-after.jpg) |

## Settings, light

| Before | After |
| --- | --- |
| ![](img/p2/settings-light-before.jpg) | ![](img/p2/settings-light-after.jpg) |

## Settings, dark

| Before | After |
| --- | --- |
| ![](img/p2/settings-dark-before.jpg) | ![](img/p2/settings-dark-after.jpg) |

## Milestone preview, light

| Before | After |
| --- | --- |
| ![](img/p2/preview-light-before.jpg) | ![](img/p2/preview-light-after.jpg) |

## Create Project modal (hard-coded dark, inside a light page)

This one is the reason for a late fix: Joy's soft fills had briefly become
translucent, which made the avatars and checkboxes vanish here. They are
opaque again. The modal itself is still hand-styled dark; MIP-1125 replaces it.

| Before | After |
| --- | --- |
| ![](img/p2/modal-light-before.jpg) | ![](img/p2/modal-light-after.jpg) |

## Phone, 390px

| Before | After |
| --- | --- |
| ![](img/p2/phone-before.jpg) | ![](img/p2/phone-after.jpg) |

## Arabic (right-to-left)

| Before | After |
| --- | --- |
| ![](img/p2/arabic-before.jpg) | ![](img/p2/arabic-after.jpg) |

## Other color themes: teal dark and amber light

| Before | After |
| --- | --- |
| ![](img/p2/teal-before.jpg) | ![](img/p2/teal-after.jpg) |
| ![](img/p2/amber-before.jpg) | ![](img/p2/amber-after.jpg) |

## Known limits

- A Joy palette cannot know about a surface that forces the other mode. Where a
  modal is hard-coded dark inside a light page, hover and outline tints (which
  are translucent ink) are faint on it. The modal sweep removes the cause.
- In the chat list at a narrow panel width, the timestamp overlaps the name.
  That is the same in the "before" capture (it is not caused by this work).
- The Joy `Switch` / `Slider` tracks are a mid-tone grey in both modes with a
  white thumb; in dark mode this was a light grey until review found the thumb
  almost invisible.
