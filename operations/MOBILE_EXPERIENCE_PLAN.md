# Mobile experience — where it actually stands, and the plan

**Status:** proposal, no decisions taken. Written 2026-07-29.
**Question this answers:** *"What would it take for Genos to have a real mobile
experience?"* — with the current state verified against `genos-frontend` source,
because the honest baseline is neither "it's responsive" nor "there's nothing".

All file paths are `genos-frontend`-relative. Companion to
`PRODUCT_READINESS_PLAN.md` §3.2, which ranks this gap; this doc carries the
evidence and the sequencing.

---

## 1. The finding

Not "there is no mobile experience" — that's rebuttable with one screenshot.
And not "partial, task-only" (what §3.2 originally said) — that's factually
wrong: chat, notes, *and* tasks each have a dedicated mobile component tree.

The real finding: **there was exactly one mobile pass, and the product has
grown around it ever since.** PR #146, branch `prepare-mobile-size-layout`,
merged 2026-05-23, gave three surfaces a genuine single-pane phone layout. In
the ~1,000 commits since, the mobile components have been touched only
incidentally (theme variables, migrations, formatting) — and five feature
areas created after that date (`agentQA`, `billing`, `channel`, `noteAsk`,
`threadAsk`) shipped with no mobile handling at all.

The branch name is the diagnosis: it was a mobile-*size* pass. Resizing the
desktop UI to fit a phone screen is not a mobile experience — the UI has to be
designed for the phone (touch, one hand, no hover), not shrunk to it. The rest
of this doc is the evidence for that distinction, then the plan.

**Today, 3 of 13 feature areas have a mobile layout.** A phone user can read
and reply in legacy chat, browse and read notes, and see an active-task card
list. The list of what they *cannot* do is §3.

---

## 2. What exists — credit where due

Verified 2026-07-29. The 2026-05-23 pass was real work, not breakpoint props:

- **`src/features/chat/MobileChatHome.tsx`** — URL-driven single-pane stack
  (sidebar → chat → thread); side panes become full-screen overlays.
- **`src/features/notes/MobileNoteHome.tsx`** — sidebar ↔ content toggle.
- **`src/features/tasks/MobileTaskHome.tsx` + `MobileTaskList.tsx`** — card
  list replacing the 16-column desktop table.
- **`src/components/layout/BottomTabBar.tsx`** — four-tab mobile nav
  (chat / tasks / notes / inbox), with safe-area padding written in.
- **`src/components/layout/MobileSpotlightFab.tsx`** — mobile counterpart to
  the Cmd/Ctrl-K Spotlight entry.
- **`src/hooks/common/useLongPress.ts`** — 500ms long-press opens the message
  toolbar on legacy chat bubbles, with a touch-dismiss listener and a
  synthetic-tap guard. Genuinely well done — and the only touch affordance in
  the app.
- **Web push is live in prod**: VAPID subscribe flow
  (`src/services/notifications/pushSubscription.ts`), fine-grained preference
  model, real `VITE_VAPID_PUBLIC_KEY` in CI.

The gate for all of it: `src/hooks/common/useIsMobile.ts` — viewport width
below 900px. Width only; no touch or user-agent detection (§3, last bullet).

---

## 3. The UI gap — "mobile size" ≠ mobile UI

### 3.1 Coverage: 3 of 13 feature areas

| Feature dir | Dedicated mobile layout | State on a phone |
| --- | --- | --- |
| chat (legacy) | ✅ | usable |
| notes | ✅ | usable |
| tasks | ✅ partial | active-task list + dashboard only |
| **inbox** | ❌ | **in the bottom tab bar, zero mobile code** |
| **channel (v3)** | ❌ | hover-only by design (§3.2) |
| admin, spotlight, calendar, billing, integrations, agentQA, noteAsk, threadAsk | ❌ | scattered `xs:` props at best |

The inbox row is the sharpest: `BottomTabBar.tsx` navigates to
`/workspace/inbox` — a surface with no responsive handling anywhere (zero `xs:`
props in `features/inbox/`). The mobile chrome itself links to a page built
only for desktop density.

