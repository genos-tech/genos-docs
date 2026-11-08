# MIP-1156: milestone rows, hover actions take the progress counter's place

Frontend PR: genos-tech/genos-frontend#806. Branch `MIP-1156-milestone-row-hover`.
Follows `MIP-1156.md` (fe #729), whose opaque plate did not solve it.

## The report (Ken, 2026-11-08)

On a milestone row in the task sidebar's Projects list, the two hover buttons (Add to
favorites, more options) overlap what is behind them, so they look invisible. The #729
fix tinted their background and "is not solved". Ken's idea: the chat row's mechanism.
Non-hover: nothing changed. On hover: remove the progress counter (and the favorite's
small star if it is already a favorite), then show the favorite button (if not yet a
favorite) and the more-options button. They must not overlap.

## What changed

| State | Before | After |
| --- | --- | --- |
| At rest | `1/3` counter, a favorite's small lit star after the title | the same (unchanged) |
| Hover, row keyboard ring, Tab onto a button, menu open | star + "..." drawn over the counter and the end of the title | the counter and the favorite's small star leave; star (only if NOT a favorite) and "..." take their place; a same-width spacer keeps the title's room |
| A favorite on hover | star + "..." | "..." alone (the menu holds "Remove from favorites") |
| Buttons' look | translucent / tinted plate with a fade | no plate, no fade (nothing is under them); icons use the secondary text role (about 6:1) instead of Joy's neutral (about 3:1) |
| Touch | buttons always visible in reserved room | unchanged |

Mechanism: hover and the row button's keyboard ring are plain CSS on the row. Focus on
the star / "..." button and an open menu come after the row button in the DOM, which CSS
cannot look back from (`:has()` is out, MIP-963), so `MilestoneRowActions` writes a
`data-actions-engaged` attribute on the row's `li` straight to the DOM (a state change
would re-render the whole tree on every Tab stop).

## Measured in a real browser (Chromium, local stack, dev server)

Rect numbers (px, light, 1440; panel about 205px):

| | rest | hover |
| --- | --- | --- |
| Row box | 96-261 x 447-501 | 96-261 x 447-501 (identical) |
| Counter | 217-256 | not rendered |
| Title right edge | 213 | 196 (the title gives the buttons 56px, 5px gap to the star at 201) |
| Star / menu | opacity 0 | 201-229 / 229-257, opacity 1, nothing under them |

Hover, Tab to the star, Tab to "...", open the menu with Enter, Escape then Tab away:
the counter is gone while focus is anywhere in the actions or the menu is open, both
buttons stay shown, and it is back after focus leaves (measured at each step). With a
favorite (demo workspace): at rest the small star and `1/6`; on hover the spacer is 28px
and only "..." shows; "Remove from favorites" works from the menu.

Checked: light, dark and `ar` (RTL: the buttons sit at the row's start side, same room),
1440. Pictures: `MIP-1156-milestone-row-hover/` (01 before, 02 rest, 03 hover, 04 Tab on
the star, 05 menu open, 06 dark, 07 `ar`, 08/09 a favorite, 10 a tight list).

## Known limits

- A list narrower than about 200px (a panel dragged to its minimum, or a window under
  about 1200px) has no room to hold: the buttons overlay the row's end again on an opaque
  plate, as before, and a long title can sit under them (picture 10). The counter still
  goes on hover.
- Phone (390): unchanged by construction (touch rules untouched); I could not open the
  task sidebar on a phone in this pass, so it was not looked at.
- Hover on a touch laptop whose primary pointer is coarse follows the existing media
  query (`hover: hover` and `pointer: fine`); not looked at.
- The demo sign-in is rate limited (429 after about 7 sign-ins in an hour), so the
  favorite checks were done once at 1440 light only.
