# Product readiness — what's missing before Genos can be a global product

**Status:** proposal, no decisions taken. Written 2026-07-28.
**Last verified:** 2026-07-30 — §6.1 and §8 item 1 corrected against source
(the `lang`/`dir` gap was already closed; the real gap is CSS mirroring).
**Question this answers:** *"If there is no X, most users don't want to use it.
What is X?"* — the table stakes, not feature ideas.

---

## 0. How to use this doc

1. **§1** — the ranked answer. If you read one section, this one.
2. **§2** — what already exists, verified. Read before §3, or the gap list
   reads as "we're nowhere", which is wrong.
3. **§3–§5** — one section per tier of abandonment.
4. **§6** — one thing that is shipped *broken*, which is a different problem
   from a thing that is missing.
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
| 1 | **Email notifications** | Nothing reaches a user who isn't in the app. See §3.1 — this is the single biggest gap in the product. |
| 2 | **A real mobile experience** | Genos includes chat. Chat you can't read on a phone isn't chat. |
| 3 | **Onboarding + empty states** | A new team lands in a blank app with no first action. |
| 4 | **Server-side "today" is UTC** | "Due today" is wrong for most of the planet for part of every day — including in Spotlight's answers. |

### Tier 2 — one user likes it, the team can't adopt it

| # | Missing | Why it blocks |
| --- | --- | --- |
| 5 | **Guest / external collaborators** | No way to include a client, contractor, or partner without giving them a full seat. |
| 6 | **Admin role + ownership transfer** | One `TeamMaster.owner`, no admin tier. If the owner leaves, the team is stuck. |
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
  `<html dir>` driven from the active locale. (But see §6.1 — Arabic gets
  `dir="rtl"` without the CSS being mirrored.)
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

### 3.1 🔴 Email notifications — nothing reaches a user who left the tab

**This is the finding.** There are exactly four outbound email paths in the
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

**Depends on §3.4.** A daily digest has to fire at a sensible local hour, which
we can't currently compute.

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

### 3.4 🟡 Server-side "today" is UTC for everyone

`TIME_ZONE = "UTC"`, `CustomUser` has **no timezone field**, and at least eight
server-side sites compute dates with `timezone.now().date()` — including the
agent tools `get_my_focus_tasks`, `get_my_task_summary`,
`get_project_summary`, `get_workload_distribution`, `get_team_task_summary`.

For a user in Tokyo (UTC+9), the server's "today" is wrong for **nine hours of
every day**. Ask Spotlight "what's due today" at 9am JST and it answers for
yesterday. This is already a known bug in a related form — see the `daysLeft`
issue, where a server fetch-time snapshot goes stale across the day boundary.

Two pieces: add `CustomUser.timezone` (capture from the browser at signup), and
make date-boundary math take the user's zone. Small on its own, and it becomes
load-bearing the moment digests exist, since "send at 8am" needs to mean 8am
where the person is.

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

### 4.2 Admin role and ownership transfer

`TeamMaster.owner` is a single FK, and `member_role` is only `editor` / `viewer`
(owner is deliberately *not* stored there — see the model comment). So:

- There is **no admin tier** below owner. Anything owner-only is a single
  person's job.
- There is **no ownership transfer**. If the owner leaves the company, the team
  has no path to being administered. Support has to do it in the database.

This is a bus-factor problem that turns into a support burden the moment you
have real customers, and it's cheap to fix now versus after there's data.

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

### 6.1 Arabic is half-mirrored

**Corrected 2026-07-30** (frontend #319). The original text said "Arabic
renders left-to-right" and listed the hardcoded `<html lang="en">` as the
cause. Both were wrong, and the truth is a slightly different problem.

`src/i18n/locales/ar/` exists, so Arabic is offered. `<html lang>`/`<html dir>`
**are** set from the active locale — `I18nProvider.tsx:74-75` via `RTL_LOCALES`
(`i18n/types.ts:21`), shipped in `0811befc`, and now also written before React
mounts so the pre-mount window isn't `lang="en"` (#319).

So Arabic gets `dir="rtl"`, and that flips what the browser owns: text
direction, `text-align: start`, the flex *inline* axis, and logical-property
CSS. What it cannot flip is a physical property — and the app is full of them:

- ~183 `ml` / `mr` / `pl` / `pr` Joy `sx` shorthands (which compile to
  `marginLeft` etc.) plus 24 explicit `marginLeft`/`paddingRight`-style
  declarations in TSX
- there is still **no `stylis-plugin-rtl`** in `package.json`, so none of that
  emotion-generated CSS is mirrored
- there is still **no Joy theme `direction`** (`extendTheme` accepts it)
- third-party CSS — BlockNote, Virtuoso — is outside emotion entirely

`App.css`'s own physical paddings were converted to logical properties in
frontend #319, minus two rules keyed on hashed emotion class names.

The result is **worse than plain LTR, not better**: rows reverse but their
paddings and absolute offsets don't, so the layout half-mirrors. Offering a
language and rendering it broken is worse than not offering it — it reads as
carelessness in a way that a missing locale does not.

Finishing this is **not hours**. It's an emotion cache with
`stylis-plugin-rtl`, the theme `direction`, an audit of the physical
shorthands, and a pass over third-party CSS — and it needs a reviewer who
reads Arabic, because "does this look right" is the acceptance test. See §8
item 1b.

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
   - **Still open: mirror the CSS for RTL** (§6.1). The other half, and **not**
     hours: `stylis-plugin-rtl` on an emotion cache, Joy theme `direction`, an
     audit of ~183 physical `ml`/`mr`/`pl`/`pr` shorthands, and a pass over
     third-party CSS (BlockNote, Virtuoso). Needs a reviewer who reads Arabic —
     the acceptance test is "does this look right", which nothing automated
     answers. Until it lands, Arabic is half-mirrored.
2. **User timezone + server-side date math** (§3.4) — small, fixes a live
   correctness bug, and unblocks digests.
3. **Email notifications** (§3.1) — the big one. Transactional first, digest
   second. The preference model already supports it.
4. **Onboarding + empty states** (§3.3) — largely repurposing the demo seeder.
5. **Admin role + ownership transfer** (§4.2) — cheap now, painful later.
6. **Account deletion + data export** (§5.4) — legal obligation; also answers
   procurement.
7. **PWA to a real mobile standard** (§3.2, waves in
   `MOBILE_EXPERIENCE_PLAN.md` §5) — bigger, and the biggest lever on chat
   specifically. Its Wave 0 (icons, iOS meta, viewport-fit, install prompt) is
   days-scale and belongs up with items 1–2.
8. **Guest collaborators** (§4.1) — needs a security review of every list
   endpoint.
9. **Public API + webhooks** (§4.4).
10. **Trust surface** (§5.3) — start the cheap half now, SOC 2 when a deal needs
    it.

Item 1 is done (frontend #319). **Item 2 is now the cheapest thing on this list
that fixes something actively wrong** rather than merely absent, and it is a
prerequisite for item 3. Item 3 is the one that changes the product's
trajectory.

Item 1's leftover (RTL CSS mirroring) is deliberately *not* promoted up the
order: it's the only item here whose acceptance test needs a human who reads
the language, so it should be scheduled when such a reviewer is available
rather than squeezed in because §6.1 files it under "shipped broken".