**Correction, from implementing the fix (2026-07-29).** Two things this doc
first claimed about the inbox were wrong, and the code says otherwise:
`InboxSection.tsx:154`'s `width: 80` is the empty-state *illustration*, not a
fixed column, and nothing in the inbox is hover-gated — `InboxBubble` uses
`isHovered` for decoration only, and its approve/reject buttons always render.
The inbox was **cramped, not broken**, so it needed a density pass rather than
a separate `MobileInboxHome` (fe #294). Recorded because the original claims
were used to rank the work.

### 3.2 The chat replacement regresses mobile

The v3 channel surface — slated to replace legacy chat — targets desktop
hover, and says so:

> "Touch-mode TODO: long-press handling. Touch devices have no hover signal so
> the toolbar would never appear… for now this surface targets the desktop
> hover UX." — `src/features/channel/components/MessageRowHoverToolbar.tsx:16-21`

Its thread pane is a hard-coded inline `width: 360`
(`src/features/channel/V3ChatShell.tsx:129`) — on a 390px phone that leaves
~30px of message column. The one surface with a good mobile layout is the one
being replaced; on the current trajectory, shipping v3 *removes* mobile chat.

### 3.3 The account surface is unreachable on a phone

`SettingsModal`, the theme toggle, the team switcher, sign-out, and
`NotificationSettingsPanel` are all mounted only in the desktop sidebar — and
`src/components/layout/sidebar.tsx:234` returns `null` on mobile. The bottom
tab bar carries four navigation tabs and nothing else. So on a phone there is
no path to: settings, notification preferences, theme, switching team, or
signing out. The push-permission UI is unreachable on the device class where
push matters most.

### 3.4 Deliberately lossy where it does exist

- `src/features/tasks/MobileTaskList.tsx:41-51` filters out Closed and Deleted
  tasks — the comment says "reopening or re-listing is a desktop concern".
  There is no way to see or reopen a closed task on a phone.
- No mobile path to the sprint board, the task diagram, or the full table.

### 3.5 The interaction model is desktop-native

- **~413 `:hover` blocks** and 18 `onMouseEnter` handlers across
  `src/features` + `src/components`, many gating action affordances that
  therefore don't exist under touch.
- **Drag-and-drop-only** task reordering and note-tree moves
  (`@hello-pangea/dnd`) with no tap-based alternative.
- **Keyboard-only entry points**: the compact calendar opens via
  Ctrl+Cmd/Alt+C only; Spotlight has the FAB as its mobile counterpart, but
  calendar and history have none.
- **No swipe gestures anywhere** — the long-press hook is the app's entire
  touch vocabulary.

### 3.6 The gate itself is width-only

`useIsMobile` is `viewport < 900px`, nothing else: a narrowed desktop window
gets the phone UI, a landscape tablet gets the desktop UI, and no code path
anywhere asks "is this a touch device?".

---

## 4. The PWA gap

`PRODUCT_READINESS_PLAN.md` §2 lists "PWA: manifest + service worker" as
existing. True, but the service worker is a **push pipe, not a PWA runtime** —
by explicit design:

> "Intentionally hand-written — NOT vite-plugin-pwa/Workbox: we don't want
> precaching or PWA update semantics, just push delivery." — `public/sw.js:3-4`

Consequences, in order of user impact:

1. **iOS users can never receive push.** iOS delivers Web Push only to an
   installed home-screen PWA. `index.html` has no `apple-touch-icon` and no
   `apple-mobile-web-app-*` meta, and there is no install prompt anywhere
   (zero `beforeinstallprompt` handling) — so the install that iOS push
   *requires* is never suggested and looks broken when attempted. The entire
   push stack of §2 is unreachable for half the phone market.
2. **No offline tolerance.** `sw.js` has no `fetch` listener and nothing under
   `src/` or `vite.config.ts` caches the app shell. A flaky connection — the
   normal mobile condition — is a white screen.
3. **The SW only registers after notification permission is granted**
   (`src/services/notifications/pushSubscription.ts:69-76`). Decline the
   prompt and not even the push-only worker exists.
4. **The manifest is wrong.** Both icon entries point at `/genos_tech.png`
   (actually 1024×1024) declared as 192×192 and 512×512, marked
   `"any maskable"` on a non-maskable logo — so launcher icons get cropped.
5. **Safe-area handling has never executed.** Five `env(safe-area-inset-*)`
   call sites exist (`BottomTabBar.tsx:92`, `MobileSpotlightFab.tsx:32`,
   `SpotlightOverlay.tsx`, `ModalNoteSharing.tsx`) but `index.html`'s viewport
   meta lacks `viewport-fit=cover`, so they all resolve to 0. The tell of the
   whole story: the mobile pass was validated in a narrow desktop window, not
   on a device.

And there are **zero mobile or responsive tests** against ~178 test entries.

---

## 5. The plan — PWA first, in waves

Sequencing principle (from `PRODUCT_READINESS_PLAN.md` §3.2): make the PWA
genuinely good first; treat native as a later, separately-justified
investment. Ordered so each wave is independently shippable:

**Wave 0 — correctness (days). ✅ SHIPPED — fe #290, #292.** Pure fixes, no
design work: real 192/512 icons; `apple-touch-icon` + iOS meta;
`viewport-fit=cover` (activates the already-written safe-area code); register
the SW on load rather than behind the permission grant; an install affordance
(`beforeinstallprompt` on Chromium, instructions on iOS). Wave 0 alone makes
push reachable on iOS — the biggest notification win available per unit of
work, and it compounds with the email work in `PRODUCT_READINESS_PLAN.md` §3.1.

**Wave 1 — complete the mobile chrome. ✅ SHIPPED — fe #293, #294.** An
Account tab opening a bottom sheet with profile, team switch, theme, Settings
(where notification preferences live) and sign-out — un-stranding §3.3. Plus
the inbox density pass, since the tab bar already links there. Two behaviors
were extracted rather than duplicated (`useSignOut`, `switchTeam`) so the
mobile and desktop paths can't drift.

### What device testing taught us (2026-07-29)

Three findings from testing Wave 0 on an actual iPhone, all of which the
narrow-desktop-window method would never have surfaced — the point §4.5 made
in the abstract, now demonstrated:

1. **A merged, deployed fix was invisible.** `index.html` shipped with no
   `Cache-Control`, so browsers heuristically served a pre-deploy bundle;
   iOS Safari, which often doesn't refetch when reopening a tab, was the worst
   case. Fixed in fe #291 (`no-cache` for index/sw/manifest, immutable for
   content-hashed `assets/**`). **Verify prod freshness by `curl`ing the live
   index before concluding a deploy didn't happen.**
