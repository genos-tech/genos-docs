# Product readiness — what's missing before Genos can be a global product

**Status:** written 2026-07-28. **Last verified: 2026-08-02.**
**Question this answers:** _"If there is no X, most users don't want to use it.
What is X?"_ — the table stakes, not feature ideas.

## Where this stands (2026-08-02)

**Every Tier-1 item is done, the Tier-3 legal obligation with it, and Tier 2
is now complete except migration in and out (§4.3).** Nine of the ten items in
§8 have shipped; the ranked list below is kept intact (struck through rather
than renumbered) so the argument still reads.

| §8     | Item                               | State                                                                        |
| ------ | ---------------------------------- | ---------------------------------------------------------------------------- |
| 1 / 1b | `lang`/`dir` + RTL CSS mirroring   | ✅ shipped — needs an Arabic reader (§6.1)                                   |
| 2      | User timezone + date math          | ✅ shipped                                                                   |
| 3      | **Email notifications**            | ✅ **LIVE in production** (§3.1)                                             |
| 4      | **Onboarding + empty states**      | ✅ **shipped** (§3.3)                                                        |
| 5      | Break-glass ownership recovery     | ✅ shipped                                                                   |
| 6      | **Account deletion + data export** | ✅ **shipped** (§5.4)                                                        |
| 7      | PWA to a real mobile standard      | ✅ Waves 0–3 shipped — **§3.2 was stale, now corrected**                     |
| 8      | **Guest collaborators**            | ✅ **shipped** (§4.1) — role, UI, and the ACL audit it forced                |
| 9      | **Public API + webhooks**          | ✅ **shipped end to end** (§4.4) — API, UI and public docs                   |
| 10     | Trust surface                      | partial — ToS drafted; open items tracked in Genos (§5.3) |

**The largest piece of work this document caused appears nowhere in that
table.** Item 8 could not be built without auditing every list endpoint, and
that audit — [`ACL_AUDIT.md`](./ACL_AUDIT.md) — found the ACL model **did not
hold for full members either**. Closing it ran from api #251 (the codebase's
first permission primitive) through api #273, plus sockets #14 and collab #8;
all 208 rows are now closed or refuted. It was never a product gap, so it was
never ranked — which is exactly why it is worth stating here.

**What's actually left**, in the order this doc would now argue for:

