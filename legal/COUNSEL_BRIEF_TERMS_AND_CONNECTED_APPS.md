# Brief for counsel: Terms of Service and connected AI apps — DRAFT

> ⚠️ **DRAFT — 弁護士レビュー前。公開禁止。**
> **DRAFT — NOT FOR PUBLICATION. A cover note for the lawyer, not legal advice.**
> Prepared by Claude for Ken (the maintainer) on 2026-11-07, task MIP-1117 (parent
> MIP-1108). Refreshed on 2026-11-14 and again later that day for the owner's decisions
(rows 4, 5 and 12 below are rewritten, rows 14 to 18 are new). It states facts about the product and asks questions.
> Every sentence of proposed contract wording is a **proposal for counsel to rewrite or
> reject**, marked 【弁護士確認】 where the point is a legal judgment. Nothing in it has been
> approved by counsel. It changes no live page.

## What changed since 2026-11-07 and why counsel should re-read

Rows 1 to 13 were read in the code on `origin/main` on 2026-11-14 (genos-api `c0cba1e6`,
genos-frontend `a71696cf`, genos-platform `chatgpt-plugin/` at `ec72da4`); rows 4, 5, 12 and
14 to 18 were re-read later that day at genos-api `9d34c831` and genos-frontend `836e5dac`.
Nothing was run against production.

