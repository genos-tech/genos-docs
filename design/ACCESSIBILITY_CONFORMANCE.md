# Accessibility conformance report (MIP-1831)

Status: **target set, conformance not claimed.** Last checked: 2026-11-21.

- **Target:** WCAG 2.2 AA. Decided by Ken on 2026-11-21 ("the conformance target is WCAG 2.2 AA for now").
- **Checked by:** Ken is the decision owner. Who else reviews the public statement is still open; see [Open items](#open-items).
- **Public statement:** `/accessibility` in the web client (`src/lp/copy/accessibility.ts`, frontend PR for MIP-1831). It states the target and what is not done. It does not claim conformance.
- **Scope:** the 17 public routes (including `/accessibility`), the sign-in form, and the signed-in app where a claim is made below.

This report is internal. The public page offers it on request by email, because this repository is private.

## 1. What is tested, and the results

| Check | Where | What it covers | Result (2026-11-21) |
| --- | --- | --- | --- |
| Automated axe scan (MIP-1827) | `src/__tests__/a11yReport.test.tsx`; CI job `frontend-a11y (report-only)` | axe-core 4.14.0 on each public page and the sign-in form | 17 pages scanned. **1 violation**: `landmark-unique` on `/developers`. 38 "incomplete" checks: `label-content-name-mismatch` on most pages (one each), 22 on `/developers` (which also has `aria-prohibited-attr`), and `aria-valid-attr-value` on `/signin`. Report-only: a violation does not fail CI. |
| Colour contrast, public pages (MIP-1828, fixed by MIP-1846) | `src/__tests__/lpContrast.test.ts` | every `--lp-*` text and UI pair on every backdrop, light and dark | All pairs pass 4.5:1 for text and 3:1 for UI. Tertiary text and accent text on the pressed wash were darkened or lightened for this (MIP-1846). |
| Colour contrast, app tokens | `src/__tests__/designTokens.test.ts` | primary and secondary text 4.5:1; focus ring 3:1 | Passes. Tertiary text is held to **3:1** in the app on purpose (see exceptions). |
| Keyboard (MIP-1830, MIP-1402, MIP-1359, MIP-1242, others) | `taskGraphKeyboardMIP1830`, `taskNodeTabStopMIP1830`, `RovingBoardMIP1402`, `NoteFocusMIP1359`, `tabStripCloseFocusMIP1242`, `ModalChatViewMessageFocus`, `TeamDropdownKeyboard`, `KeyboardShortcutsSection` | named screens and controls | Pass. These check that specific controls can be reached and used from the keyboard. They do not cover every path through every screen. |
| Focus ring | `ButtonFocusRing.test.ts` | buttons show a focus ring from the keyboard, not from a mouse click | Pass. |
| Skip link (MIP-1829 app; public pages) | `SkipToContent.test.tsx`, `lpSkipLinkReducedMotion.test.tsx` | a link to the main content, reachable by keyboard | Pass in both places. |
| Narrow layout, public header (MIP-1851) | `lpNarrowHeaderMIP1851.test.tsx` | header fits a 195 CSS px window (390 px phone at 200% text) | Pass. Only the header is covered by the test. |
| Narrow layout, signed-in app (MIP-1855) | `src/index.css` (CSS change only) | main screens keep a 320 px layout on phones | **No automated test.** Claimed on the public page; not verified by a test in this repo. |
| Statement page (MIP-1265) | `AccessibilityPageMIP1265.test.tsx` | the page has both languages, the same sections, no internal task ids | Pass. |

Not tested at all yet: a screen reader (MIP-1826, not done), a 200% text size or a large system font in the app, and the reduced-motion rules across the app.

## 2. WCAG 2.2 AA: status by criterion

This is a partial list, not a conformance claim. "Not evaluated" means no check has been run. A criterion is "Met" only where a test or measurement above covers all of it.

| Criterion | Status | Evidence / gap |
| --- | --- | --- |
| 1.3.1 Info and Relationships | Not evaluated (partial via axe) | axe scan is report-only and has one landmark violation. No screen reader pass. |
| 1.4.3 Contrast (Minimum) | Partly met | Public pages: all tested text pairs pass 4.5:1. App: primary and secondary text pass; **tertiary text is 3:1** (below 4.5:1). Only the token pairs are tested, not every rendered surface. |
| 1.4.4 Resize Text | Not evaluated | 200% text size not measured. |
| 1.4.10 Reflow | Partly met | Public header at 195 CSS px (test). Signed-in app at 320 px (CSS only, no test). Not measured for all screens. |
| 1.4.11 Non-text Contrast | Partly met | Focus ring 3:1 (tested); UI boundaries tested on public pages only. |
| 2.1.1 Keyboard | Partly met | Named screens and controls (section 1). Not every path. |
| 2.1.2 No Keyboard Trap | Not evaluated | No trap test. |
| 2.4.1 Bypass Blocks | Met for the tested pages | Skip link on public pages and in the app (tests). |
| 2.4.3 Focus Order | Not evaluated | |
| 2.4.7 Focus Visible | Partly met | Button focus ring tested; other controls not. |
| 2.4.11 Focus Not Obscured (Minimum) | Not evaluated | |
| 2.5.8 Target Size (Minimum) | Not evaluated | Chat-list touch targets have a browser test (MIP-1515) for that screen only. |
| 3.3.x Input assistance | Not evaluated | |
| 4.1.2 Name, Role, Value | Not evaluated (partial via axe) | axe report-only; no screen reader pass. |

## 3. Known exceptions

1. **No screen reader pass.** MIP-1826 is not done. Nothing in this report is checked with VoiceOver, NVDA or TalkBack.
2. **One axe violation open:** `landmark-unique` on `/developers`. Not fixed as of this report. The 38 incomplete checks have not been triaged.
3. **App tertiary text is 3:1, not 4.5:1.** Held on purpose for the app's captions and hints. The public pages were changed to 4.5:1 (MIP-1846); the app was not.
4. **Narrow layouts are partly measured:** the public header at 195 CSS px (test); the signed-in app's main screens at 320 px (CSS only). Other screens at narrow widths are not measured (MIP-1851, MIP-1855).
5. **Keyboard coverage is by screen, not by path** (section 1).
6. **200% text and large system fonts** are not measured in the app.
7. **Reduced motion** is applied to some animations only.

## 4. What this means for the claim

The statement says the target is WCAG 2.2 AA and lists the exceptions above. It does not say the app or the public pages conform. Conformance can be claimed only after items 1, 2 and 4 are closed and the criteria marked "Not evaluated" are checked.

## 5. Contact

Reports go to the support address the site already uses (`SUPPORT_EMAIL`, `genos.support@genosai.dev`). The statement tells people to say which page, browser and device, and what happened.

## Open items

- **Reviewer of the public statement:** Ken to name them (counsel, if he asks for it).
- **Screen reader pass** (MIP-1826).
- **axe `landmark-unique` on `/developers`**, and triage of the 38 incomplete checks.
- **Decide whether the report is published.** It is private now; the public page offers it on request. A public copy would need its own review.
- **Narrow-width and 200% checks** across the signed-in app (MIP-1851, MIP-1855 follow-ups).

## Method and evidence

- Tests run in the web client repository (`genos-frontend`) with Vitest. The axe test runs only with `A11Y_REPORT=1`; its JSON output was written to a local file on 2026-11-21 and summarised above.
- Contrast figures come from `lpContrast.test.ts` and the measurements in MIP-1846 (before and after values are in its PR description).
- Browser screenshots for MIP-1846: Chromium against the Vite dev server, 1440 and 390 px, light and dark.