1. **`/security` page + publishing the ToS** (§5.3) — the cheapest remaining
   item, and the one a company asks for first. The ToS is _drafted_ (genos-docs
   #59) and deliberately unpublished: no company entity yet, 13 users, 1 team,
   nobody paying. Publish before the first external signup, the first paid
   subscription, or any public launch — whichever comes first. **Stripe checkout
   is live**, so that trigger can fire without warning. **It also got cheaper**:
   fe #353 built the public-page-plus-footer-link pattern that `/security`
   needs, so the remaining work is the words, not the plumbing.
2. **Account-level audit log** (§5.2) — the Tier-3 gap with the thinnest
   workaround. The ownership-claim event still exists only as a log line, and
   §4.4 added two more worth reviewing after the fact. **Deleting a webhook
   endpoint is a hard delete that cascades to its whole delivery history**, so
   who added an exfiltration target, and what it received, both disappear in
   one statement — exactly the state an incident review starts from.
3. **Importers + workspace-level export** (§4.3) — the last open Tier-2 item.
   _Personal_ export shipped with §5.4; team-scale migration in and out did not.
4. **Accessibility measurement** (§6.2) and the **Arabic review** (§6.1) —
   both still unmeasured rather than known-bad.
5. **Public-API follow-ons** (§4.4) — a customer-readable delivery log, note
   and project events, and endpoint editing. These are not gaps in the item as
   ranked; they are what an integrator asks for _after_ adopting it.

---

## 0. How to use this doc

1. **§1** — the ranked answer. If you read one section, this one.
2. **§2** — what already exists, verified. Read before §3, or the gap list
   reads as "we're nowhere", which is wrong.
3. **§3–§5** — one section per tier of abandonment.
4. **§6** — things shipped _broken_, which is a different problem from a thing
   that is missing. §6.1 is now fixed and kept for the reasoning; §6.2 is open.
5. **§7** — what I deliberately left off, and why.
6. **§8** — suggested order.

**Reading a shipped section.** Sections that have shipped keep their original
argument and add what landed, because the _reasoning_ is what made the
sequencing right and is worth re-reading before the next decision. Where the
original text turned out to be factually wrong (§2's "terms exist", §3.2's
mobile evidence, §4.2's roles claim), the correction is recorded **in place
with the date and the reason it was wrong** — this doc has been wrong the same
way four times, always by reading models or memory instead of grepping the
views, so the pattern itself is the lesson.

Related: `AUTH_SECURITY_PLAN.md` (SSO, 2FA, enterprise auth — cross-referenced
here, not repeated), `MOBILE_EXPERIENCE_PLAN.md` (the §3.2 evidence and plan,
same treatment), `UX_TIER_MODEL_PLAN.md` (which tier gets what),
`SUBSCRIPTION_TIERS.md`. Two docs are outputs of items on this list rather
than context for them: [`ACL_AUDIT.md`](./ACL_AUDIT.md) is the security review
§4.1 demanded, and [`PUBLIC_API.md`](./PUBLIC_API.md) is the contract §4.4
shipped.

---

## 1. The ranked answer

"Most users won't use it without X" is really three different questions, and
mixing them is how a list like this becomes useless. Ordered by how early the
user gives up:

### Tier 1 — a single user quietly stops coming back (week 1)

| #     | Missing                            | Why it's fatal on its own                                                                                                                                                       |
| ----- | ---------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ~~1~~ | ~~**Email notifications**~~        | ✅ **LIVE in production 2026-08-02** — see §3.1. Left in the table for the same renumbering reason as item 4 below.                                                             |
| ~~2~~ | ~~**A real mobile experience**~~   | **LARGELY SHIPPED** — PWA Waves 0–3 (fe #290–#303). §3.2's original evidence is stale and has been corrected in place; what remains is polish, not absence.                     |
| ~~3~~ | ~~**Onboarding + empty states**~~  | ✅ **SHIPPED 2026-08-02** — opt-in starter workspace, the Genos Guide notes, and empty-state CTAs (§3.3).                                                                       |
| ~~4~~ | ~~**Server-side "today" is UTC**~~ | **FIXED** (api #213/#214, fe #320) — see §3.4. Left in the table because the ranking above it is what the doc argues, and renumbering would break every reference to items 1–3. |

### Tier 2 — one user likes it, the team can't adopt it

| #     | Missing                                 | Why it blocks                                                                                                                                                                                                                               |
| ----- | --------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ~~5~~ | ~~**Guest / external collaborators**~~  | **SHIPPED 2026-08-02** (api #257–#260, fe #350) — §4.1. The role was the small half; the security review it demanded became `ACL_AUDIT.md` and 208 endpoints.                                                                               |
| 6     | ~~**Admin role + ownership transfer**~~ | **BUILT** — the `editor` role is the admin tier, transfer exists for team/project/GM, and break-glass recovery for an _absent_ owner shipped in api #216/#217 + fe #322 (§4.2). Residual: a team with no editor at all still needs support. |
| 7     | **Migration in and out**                | ⚠️ **HALF-ANSWERED.** Per-user data export shipped with §5.4, so an individual's "can I get my data out" now has an answer. Importers and a _workspace-level_ export still don't exist (§4.3).                                            |
| ~~8~~ | ~~**Public API + outbound webhooks**~~  | **SHIPPED 2026-08-02** (api #261–#264 and #274–#276, fe #351–#353, sockets #15–#16) — §4.4. API keys, `/api/public/v1/`, outbound webhooks, Settings → Developer, and a public `/developers` reference.                                     |

### Tier 3 — a company can't buy it

| #      | Missing                                   | Why it blocks                                                                                                    |
| ------ | ----------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| 9      | **SSO + 2FA**                             | Covered in `AUTH_SECURITY_PLAN.md` — not re-derived here.                                                        |
| 10     | **Audit log**                             | "Who deleted that project" has no answer above the task level.                                                   |
| 11     | **Trust surface**                         | Still no SOC 2, DPA, subprocessor page, or status page. A **ToS is drafted but unpublished** by decision (§5.3). |
| ~~12~~ | ~~**Account deletion + data residency**~~ | **DELETION + EXPORT SHIPPED 2026-08-02** (§5.4). Data residency remains open and deliberately deferred.          |

**~~If you only do one thing: #1.~~** Done. The argument held: email was the
difference between a tool people open when they remember and one that pulls them
back, and it was worth doing before everything below it.

**One framing note.** Genos is chat _and_ tasks _and_ notes _and_ an AI agent at
once — it competes with Slack, Jira and Notion simultaneously. That raises the
bar on two of these specifically: mobile (because a chat product's phone bar is
much higher than a wiki's) and importers (because you're asking a team to leave
three tools, not one).

---

## 2. What already exists

Verified against source on 2026-07-28. This matters: the gaps above are a
_short list against a substantial product_, not a description of an empty one.

- **Three product surfaces, real ones.** Chat (DM/GM/PM/MDM, threads, reactions,
  custom emoji, GIFs, pins, mentions), tasks (projects, milestones, sprints,
  dependencies, custom fields, weights, capacity, velocity), notes
  (collaborative BlockNote/Yjs with **version history and restore**).
- **An AI agent with a real retrieval stack.** Spotlight over OpenSearch hybrid
  search, tool-using agent, effort levels, evals in CI, a cost/credit ledger.
  This is the differentiator and it is well ahead of the table stakes below.
- **Keyword search.** `/api/v2/search/`, OpenSearch-backed — not just AI search.
- **i18n with 7 locales**: en, ja, zh, ar, hi, fr, es, with `<html lang>` /
  `<html dir>` from the active locale and RTL CSS mirroring for Arabic. (§6.1 —
  mechanism tested, but no Arabic reader has reviewed the result, and
  third-party CSS is unmirrored.)
- **Notifications, in-app and web push**, with genuinely fine-grained
  preferences: five category masters, a free-form sub-category map, per-chat
  mutes, and per-object mutes. The _delivery channels_ are the gap, not the
  preference model.
- **PWA**: `manifest.webmanifest` + a service worker — but the worker is a
  push pipe only, by design (see `MOBILE_EXPERIENCE_PLAN.md` §4).
- **Billing**: Stripe checkout + customer portal, multi-currency, subscription
  tiers, AI credit metering.
- **Auth**: email/password with verification, Google and GitHub OAuth,
  multi-account Google, session revocation on password change (api #207).
- **Roles**: owner / editor / viewer, at both team and project level.
- **Integrations**: Google Calendar (multi-account, recurring events), GitHub
  (PR linking, auto-close on merge).
- **A public API and outbound webhooks** (added 2026-08-02, §4.4): API keys,
  `/api/public/v1/`, signed webhook deliveries with per-project and
  per-channel scope, a Settings → Developer UI, an OpenAPI document, and a
  `/developers` reference page. Genos can now be automated by its users
  rather than only integrated into by us.
- **Legal pages**: a privacy policy and a Japanese 特定商取引法 commercial
  disclosure (`/legal`) exist in the landing site. ⚠️ **Corrected 2026-08-02:
  this line used to say "terms exist" — they do not.** `/legal` is the 特商法
  page, which is a different document; there has never been a Terms of Service.
  One is now drafted (genos-docs #59) and deliberately unpublished — see §5.3.

---

## 3. Tier 1 — the single user

### 3.1 ✅ Email notifications — LIVE IN PRODUCTION 2026-08-02

**Shipped as genos-api #239–#244 (+ #247) and genos-frontend #344 / #345.**
Full design + rollout runbook:
[`EMAIL_NOTIFICATIONS.md`](./EMAIL_NOTIFICATIONS.md) and
[`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md) §4.16–§4.17. What landed, against
the "what's needed" list below: transactional notification email
(mentions, assignments, thread replies, task comments, inbox requests) —
**batched by a 5-min coalescer, away-gated, read-suppressed, cooled
down**, so ten mentions in a minute produce one email; a **daily
unread-summary digest at the user's local 8am** (all tiers, its own
opt-out); **per-category email toggles** riding the existing
`NotificationPreference` model exactly as predicted (an `email_enabled`
master + `email:`-prefixed keys, no new schema); **unsubscribe links +
RFC 8058 one-click headers** on every message; and **bounce/complaint
suppression** via the Resend webhook.

**Now live:** `EMAIL_NOTIFICATIONS_ENABLED=true` on backend-django and both
cron services, the Resend bounce/complaint webhook configured, and the
outbox → coalescer path verified end to end in production.

**One incident worth carrying forward, because it fails SILENTLY.**
`API_PUBLIC_BASE_URL` was first set to the **frontend** origin. An SPA host
answers _every_ path with `200 + index.html`, so the unsubscribe link in every
notification email opened the app instead of the confirm page, and the RFC 8058
one-click POST that Gmail/Apple send never reached Django — while the crons ran
green throughout. Fixed 2026-08-02, and guarded: `manage.py check` now emits
`origin.W001` (unset) / `origin.W002` (equals `FRONTEND_BASE_URL`) on every
deploy and cron run while the channel is enabled (genos-api #247 and
genos-docs #60). **Diagnosis is one curl with a junk token** — the API host must answer
400 with the unsubscribe page; the frontend host answering 200 is the smell.

**Residual code gaps** (EMAIL_NOTIFICATIONS.md §3): locales beyond en/ja, and
no `comments` email category (the inline-comment fan-out can never mail).
`muted_targets` parity closed 2026-08-16 — both away channels now share one
mute predicate (genos-api #342, genos-frontend #478).

The original finding, kept because the ranking argument still explains
the sequencing: there were exactly four outbound email paths in the
entire backend:

| Call site               | Email                    |
| ----------------------- | ------------------------ |
| `auth_views.py:588`     | email verification       |
| `auth_views.py:692`     | password reset           |
| `team_views.py:448`     | team invitation          |
| `ai_cost_report.py:445` | internal ops cost report |

That's it. No Railway cron sends a digest. So:

> If you are not currently looking at Genos, **Genos never contacts you.** Not
> when you're @-mentioned. Not when a task is assigned to you. Not when someone
> replies in your thread. Not when you're added to a project.

Web push exists, but it only fires for users who granted browser permission, on
a device that's on, in a browser that's running. It is a supplement to email, not
a substitute — Slack, Jira, Linear and Notion all send email _and_ push, and all
of them treat email as the reliable channel.

That "push exists" claim needed a real caveat, found by testing on a device
(2026-07-29): push was fully built and correctly deployed, and still reached
nobody, because the suppression gate was keyed per *user* rather than per
*device* — one open laptop tab silenced every device that user owned (fixed in
api #208 / fe #298; see `MOBILE_EXPERIENCE_PLAN.md`). Worth holding onto while
reading the rest of this document: **"the feature is built" and "the user is
reached" are different claims**, and for every notification channel here, only
the second one counts.

**Why this outranks everything else:** every other item on this list improves the
experience of someone who came back. This one determines whether they come back
at all. A collaboration tool where a mention doesn't reach the person mentioned
doesn't fail loudly — it just quietly stops being where work happens, because
people learn they can't rely on it.

**What's needed:**

- Transactional: mentioned, assigned, thread reply, added to project/channel,
  inbox request awaiting you.
- A daily/weekly digest for the rest, which is what actually drives return
  visits.
- Per-category email toggles. **The preference model already supports this** —
  `NotificationPreference` has the categories and mutes; it needs an email
  channel alongside the push channel, not a new schema.
- Unsubscribe links (legally required for digests) and a bounce/complaint path.
- Batching, so ten mentions in a minute produce one email rather than ten.

**Depended on §3.4 — that dependency is now satisfied.** A daily digest has to
fire at a sensible local hour, and per-user date math shipped 2026-07-30
(api #213/#214, fe #320), so `user_now(user)` answers "is it 8am for this
person" and `CustomUser.timezone IS NULL` distinguishes "don't know" from
"chose UTC" — which is the case a digest scheduler has to handle explicitly.

### 3.2 ✅ Mobile — Waves 0–3 SHIPPED (this section's original evidence was stale)

**Full evidence and plan: `MOBILE_EXPERIENCE_PLAN.md`.**

**Corrected 2026-08-02, and this is the fourth time this doc has carried a
stale "X doesn't exist" claim — see the method note in §4.2.** Every concrete
"a phone user cannot…" in the original text is now false, verified against
source:

| Original claim                                                            | Reality (2026-08-02)                                                                                                                                                                                                                                                                                                          |
| ------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| "cannot reach settings / sign-out — the sidebar returns `null` on mobile" | The sidebar _does_ still return null, but `MobileAccountSheet` (a 5th tab-bar entry) now hosts profile, team switch, theme, Settings and sign-out (fe #293).                                                                                                                                                                  |
| "no install prompt and no iOS meta", so no iOS push                       | `InstallBanner` + `useInstallPrompt` exist and `index.html` carries the apple-touch-icon / apple meta (fe #290, #292). iOS push then took three more fixes — a per-user presence key that silenced every device (api #208), the 30–90s JS-suspension window (api #209), and the badge/duplicate-card coupling (fe #297–#299). |
| "the inbox tab opens to an unusable page"                                 | Density pass shipped (fe #294); the inbox is a normal mobile surface.                                                                                                                                                                                                                                                         |
| "v3 channel is hover-only, so shipping it would _remove_ mobile chat"     | `MessagesPaneV3` wires `useLongPress` → `touchOpen` for the row toolbar and `V3ChatShell` has a real `isMobile` single-pane branch (fe #295). The deadline this warned about was met.                                                                                                                                         |

Also shipped in the same sequence: an app-shell service worker with
**network-first navigations** (fe #296 — deliberately reversing the plan's own
"cache-first shell" line, which would have re-broken the stale-deploy bug from
fe #291), and the mobile viewport arithmetic that made the app _look_ broken on
a phone — `100dvh`, a real `--BottomTabBar-height`, and `visualViewport`-based
keyboard insets (fe #302, #303).

The argument that motivated all this still stands and is worth keeping: Genos
contains a **chat product**, and the expectation for chat on a phone is not
"the web app is responsive", it's "notifications arrive and I can reply in ten
seconds". A team evaluating Genos as their chat tool tests that in the first
hour.

**What's left is polish, not absence:** the one-handed pass on the v3 composer
and swipe-back (Wave 2's tail), `useWindowSize` mis-sizing the todo pane while
the keyboard is up, and the standing convention that **a new surface isn't done
without a mobile layout** — the original freeze happened because mobile was a
pass rather than a definition of done. Native remains deliberately deferred.

### 3.3 ✅ Onboarding and empty states — SHIPPED 2026-08-02

**genos-api #248, genos-frontend #347 / #348.** Three pieces:

- **Opt-in starter workspace.** A checkbox on team creation (default ON) seeds
  a _Getting started with Genos_ project whose six tasks **are** the product
  tour — invite teammates → create a real project → ask Spotlight → turn on
  notifications → connect an integration → _delete this project_ — plus a
  milestone, sprint, tags, one dependency (so the graph view has something to
  show) and two todos. Reversibility is written into the content.
- **The Genos Guide.** Nine detailed manual notes seeded into a _Genos Guide_
  My Notes folder, **one copy per user per team**, hooked on `/team/join/` —
  which the client calls on every team switch, so existing users pick it up
  with no backfill. The point isn't the reading: Spotlight's retrieval is
  ACL-scoped, so seeding the manual as notes makes _"how do I mute a chat?"_
  a question Genos answers with a citation.
- **Empty-state CTAs** where an action exists — New task on the sprint board,
  New Group Message on the GM pane. The inbox was deliberately left alone: it
  is receive-only, and a button navigating somewhere arbitrary is noise.

**The doc's own suggestion here was half wrong, which is worth recording.**
It proposed repurposing `create_demo_environment`. The _machinery_ was
reusable — sprint, milestone-with-backing-task, and blueprint-task helpers all
are — but the **content was not**: it is written around four bot teammates,
with ~30 hard-coded references to them in prose beyond the assignee keys, and
`is_demo=True` is a **self-destruct flag** (LogoutView deletes the whole
environment; a daily sweeper reaps it). Reusing the demo path for a real team
would have made the workspace evaporate on sign-out. The starter seeder
therefore shares helpers and nothing else, and a test pins that
`delete_demo_environment` cannot reach a starter workspace.

Two placement rules fell out of the ACL and are worth keeping: guide notes are
**per-user my-notes** (team notes are deletable by any editor, and an
owner-only copy would be invisible to every teammate's Spotlight), and
idempotency is a `TeamMembers.guide_seeded_at` stamp rather than a folder
check — personal-folder deletion is a hard recursive delete, so a folder check
would re-ambush anyone who deleted their guide on every team switch.

### 3.4 ✅ Server-side "today" is UTC for everyone — FIXED

**Shipped 2026-07-30: api #213 (foundation) + api #214 (agent tools) + fe #320
(the client reports its zone).** `TIME_ZONE` is still `"UTC"`, which is correct
for STORAGE; what changed is that date-boundary math no longer is.

The original symptom: for a user in Tokyo (UTC+9) the server's "today" was
wrong for **nine hours of every day** — ask Spotlight "what's due today" at 9am
JST and it answered for yesterday.

- `CustomUser.timezone`, **nullable with no default**. NULL means _unknown_,
  which is deliberately not "chose UTC": the digests in §3.1 have to know
  whether they know where someone is before firing "at 8am local", and a
  `default="UTC"` would have erased that for every existing row.
- `origin/services/user_time.py` is the single place that decides which
  calendar day a moment falls in. **Read its docstring before using it** — the
  scope rule is the load-bearing part, not the code.
- The client PATCHes `Intl.DateTimeFormat().resolvedOptions().timeZone` at
  boot, only when it differs from what the server has.

**The scope rule, because getting it wrong is worse than the original bug:**

| Scope                  | Example                                       | Treatment                                                                                                                                |
| ---------------------- | --------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| Personal               | "my tasks due today", a digest for one person | the viewer's day                                                                                                                         |
| Agent tools            | any tool, even team-wide data                 | the ASKING user's day — a result goes into one person's answer and is never cached across users                                          |
| Shared REST resource   | a sprint's day count, a velocity bucket       | server time — two users in different zones must not get different bytes, and some of those responses are cached under user-agnostic keys |
| Quota / billing window | `search_engine/quota.py`                      | **fixed zone, never per-user** — otherwise a daily window is resettable by changing your timezone, i.e. free quota on demand             |

**Residuals, deliberate:** `sprint_views` (6 sites) and `task_activity_views`
(2) stay on server time per the table above. `task_views`'s five `daysLeft`
computations were left alone because the frontend already re-derives that
number client-side (`deriveDaysLeft`) — the server value goes stale in cache
regardless of zone.

**One trap worth carrying forward:** the site count in the original text
("at least eight") was low — it's ~25 — and `get_my_schedule` hid its day
boundary across two lines (`today = now.date()` then
`make_aware(datetime.combine(today, time.min))`), so grepping for
`timezone.now().date()` missed it. api #214 adds a source-level test that no
agent tool can pin a calendar day to server time, because the eval suite
asserts answers, not which clock produced them.

---

## 4. Tier 2 — the team

### 4.1 ✅ Guest / external collaborators — SHIPPED 2026-08-02

**genos-api #257–#260, genos-frontend #350.** A guest is a `CustomUser`
with `ProjectMembers` rows and **no `TeamMembers` row**, and that absence
is the entire security model: five team-wide gates deny them _without
knowing guests exist_ — public Team Notes folders, the team roster, tier
inheritance (a guest in a `max` team resolves to `free`, with no tier
code changed), the socket presence room, and the agent's roster tool.

The alternative — a fourth `member_role` value on `TeamMembers` — would
have inherited all five as **grants**, turning a role into an open-ended
audit. Fail-closed by construction beat fail-closed by vigilance.

Invitations reuse the `TeamInvite` token flow rather than the inbox: a
guest is external, with no inbox to receive a request in and no
workspace to browse, so an emailed token is the only entry point that
works — which also made it a one-repo change instead of three.

Roster narrowing had to cover all three "who exists?" surfaces at once
(`getMyTeams`, `getTeamMembers`, and the `@`-mention source), since
narrowing two just moves the enumeration to the third. Guests get no GM
channel list at all — that list is team-wide and includes private
channels.

**The audit this section demanded is [`ACL_AUDIT.md`](./ACL_AUDIT.md),
and it found the model did not hold for full members either** — see the
note below. That remediation shipped first.

The original argument, kept because it is what made the sequencing
right:

No guest concept exists — membership is `TeamMembers` / `ProjectMembers`, all
full members. There is no way to bring in a client, contractor, or partner
scoped to one project.

Slack has Connect and guests, Notion has guests, Jira has customer portals. For
agencies and consultancies this isn't a nice-to-have, it's the shape of their
work. It's also a natural paid-tier lever.

The hard part isn't the role — it's auditing every list endpoint so a guest can't
enumerate the whole team. That's a security review, not a feature toggle.

⚠️ **That audit has now been run — [`ACL_AUDIT.md`](./ACL_AUDIT.md), 2026-08-02
— and it changes the order of this section.** 208 endpoints checked against
source; **the ACL model does not hold for full members either.** Live defects,
independent of guests: `POST /team/join/` granted membership to any team with no
authorization at all; a family of read endpoints took the caller's identity from
a query parameter; task, milestone and sprint objects are addressable by
sequential integer id with no membership check. Two structural causes — there
was **no permission layer** in the codebase (no `BasePermission` subclass
existed, and `DEFAULT_PERMISSION_CLASSES` is unset, so DRF's fallback is
`AllowAny`), and `resolve_*_role` returns `VIEWER` for a _non-member_, so every
guard written as "resolve the role, then compare" admits strangers.

**Remediation shipped before the guest role**, on its own cadence: a guest is a
tightening of an ACL model that had to hold first. Sequencing, and the
`ProjectMembers`-only guest model that falls out of it, are in `ACL_AUDIT.md`.

**That remediation is now complete — all 208 rows closed or refuted**
(api #251–#256 and #265–#273, plus sockets #14 and collab #8). Two results
are worth carrying out of the audit and into any future one, because neither
is about ACLs:

- **Roughly one row in six was not a defect.** Six of the 39 `high` rows
  already had the check they were reported to lack. Fixing the list without
  re-reading each handler would have produced six pointless changes to correct
  code.
- **The most severe finding was hiding inside a deferral.** `GithubWebhookView`
  was filed two tiers low with a written rationale for not fixing it; reading
  the handler (api #273) found an unauthenticated cross-tenant write. Hence the
  audit's own rule: **a summary is not a finding, a severity is not a finding,
  and a deferral rationale is not a finding.**

### 4.2 ⚠️ Admin role and ownership transfer — MOSTLY ALREADY BUILT

**Corrected 2026-07-31.** Both claims in the original text were wrong, and §2
of this very doc contradicted them ("Roles: owner / editor / viewer, at both
team and project level"). See the note at the end of this section.

**"There is no admin tier below owner" — false.** `editor` IS that tier, and
`origin/services/member_roles.py` says so in as many words: _"editor —
Everything the owner can do EXCEPT those two. Invite/add members, rename,
change the avatar, and set other members' roles. **Exists because a single
owner was a hard bottleneck on day-to-day admin.**"_ It was built for exactly
the reason this section listed as missing.

**"There is no ownership transfer" — false.** It exists for all three
ownable entities, end to end:

| Scope      | UI                                        | Endpoint guard                                                      |
| ---------- | ----------------------------------------- | ------------------------------------------------------------------- |
| Team       | `ModalTeamProfile` → `ModalTransferOwner` | `team_views.py:111` — "Only the team owner can transfer ownership." |
| Project    | `ModalProjectProfile`                     | `prj_views.py:71`                                                   |
| GM channel | `ModalGMProfile`                          | `channel_views.py:554`                                              |

The transfer validates that the recipient is already an active member, and
it's a one-field update on the owner FK — `member_role` never encodes `owner`,
which is why there's no way to end up with zero or two owners.

**Nor can a team be orphaned by someone leaving:** `team_views.py:312` refuses
it outright — "The team owner cannot leave the team."

#### What is actually still missing

One narrow thing was a genuine bus-factor gap — just a much smaller one than
"no ownership transfer". **It is now SHIPPED** (api #216 + #217, fe #322):

- ~~**No recovery path for an absent owner.**~~ Transfer is still
  owner-_initiated_, but an active team **editor** can now file a claim
  against the current owner; if the owner neither approves nor rejects it
  within **30 days**, the editor may take ownership. Endpoints under
  `/api/v2/team/ownership-claim/`, UI in the inbox (`item_type 5`) and the
  team profile.

**The design this section originally suggested is not implementable, and the
reason generalises.** It proposed "claim ownership after a verified inactivity
window". There is no such window to verify: `CustomUser.last_seen` _and_
`ts_last_login_at` are **both `auto_now=True` and neither is ever assigned
explicitly**, so they bump on any save of the user row. They mean "row last
written", not "user last seen". **Any future feature needing real
last-activity or last-login must fix those columns first.** This one worked
around them by making the evidence of absence the owner's own silence in
response to a request addressed to them — auditable, and produced by the
claim itself.

**Still open, deliberately:** a team of one owner plus only _viewers_ has
nobody eligible, because only an owner or editor can promote anyone — and that
is exactly the shape of team most likely to strand. Widening eligibility to
any member would let a viewer take a team over by waiting, which is the worse
trade. The mitigation is product-side: prompt teams to appoint a second
manager. It also still interacts with §5.2 — "who took ownership of this team,
and when" is precisely what the missing account-level audit log should record;
today it exists only as a `logger.warning`.

**Method note, since this is the third section of this doc to be wrong the
same way.** The original claims were plausible readings of the _model_ layer —
`TeamMaster.owner` is a single FK, and `member_role` really is only
`editor`/`viewer` — but ownership lives in the FK by design and the editor
role is the admin tier. Reading the models without reading
`services/member_roles.py` or grepping the views produced a confident wrong
answer. **§2 of this doc was verified against source and §4.2 was not, which
is why they disagreed for three days.** When those two sections conflict,
believe §2.

### 4.3 Migration in and out

**In:** no importers. A team on Slack + Jira + Notion has to abandon their
history to try Genos. Even a partial CSV task import materially lowers that wall.

**Out:** partially answered as of 2026-08-02. Notes export to Markdown, and
**per-user data export** now ships (§5.4) — so an individual leaving has a real
answer. What's still missing is the **workspace-level** export a _team_ would
ask for at procurement time: "can we get _our_ data out if we leave?" The
per-user endpoint deliberately refuses to be that, because dumping shared team
content to one departing member is a privacy problem, not a feature. A
team-scoped export is a separate, owner-authorised job.

### 4.4 ✅ Public API and outbound webhooks — SHIPPED 2026-08-02

**genos-api #261–#264 and #274–#276; genos-frontend #351–#353;
genos-sockets #15–#16.** Full contract: [`PUBLIC_API.md`](./PUBLIC_API.md);
deploy: [`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md) §4.18.

What landed: API keys (personal access tokens **and** team-scoped keys,
SHA-256 hashed, revocable, `is_active`-checked on every request);
`/api/public/v1/` for me/projects/tasks with scope enforced on the HTTP
**method** so a read-only key cannot reach a write path added later;
per-key rate limiting; and outbound webhooks — a durable outbox, HMAC
signing with the timestamp inside the signed string, exponential
backoff, auto-disable after 10 consecutive failures, and an SSRF guard
(the first user-controlled outbound destination in the codebase).

**The three things this section previously listed as missing are now
done.** Not corrections — this text was accurate when written this
morning; the work landed the same day.

- **Settings → Developer** (fe #351/#352). Create and revoke keys,
  register webhook endpoints, choose their scope. A customer can onboard
  without anyone running a query on their behalf, which is what "shipped"
  has to mean for this item.
- **Events beyond tasks** (api #274): `task.comment_created` and
  `message.created`. A chat payload carries what people wrote, so the
  subscription model is deliberately **asymmetric** — `project_ids` is a
  _filter_ (empty means every project), `channel_ids` is an _allow-list_
  (empty means nothing). There is no subscribe-to-all-chat, and **DMs can
  never be named at all**. One admin configures these on behalf of
  everyone who talks in that channel, which is the whole reason the two
  axes don't mirror each other.
- **Published documentation.** A machine-readable OpenAPI document at
  `GET /api/public/v1/openapi.json` (api #275), a `/developers` reference
  in the landing site with worked examples and consistent dummy ids
  (fe #353), and `WEBSOCKET_EVENTS.md` in genos-sockets covering **both
  directions** of the socket contract (sockets #15/#16) — the first
  version documented only what the server emits, which is half of what a
  client needs to call it.

**The contract tests are where the real defects turned up** (api #276).
The existing suite was thorough about _authorization_ and asserted almost
nothing about _shape_. Pinning request and response shapes found eight
reachable 500s, and the worst was not in the public API at all:
`is_team_member` and `is_project_member` raised on an unparseable id, so
`?team_id=abc` was a 500 across **most of the product**, because the ACL
series in §4.1 routes through those two functions. Worth generalising: **a
test that asserts a shape finds a class of bug that a test asserting a
permission cannot see**, and this codebase had a lot of the second kind.

Still missing, and each is a real integrator ask — but these are
follow-ons to a shipped item, not the item:

- **A delivery log a customer can read.** The UI surfaces endpoint
  _health_ (consecutive failures, auto-disabled state); the per-delivery
  rows carry `last_status_code`/`last_error` and nothing exposes them.
  First thing anyone asks when a webhook goes missing.
- **Note and project events** — no emit points yet.
- **Per-endpoint editing** — endpoints are create/delete only, so changing
  a scope means recreating one, which rotates its signing secret.

The original argument, which is why this ranked where it did:

Teams expect to wire tools into their own workflows — a bot posting deploys into
a channel, a task created from a form, an event pushed to their data warehouse.
Without it, Genos can only ever be an endpoint, never part of a system. This is
also how integration ecosystems start: you don't build every integration, you let
people build them.

---

## 5. Tier 3 — the company

### 5.1 SSO and 2FA

See `AUTH_SECURITY_PLAN.md`. Short version: 2FA is next, enterprise SSO means
implementing SAML/OIDC as a Service Provider (you don't buy Okta), and it's
blocked on an org + verified-domain model that doesn't exist yet.

### 5.2 Audit log

`TaskActivity` gives a per-task audit trail, which is good — but there is no
account-level log. "Who removed this member", "who deleted that project", "who
changed our billing plan" have no answer.

Every enterprise security questionnaire asks for this, and it's the thing you
most wish you had retroactively after an incident, when it's too late to add.

**Two more events joined the list on 2026-08-02, and one of them is worse than
the general gap.** §4.4 shipped API keys and outbound webhooks: creating a key
mints a long-lived credential, and creating a webhook endpoint is a standing
instruction to send this team's data to an address somebody chose. Both are
exactly what an owner needs to review after the fact.

Both models do carry `created_by`, so the attribution exists — but only on the
**live row**, reachable only with database access, and the two differ in a way
that matters:

|                   | On revoke/delete                              | What survives                                           |
| ----------------- | --------------------------------------------- | ------------------------------------------------------- |
| `ApiKey`          | soft — `revoked_at` is stamped, the row stays | `created_by` is still readable                          |
| `WebhookEndpoint` | **hard `.delete()`**                          | **nothing — who added the exfiltration target is gone** |

And `WebhookDelivery.endpoint` is `on_delete=CASCADE`, so deleting an endpoint
takes **its entire delivery history** with it — every record of what was sent
to that address, gone in the same statement that removes the address.

So the honest statement is narrower than "no record" and worse in one place:
a deleted webhook endpoint leaves **no trace of itself, of who added it, or of
what it received**. That is precisely the state an incident review starts
from, and the one action a person covering their tracks would take. Item 8's
ownership-claim event (§4.2) is the third on the list, and it is a
`logger.warning` — a log line, not a queryable record.

### 5.3 Trust surface — ToS drafted (unpublished), the rest still open

Open items on the trust surface are tracked in Genos. The `/security` page,
the subprocessor list and `security.txt` are published.

**Terms of Service: drafted 2026-08-01 (genos-docs #59), deliberately not
published.** Japanese operative text + English summary, following the privacy
page's convention, grounded in the shipped product (Stripe auto-renewal + AI
credits, owner/editor/viewer roles, an explicit no-model-training commitment,
as-is availability, a 12-month-fees liability cap, 民法548条の4 amendment
clause, Japanese law). Placeholders for operator identity, court and date are
still open, and the liability cap and amendment clause want a counsel pass.

**Why unpublished, and what should trigger publishing.** Not because there's no
company yet — a 個人事業主 can publish 利用規約, and without a company the
liability cap protects _personal_ assets, so terms matter more, not less. The
real reason is exposure: 13 users, 1 team, nobody paying. **But Stripe checkout
is live in production**, so the first person who upgrades enters a paid contract
with no terms behind it. Publish before the first external signup, the first
paid subscription, or any public launch — whichever comes first.

Ordered by cost:

- **Cheap and immediate**: a `/security` page (how data is encrypted, where it's
  hosted, how to report a vulnerability), a subprocessor list — one is already
  written inside the privacy policy §3 (Stripe, Google Cloud / Railway,
  Gemini / Anthropic, Tavily, PostHog, Resend) and just needs promoting to its
  own page — and a status page. **This is the cheapest remaining item in the
  whole document.**
- **Moderate**: a DPA template. Required for any EU customer, and it's paperwork
  rather than engineering.
- **Expensive and slow**: SOC 2 Type II — months and real money. Worth starting
  only when a deal requires it, but worth _knowing_ the lead time now, because
  it's the item that most often blocks a close on a timeline you can't compress.

### 5.4 ✅ Account deletion and data export — SHIPPED 2026-08-02

**genos-api #249, genos-frontend #349.** Both obligations answered: erasure
(GDPR Art. 17) and access (Art. 15/20), self-service in Settings → Account,
no longer a manual DB operation.

**Deletion anonymizes the user row rather than deleting it, and the reason
generalises to any "just delete the user" request.** `CustomUser` is referenced
by ~66 foreign keys — **48 `SET_NULL`, 18 `CASCADE`, zero `PROTECT`**. A real
`.delete()` therefore _succeeds silently_ while orphaning every message, task,
comment and note the person authored inside teams that are still live, and
leaving **ghost `TeamMembers` rows** (`attendee` goes NULL, but the row still
counts as a member and the unique constraint doesn't dedupe NULLs). Overwriting
the identity keeps referential integrity and still satisfies erasure:

- identity fields overwritten; email becomes an unroutable
  `deleted-<uuid>@deleted.invalid` so the unique constraint holds and nothing
  can ever mail them again;
- password made unusable and `ConnectedAccount` rows deleted — those hold live
  third-party refresh tokens, i.e. credentials, not just PII;
- `is_active=False`, which SimpleJWT re-checks against the DB on **every**
  request, so all sessions on all devices die at once with no blacklist to
  maintain;
- personal-only data deleted outright (notification prefs, push subscriptions,
  todos, personal tags, personal notes) plus the AI/search rows keyed by a
  **bare `user_id` string** — those carry no FK, so nothing else would ever
  clean them up;
- teammates' boards keep their attribution, now reading "Deleted user".

**Ownership is the one hard blocker:** deletion 409s while the user solely owns
a team that still has other active members, and the UI names those teams
_before_ the user types a confirmation. Solo teams are closed with them.

**Deletion is account-wide, so the per-team exit has to be visible next to it
— fe #386.** Someone in two teams who is done with only one must _leave that
team_; deletion is the wrong tool and it can't be scoped. Leaving already
worked (`POST /team/leave/` soft-deletes the membership and cascades the
cross-team share revocation through `remove_team_member`), but it lived only
inside a team's own profile modal — so Settings → Account showed a two-team
user exactly one exit and it was the irreversible one. The Account panel now
lists the memberships with a Leave on each, above deletion, and the deletion
copy points at that list. Guest shells are omitted (reached through a share,
no membership to give up, `LeaveTeamView` refuses); a team you own shows the
transfer-ownership reason instead of a button, which is the same rule the
server enforces; leaving the team on screen clears `teamId`/`teamName` and
lands on `/jointeam`.

**Making Leave visible exposed that Leave didn't finish the job — api #307.**
`remove_team_member` soft-deleted the membership row and revoked what that
roster underwrote in OTHER teams, then stopped — but `TeamMembers` is not what
reads check. A project asks `ProjectMembers`, a channel asks `ChannelMember`,
a team folder asks `NoteFolderPermission`, and each of those rows outlived the
departure still granting what it granted. The project rows did worse than keep
access: `GetMyTeamsView` builds a **guest shell** for any team the caller holds
a `ProjectMembers` row in, so the team someone had just left came back in their
switcher labelled Guest with its projects open. Leaving now clears the near
side too — project rows deleted (the `post_delete` receiver takes the PM
channel row with them), the team's channel memberships soft-deleted, team-folder
grants dropped. The single exception is a `NoteFolderPermission` row stamped
`via_group_type="external_grant"`: another team's roster pays for that one.
Channel and project rows carry no provenance column, so they go and the guest
team re-admits if needed — **a row wrongly kept is silent access after leaving,
a row wrongly dropped is a re-invite**, and that asymmetry is why the cascade
errs toward revoking.

Account deletion doesn't run either cascade (it bulk-updates `TeamMembers`
directly), which is inert rather than a hole: `is_active=False` means no
session can ever use the rows it leaves behind.

**Export** streams one JSON document: profile, notification preferences,
memberships with resolved roles, personal notes (BlockNote JSON, lossless),
todos, tasks they own or are assigned, messages and comments they wrote, and
their AI conversation index. **Scope rule: their data, not their team's** —
handing a departing member a full copy of the shared workspace through a
self-service endpoint would be the actual privacy incident. This is _not_ the
workspace-level export §4.3 still wants.

**A latent auth bug surfaced while building this and is fixed in the same PR:**
OAuth sign-in never checked `is_active`. The password path gets it free via
`authenticate()`, but OAuth mints through `RefreshToken.for_user`, so a
deactivated — and now deleted — user completed the entire flow and received
tokens SimpleJWT then rejected on first use: a signed-in session that 401s on
everything. Now refused at the door with `reason=account_inactive`.

**Data residency** (an EU-hosted option) remains open: a genuine enterprise ask,
infrastructure-scale work, still deliberately deferred.

---

## 6. Not missing — shipped broken

Distinct from everything above: these are features we already offer and don't
deliver. The original framing was "worth fixing first _because_ it's cheap" —
half of §6.1 was, and is done; the other half turned out not to be. Cheapness
is a property of each fix, not of this category.

### 6.1 ✅ Arabic RTL — mirrored as of fe #321

**Two corrections and a fix, all 2026-07-30.** The original text said "Arabic
renders left-to-right" and blamed the hardcoded `<html lang="en">`. Both were
wrong: `lang`/`dir` had shipped since `0811befc`, so Arabic was getting
`dir="rtl"` and coming out HALF-mirrored — the browser flipped what it owns
while ~180 physical `ml`/`pr` shorthands stayed put, which is worse than plain
LTR. fe #319 closed the pre-mount window; **fe #321 mirrors the CSS.**

`src/i18n/locales/ar/` exists, so Arabic is offered. `<html lang>`/`<html dir>`
**are** set from the active locale — `I18nProvider.tsx:74-75` via `RTL_LOCALES`
(`i18n/types.ts:21`), shipped in `0811befc`, and now also written before React
mounts so the pre-mount window isn't `lang="en"` (#319).

**How it works now**, in case it needs changing:

- `stylis-plugin-rtl` on a dedicated emotion cache rewrites physical
  declarations as emotion serialises them. That reaches every `sx`, every
  `styled()` and Joy's own internal styles at once — the only way to cover
  ~180 shorthands without auditing each call site.
- **`prefixer` must be passed explicitly** alongside it: `stylisPlugins`
  REPLACES emotion's default list, so omitting it silently drops vendor
  prefixing for RTL users only.
- Joy's theme `direction` is set too, for the components that position by
  reading order (Select/Menu popper, Drawer anchor) rather than by CSS.
- **The cache is mounted ONLY for an RTL locale.** LTR keeps emotion's default
  cache, so six of the seven locales render exactly as before — the blast
  radius is one language.
- Direction reaches `ColorThemeProvider` by SUBSCRIPTION, not context: that
  provider renders `CssVarsProvider`, so it sits above `I18nProvider` and
  can't call `useTranslation()`. `i18n/types.ts` publishes the change from the
  one place that writes `<html dir>`.
- `App.css`'s own physical paddings became logical properties in fe #319,
  minus two rules keyed on hashed emotion class names (already one Joy bump
  from matching nothing).

**Residuals — this is NOT "Arabic is done":**

- **Third-party stylesheets (BlockNote, Virtuoso) never pass through emotion**,
  so nothing mirrors them. Known gap, no cheap fix.
- **Nobody who reads Arabic has looked at it.** The mechanism is verified — a
  test renders `sx={{marginLeft:"40px"}}` through the cache and asserts the
  computed style is `margin-right: 40px` — but the _result_ isn't. Icons that
  shouldn't mirror, strings that should stay LTR (code, IDs, task keys), and
  overall reading order all need a human. **Until that review happens, treat
  Arabic as "plausibly correct", not shipped.**

### 6.2 Accessibility is unverified

No axe/jest-axe, no automated a11y checks, no keyboard-navigation tests. `<main>`
appears only on the marketing pages, not in the app.

The honest statement is **unverified, not measured** — MUI Joy provides
reasonable semantics by default, so the app may be better than it looks. But the
EU Accessibility Act applies from mid-2025 and US public-sector buyers require
VPATs, so at some point someone will ask for evidence and there is none.

Cheapest first step: add `jest-axe` to the existing vitest suite and run it over
the main screens. That converts an unknown into a list.

---

## 7. Deliberately left out

Things that look like table stakes and aren't — recorded so they don't get
re-proposed:

- **Voice/video calling.** Enormous to build, well served by Zoom/Meet, and
  nobody switches tools for it. Integrate, don't build.
- **More integrations.** Slack/Teams/Linear connectors matter, but §4.4 (public
  API) was the right first move — it makes integrations possible without you
  building each one. **That move has now been made** (shipped 2026-08-02), so
  this entry has changed meaning: the argument for not building connectors is
  no longer "do the API first", it is "the API is there, let people use it".
- **Offline mode.** Notes already use IndexedDB via Yjs. Full offline is
  expensive and rarely decisive.
- **Custom domains / white-labelling.** Enterprise-only, and late.
- **Themes beyond light/dark.** Already have both; the rest is polish.
- **Trash / restore UI.** Most models soft-delete already, so the data is
  recoverable — this is a UI gap, not a data-loss risk. Real, but a tier below.
- **AI features.** Genos is _ahead_ here. The gap list is deliberately all
  non-AI, because the differentiator isn't what's stopping adoption.

---

## 8. Suggested order

Sequenced by (blocks adoption) × (cheap to build), not by tier number:

1. ✅ **`lang`/`dir` from the active locale** (§6.1) — **done.** The runtime
   half already shipped in `0811befc` (`I18nProvider.tsx:74-75`); frontend #319
   added the pre-mount write, so the hardcoded `<html lang="en">` no longer
   survives the catalog fetch, and converted `App.css` to logical properties.
   This was the cheap half of §6.1 — it does not, on its own, make Arabic
   render correctly.
   - ✅ **Mirror the CSS for RTL** (§6.1) — **done, fe #321.**
     `stylis-plugin-rtl` on an RTL-only emotion cache + Joy theme `direction`.
     **Still owed: a review by someone who reads Arabic**, plus third-party
     CSS (BlockNote, Virtuoso) which emotion can't reach. See §6.1.
2. ✅ **User timezone + server-side date math** (§3.4) — **done**: api #213
   (`CustomUser.timezone` + `services/user_time.py`), api #214 (agent tools),
   fe #320 (the client reports its zone). Turned out to be ~25 sites, not
   eight, and they don't all want the same treatment — §3.4 has the scope
   table. This is what makes "send the digest at 8am local" possible in
   item 3.
3. ✅ **Email notifications** (§3.1) — **LIVE IN PRODUCTION 2026-08-02**.
   Transactional-batched first and digest second, exactly as prescribed, on
   the existing preference model.
4. ✅ **Onboarding + empty states** (§3.3) — **SHIPPED 2026-08-02.** Starter
   workspace + the Genos Guide notes + empty-state CTAs. The demo seeder's
   _machinery_ was reusable; its content was not (§3.3).
5. ~~**Break-glass ownership recovery** (§4.2)~~ — **SHIPPED** (api #216 +
   #217, fe #322). A team editor can claim ownership from an owner who does
   not respond within 30 days. Residual: a team with no editor at all still
   needs support, and §5.2's audit log is still the right home for the event.
6. ✅ **Account deletion + data export** (§5.4) — **SHIPPED 2026-08-02.**
   Legal obligation answered; also fixed a latent OAuth `is_active` bypass.
7. ✅ **PWA to a real mobile standard** (§3.2) — **Waves 0–3 shipped**
   (fe #290–#303). §3.2's original "a phone user cannot…" evidence is stale
   and has been corrected in place. What remains is polish: the one-handed v3
   composer pass and swipe-back.
8. ✅ **Guest collaborators** (§4.1) — **SHIPPED 2026-08-02** (api #257–#260,
   fe #350). The security review this item demanded is
   [`ACL_AUDIT.md`](./ACL_AUDIT.md), and it found the ACL model did not hold
   for full members either — 208 endpoints, remediated first, on its own
   cadence. **This item's cost was almost entirely the audit, not the role.**
9. ✅ **Public API + webhooks** (§4.4) — **SHIPPED 2026-08-02** (api
   #261–#264 and #274–#276, fe #351–#353, sockets #15–#16). Keys, the
   public endpoints, outbound webhooks with scope, Settings → Developer,
   an OpenAPI document and a `/developers` reference. Follow-ons — a
   delivery log, note/project events, endpoint editing — are in §4.4.
10. **Trust surface** (§5.3) — the ToS is drafted and awaiting a publish
    decision; the `/security` page + subprocessor list is the cheapest
    remaining item in this document. SOC 2 when a deal needs it.

**Nine of the ten items are done — every Tier-1 item, all of Tier 2 except
migration in and out, and the Tier-3 legal obligation.** What this document
would now argue for, in order: **the `/security` page and publishing the
ToS** (item 10's cheap half, and the one a company asks for first — and
cheaper than it was, since fe #353 built the public-page pattern it needs),
then the **account-level audit log** (§5.2), which is the only Tier-3 gap
with no workaround at all and has just acquired two more events it ought to
record. **Importers and workspace-level export** (§4.3) are the last open
Tier-2 item and the one a team asks about at procurement time.

**A note on what this document has been for.** Of the work it caused, the
single largest piece — the 208-endpoint ACL audit and its remediation across
three repos — was never one of the ten items. It was found by taking item 8's
own sentence literally: _"the hard part isn't the role — it's auditing every
list endpoint."_ The ranked list was right about the order and wrong about the
size, which is the failure mode to expect from any list like it.

**Residuals that are NOT code work**, and so won't get done by picking up the
next item:

- Arabic needs a reviewer who reads it (§6.1). The mechanism is tested; the
  result is unverified.
- The ToS needs its placeholders filled and a counsel pass before it can be
  published (§5.3).
- ~~The agent eval quality gate has been **inert** since the GCP env was
  torn down~~ — **RESTORED 2026-08-01** (api #238 split the gate onto
  `RUN_AGENT_EVALS`; WIF pool undeleted; AR repo + opensearch image
  rebuilt per [`ENVIRONMENTS.md`](./ENVIRONMENTS.md) §CI; proven
  end-to-end on api #235's gate run). Kept for the two-causes lesson:
  turning off GCP _hosting_ also turned off GCP-backed _evals_ because
  one variable gated both, and the WIF pool died with the env because
  it lived in the same Terraform config.