| # | What changed | Why counsel should re-read | Where |
| --- | --- | --- | --- |
| 1 | **Core members may connect AI apps** (genos-api #639, merged 2026-11-07). Free is the only plan that cannot. | Brief section 2 said "shipping"; proposed article 9-2 already says Core and above. | Privacy draft 3.8 |
| 2 | **Destructive calls by an app are logged** (MIP-1140, built): one security-log row per delete, with the tool's name and the identifiers only, never content or results. | The privacy draft states what is kept; check the wording. | Privacy draft 3.5 |
| 3 | **Changes made through an app are marked "via MCP"** on a task's history and its comments (2026-11-13; notes and to-dos carry no mark). Other members see only the mark; the app's name is shown to its owner only. | The privacy text now tells members others can see that a change came through an app. | Privacy draft 2.1, 3.5 |
| 4 | **A team's owner and editors see their members' connected apps** (member's name, app, permissions, last used) and can end an app's access to their team (2026-11-10). **Since 2026-11-14 only the owner also sees the member's email** (api #825, shipped; editors keep the name and the action to end an app's access). The security log, with IP address and user agent, stays owner only. Ken: the owner reading it is intended. *Superseded in part: the earlier row said editors see the email.* | Changes privacy question 3 (a team now has an after-the-fact control). | Privacy draft 2.1, 3.3; questions 3, 6 |
| 5 | **Notices of what an app did** (2026-11-13): an Inbox item, and a push, for the member, naming the app and up to five item titles. **Since 2026-11-14 (api #821, #827, shipped) they are kept 90 days, deleted by a daily job at 04:30 UTC (up to about a day later), deleted at once with the account, and included in the data export as `ai_app_notices`.** The job is in the code; its first production run is not confirmed. *Superseded: the earlier row said no deletion, no export.* | A store of titles, now with a stated retention; check the wording. | Privacy draft 2.1, 3.5; question 15 |
| 6 | **Genos as an assistant**: on-by-default activity records, learned importance, the briefing, scheduled reports (Core and up; two created for each member; new schedules push by default since 2026-11-13; AI sentences with their cost shown). The live privacy page mentions none of it. | New proposed privacy section and question. | Privacy draft 2.2, 3.9; question 14 |
| 7 | **The private worklog was removed** (2026-11-07). | Nothing to disclose about it any more (but see row 19, a smaller, different thing added on 2026-11-16). | Privacy draft 3.2 |
| 8 | **Vendors.** The terms named Gemini and Claude. The code also sends member content to OpenAI (search embeddings, on by default; chat models a member can pick) and, when a member picks it, Anthropic; web search through Tavily is per-member opt-in. | Article 9-2 and the "no training" sentences depend on each vendor's business terms. | Terms draft 8-3, 9-2; section 2 below |
| 9 | **The in-app AI proposes writes that the member approves**, and an approved write can be undone for 7 days if nothing changed since. | The terms said only that AI output is not guaranteed. New proposed 9-4. | Terms draft 9-4 |
| 10 | **Cross-team sharing** (a group chat, a project or a note folder lent to another team) and project guests exist. | Article 5 did not cover them. New proposed 5-4. | Terms draft 5-4 |
| 11 | **Account deletion and data export are self-service** (immediate deletion with anonymization; JSON export at any time). | Articles 10-2 and 13-2 promised less, or something different. | Terms draft 10-2, 13 |
| 12 | **The /support page exists**; there is still no `/terms` route. *Superseded in part: the earlier row also said signup had no checkbox and a reset did not end connected apps or API keys; both changed, see rows 14 and 15.* | `/terms` is still the open item. | Sections 2, 3 |
| 13 | **Why now changed:** the ChatGPT listing is now the critical path of milestone MIP-1068, due 2026-11-30 (as stated by the lead session on 2026-11-14; the date was not read from the task tracker). | Time-sensitive. | Section 1 |
| 14 | **A password reset ends every connected AI app and every API key** of the member (api #823, shipped 2026-11-14). Only confirming the reset does it; each ended item leaves the same security-log row as a member's own revoke, with `by = password_reset`; the response carries counts only; the email that carries the reset link warns about it beforehand. Browser sessions already ended. A "change password while signed in" endpoint does not exist. There is no notice in the web app after a reset yet. | Proposed wording for the terms (9-2, item 9) and the privacy text. | Privacy draft 2.1, 3.7; section 4 below |
| 15 | **Sign-up asks for explicit consent** (api #826, frontend #955, shipped 2026-11-14): a required, unticked box "I agree to the Terms of Service and the Privacy Policy"; email and OAuth sign-up are refused without it; the server stores the time and a version label (`2026-11-draft`) with the account and includes both in the data export. The Terms link opens `/legal` until `/terms` exists. | Terms preamble and proposed article 3-4; privacy section 2.4. | Terms draft 3-4; privacy draft 2.4, 3.10 |
| 16 | **The sign-in page's own Google/GitHub button refuses a brand-new person** with a "terms required" message and sends them to sign-up; existing accounts are unaffected. Ken accepts this. | Fact only. | Privacy draft 3.10 |
| 17 | **Accounts made before this have no consent record.** Ken: they were pre-launch testers who consented to him directly. | Fact only. | Privacy draft 3.10 |
| 19 | **A member can keep a short summary of an AI-app conversation** (MIP-1622, 2026-11-16, Ken's decision; genos-api PR open, not merged). The model offers at a natural end and saves only after the member says yes; the member can also ask with a command. It is an ordinary private note in a folder of their My Notes ("AI chat summaries"): a few sentences and done / next / waiting / decision items, never the conversation. Private to the author unless the member shares the note, deleted with the account, included in the export. This is not the worklog back (row 7 stands: no table, no migration). **A possible material change**: row 7 said there was nothing to disclose about saved AI content; that is still true of the worklog, but not of this. | Whether a short summary of an AI conversation is a new category the policy must name. | Privacy draft 2.1, 3.2; question 17 |
| 18 | **The complete vendor list is now in the privacy draft** (14 rows) and the terms say "for example". | Wording; see section 4, question 9. | Privacy draft 2.3, 3.11; terms draft 9-2 |

### Decided by the owner on 2026-11-14

These were questions in the earlier brief. Ken answered them, and the code for the first five
shipped the same day (the API-keys part of item 2 is in progress, as marked). Counsel does
not need to decide them; counsel is asked only to check the wording.

1. A password reset ends all connected AI apps and all API keys (api #823).
2. A team's connected-apps list shows the member's email to the team **owner** only; editors
   see the app and the member's name and can still end an app's access (api #825). The team's
   API-keys list will do the same for the key owner's email: decided, in progress on a
   genos-api branch, **not on `main` yet**.
3. Sign-up has an explicit consent checkbox; the server records the time and a version label
   (api #826, frontend #955). The sign-in page's own Google/GitHub button refuses a
   brand-new person and sends them to sign-up: accepted.
4. Pre-launch testers consented to the owner directly and have no recorded consent (their
   `terms_accepted_at` and `terms_version` are empty). Nobody is asked to re-accept.
5. Notices of what an app did are kept 90 days, deleted with the account and exported
   (api #821, #827).
6. Vendors: the terms say "for example" and the privacy policy carries the complete list.
   (The wording stays with counsel: question 9 below.)
7. The ChatGPT demo keeps its five positive cases; `get_item_line` is an optional extra shot.

**Still for counsel:** the wording of the vendor sentences (question 9) and every proposed
clause marked 【弁護士確認】. The questions on re-acceptance by existing users and on the
sign-in page's OAuth button were answered above and are removed.

## 1. What we are asking for

Review, and tell us what to change in, three documents, so that the terms can go live
at `/terms` and the privacy policy can cover the new features:

| # | Document | Where | State |
| --- | --- | --- | --- |
| 1 | Terms of Service (Japanese operative text, English summary) | [`TERMS_OF_SERVICE_DRAFT.md`](TERMS_OF_SERVICE_DRAFT.md) | Draft, 16 articles plus proposed additions (3-4, 5-4, 9-4, 9-5, 第9条の3, 10-3, 13-2 to 13-5, plus 2-4 and wording in 6-3, 8-3, 9-2), refreshed 2026-11-14, never reviewed |
| 2 | A new privacy-policy section on connected AI apps, and one on Genos as an assistant | [`PRIVACY_CONNECTED_APPS_DRAFT.md`](PRIVACY_CONNECTED_APPS_DRAFT.md) | Draft with 16 questions for counsel (section 4 of that file) |
| 3 | The 特定商取引法 page | live at `https://genosai.dev/legal` | Live; the terms refer to it rather than restate it |

**Why now:** the terms are a prerequisite for listing Genos in OpenAI's ChatGPT
directory (which requires working terms, privacy and support URLs; support now exists) and
are needed for the paid product regardless. The listing is the critical path of milestone
MIP-1068, due **2026-11-30**, so this review is now time-sensitive.

**What we need back:** a marked-up Terms draft that is safe to publish; approved wording
for the privacy sections; an answer to each question below and in the privacy draft; and,
if you want it, the clause in section 4 rewritten.

## 2. The facts you need (as of 2026-11-14, from the code)

- **The service.** Genos is a collaboration product (tasks, notes, chat) sold as
  subscriptions through Stripe (the only payment route in the code), with tiers Free,
  Core, Pro, Max and Enterprise (Enterprise is set by hand, never sold self-serve).
  Operator identity is on the `/legal` page.
- **Limits and credits.** The Free plan's limits include 20 AI asks a day, 10 web
  searches a day, 50 new tasks and 50 new notes a month, 180 days of visible chat history
  (older messages are hidden, not deleted), 5 MB per upload, read-only AI tools, no
  integrations, no connected AI apps and no schedules (`TIER_QUOTAS`, `apis/settings.py`).
  Monthly AI credits exist in the code (Free 5, Core 30, Pro 70, Max 150) but are **not
  enforced** today: both switches that would enforce them (`AI_CREDITS_SHADOW`,
  `AI_CREDITS_AUTHORITATIVE`) default to off, so the daily ask count is the real limit.
  Credit packs exist in the code but cannot be bought (they need credits to be enforced and
  a Stripe price, which defaults to none). Production values of these switches were not
  read.
- **Genos's own AI.** Features that use AI send parts of the member's content to AI
  vendors under business terms. The code, read on 2026-11-14 (production settings not
  read):
  - Google Gemini is the default model (through Google's API or Vertex AI on Google Cloud,
    by a setting).
  - A member can pick an Anthropic Claude or OpenAI model in Settings; the same content
    then goes to that vendor.
  - OpenAI also receives the text indexed for search and search queries, to make
    embeddings (on by default).
  - Cohere receives queries and short excerpts only if configured for re-ranking (off by
    default).
  - Tavily receives a web-search query the AI writes, only for members who turned web
    search on (off by default).
  - The live privacy page lists these, and also Railway, Stripe, Resend, PostHog, GIPHY,
    Google sign-in and calendar, GitHub and browser push services
    (`src/lp/privacyProcessors.ts`).
  - Terms articles 8-3 and 9-2 say content is not used for training. That is true only as
    far as each vendor's business terms say so; it was not checked against any contract.
- **Genos's AI makes changes only with approval.** On Core and up the in-app AI can
  propose a write (create or change a task, for example); the member approves or rejects
  it on a card, and may give a reason. An approved write can be undone for 7 days, only
  while nothing has changed since; some writes cannot be undone, and the card says so
  before approval; notifications and emails already sent cannot be recalled
  (`origin/search_engine/agent/undo.py`). The reject reason and telling the model about an
  undo are both on by default (`AGENT_REJECT_REASON`, `AGENT_TELL_MODEL_UNDO`).
- **Genos as an assistant.** Briefings, activity records, learned importance and
  scheduled reports: see the privacy draft, section 2.2. Scheduled reports are Core and
  up; each such member starts with a morning and an evening report; a schedule created
  since 2026-11-13 sends a push by default (older ones keep their setting); a report may
  carry AI-written sentences with their cost shown.
- **Connected AI apps.** A member can connect an outside AI app (Claude, ChatGPT, or a
  developer's own tool) to their Genos account. The app then works **as that member**: it
  can read what the member can read, and, if the member allows it, make changes, and, only
  if the member separately allows it, delete or change who has access. The member approves
  each connection on a Genos consent page, chooses which of their teams the app may use,
  and can change or revoke it at any time under Settings → Developer → Connected apps.
  Revoking ends the app's access from its next request. Changes the app makes appear under
  the member's name; on tasks and task comments they are marked "via MCP" (notes and
  to-dos record no source, so they carry no mark).
- **What the member's content does next.** Whatever the app reads is sent to that app's
  AI provider (for example Anthropic or OpenAI) because the member asked their app to
  look at it. From then on it is under **that provider's** terms, not Genos's.
- **Who can connect.** Core, Pro, Max and Enterprise members; Free members cannot
  (Ken's decision of 2026-11-07, shipped in genos-api #639).
- **What Genos records about it.** A security-log row when a member connects, changes or
  disconnects an app, when an app is used (at most once per hour per connection and
  address), when it is refused, and for each destructive call (tool name and identifiers
  only, never content or results; MIP-1140, built). Rows are kept 365 days (code default;
  production value not read). The log shows the IP address and user agent, and **a team's
  owner can read the connection rows of that team** (Ken: intended). Separately, a team's
  owner **and editors** see which apps their members connected, with the member's name (no
  IP address), and can end an app's access to their team; **only the owner also sees the
  member's email** (since 2026-11-14, api #825; the team's API-keys list, which still shows
  editors the key owner's email on `main`, is being changed the same way).
- **Cross-team sharing.** Two teams can agree to connect; the host team's owner or an
  editor can then offer a group chat, a project or a private team note folder to the other
  team, whose owner or editor accepts it for specific people, as viewers or editors up to a
  ceiling the host sets. Either side can revoke; a person who leaves the guest team loses
  access. Projects also have a `guest` role for an outside person
  (`origin/services/external_grants.py`, `origin/services/member_roles.py`).
- **Integrations.** Google sign-in and Google Calendar (several Google accounts per
  member): Genos reads events live when asked and creates, updates or deletes events when
  the member, the AI or a connected app does so; it stores the tokens and a task's link to
  an event, not a copy of the calendar (one exception: the AI's step log keeps the result
  of a calendar tool call). GitHub is an OAuth App with the `repo` scope (private
  repositories included); Genos stores the token, registers webhooks on the repositories
  involved, and keeps pull-request facts and short comment excerpts on tasks.
- **Account deletion and export.** Self-service, immediate: the account is anonymized
  ("Deleted user"), every session ends, private notes, to-dos, schedules, AI history,
  connections, connected apps and the notices of what an app did are deleted, and work shared with teammates stays. It is
  refused while the member owns a team with other members. Security-log rows stay, and so
  does the customer record at Stripe. The export is a JSON download, available at any time
  from Settings → Account (`origin/services/account_deletion.py`, `account_export.py`). Since
  2026-11-14 the export also carries the notices of what an app did (`ai_app_notices`) and, in
  `account`, the consent record (`terms_accepted_at`, `terms_version`).
- **Consent at sign-up.** A required checkbox, unticked by default; email and OAuth sign-up
  are refused without it (`terms_not_accepted`, `?error=terms_required`). The server stores
  the time and a version label (`TERMS_VERSION = "2026-11-draft"`, a draft label, since no
  approved terms exist). The Terms link opens `/legal`. Accounts made earlier have no record
  (decided list, item 4). Source: api #826, frontend #955.
- **Notices of what an app did.** Kept 90 days; a daily job at 04:30 UTC deletes older ones
  (a notice exactly 90 days old stays; a notice past the window may remain up to about a day);
  deleted with the account; in the export. The cron's first production run is not confirmed
  (it needs `railway config apply` and eight variables set by hand).
- **Cancelling a plan.** Takes effect at the end of the billing period; the account then
  moves to Free.
- **Lifetimes.** An app's access credential lasts one hour, its renewal credential 60
  days, both stored hashed. **A password reset ends other browser sessions, every connected
  app and every API key** (Ken, 2026-11-14; api #823). A reset is the only way credentials end
  this way: there is no "change password while signed in" endpoint yet.

## 3. Open items already in the Terms draft

From the draft's own list ("Open items before publishing"); we repeat them so you have
one list:

1. Fill 【運営者名】, 【管轄裁判所】 and 【制定日】; the operator name must match the
   特定商取引法 page exactly. *(Ken fills these; which court is your advice.)*
2. Review the **Article 12 liability cap** (12 months of fees), the **Article 15
   change clause** (Civil Code 548-4), and whether an **EU or US user base** needs a
   separate consumer carve-out.
3. **Signup consent: decided and shipped 2026-11-14** (a required checkbox, with the time
   and a version label recorded; see the decided list). Left: the proposed wording in the
   terms (3-4), and, when approved terms are published, changing the Terms link from `/legal`
   to `/terms` and the version label. Stripe Checkout can also require a terms checkbox, but
   that switch (`STRIPE_TOS_CONSENT`) defaults to off.
4. Cross-check the pricing and cancellation references against the `/legal` wording.
5. **New (2026-11-14):** the proposed additions to the terms (3-4, 5-4, 9-4, 9-5, 第9条の3, 10-3,
   13-2 to 13-5, plus 2-4 and wording in 6-3, 8-3, 9-2), each marked 【弁護士確認】.

## 4. New: the terms say nothing about connected AI apps

Article 9 covers Genos's own AI only. Nothing yet says who is responsible for an app a
member connects. Questions:

1. **Responsibility for the app's acts.** Should the terms say a connected app's
   operations are treated as the member's own, as far as Genos is concerned? How far can
   that go against a consumer member (Consumer Contract Act)? 【弁護士確認】
2. **Third-party AI providers.** Is a sentence that content sent to a connected app is
   governed by the provider's terms, and that Genos is not responsible for the provider,
   enough? Should articles 8-3 and 9-2 (no training, vendors) be stated not to apply to
   connected apps, since there the member chose the provider?
3. **Liability.** Does Article 12 already cover harm caused by a connected app (for
   example an app deleting content the member allowed it to delete), or does this need
   its own limit?
4. **Suspension.** May Genos restrict or cut off a particular app or client (for
   abuse, security, a vendor's own breach) without notice, and how does that sit with
   Article 13?
5. **Teams.** A team owner can read the connection log of the team's members, including
   IP address and user agent; the team's owner and editors can see which apps members
   connected, with the member's name, and end an app's access to the team; only the owner
   also sees the member's email. Does that need to be stated to members in the terms or in
   the privacy policy, and in which?
6. **Prohibited acts.** Does Article 7 reach what a member does through a connected app
   (for example mass automated actions, or an app that evades limits), or should that be
   explicit?
7. **Plan and availability.** Is "available on the Core plan and above" best placed in
   the terms, or only in the product, given that article 9-3 already lets Genos change
   what each plan includes?

### Further questions (added 2026-11-14)

8. **Genos's own AI acting on approval** (proposed 9-4). Is "an operation the member
   approved is the member's own, and undo is offered but not guaranteed" valid against a
   consumer? Should the 7-day window be in the terms or only in the product?
   【弁護士確認】
9. **Vendor list** (9-2). **Ken decided on 2026-11-14:** the terms say "for example" and the
   privacy policy carries the complete list (privacy draft 2.3). Left for counsel: is that
   wording right? The "no training" promise in 8-3 and 9-2 depends on each vendor's business
   terms and on which model the member picked; is a flat promise safe, or should it be "under
   the terms we have with them"? 【弁護士確認】
10. **Cross-team sharing** (proposed 5-4). When a team lends a chat, project or folder to
    another team, who is responsible for what the guests do and see, and is the lending
    team's manager's decision enough to disclose its members' messages to guests?
    【弁護士確認】
11. **Scheduled reports and credits** (proposed 9-5). Reports are automated, may use AI,
    and show their cost. Credits are not enforced today. Should the terms mention credits
    for automated reports at all before they are charged?
12. **Deletion and export** (proposed 10-3, 13-2 to 13-5). Do the anonymize-not-erase
    design (shared work stays as "Deleted user"), kept security-log rows and the kept
    Stripe record need to be in the terms, or only in the privacy policy?
13. **Integrations** (proposed 第9条の3). Is one article that Google and GitHub connections are
    under those services' terms, and that Genos acts on the member's instruction, enough?

### Proposed clause — a new article 9-2 (**for counsel to rewrite**)

**第9条の2（外部AIアプリとの連携）**

1. 利用者は、Core 以上のプランにおいて、Claude、ChatGPT その他の外部のAIアプリ
   （以下「連携アプリ」）を、本サービス所定の承認画面により、自己のアカウントに
   接続することができます。連携アプリは、利用者が承認した権限（閲覧、変更、削除
   及びアクセス権の変更）及びチームの範囲内で、利用者として本サービス上の情報を
   閲覧し、又は操作します。
2. 利用者は、連携アプリの選択、接続の承認、承認する権限及びチームの範囲について
   責任を負います。連携アプリが利用者の承認した範囲内で行った操作は、当社との
   関係では利用者自身の操作として扱われることがあります。【弁護士確認：消費者
   との関係での有効性、表現】
3. 利用者が連携アプリを通じて提供させた情報は、利用者の指示に基づき、当該連携
   アプリの提供事業者（AI事業者を含みます。）に送信され、当該事業者の利用規約
   及びプライバシーポリシーに従って取り扱われます。当社は、当該事業者による
   取扱いについて責任を負いません。第8条第3項及び第9条第2項は、連携アプリに
   提供された情報には適用されません。【弁護士確認】
4. 利用者は、本サービスの「設定」の「Developer」の「接続済みアプリ」において、
   連携アプリの権限をいつでも変更し、又は接続を取り消すことができます。取り消し
   後、連携アプリは次のリクエストから本サービスを利用できなくなります。取り消し
   は、連携アプリが既に取得した情報の回収を意味しません。
5. 当社は、不正利用の防止、安全の確保その他運営上必要と判断した場合、特定の
   連携アプリ又は接続を、事前の通知なく制限し、又は停止することがあります。
   【弁護士確認：第13条との関係】
6. 連携アプリの利用には、第7条（禁止事項）が適用されます。
7. 連携アプリを接続できるプランは、本サービス上に定めるところによります。
8. チームのオーナー及びエディターは、当該チームで利用可能な連携アプリ（接続した
   利用者の氏名を含みます。）を確認し、当該チームへのアクセスを終了させることが
   できます。チームのオーナーは、接続した利用者のメールアドレスも確認することが
   できます。【弁護士確認：2026-11-14 追加の提案（同日、メールアドレスの表示を
   オーナーに限る決定を反映）。表示の要否とプライバシーポリシーとの分担】
9. 利用者がパスワードの再設定を行ったときは、当社は、安全確保のため、当該利用者の
   連携アプリの接続及びAPIキーをすべて終了します。利用者は、再設定の後、必要に
   応じて連携アプリを再接続し、APIキーを新たに作成するものとします。
   【弁護士確認：2026-11-14 追加の提案。再設定のメールで事前に通知しています】

**Article 9-2 (Connected AI apps) — English summary of the proposal**

1. On Core and above, a member may connect an outside AI app (for example Claude or
   ChatGPT) to their account on Genos's consent page. The app acts as the member,
   within the permissions (read, change, delete and change who has access) and the
   teams the member approved.
2. The member is responsible for choosing the app, approving it, and the permissions
   and teams approved. Operations the app performs within what was approved may be
   treated, as between the member and Genos, as the member's own. *(Counsel: validity
   against consumers, wording.)*
3. Information the member has an app fetch is sent, on the member's instruction, to the
   app's provider (including AI providers) and handled under that provider's terms and
   privacy policy. Genos is not responsible for that handling. Articles 8-3 and 9-2 do
   not apply to information given to a connected app. *(Counsel.)*
4. The member can change an app's permissions or revoke it at any time under Settings →
   Developer → Connected apps. After revocation the app cannot use Genos from its next
   request. Revoking does not recall information the app already received.
5. Genos may restrict or suspend a particular app or connection without prior notice
   for abuse prevention, security or operation. *(Counsel: relation to Article 13.)*
6. Article 7 (prohibited acts) applies to use of connected apps.
7. Which plans may connect apps is as stated on the service.
8. A team's owner and editors can see the connected apps that can work in the team
   (including the connecting member's name) and end their access to the team; the team's
   owner also sees the connecting member's email. *(Counsel: proposed 2026-11-14, email
   limited to the owner the same day; whether it belongs here or in the privacy policy.)*
9. If the member resets their password, Genos ends all their connected apps and API keys;
   the member reconnects or creates new ones afterwards. The reset email says so beforehand.
   *(Counsel: proposed 2026-11-14; a 【弁護士確認】 proposal, not approved wording.)*

## 5. What Ken fills in or decides

| Item | Who |
| --- | --- |
| Operator name, court, effective date (the 【】 placeholders) | Ken, with counsel's advice on the court |
| Checkbox at signup, password reset, notice retention, vendor list | **Decided 2026-11-14** (see the decided list above); the wording stays with counsel |
| Ops steps the shipped code needs: `railway config apply` and the eight variables for `ai-app-notice-prune`; the web notice after a reset; the owner-only API-keys email (in progress); `/terms` and its link | Ken, with the lead session |
| Whether the proposed terms additions (3-4, 5-4, 9-4, 9-5, 第9条の3, 10-3, 13-2 to 13-5, plus 2-4 and wording in 6-3, 8-3, 9-2) go to counsel as they are | Ken |
| Publishing: terms at `/terms`, footer link, signup link, privacy sections | Claude builds it once counsel has approved the wording |

## 6. What this brief does not claim

- Product facts above come from the code and docs at 2026-11-14 (genos-api `c0cba1e6`,
  genos-frontend `a71696cf`; the decided items re-read at genos-api `9d34c831` and
  genos-frontend `836e5dac`). Nothing was run against a live ChatGPT. Production settings
  (the retention value, per-tier overrides, which AI vendors are enabled, whether Gemini
  runs on Vertex, the credit switches, `STRIPE_TOS_CONSENT`, `REPORT_AI_SENTENCES`) were
  not read from production.
- The milestone due date (2026-11-30) was given by the lead session, not read from the
  task tracker.
- Statements about Anthropic, OpenAI, Google and the other vendors are descriptions of how
  the product sends data, not a reading of their contracts.
- No part of the proposed clauses has been reviewed by a lawyer.
