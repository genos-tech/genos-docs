# Product readiness — what's missing before Genos can be a global product

**Status:** proposal, no decisions taken. Written 2026-07-28.
**Last verified:** 2026-08-01. §8 items 1, 1b, 2 and **5** are SHIPPED; §6.1
and §3.4 rewritten from "gap" to "done, with these residuals". **§4.2 was
wrong — the admin role and ownership transfer both already exist** (see its
method note), and its one real residual — recovery from an absent owner — has
now shipped too.
**Item 3 (email notifications) is IMPLEMENTED as of 2026-08-01** — merged
dark behind `EMAIL_NOTIFICATIONS_ENABLED`, see §3.1 and
[`EMAIL_NOTIFICATIONS.md`](./EMAIL_NOTIFICATIONS.md). **Item 4
(onboarding + empty states) is now the top of the list.**
**Question this answers:** *"If there is no X, most users don't want to use it.
What is X?"* — the table stakes, not feature ideas.

---

## 0. How to use this doc

1. **§1** — the ranked answer. If you read one section, this one.
2. **§2** — what already exists, verified. Read before §3, or the gap list
   reads as "we're nowhere", which is wrong.
3. **§3–§5** — one section per tier of abandonment.
4. **§6** — things shipped *broken*, which is a different problem from a thing
   that is missing. §6.1 is now fixed and kept for the reasoning; §6.2 is open.
5. **§7** — what I deliberately left off, and why.
6. **§8** — suggested order.

Related: `AUTH_SECURITY_PLAN.md` (SSO, 2FA, enterprise auth — cross-referenced
here, not repeated), `MOBILE_EXPERIENCE_PLAN.md` (the §3.2 evidence and plan,
same treatment), `UX_TIER_MODEL_PLAN.md` (which tier gets what),
`SUBSCRIPTION_TIERS.md`.

---

## 1. The ranked answer

"Most users won't use it without X" is really three different questions, and
mixing them is how a list like this becomes useless. Ordered by how early the
user gives up:

### Tier 1 — a single user quietly stops coming back (week 1)