2. **The install banner could not be dismissed.** `MobileSpotlightFab` sits
   bottom-right at `zIndex: 1250`; the banner docked below it put its close
   button under the FAB, which won every tap. The bottom edge is crowded — tab
   bar, FAB, and two bottom-center snackbars — so anything new anchored there
   must be positioned against the whole stack, not just the tab bar. (fe #292)
3. **"Install Genos" with no button reads as broken.** Correct behavior — iOS
   has no install API — but a title promising an action needs *an* action, so
   iOS now gets a "How?" button opening step-by-step instructions. **Platform
   limitations still need an affordance; silence looks like a bug.** (fe #292)

4. **Push worked, and still notified nobody.** After Wave 0 made iOS push
   possible, testing found no notifications arriving. The stack was fine —
   keys matched, the subscription was active, Apple returned `201`, and a
   direct dispatch rendered the card **with the app fully closed**. The
   suppression gate was the problem: presence was keyed
   `presence:visible:{user_id}`, so *any* device with a visible tab silenced
   *every* device that user owned. Leave Genos open on a laptop and the phone
   never notifies. Fixed per-device in api #208 + fe #298.

   Two lessons worth more than the fix. **A feature can be fully built,
   correctly deployed, and still deliver nothing** — "the code is wired" and
   "the user gets notified" are different claims, and only the second one
   matters. And **it was untestable by construction**: you cannot reproduce a
   push while sitting in front of the app you're testing, which is exactly why
   it survived. When a feature's correct behavior is "does nothing while you're
   looking", it needs a test path that doesn't require you to look away.

Also worth carrying forward: `--BottomTabBar-height` is consumed by 9 call
sites and **defined by none** — every one relies on its `60px` fallback.
And what the phone showed instead was the *page's own* notification, which iOS
keeps firing for ~20s after backgrounding before it suspends the PWA's
JavaScript — a signature worth recognizing: **notifications that stop shortly
after you close the app are client-side, not push.**

**Wave 2 — chat-first UI quality. ◐ MOSTLY SHIPPED — fe #295.** The v3
channel surface must reach the legacy mobile bar *before* it replaces legacy
chat. Done: the shell is a URL-driven single-pane stack under 900px (so the
`width: 360` thread pane no longer squeezes a 390px screen to ~30px of
messages), long-press opens the message toolbar on touch via the existing
`useLongPress` hook, and toolbar buttons take tap-target sizing on coarse
pointers. **Still open: the one-handed pass** — composer reachability and
swipe-back.

Two things worth carrying into that remaining slice:

- **Reuse `useLongPress`, don't reimplement it.** Its move-tolerance (a scroll
  cancels the press) and one-shot `consumedTap()` are exactly the edge cases a
  fresh implementation gets wrong, and the legacy pane has proven them.
- **Test the touch path or it silently rots.** fe #295 added four tests and
  verified they fail without the wiring — the two positive ones go red when
  `touchOpen` is dropped from the `visible` expression. Absence-asserting
  tests ("a tap must not open it") pass against a broken implementation, so
  they are guards, not evidence.

**Wave 3 — offline tolerance. ✅ SHIPPED — fe #296.** App-shell caching via a
`fetch` handler; still deliberately not full offline (no mutation queue, no
cached API responses — notes already have Yjs/IndexedDB locally).

**Correction: this section originally prescribed "a cache-first shell +
network-first API". Both halves were wrong, and the first was dangerous.**
Cache-first on the shell re-creates the stale-deploy bug that fe #291 fixed —
a deployed change users never see, which is precisely how Wave 0 came to look
broken on a real device. As shipped:

- **navigations → network-first**, falling back to the cached shell (online
  the network always wins; offline you get an app, not a browser error page)
- **`/assets/**` → cache-first**, safe only because Vite content-hashes them
- **everything else → passthrough.** The API is cross-origin in every
  environment, and caching API responses is out of scope on purpose: stale
  task or chat data is worse than an honest error.

Two things to preserve if this worker is ever touched again: the install-time
precache `.catch` is **load-bearing** (a rejected `waitUntil` fails install,
the worker never activates, and **push delivery dies with it** — that is the
one way this change could break something that already worked), and
`CACHE_VERSION` is the kill switch, effective because `sw.js` is served
`no-cache`.

**`public/sw.js` is invisible to this repo's checks** — not under `src`, so
`tsc -b` and `eslint src` both skip it, and nothing imports it. It ships to
users and *persists in their browsers*. fe #296 added a suite that loads the
real file into a simulated worker scope, plus `node --check`. Treat that
suite as mandatory for any future edit.

**Then native.** Only after the PWA is good and a specific need justifies it —
re-argued then, not assumed now. With Waves 0–3 shipped, that argument can
finally be had on evidence: the PWA is installable, push-capable on iOS, and
offline-tolerant, so "what does native add that this doesn't?" is now a real
question rather than a rhetorical one.

**Convention, effective immediately:** a new surface is not done without a
mobile layout, and "works at 390px on a device" belongs in the definition of
done. The freeze happened because mobile was a *pass* — a one-time project —
rather than a property each PR maintains. Without this rule, Waves 0–3 decay
the same way the 2026-05-23 pass did.

---

## 6. Non-goals (now)

- **Native app** — deferred until the PWA is at standard (§5, Wave 3).
- **Full offline mode** — app-shell tolerance only; consistent with
  `PRODUCT_READINESS_PLAN.md` §7's reasoning.
- **Tablet-optimized layouts** — fixing the width-only gate (§3.6) is in
  scope for correctness; a third layout tier is not.