| # | Missing | Why it's fatal on its own |
| --- | --- | --- |
| ~~1~~ | ~~**Email notifications**~~ | **IMPLEMENTED 2026-08-01** (dark behind a flag) — see §3.1. Left in the table for the same renumbering reason as item 4 below. |
| 2 | **A real mobile experience** | Genos includes chat. Chat you can't read on a phone isn't chat. |
| 3 | **Onboarding + empty states** | A new team lands in a blank app with no first action. |
| ~~4~~ | ~~**Server-side "today" is UTC**~~ | **FIXED** (api #213/#214, fe #320) — see §3.4. Left in the table because the ranking above it is what the doc argues, and renumbering would break every reference to items 1–3. |

### Tier 2 — one user likes it, the team can't adopt it

| # | Missing | Why it blocks |
| --- | --- | --- |
| 5 | **Guest / external collaborators** | No way to include a client, contractor, or partner without giving them a full seat. |
| 6 | ~~**Admin role + ownership transfer**~~ | **BUILT** — the `editor` role is the admin tier, transfer exists for team/project/GM, and break-glass recovery for an *absent* owner shipped in api #216/#217 + fe #322 (§4.2). Residual: a team with no editor at all still needs support. |
| 7 | **Migration in and out** | No importers, and no data export. Switching cost in is high, and "can we get our data out" has no answer. |
| 8 | **Public API + outbound webhooks** | Every serious tool is expected to be automatable. We have inbound GitHub only. |

### Tier 3 — a company can't buy it

| # | Missing | Why it blocks |
| --- | --- | --- |
| 9 | **SSO + 2FA** | Covered in `AUTH_SECURITY_PLAN.md` — not re-derived here. |
| 10 | **Audit log** | "Who deleted that project" has no answer above the task level. |
| 11 | **Trust surface** | No SOC 2, DPA, subprocessor list, or status page. Security review stops here. |
| 12 | **Account deletion + data residency** | GDPR/CCPA make deletion a legal obligation, not a feature. |

**If you only do one thing: #1.** It is the difference between a tool people
open when they remember and a tool that pulls them back. Everything else on this
list is a smaller multiplier on a product nobody returned to.

**One framing note.** Genos is chat *and* tasks *and* notes *and* an AI agent at
once — it competes with Slack, Jira and Notion simultaneously. That raises the
bar on two of these specifically: mobile (because a chat product's phone bar is
much higher than a wiki's) and importers (because you're asking a team to leave
three tools, not one).

---

## 2. What already exists

Verified against source on 2026-07-28. This matters: the gaps above are a
*short list against a substantial product*, not a description of an empty one.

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
  mutes, and per-object mutes. The *delivery channels* are the gap, not the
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
- **Legal pages**: privacy policy and terms exist in the landing site.

---

## 3. Tier 1 — the single user

### 3.1 ✅ Email notifications — IMPLEMENTED 2026-08-01 (dark until the flag flips)

**Shipped as genos-api #239–#244 and genos-frontend #344 / #345.**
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

**Still open before it reaches users** (ops, not code): create the two
Railway cron services, configure the Resend webhook, then flip
`EMAIL_NOTIFICATIONS_ENABLED` — staging first, prod only after the
webhook is live. Residual code gaps are listed in EMAIL_NOTIFICATIONS.md
§3 (`muted_targets` parity, locales beyond en/ja).

The original finding, kept because the ranking argument still explains
the sequencing: there were exactly four outbound email paths in the
entire backend:

| Call site | Email |
| --- | --- |
| `auth_views.py:588` | email verification |
| `auth_views.py:692` | password reset |
| `team_views.py:448` | team invitation |
| `ai_cost_report.py:445` | internal ops cost report |

That's it. No Railway cron sends a digest. So:

> If you are not currently looking at Genos, **Genos never contacts you.** Not
> when you're @-mentioned. Not when a task is assigned to you. Not when someone
> replies in your thread. Not when you're added to a project.

Web push exists, but it only fires for users who granted browser permission, on
a device that's on, in a browser that's running. It is a supplement to email, not
a substitute — Slack, Jira, Linear and Notion all send email *and* push, and all
of them treat email as the reliable channel.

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

### 3.2 🔴 Mobile

**Full evidence and plan: `MOBILE_EXPERIENCE_PLAN.md`.** Summary, with the
state corrected against source (this section originally said "partial,
task-only" — in fact chat, notes, *and* tasks each have a dedicated mobile
layout):

There was exactly **one mobile pass** — PR #146 `prepare-mobile-size-layout`,
merged 2026-05-23 — and the product has grown around it since: ~1,000 commits,
five new feature areas, no dedicated mobile work. The branch name is the
diagnosis: it was a mobile-*size* pass, and **resizing the desktop UI to fit a
phone is not a mobile experience** — the UI has to be designed for the phone
(touch, one hand, no hover), not shrunk to it. Concretely, today a phone user
cannot: reach settings, notification preferences, or sign-out at all (the
sidebar that hosts them returns `null` on mobile); open the inbox tab that's
in their own tab bar to a usable page; or receive push on iOS (which requires
an installed PWA — there's no install prompt and no iOS meta). And the v3
channel surface slated to replace legacy chat is hover-only by its own
comment, so shipping it as-is would *remove* mobile chat.

Genos contains a **chat product**. The expectation for chat on a phone is not
"the web app is responsive", it's "notifications arrive and I can reply in ten
seconds". Slack's mobile app is arguably the reason Slack won. A team evaluating
Genos as their chat tool will test this in the first hour.

Realistic sequencing: **make the PWA genuinely good first** (installable,
offline-tolerant, push working reliably, chat and notes usable one-handed), and
treat native as a later, separately-justified investment. The PWA groundwork is
already laid; it just hasn't been driven to a usable standard for chat.
`MOBILE_EXPERIENCE_PLAN.md` §5 sequences this into four waves, starting with a
days-scale correctness wave that alone makes iOS push reachable.

### 3.3 🟡 Onboarding and empty states

There is no onboarding flow anywhere in the frontend. A new team signs up and
lands in an empty app.

Every product on your comparison list solves this the same way: a short guided
setup, a sample project you can poke at and delete, and empty states that offer
the next action instead of showing an empty list. Genos has an unusual advantage
here — the **demo seeder** already builds a fully populated environment
(`create_demo_environment`). Much of the work is repurposing that as an opt-in
starter workspace rather than building it fresh.

The cost of not having it is invisible: people don't complain, they just never
reach the point where the product is good.

### 3.4 ✅ Server-side "today" is UTC for everyone — FIXED

**Shipped 2026-07-30: api #213 (foundation) + api #214 (agent tools) + fe #320
(the client reports its zone).** `TIME_ZONE` is still `"UTC"`, which is correct
for STORAGE; what changed is that date-boundary math no longer is.

The original symptom: for a user in Tokyo (UTC+9) the server's "today" was
wrong for **nine hours of every day** — ask Spotlight "what's due today" at 9am
JST and it answered for yesterday.

- `CustomUser.timezone`, **nullable with no default**. NULL means *unknown*,
  which is deliberately not "chose UTC": the digests in §3.1 have to know
  whether they know where someone is before firing "at 8am local", and a
  `default="UTC"` would have erased that for every existing row.
- `origin/services/user_time.py` is the single place that decides which
  calendar day a moment falls in. **Read its docstring before using it** — the
  scope rule is the load-bearing part, not the code.
- The client PATCHes `Intl.DateTimeFormat().resolvedOptions().timeZone` at
  boot, only when it differs from what the server has.

**The scope rule, because getting it wrong is worse than the original bug:**

| Scope | Example | Treatment |
| --- | --- | --- |
| Personal | "my tasks due today", a digest for one person | the viewer's day |
| Agent tools | any tool, even team-wide data | the ASKING user's day — a result goes into one person's answer and is never cached across users |
| Shared REST resource | a sprint's day count, a velocity bucket | server time — two users in different zones must not get different bytes, and some of those responses are cached under user-agnostic keys |
| Quota / billing window | `search_engine/quota.py` | **fixed zone, never per-user** — otherwise a daily window is resettable by changing your timezone, i.e. free quota on demand |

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

### 4.1 Guest / external collaborators

No guest concept exists — membership is `TeamMembers` / `ProjectMembers`, all
full members. There is no way to bring in a client, contractor, or partner
scoped to one project.

Slack has Connect and guests, Notion has guests, Jira has customer portals. For
agencies and consultancies this isn't a nice-to-have, it's the shape of their
work. It's also a natural paid-tier lever.

The hard part isn't the role — it's auditing every list endpoint so a guest can't
enumerate the whole team. That's a security review, not a feature toggle.

### 4.2 ⚠️ Admin role and ownership transfer — MOSTLY ALREADY BUILT

**Corrected 2026-07-31.** Both claims in the original text were wrong, and §2
of this very doc contradicted them ("Roles: owner / editor / viewer, at both
team and project level"). See the note at the end of this section.

**"There is no admin tier below owner" — false.** `editor` IS that tier, and
`origin/services/member_roles.py` says so in as many words: *"editor —
Everything the owner can do EXCEPT those two. Invite/add members, rename,
change the avatar, and set other members' roles. **Exists because a single
owner was a hard bottleneck on day-to-day admin.**"* It was built for exactly
the reason this section listed as missing.

**"There is no ownership transfer" — false.** It exists for all three
ownable entities, end to end:

| Scope | UI | Endpoint guard |
| --- | --- | --- |
| Team | `ModalTeamProfile` → `ModalTransferOwner` | `team_views.py:111` — "Only the team owner can transfer ownership." |
| Project | `ModalProjectProfile` | `prj_views.py:71` |
| GM channel | `ModalGMProfile` | `channel_views.py:554` |

The transfer validates that the recipient is already an active member, and
it's a one-field update on the owner FK — `member_role` never encodes `owner`,
which is why there's no way to end up with zero or two owners.

**Nor can a team be orphaned by someone leaving:** `team_views.py:312` refuses
it outright — "The team owner cannot leave the team."

#### What is actually still missing

One narrow thing was a genuine bus-factor gap — just a much smaller one than
"no ownership transfer". **It is now SHIPPED** (api #216 + #217, fe #322):

- ~~**No recovery path for an absent owner.**~~ Transfer is still
  owner-*initiated*, but an active team **editor** can now file a claim
  against the current owner; if the owner neither approves nor rejects it
  within **30 days**, the editor may take ownership. Endpoints under
  `/api/v2/team/ownership-claim/`, UI in the inbox (`item_type 5`) and the
  team profile.

**The design this section originally suggested is not implementable, and the
reason generalises.** It proposed "claim ownership after a verified inactivity
window". There is no such window to verify: `CustomUser.last_seen` *and*
`ts_last_login_at` are **both `auto_now=True` and neither is ever assigned
explicitly**, so they bump on any save of the user row. They mean "row last
written", not "user last seen". **Any future feature needing real
last-activity or last-login must fix those columns first.** This one worked
around them by making the evidence of absence the owner's own silence in
response to a request addressed to them — auditable, and produced by the
claim itself.

**Still open, deliberately:** a team of one owner plus only *viewers* has
nobody eligible, because only an owner or editor can promote anyone — and that
is exactly the shape of team most likely to strand. Widening eligibility to
any member would let a viewer take a team over by waiting, which is the worse
trade. The mitigation is product-side: prompt teams to appoint a second
manager. It also still interacts with §5.2 — "who took ownership of this team,
and when" is precisely what the missing account-level audit log should record;
today it exists only as a `logger.warning`.

**Method note, since this is the third section of this doc to be wrong the
same way.** The original claims were plausible readings of the *model* layer —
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

**Out:** notes export to Markdown, but there is **no workspace-level export**.
"Can we get our data out if we leave?" is a standard procurement question, and
"no" ends evaluations. It's also the honest counterpart to asking someone to
migrate *in*.

### 4.4 Public API and outbound webhooks

The only webhook is *inbound* from GitHub. There are no API keys or personal
access tokens, and no outbound events.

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

### 5.3 Trust surface

No SOC 2, no DPA, no subprocessor list, no status page, no security contact,
no published uptime commitment.

Ordered by cost:

- **Cheap and immediate**: a `/security` page (how data is encrypted, where it's
  hosted, how to report a vulnerability), a subprocessor list, a status page.
- **Moderate**: a DPA template. Required for any EU customer, and it's paperwork
  rather than engineering.
- **Expensive and slow**: SOC 2 Type II — months and real money. Worth starting
  only when a deal requires it, but worth *knowing* the lead time now, because
  it's the item that most often blocks a close on a timeline you can't compress.

### 5.4 Account deletion and data residency

There is **no account-deletion or data-export endpoint anywhere** in the API.

Under GDPR and CCPA this is not a feature, it's an obligation — right to erasure
and right to access. Any EU user can demand both, and "we don't have that built"
isn't a defence. Today it would be a manual DB operation, which doesn't scale and
isn't auditable.

Data residency (an EU-hosted option) is a genuine enterprise ask but is
infrastructure-scale work; note it as known and defer.

---

## 6. Not missing — shipped broken

Distinct from everything above: these are features we already offer and don't
deliver. The original framing was "worth fixing first *because* it's cheap" —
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
  computed style is `margin-right: 40px` — but the *result* isn't. Icons that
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
  API) is the right first move — it makes integrations possible without you
  building each one.
- **Offline mode.** Notes already use IndexedDB via Yjs. Full offline is
  expensive and rarely decisive.
- **Custom domains / white-labelling.** Enterprise-only, and late.
- **Themes beyond light/dark.** Already have both; the rest is polish.
- **Trash / restore UI.** Most models soft-delete already, so the data is
  recoverable — this is a UI gap, not a data-loss risk. Real, but a tier below.
- **AI features.** Genos is *ahead* here. The gap list is deliberately all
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
3. ✅ **Email notifications** (§3.1) — **IMPLEMENTED 2026-08-01**, dark
   behind `EMAIL_NOTIFICATIONS_ENABLED`. Transactional-batched first and
   digest second, exactly as prescribed, on the existing preference
   model. Going live is an ops checklist (§3.1), not code.
4. **Onboarding + empty states** (§3.3) — largely repurposing the demo seeder.
5. ~~**Break-glass ownership recovery** (§4.2)~~ — **SHIPPED** (api #216 +
   #217, fe #322). A team editor can claim ownership from an owner who does
   not respond within 30 days. Residual: a team with no editor at all still
   needs support, and §5.2's audit log is still the right home for the event.
6. **Account deletion + data export** (§5.4) — legal obligation; also answers
   procurement.
7. **PWA to a real mobile standard** (§3.2, waves in
   `MOBILE_EXPERIENCE_PLAN.md` §5) — bigger, and the biggest lever on chat
   specifically. Its Wave 0 (icons, iOS meta, viewport-fit, install prompt) is
   days-scale — with items 1–2 now done, that wave is the cheapest remaining
   correctness work on this list.
8. **Guest collaborators** (§4.1) — needs a security review of every list
   endpoint.
9. **Public API + webhooks** (§4.4).
10. **Trust surface** (§5.3) — start the cheap half now, SOC 2 when a deal needs
    it.

**Items 1, 1b, 2, 3 and 5 are done. Item 4 — onboarding + empty states —
is now the top of the list**, followed by item 6 (account deletion +
export). Item 3's flip to "live" is an ops checklist (§3.1), not code.

**Two residuals from items 1b and 2 that are NOT code work**, and so won't get
done by picking up the next item:

- Arabic needs a reviewer who reads it (§6.1). The mechanism is tested; the
  result is unverified.
- ~~The agent eval quality gate has been **inert** since the GCP env was
  torn down~~ — **RESTORED 2026-08-01** (api #238 split the gate onto
  `RUN_AGENT_EVALS`; WIF pool undeleted; AR repo + opensearch image
  rebuilt per [`ENVIRONMENTS.md`](./ENVIRONMENTS.md) §CI; proven
  end-to-end on api #235's gate run). Kept for the two-causes lesson:
  turning off GCP *hosting* also turned off GCP-backed *evals* because
  one variable gated both, and the WIF pool died with the env because
  it lived in the same Terraform config.
