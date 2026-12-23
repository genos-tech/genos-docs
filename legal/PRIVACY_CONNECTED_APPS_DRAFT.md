# Privacy policy: connected AI apps — DRAFT FOR COUNSEL

> ⚠️ **DRAFT — 弁護士レビュー前。公開禁止。**
> **DRAFT — NOT FOR PUBLICATION. For counsel review only.**
> This is a working draft of one proposed new section of the privacy policy. It is
> **not legal advice** and has **not** been reviewed by a lawyer. It does **not**
> change the live privacy page (`/privacy`, `genos-frontend/src/lp/PrivacyPage.tsx`)
> or any other live legal text, and nothing here should be copied there until
> counsel has approved the wording. Everything below is a statement of fact taken
> from the code and the docs, or a question. It makes no legal claim.
>
> Task MIP-1117 (parent MIP-1108, milestone MIP-1068). Written 2026-11-07 as
> groundwork for a later listing in OpenAI's directory; nothing is being submitted.
> Companion to [`TERMS_OF_SERVICE_DRAFT.md`](TERMS_OF_SERVICE_DRAFT.md), which is
> also unpublished.

**How facts were checked.** Read in the code on 2026-11-07, not recalled:
genos-api `origin/main` at `a8f9f250` (`apis/mcp_oauth_settings.py`,
`origin/services/security_events.py`, `origin/services/mcp_connections.py`,
`origin/views/common/mcp_consent_views.py`, `origin/views/common/mcp_connection_views.py`,
`origin/views/common/security_event_views.py`, `origin/services/account_deletion.py`,
`apis/settings.py`); genos-frontend `origin/main` at `e000fc8f` (the consent page
`src/features/admin/components/OAuthConsentPage.tsx`, the Connected apps screen
`src/components/layout/ConnectedAppsSection.tsx`, the en and ja locale files, the live
privacy page); and these docs, [`../operations/MCP_OAUTH.md`](../operations/MCP_OAUTH.md),
[`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) and
`operations/CHATGPT_PLUGIN_REVIEW.md` from the open PR branch
`MIP-1109-chatgpt-review-package` (the file was not on `main` at the time of writing;
it has been since 2026-11-07). What could **not** be checked is in section 5.

**Refreshed 2026-11-14** (task MIP-1117) against genos-api `origin/main` at `c0cba1e6` and
genos-frontend `origin/main` at `a71696cf`, read in the code, not run. It applies Ken's
answers of 2026-11-07 (Core and up may connect; the security log is kept 365 days; a team's
owner reading connected-app log rows, with IP address and user agent, is intended; read
reaching direct messages is intended) and what shipped since: the "via MCP" mark on writes
(section 3.5), a team's managers seeing and ending its members' connected apps (MIP-1371,
section 3.3), notices of what an app did (MIP-1432, section 3.5), the tool count (97,
section 3.1), and a proposed section on Genos's assistant features (section 2.2, facts in
section 3.9). The publication status is unchanged: this is still a draft for counsel.

**Updated 2026-11-14, later the same day** (task MIP-1117) for the owner's decisions of that
day and the code that shipped for them, read on genos-api `origin/main` at `9d34c831` and
genos-frontend `origin/main` at `836e5dac` (genos-api #821, #823, #825, #826, #827 and
genos-frontend #955, all merged; read in the code and the PR bodies, not run): a password
reset ends connected apps and API keys (sections 2.1, 3.7); a team's connected-apps list
shows the member's email to the owner only (sections 2.1, 3.3); sign-up asks for explicit
consent and records it (sections 2.4, 3.10); notices of what an app did are kept 90 days,
deleted with the account and exported (sections 2.1, 3.5; question 15 is answered); a
complete list of the companies that process data is proposed (sections 2.3, 3.11; new
question 16). Nothing here is approved by counsel.


**Corrected 2026-11-22** (task MIP-1931), a factual sync with no new legal wording, read in genos-api
`origin/main` `origin/services/account_export.py`: the "Data export, what it carries" paragraph in
section 3.5 said `task_body_attachments` carries file type and size (it carries only task id, file
name and time; type and size are in `message_attachments` only) and did not list `workspace_changes`
(MIP-1758; 5,000 rows; project, sprint, label and tag changes the member made). Both are now
stated as the code does them. Nothing else in that paragraph changed.
---

## 1. Where this would go, and what it has to sit beside

The live privacy page is Japanese-operative with an English summary, and both are
written from one list of processors (`src/lp/privacyProcessors.ts`). Its sections
today: what we collect, how we use it, processors, retention and deletion, your
requests. **It does not mention connected AI apps.** A proposed new section would
sit after "Processors". Counsel decides the placement and the Japanese text; this
draft gives only the English facts.

Three things in the live text touch this section and would need to be read together
with it:

- The "Processors" list names Anthropic and OpenAI as providers **Genos itself calls**
  to run its own AI features and search. A connected app is a different thing: the
  member chooses the AI app, and the AI app (not Genos) sends workspace content to its
  own provider. The two must not be blurred (question 7).
- "Retention and deletion" says account deletion revokes API keys and removes Google
  and GitHub connections. It does not list connected AI apps, which account deletion
  also removes (section 3.7).
- The same section says security audit records are not deleted automatically by
  account deletion, and the live page states no retention period for them
  (a known open item in the page's own header comment). Section 3.5 gives the period
  that the code uses.

## 2. Proposed section (English), for counsel to edit

### 2.1 Connected AI apps

> ### Connected AI apps
>
> You can connect an AI app, such as Claude or ChatGPT, to your Genos account. When
> you do, the app can use Genos as you. This section says what that means.
>
> **What the app can do.** When you connect an app, Genos shows you a consent page
> before anything is shared. You choose:
>
> - **Read what you can see.** Always on. The app can read what you can see in the
>   teams you choose, for example tasks, notes, chat messages (including direct
>   messages) and to-dos. It cannot see more than you can.
> - **Make changes.** Shown when the app asks for it, and you can untick it. The app
>   can create and edit things as you.
> - **Allow deleting and changing who has access.** A separate permission, **off by
>   default**, and available only if you allow changes. It covers actions that cannot
>   be undone, and actions that change who has access (for example, sharing a note or
>   adding someone to a project).
> - **Teams it can use.** You pick the teams. A request works in one team at a time,
>   only inside the teams you picked, and only while you are still a member of that
>   team. If you leave a team it is removed from the connection, and joining it again
>   does not give the app access back.
>
> What you allowed is checked again on every request. If you change it or disconnect
> the app, the change applies to the app's next request.
>
> **How others see what the app did.** What an app creates or changes appears under your
> name, as your own change. On a task's history and its comments it is marked "via MCP", so
> people can tell it came through a connected app. Only you see which app it was; other
> people see only the mark. The one exception: for 30 minutes after your app changes a task,
> teammates who can open the task see which kind of app it was, that it was yours and how long
> ago. [Changed 2026-12-23 to match the product (MIP-3466): counsel to review.]
>
> **What your team's managers see.** The owner and the editors of a team can see which
> connected apps can work in that team: who connected each one (name), the app's name, what
> it may do and when it was last used. Only the team's owner also sees the connecting
> member's email address. The owner, and an editor for some members, can end an app's access
> to their team; your other teams are not affected. The team's owner can also read the
> security log entries described below for that team, including the internet address and
> browser string. The same rule applies to the list of a team's API keys: the key owner's
> email address is shown to the team's owner only. [Ken, 2026-11-07: the owner reading the
> log is intended. The managers' list was added on 2026-11-10 (MIP-1371). Ken, 2026-11-14:
> the email is for the owner only; the connected-apps list shipped that way (genos-api #825),
> and so has the API-keys list (checked on `main` 2026-12-11). Counsel to
> confirm the wording, questions 3 and 6.]
>
> **Where your content goes.** Genos sends the app what it asks for, within what you
> allowed. The app is operated by someone else, and the AI provider behind it (for
> example Anthropic or OpenAI) is the one **you** chose by choosing that app. Once
> content has reached the app, it is handled under that app's and that provider's own
> terms and privacy policy, not Genos's. Genos does not control what they do with it.
> Read their terms before you connect.
>
> **What Genos records.** For each connected app Genos keeps a connection record: the
> app's name and the address it registered, what you allowed (read or read and write,
> whether deleting is allowed), the teams you chose and the default one, and when it
> was last used. Genos also writes entries to its security log when an app is
> connected, changed, used, refused or disconnected. An entry holds the time, your
> account, the app's name, the team, the internet address and browser string the
> request came from, and a few details such as the permission level. When an app deletes
> something, or changes who has access to something, the entry also names the tool it
> used and the identifiers it was aimed at, so that there is still a record of which app
> did it after the item is gone. It does not hold the content of what the app read or
> wrote, what the app was answered, or the access credential itself. (Section 3.5 lists the
> fields exactly.) Security log entries are kept for 365 days. [Ken decided 365 days on 2026-11-07; counsel to
> confirm the wording, see question 1; the live production value has not been read.]
>
> **What Genos notes about what your app opens.** Genos notes which items your connected
> AI apps open or change, so that its summaries (for example, your daily briefing) can
> include them. For each item it keeps the kind of item (a task, note, milestone, project
> or chat thread), its identifier, whether the app opened or changed it, when, and the app's name.
> It does not keep the item's title or text, or anything the app sent or was sent. Only you
> can see these notes: not your teammates, team owners or administrators. They are kept for
> 180 days and removed when your notes are next written (no scheduled cleanup yet, so a
> member who stops using the apps can keep older notes for longer), deleted when you delete your
> account, and included if you export your data.
> The same notes also record a few changes you make yourself that Genos keeps nowhere
> else: when you add or remove a collaborator or a dependency on a task, edit or delete a
> to-do, or share a note or stop sharing it. For these it keeps the kind of change, the
> identifier of the item, the identifier of the other person (or of the blocking task),
> and when; never a title or text. [Added 2026-11-08, MIP-1085; counsel to confirm the
> wording.]
> This is **on by default**. You can turn it off in Genos under Settings → Genos → What
> Genos remembers → "What Genos notes about your work". Turning it off stops the notes and
> deletes all of them straight away. Turning it on again starts from nothing. Apart from
> the changes just listed, this does not cover what you do in Genos itself, which Genos
> already keeps as your task history, comments, messages, note versions and to-dos.
>
> **Notices of what your app did.** When a connected app creates a task, a task plan, a
> milestone, a note, a comment or a to-do, changes the status of a task or a milestone, edits
> a note, or deletes a comment, a note, a milestone or a to-do, Genos tells you in your Inbox,
> and by a push notification if you have them on. The notice names the app and up to five of
> the items, with their titles. Only you receive it. You can turn these notices off, all of
> them or one kind at a time, in your notification settings; the one for an edited note is
> off unless you turn it on. Notices are kept for 90 days and then deleted. They are deleted
> straight away when you delete your account, and they are included if you export your data.
> [Added 2026-11-14, MIP-1432. Ken decided 90 days on 2026-11-14 (MIP-1541, genos-api #821,
> #827); counsel to confirm the wording, question 15. The deletion job is in `main` but its
> first production run is not confirmed (section 3.5).]
>
> **A private record of what your app called (proposed 2026-11-22, MIP-2007).** When a
> connected AI app uses Genos for you, Genos keeps one private record per call: which tool was
> called, the ids of the items it touched, whether the call succeeded or was refused, when, and
> which app made it. It never keeps what the app sent or received: no arguments, no search text
> and no results. Only you can see your records; a team owner sees only counts per member per
> app. When your AI app changes a task, teammates who can open the task see for 30 minutes that
> it was yours. What it only read stays private. Records are kept for 90 days and then deleted,
> are included if you export your data, and are deleted if you delete your account. [Proposed wording, **not approved**: Ken and counsel
> to decide (decision D2 of MIP-1998). The log is designed but not built or switched on; this
> text must be approved and live before it is switched on. The same sentence is drafted on the
> live page (genos-frontend, a draft PR) in English and Japanese; the Japanese needs a native
> legal reader. Section 3.5 lists the facts; question 17.]
>
> **How long access lasts.** An app is given an access credential that lasts one hour
> and a renewal credential that lasts 60 days. Each renewal replaces both, and using
> an old renewal credential a second time ends the connection's credentials. Both are
> stored only in hashed form.
>
> **Disconnecting.** You can disconnect an app at any time in Genos under
> Settings → Developer → Connected apps (**Revoke**). Disconnecting deletes the app's
> credentials and the app can no longer use Genos from its next request. You can also
> change what an app may do there (**Change**): turn changes or deleting on or off, and add
> or remove one of your teams. Disconnecting does not delete what
> the app already received. If you delete your Genos account, your connected apps and
> their credentials are removed. If you reset your password, Genos also ends every connected
> app and revokes every API key on your account, and you reconnect or create new ones
> afterwards. The email that sends the reset link says so. [Ken decided this on 2026-11-14
> (genos-api #823); counsel to confirm the wording.]
>
> **Plans.** Connecting an AI app is available on the Core plan and above.

### 2.2 Genos as your assistant (new, proposed 2026-11-14)

The live privacy page mentions none of the following (checked in
`genos-frontend/src/lp/PrivacyPage.tsx` and `privacyProcessors.ts` at `a71696cf`). The
facts are in section 3.9; the open points are question 14.

> ### Genos as your assistant
>
> Genos can catch you up, suggest what to do next and send you reports at times you choose.
> To do that it uses what is already saved in your workspace, and a few records described
> here. Genos never asks you to report what you did.
>
> **Your briefing.** When you ask for a briefing, Genos builds it at that moment from what is
> saved: task history, comments, chat, notes, to-dos, your Inbox, your mentions and, if you
> connected it, your Google Calendar (read at that moment, not kept). It stores only when you
> last asked, so the next briefing can start from there.
>
> **What Genos notes about your work.** Described above under connected AI apps: which items
> your AI apps opened or changed (kept 180 days) and a few changes you make yourself. From
> these and what is already saved, Genos also keeps per-day counts of activity on each task
> (counts only, no text, no time spent; kept 365 days). From those counts it works out which
> tasks matter most to you; the result is not stored, only the choices you make about it (a
> task you marked "not important", for example, or how much a signal should count). This is
> on by default. You can see how much is stored and delete any part of it, or all of it, in
> Settings → Genos → What Genos remembers, or by asking your AI app. Turning "What Genos
> notes about your work" off deletes all of it at once; there is no pause that keeps it. All
> of it is shown only to you, is deleted with your account and is included in your data
> export.
>
> **Scheduled reports.** On the Core plan and above you can have Genos prepare reports at
> times you choose (for example, what to do today, or what you did). Genos starts you with a
> morning and an evening report, which you can change, pause or delete. Reports arrive in
> your Inbox. A schedule created since 13 November 2026 also sends a push notification
> unless you turn it off; older ones keep the setting they had. A report can include short
> sentences written by AI about your tasks; such a report shows the AI cost on it and has a
> switch to turn the AI part off. Reports are kept 30 days (unread ones are kept longer
> within a limit), are deleted with your account and are included in your data export.
> [Counsel and Ken: whether AI sentences are on in production depends on an operator
> setting not read here; whether they use the member's AI credits was not established.]

### 2.3 Who processes your data: the complete list (proposed 2026-11-14)

Ken decided on 2026-11-14 that the terms say "for example" when they name AI companies
(`TERMS_OF_SERVICE_DRAFT.md` article 9-2) and that **this policy carries the complete list**.
The live page already has a list (`src/lp/privacyProcessors.ts`, 14 rows); the facts are in
section 3.11, and the differences from the live list are marked there. The English below is
for counsel to edit; each row says what the company receives.

> ### Companies that process your data for us
>
> - **Railway**: hosting and storage. All service data, including account details and your
>   content, is stored there.
> - **Google (Gemini)**: Genos's AI features (search, summaries, the assistant). Your question
>   and conversation, and the workspace content retrieved to answer it, are sent. It is the
>   default model.
> - **Anthropic (Claude) and OpenAI**: the same AI features, if you pick one of their models in
>   Settings. They then receive the same content as Google.
> - **OpenAI**: search. The text of chat messages, tasks and notes that is indexed for
>   search, and the search terms you type, are sent to make search embeddings.
> - **Cohere**: re-ranking of search results, only if Genos is set up to use it. The search
>   query and each candidate's title and a short excerpt are sent.
> - **Tavily**: the AI's web search, only for members who turned web search on. The query
>   the AI writes is sent as written.
> - **Stripe**: payments and billing. Your email address, username, internal IDs and plan
>   are sent (and, for team billing, the team's name and email). Card numbers go to Stripe
>   directly. Deleting your account does not delete your customer record at Stripe.
> - **Resend**: email (verification, password reset, invitations, notifications, digests).
>   The address, subject and body are sent; notification emails can include excerpts.
> - **PostHog**: product analytics, only if you accept it (user ID, team ID, role, page
>   paths, demo events, and in the app that you created a task or note, sent a message, asked
>   Genos, answered an AI agent's question or connected an AI app, never titles or text). You
>   can stop it for that browser in Settings.
> - **GIPHY**: the GIF picker. Your search term is sent; your browser loads the GIFs from
>   GIPHY directly.
> - **Google (sign-in, calendar)** and **GitHub (sign-in, repositories)**: only if you use
>   them.
> - **Browser push services (Apple, Google, Mozilla)**: notification delivery.
>
> **AI apps you connect yourself** are not on this list: they are chosen by you and handled
> under their own terms (section 2.1, "Where your content goes").

[Counsel and Ken: the live page says Anthropic is used "when configured" and lists OpenAI for
search only; the code lets a member pick Claude and OpenAI chat models (section 3.11), so this
proposal says so. Whether Gemini runs on Google's API or on Vertex AI, and which vendors are
switched on in production, was not read from production. Question 16.]

### 2.4 Agreeing to the terms when you sign up (proposed 2026-11-14)

> When you create an account you tick a box saying you agree to the Terms of Service and the
> Privacy Policy; you cannot sign up without it. Genos keeps the time you agreed and the
> version of the text you agreed to with your account, and includes both in the data export
> you can download at any time. Accounts created before 2026-11-14 have no such record.

[Added 2026-11-14 (genos-api #826, genos-frontend #955). Counsel to confirm the wording.
Facts and limits are in section 3.10.]

---

## 3. The facts behind each statement

### 3.1 The three permissions

| What the member sees | Scope | Source |
| --- | --- | --- |
| "Read what you can see" (ticked, cannot be unticked) | `mcp:read` | consent page; `apis/mcp_oauth_settings.py` |
| "Make changes" | `mcp:write` | same |
| "Allow deleting and changing who has access" (red; disabled unless "Make changes" is on) | `mcp:destructive` | same |

The server's own descriptions of the scopes (`SCOPES`): "Read your Genos workspace",
"Make changes in your Genos workspace", "Delete things in your Genos workspace (this
cannot be undone)". The consent page shows an option only if the app asked for that
scope. **"Make changes" starts ticked** on a new connection when the app asked for it
(`initialChoice` in `src/features/admin/consent/consentLogic.ts`: `write` is true if
`mcp:write` was requested), and the member can untick it. **Deleting starts unticked**
on a new connection (`destructive: false`) and "stays off unless the member ticks it"
(review package). When the member allows an app they already connected, the boxes start
from the existing connection's settings, not from the request. Deleting needs changes:
the checkbox is disabled while "Make changes" is off, and turning changes off clears it.
The published tools, counted from `CATALOG` in `origin/views/public/mcp/tools.py` at
`c0cba1e6` (2026-11-14): 97, of which 54 reads, 31 writes without the delete opt-in, 12
behind it. The 12 are `delete_comment`, `delete_todo_item`, `delete_calendar_event`,
`delete_milestone`, `delete_sprint`, `delete_note`, `delete_note_folder`,
`delete_my_schedule`, `manage_project_members`, `approve_join_request`,
`manage_note_sharing` and `forget_my_memory`. That is why the checkbox says "deleting **and
changing who has access**". The same opt-in is also required for `update_task` with status
Deleted (`DELETING_ARGUMENTS`).

### 3.2 What read reaches

A connected app acts as the member and gets no more than they have (`MCP_OAUTH.md`
section 7: "it inherits their access and no more"; consent page: "Only what you can
see in these teams."). `MCP_SERVER.md` lists the read tools: search across tasks, notes,
chat and to-dos; `list_my_chats` and `get_chat_thread`, and it states that a read key
"can read its owner's chats, direct messages included"; calendar events; and the
member's own schedules (`list_my_schedules`, MCP only). A connected app uses the same
tools by the same rules as an API key does.

Reads added since 2026-11-07 (MCP only unless said): `list_my_unread` (what the member has
not read, across direct messages, group chats, project chats, tasks and notes),
`get_timeline` (the ordered history of a task, a thread, a note or a window of a chat),
`get_item_line` (one task's events from every source), `get_progress_history`, and the
member's own `get_my_importance` and `get_my_memory`. Each returns only what the member can
open. **Ken, 2026-11-07:** read reaching direct messages is intended.

**The private worklog no longer exists.** It was added on 2026-11-06 (MIP-1071) and removed
on 2026-11-07 (MIP-1170; migration `0229_delete_worklog`); no model, service or tool for it
is left on `main`. There is nothing of that name for an app to read.

### 3.3 Teams

One connection per member per app, covering the teams picked at consent, with a
default team (Ken's decision of 2026-11-06, `MCP_OAUTH.md` section 4). A call works in
one team (the default, or one it names), only inside the granted list, and only while
the member is still in it, checked on each call. A team the member leaves is dropped
from the connection for good (about once an hour, when the connection is used; logged
as `mcp.updated` with reason `left_team`); rejoining does not restore it by itself, but the
member can add it back in Settings.

**Changing teams afterwards.** In Settings → Developer → Connected apps (**Change**) the
member can add any team they belong to, remove one, pick the default, and turn "Make
changes" and deleting on or off (`PATCH /api/v2/mcp/connections/<id>/`; the client sends the
full scope set, so widening is possible, not only narrowing). Logged as `mcp.updated`.

**A team's managers (MIP-1371, 2026-11-10).** The owner and editors of a team can list every
live connection that can work in that team (`GET /api/v2/team/mcp-connections/`, shown on
the Settings → Developer page as `TeamConnectedAppsSection`): the member's name, the app,
the scope, whether deleting is allowed, whether this is the default team,
how many other teams, last used and created. **Since 2026-11-14 (genos-api #825, merged) the
member's `userEmail` is in a row for the team's owner only**: for an editor the key is absent
(not null, not empty), including for the editor's own row; `userName`, `userId`, the app, the
scope and the ability to end an app's access are unchanged. A viewer or a non-member still
gets 404, and the team security log (with IP address and user agent) stays owner-only. They
can end the app's access to **their**
team only (`drop_team`): the owner for anyone, an editor for a viewer or guest and for
themselves. The member's other teams keep working; a connection left with no team ends.
Logged as `mcp.updated` with reason `removed_by_team`, with the manager as the actor (the
request's user; read, not run). Nobody can forbid connected apps for a team in advance.
**The team's API-keys list** (`GET /api/v2/team/api-keys/`, `TeamApiKeyListView`) returns
the key owner's email to the team owner only (Ken's decision of 2026-11-14; checked on
`main` 2026-12-11).

### 3.4 Where the content goes

Genos does not send workspace content to the AI provider. The AI app calls Genos's MCP
server and Genos answers it; the app and its provider process the result. Tool results
carry a marker that the text came from the workspace and is data, not instructions
(`CHATGPT_PLUGIN_REVIEW.md`). Genos has no contract with, and no knowledge of, the
terms a given AI app or provider applies to what it receives. The draft therefore
states no promise about training, retention or location at the provider. The live
privacy page's own header comment records that no "does not train on your data"
claim is verified, even for Genos's own providers.

### 3.5 What Genos stores

**The connection** (`McpConnection`, one row per member and app): the member, the app,
scope (`read` or `write`), whether deleting is allowed, the default team, the list of
team ids, `last_used_at`, `revoked_at`. The app's own record (the OAuth library's
`Application`) holds the name and redirect addresses the app registered, which any app
can choose freely (`MCP_OAUTH.md` section 6: "A registered client's name proves
nothing").

**The credentials.** Authorization codes are single use and live 60 seconds
(`MCP_OAUTH.md` section 6). Access and refresh tokens are stored hashed. A credential names only which person and which app; what it
may do is read from the connection on every request, never copied into it.

**The security log** (`SecurityEvent`, append only). Five actions concern connected
apps, and a sixth (`mcp.destructive`, MIP-1140) is written for API keys as well
(`origin/models/common/security_event_models.py`):

| Action | Written when | Extra details stored |
| --- | --- | --- |
| `mcp.connected` | the member allows an app (also when allowing again) | scope, whether deleting is allowed, number of teams, whether it was a re-consent |
| `mcp.updated` | the member changes the connection, a left team is dropped, or a team's manager removes their team | scope, whether deleting is allowed, number of teams (or reason `left_team` or `removed_by_team`, and number of teams) |
| `mcp.used` | an app makes a call, at most once per connection, address and hour | request path and method |
| `mcp.rejected` | a credential Genos recognises is refused, at most once per connection, reason and hour | reason (`expired`, `scope`, `audience`, `connection_revoked`, `account_inactive`), path, method |
| `mcp.disconnected` | the member disconnects the app | none |
| `mcp.destructive` | an app (or an API key) calls a tool that deletes something or changes who has access, or does so by setting a task's status to Deleted; one row per call, except that a refusal repeated within the hour is one row | the **name of the tool**, the outcome (`done`, `failed` or `refused`), whether it was an app or a key, and the **identifiers** the call named (ids, plus the values of `action`, `status`, `note_type`, `role` and `what`) |

Every row, whatever the action, has these columns: time; the acting member's id; a
label for them (their email **masked**, for example `k***@gmail.com`); the team id; a
target type, the target id and a target label (masked if it looks like an email); the
**source**; the **IP address** the request came from; the **user agent** string (at most
512 characters); a column for an API key or connection id; and the details above. What
each action fills in differs (read from `record_security_event` and its callers, not
run):

- **Team id:** the connection's default team. Not set on an `mcp.rejected` row for a
  token that has no connection row. On an `mcp.destructive` row it is the team the call
  was made in.
- **Target:** `mcp_connection`, the connection id, and the app's name. Not set on an
  `mcp.rejected` row for a token that has no connection row.
- **Actor:** the member. Not set on that same kind of `mcp.rejected` row. The token is
  recognised by its hash, and a recognised token with no connection row is the one case
  where a refusal is logged with no person attached (whether that happens in practice
  was not checked); the entry then holds the address and user agent only.
- **Source:** `mcp` on `mcp.used` (the call came in with the app's credential). On
  `mcp.connected`, `mcp.updated` and `mcp.disconnected` it is normally `app`, because
  they are written from the member's own signed-in session. On `mcp.rejected` it is
  `app` when the actor is set and `anonymous` when not, because the refused credential
  is never attached to the request; a left-team `mcp.updated` is written during an app's
  call and is probably `mcp`. The source should not be described as "always MCP".
- **Connection id in the key column:** only on `mcp.used` and `mcp.destructive` rows;
  the column is named for API keys. Null on the others (the connection id is in the target id instead).

`mcp.used` and `mcp.rejected` store the request path and HTTP method only, which is
the same for every tool, so they do not say which tool was called. **The tool's name is
stored for destructive calls only** (`mcp.destructive`): the twelve tools that need the
delete opt-in, and `update_task` with status Deleted. Those rows also hold the identifiers
the call named (ids, and the value of `action`, `status`, `note_type`, `role` and `what` when
it is one of the values the tool lists; `what` is `forget_my_memory`'s word for which list
was deleted), at most ten items per list and 80 characters per value
(`destructive_arguments` in `origin/services/security_events.py`, checked at `c0cba1e6`), so that after a delete there is still a record of which
app or key did it. **No other argument is stored** (not titles, comment text, note bodies,
descriptions or addresses), and **what any tool returned is never stored**. A call to a
read tool, or to a write tool that deletes nothing, leaves no such row. A refused
credential's value is not stored. A value that is not
one of Genos's access tokens (junk, a session token) is not written at all
(`origin/views/common/mcp_oauth_auth.py`: such a value is passed on before any row is
written, and `MCP_OAUTH.md` section 6 says the same).

Every row is also written as a line in the server logs (id, action, actor id, team,
target, source, IP). Host log retention: open item, tracked in Genos.

**Who can read these rows.** The member, in their own security log (rows where they
are the actor), and the **owner of the team** whose id is on the row (the default team
of the connection), in the team security log. Both through the API with a session
sign-in, never with an API key or a connected app
(`origin/views/common/security_event_views.py`). So a team owner can see that a member
connected, used and disconnected an AI app for that team, with the IP address and user
agent (question 6). **Ken, 2026-11-07: intended.** Still owner only at `c0cba1e6`: MIP-1371
widened the team's list of keys and connected apps to editors but left the security log on
`_owned_team` (`origin/views/common/api_key_views.py`). The editors' list carries no IP
address or user agent (section 3.3).

**What an app opened (MIP-1143).** `MemberEvent` (table `origin_memberevent`, migration
`0230_member_events`): one row per member, team, item, kind (`read` or `write`), app and ten-minute
bucket, with the item type (`task`, `note`, `milestone`, `project` or `chat_thread`), the item's
identifier (a note's carries its family, for example `personal:12`), `source` (`mcp`), `client` (the
app's name, cut to 40 characters, or `api_key` for an API key), the time of the last call in the
bucket and how many calls it covers. It is written only for a call that succeeded, from the call's
own identifier arguments (never from its text or result). It holds no title and no text. It is read
only for the member it describes (their briefing, their scheduled "What you did" report and their
data export), never by a team owner or administrator and never by the in-app Genos agent. Kept
180 days (a member's rows older than that are deleted the next time that member's app is noted,
and are never read past that age). Deleted with the account. **On by default**;
`CustomUser.member_events_enabled`, changed in Settings → Genos → What Genos remembers; turning it
off deletes the member's rows in the same transaction. The tools it applies to are listed in
`origin/services/member_events.py` (`SUBJECTS`). The text of the Settings switch is in
`genos-frontend` (`settings.genosMemory.mcpUse`, seven languages). Whether this "on by default"
wording satisfies the law that applies is a question for counsel (not checked).

**Per-day activity counts (MIP-1084).** `MemberItemDay` (table `origin_memberitemday`, migration
`0233_member_item_days`): per member, team, task and local day, five counts of saved actions on
the task (the member's own, other people's, task-note edits, messages in its linked chat thread,
PR events). It holds counts only: no title, no text, no time spent, and it does not count what an
AI app opened. It is derived from rows that already exist plus the member's own `MemberEvent`
rows, shown only to the member and only for tasks they can open now (never to a team owner or
administrator, never to the in-app Genos agent), kept 365 days, deleted when they turn the
Settings switch above off and with the account, and included in their data export
(`item_activity`). A "last seen" time per task is read from the markers above and is one time,
never a duration. Whether the "on by default" wording covers this table is part of the same
question for counsel (not checked).

**What matters to the member (MIP-1087).** Genos works out which of a member's items matter
most to them from the per-day counts above (and today's events, counted live, never stored):
a score from counts of saved actions, with no time spent, no duration and no count of AI-app
calls. The score is not stored. What is stored is only what the member chose: the tasks they
marked "not important" or "its priority is right" (a task id and a word) and how much they
asked each signal to count (`origin_memberimportancemark`, `origin_memberimportancetuning`,
migration `0235_member_importance`). Shown only to the member, and only for tasks they can open
now; other people appear only as a count. It never changes a task by itself: where activity and
a priority disagree it is a question the member answers. Kept until they clear it, deleted when
they turn the Settings switch above off and with the account, and included in their data export
(`importance`). Whether the "on by default" wording covers this is part of the same question for
counsel (not checked).

**See and delete it (MIP-1088).** A member can see, in Settings (and by asking their AI app,
`get_my_memory`), how much of each of the three is stored and the dates it covers, and can delete
the markers of what their apps opened, the per-day counts, their marks and tuning, or all of it,
in every team (Settings, or `forget_my_memory`, which also needs the key's destructive opt-in). The
delete is a real purge and the per-day counts are not rebuilt from before it. Turning recording
off remains the one switch and deletes all three. A delete over MCP is written to the security log
with the word that says which of the four it was, never any content.

**Writes made through an app** appear in the workspace like any other change, under the
member's name. Every task change stores `metadata.via`; for a connected app it is
`{"kind": "oauth", "connection_id", "client_name"}` (`origin/services/mcp_credential.py`).
Since 2026-11-13 the API gives the whole `via` only to the member who made the change and
reduces it to its kind for everyone else (`via_for_viewer`,
`origin/views/public/mcp/via_privacy.py`; task activity and progress feeds, api #758;
the comment list, api #760; MCP `get_task_history` and `get_progress_history`). The web app
shows a "via MCP" (or "via API key") chip on task Activity rows and comment cards, and names
the app only in the owner's own hover text (genos-frontend #944, #951,
`src/features/tasks/utils/viaSource.ts`). Notes and to-dos record no source, so they carry
no mark. Ken's rule of 2026-11-13: a key's or app's name belongs to its owner.

*Implementation update, 2026-11-14 (facts only: the wording above and the counsel questions
are unchanged and need Ken's approved text before they follow).* A reader other than the owner now
also learns **which official AI product** a connected app is, `claude` or `chatgpt`, decided from
how the client is registered and never from its name (genos-api #852, MIP-1568; one switch,
`SHOW_OAUTH_APP_TO_EVERYONE`), and the web app draws that product's round mark in place of the
generic chip (genos-frontend #967). The same reduced mark is on the requester's inbox item when a
join request is answered through an app (api #856), and, in open PRs, on Activity cards and the
"your AI app did X" notice (api #864, #865, frontend #973), and on note versions and to-dos
(api #866, which therefore makes **notes and to-dos no longer markless**; their screens are not built
yet). The app's name, the connection id and which of the member's apps it was still go to the owner
only. Details: [`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §3.20. Wording that says
"other people see only the mark" or "notes and to-dos carry no mark" (the blockquote "How others see
what the app did" in this file, and `COUNSEL_BRIEF_TERMS_AND_CONNECTED_APPS.md` row 3 and its connected-apps clause) is
now slightly behind: flagged for Ken and counsel, not edited.

**Notices of what an app did (MIP-1432, 2026-11-13).** After an app's write succeeds, the
member gets an `Activity` row in their own feed, with live push and Web Push
(`origin/services/mcp_notice.py`). Which writes: the `RULES` table (`create_task`,
`create_task_plan`, `update_task` and `update_tasks_bulk` when they change a status,
`manage_milestone`, `add_comment`, `create_note`, `update_note`, `create_todo_item`,
`delete_comment`, `delete_note`, `delete_milestone`, `delete_todo_item`). One row per call.
It stores the app's name (at most 100 characters), the tool, the verb, the kind, a count and
up to five items **with their titles** (at most 120 characters each; a comment notice names
the task, not the comment's text). Unlike the markers above, these rows hold titles.
Switches: `NotificationPreference.enable_ai_apps` (on by default) and one key per action, all
on except "note edited" (`origin/services/ai_app_switches.py`). Not emailed, and left out of
`list_my_unread`. API-key calls over plain REST and the in-app agent do not create these.
**Retention (Ken, 2026-11-14: 90 days; MIP-1541, genos-api #821 and #827, merged).** The
constant `AI_APP_NOTICE_RETENTION_DAYS = 90` (`origin/services/ai_app_notice_retention.py`)
and the command `prune_ai_app_notices` delete `AI_APP` notices older than 90 days, read or
unread, for every member (a notice exactly 90 days old stays); only `AI_APP` rows are
selected. The command is a dry run unless `--apply` is given. It runs from a daily Railway
cron service `ai-app-notice-prune` at 04:30 UTC (`.railway/railway.ts`, with a 26-hour
heartbeat in `ops_alerts.py`), so a notice past the window can still show, and be held, for
up to about a day. There is no deletion on read. `_delete_personal_data` in
`account_deletion.py` now deletes the member's `AI_APP` notices (and no other `Activity`
row). The export (`account_export.py`) has a key `ai_app_notices` (and `counts.ai_app_notices`):
per notice the team id, whether it was read, when it was made and the stored facts (app,
tool, verb, kind, count, status and the named items with their titles), oldest first, only
those addressed to the member. **Not confirmed:** that the cron service exists in production.
`config apply` creates a cron with no variables, which has to be set by hand; until a
`CronHeartbeat` row `ai-app-notice-prune` shows a success, nothing in production deletes
notices (`#827` description; question 15).

**The private agent-call log (designed 2026-11-22, MIP-1998 decision D1 to D8; NOT built or
switched on yet; verify against the code before counsel signs).** One row per MCP tool call
(`AgentCall`): the tool name, the ids of the objects it touched, the outcome (done or refused),
the time and the connected app. Never the arguments, never search query text (D5), never a
result. Visible to the member whose call it was; a team owner sees counts per member per app
(D3), and the app's "Claude Code" name from the key name is shown to the owner only (D7). Kept
90 days (D1), to be deleted by a scheduled job like the notices above; included in the data
export; deleted with the account. Same for every plan with MCP (D8). Because it holds ids and
no text, it does not change the existing promise that Genos does not store the full text of
conversations. **Not verified:** the table, the prune job, the export key and the deletion step
do not exist on `main` yet; their names and the exact 90-day boundary are to be filled in when
they ship (the tasks are under MIP-2012).

**Data export, what it carries (MIP-1795).** The export (`account_export.py`) keeps every
key it had, unchanged, and adds these keys after them, each only the member's own rows:
`ai_questions` (question, answer, status, time), `ai_feedback` (thumb and comment),
`message_reactions` (reactions the member made, not reactions on their messages),
`message_attachments` (file name, type, size, time, message id; never the file),
`task_body_attachments` (file name, time, task id; no type and no size; never the file),
`workspace_changes` (changes the member made to projects, sprints, labels and tags: time, team,
project, what was changed and the action, the names of the fields changed but never their values,
and the source, "kind" and app), `task_history` (changes the member made to a task; old and new value only for
title, status, priority, effort and the two dates, never for assignee, reporter, tags or
description), `security_events` (their own sign-ins and account actions: time, action, source, IP,
user agent), `api_keys` (name, prefix, scope, dates; never the key or its hash), `connected_apps`
(AI apps: app name, scope, teams, dates) and `connected_accounts` (provider, address there, scopes;
never a token). `more_counts` counts them and `export_limits` says, per set, the row limit and
whether the set was cut to its newest rows. Limits: 2,000 AI questions; 20,000 task-history rows;
5,000 each of feedback, reactions, message attachments, task-body attachments, workspace changes
and security events; 1,000 API keys and connected
apps; 100 connected accounts. Not yet exported: flags, reminders, pins, mentions, push
subscriptions, the credit ledger, note versions, chat and task notes the member wrote, and
task-file attachments (the row records no uploader, so they cannot be told from someone else's).

**Retention.** The security log is deleted by a scheduled job once a row is older than
a number of days that defaults to **365** and can never be set below **90**
(`origin/services/security_events.py`, `apis/settings.py`, the `security-event-prune` service in `.railway/railway.ts`).
The in-app security log screen said "a year" / "1 年"; it now says 365 days in both
languages (genos-frontend #713, on Ken's decision of 2026-11-07). Whether production
overrides the default was not checked (question 1). Account deletion does **not**
delete security log rows (the live page already says so for "security audit records").

### 3.6 Lifetimes

`apis/mcp_oauth_settings.py`: access token 1 hour (`60 * 60` seconds); refresh token
60 days (`60 * 24 * 60 * 60` seconds); authorization code 60 seconds. Refresh tokens
rotate on every use (a new access and a new refresh token each time) and replaying an
old one ends the whole chain, with no grace period (`MCP_OAUTH.md` section 5.3).
Because access is read from the connection on each request, disconnecting or narrowing
applies to the next call without waiting for a token to expire (section 4 of that doc).

### 3.7 Disconnecting, and deletion

- **A team's manager** can end an app's access to that team only (section 3.3).
- **Member:** Settings → Developer → Connected apps → **Revoke**, then confirm
  ("Revoke {name}? It stops working immediately."). The screen's own text: "Revoke one
  and it stops working on its next request." Server side, `revoke_connection` marks the
  connection revoked, **deletes** the member's refresh tokens, access tokens and
  pending codes for that app, and writes `mcp.disconnected`, in one transaction. The
  authenticator also refuses the credential at once because the connection is no
  longer live. The same screen lets the member change an app (**Change**: tick or untick
  "Make changes" and "Allow deleting and changing who has access", add or remove one of
  their teams, pick the default team; section 3.3). (Corrected 2026-11-14: this draft
  said adding a team needed the connect flow again. Adding a team in Settings shipped on
  2026-11-07, genos-frontend `47b71d547`; the component's header comment still says
  otherwise.)
- **The app** can also revoke its own credential (`POST /oauth/revoke_token/`).
- **Available even while connecting is switched off:** the list, change and disconnect
  endpoints stay on, so a member can always end what they connected
  (`MCP_OAUTH.md` section 3).
- **Disconnecting does not recall** what the app already received. This is a fact about
  the design, not a promise from the provider.
- **Account deletion** deletes the member's connections, grants, access tokens and
  refresh tokens (`_delete_personal_data` in `origin/services/account_deletion.py`;
  `MCP_OAUTH.md` section 5.9). Security log rows stay (section 3.5).
- **A password reset ends every connected app and every API key** (Ken, 2026-11-14;
  genos-api #823, merged; replaces the earlier statement that it did not). On
  `POST /api/v2/user/password-reset/confirm/`, after the token, the sign-in-provider check
  and the password validator have passed, one transaction sets the new password and calls
  `end_all_credentials(user, by="password_reset")`
  (`origin/services/credential_revocation.py`): each live connection goes through
  `revoke_connection` (the same `mcp.disconnected` row as a member's Revoke, with
  `by = password_reset`), every access token, refresh token and pending code of the member
  is deleted (also those of an app with no live connection), and every live API key,
  personal or team, is revoked (`api_key.revoked`, `by = password_reset`, written by the
  `revoke_api_key` function the key screens use too). The `password.reset` row carries the
  two counts, `connections_ended` and `api_keys_revoked`, and the 200 response is those two
  counts and nothing else. Something already revoked is not counted or logged again. Only
  the **confirm** step ends anything: asking for a reset ends nothing; a reset refused
  (bad or expired token, an OAuth-only account, a rejected password) changes nothing. Browser
  sessions already ended on a reset (the token is bound to the password hash, api #207). The
  email that carries the reset link warns, **before** the reset, that it ends all connected AI
  apps and API keys. **Not shipped:** a notice in the web app after the reset (the form
  ignores the response body; the string is a follow-up listed in #823), and a "change
  password while signed in" endpoint does not exist, so nothing else ends credentials; when
  one is added it should call the same function.

### 3.8 Plans

`get_mcp_enabled` and the tier table in `apis/settings.py` (the defaults): `mcp_enabled`
is false for Free and true for Core, Pro, Max and Enterprise. The consent page says,
in its own words, "Connecting an AI app is available on the Core plan and above." The
check runs at consent (403 `plan_required`) and on every call. The value is read from
configuration that an operator can override per tier (`TIER_QUOTAS_JSON`); the table
was not checked against production. Free is the only tier that cannot connect (genos-api
#639, MIP-1138, merged 2026-11-07; re-read at `c0cba1e6`). The endpoint's refusal and the
consent notice both say where plan details are, without the word "upgrade".

### 3.9 Genos as an assistant (facts behind section 2.2)

Read at genos-api `c0cba1e6`, not run.

- **Briefing** (`origin/services/briefing.py`): computed when asked, from saved task
  history, comments, chat, notes, to-dos, the Inbox, mentions, the `MemberEvent` markers and
  importance; Google Calendar is read live and not kept. Stored: `MemberBriefingState`
  (`last_briefing_at`, `previous_briefing_at`), deleted with the account
  (`account_deletion.py`), not in the export. Asking for a briefing also fills the per-day
  counts up to yesterday when recording is on (`item_activity.fill_forward`).
- **Markers, per-day counts, importance**: section 3.5 (`MemberEvent` 180 days,
  `MemberItemDay` 365 days, marks and tuning until cleared). One switch,
  `CustomUser.member_events_enabled`, **default true**; turning it off deletes all three in
  one transaction. Importance only works while it is on (`importance.enabled`).
- **What Genos remembers** (`origin/services/memory_control.py`, `origin/views/common/memory_views.py`,
  MCP `get_my_memory` / `forget_my_memory`): see the amounts and dates, delete the markers,
  the per-day counts, the marks and tuning, or everything, in every team. There is no pause
  that keeps data: the Settings text says "Turn it off and everything noted is deleted"
  (genos-frontend `settings.genosMemory.mcpUse`). A delete over MCP needs the delete opt-in and
  is logged as `mcp.destructive` with `what`.
- **Scheduled reports** (`MemberSchedule`; jobs `what_to_do_today`, `what_you_did`,
  `what_is_left`, `milestone_updates`, `project_updates`): Core and up (`schedules_enabled` false only for Free).
  Two suggested schedules (09:00 morning plan, 17:00 evening recap) are created once for
  Core-and-up members, in their earliest team, lazily or by the scheduler tick for members
  signed in recently (`schedule_defaults.py`; a marker row keeps a deleted one from coming
  back). Since 2026-11-13 a new schedule sends a Web Push by default (MIP-1374, commit
  `872b2a9c`; existing schedules keep their stored value). Reports go to the member's Inbox
  and are deleted after 30 days, or when below the newest 60 of a schedule unless unread
  (`schedule_report_retention.py`). AI sentences in `what_to_do_today` are on by default per
  schedule (`ai_sentences`) and the report carries a cost block with a one-click off; the
  model is called only when the operator sets `REPORT_AI_SENTENCES` (`report_ai/llm.py`,
  production value not read). `apis/credit_policy.yaml` lists only `ask`,
  `thread_summary` and `note_summary` as billable surfaces, which suggests reports are not
  charged, but this was not traced. Schedules and reports are deleted with the account and
  included in the export.
- **AI-app notices**: section 3.5.
- **Not in this draft:** the in-app agent's own conversation memory (`agent_memory`,
  `agent_history_retention_days` by tier) belongs to the existing "how we use it" section of
  the live page; whether that retention deletes or only hides conversations was not checked.

### 3.10 Consent at sign-up (Ken, 2026-11-14; genos-api #826, genos-frontend #955, both merged)

- **The box.** The sign-up form has a required checkbox, unchecked by default, "I agree to
  the Terms of Service and the Privacy Policy" (7 languages). The Terms link opens `/legal`
  (the constant `TERMS_PATH`) because no `/terms` page exists; the Privacy link opens `/privacy`.
  Both open in a new tab. Unticked, the form shows an error and sends nothing.
- **Email sign-up** (`POST /api/v2/user/signup/`, invite sign-up included): refused with 400
  `{"code": "terms_not_accepted"}` unless `accepted_terms` is explicitly true, checked before
  anything else is validated or written.
- **OAuth sign-up** (Google, GitHub): the box on the sign-up screen must be ticked before the
  provider buttons work; the consent rides through the provider round trip in the signed
  `state`, with the time and version fixed when it was given. A new account without it is not
  created: the callback redirects to `/oauth/success?error=terms_required` and records a
  `signin.failed` row with `reason = terms_not_accepted`. The sign-in page's own "Continue with
  Google / GitHub" carries no consent, so a **brand-new** person who uses it is refused with
  that message and sent to the sign-up page; existing accounts sign in as before. Ken accepts
  this (2026-11-14).
- **What is stored.** `CustomUser.terms_accepted_at` (time, set by the server) and
  `CustomUser.terms_version` (a server constant, `TERMS_VERSION = "2026-11-draft"`, which is a
  label for a draft: no approved terms exist), written in the same insert as the account.
  Migration `0243` adds the two nullable columns without backfill. Both are in the data export
  under `account`. A client cannot choose the time or the version.
- **Existing accounts have `NULL`** (no record). Ken's decision of 2026-11-14: this is accepted
  because the people who used the product before sign-up consent existed were testers he
  asked, who agreed with him directly. The demo visitor, project system users and accounts
  made by management commands carry no record either and need none.
- **Limits.** The server records what the client says was ticked; it cannot prove the box was
  shown. When approved terms are published at `/terms`, `TERMS_VERSION` has to be changed and
  the Terms link changed from `/legal`. Not run against a live Google or GitHub round trip (the
  PR bodies say so).

### 3.11 The companies that process data (facts behind section 2.3)

Read from `src/lp/privacyProcessors.ts` at genos-frontend `836e5dac` (14 rows: Railway, Google
Gemini, Anthropic Claude, OpenAI, Cohere, Tavily, Stripe, Resend, PostHog, GIPHY, Google
sign-in and calendar, GitHub, browser push services; the file says its source is
`operations/THIRD_PARTY_REVIEW.md`, MIP-729) and from the model catalog `apis/llm_models.yaml`
at genos-api `9d34c831`, which has three provider sections for chat models (`gemini`,
`claude`, `openai`) that a member can choose from in Settings, plus embedding models. The live
list says Anthropic is used "when configured" and names OpenAI for search embeddings only;
the catalog shows the member can pick either as the chat model, so section 2.3 says that.
Production settings (which vendors are enabled, whether Gemini runs through Vertex AI) were
not read, and no vendor contract was read.

Update 2026-11-23 (MIP-2091): the "GitHub" row of that file now carries the counsel-approved GitHub
App wording (the App installed on repositories the person chooses, read-only, no code access,
tokens stored encrypted, the organization membership answer not kept, disconnect revokes at
GitHub). The row count stays 14. The short line in section 2.3, "GitHub (sign-in, repositories)",
is still accurate and unchanged. The wording itself is in the processors list and in
`operations/THIRD_PARTY_REVIEW.md` §3.10; this draft does not repeat it.

---

## 4. Questions for counsel

Each is something this draft states as fact or leaves blank because it could not be
settled from the code.

1. **Retention of the security log.** The code default is 365 days with a 90-day floor
   (section 3.5). Is that acceptable for rows that hold an IP address and a user agent
   next to a masked email? Should the period be stated in the policy, and should the
   policy say "up to" or an exact figure? Production may override the default; the
   operator must confirm the live value before any number is published. The same
   question applies to server log lines (IP address, actor id), whose retention at the
   host is unknown.
2. **Lawful basis wording.** Which basis (consent at the connect step, contract, or
   legitimate interest in security logging) should the policy name, per purpose: the
   connection itself, the security log, abuse prevention? The consent page is explicit
   about permissions but says nothing about the log. Under the Japanese Act on the
   Protection of Personal Information, is a statement of purpose of use needed in
   addition, and where?
3. **Controller and processor roles.** When a member lets an AI app read workspace
   content that belongs to a **team** (messages from other people, shared notes, tasks
   assigned to others), who is responsible for that disclosure: the member, the team
   owner, Genos, the AI provider? Genos is the sole source of the content; the app is
   chosen by one member, not by the team. Does a team owner need a way to forbid
   connected apps for their team? Since 2026-11-10 (MIP-1371) a team's owner and editors
   can see every connected app that works in the team, with the member's name, and end its
   access to the team, after the fact; since 2026-11-14 only the owner also sees the member's
   email (decided by Ken, genos-api #825; the API-keys list follows). Nobody can forbid
   connecting in advance (a member can connect any team they belong to, if their plan
   allows). Is showing a member's name and app to the team's editors, and the email to the
   owner, acceptable, and does the member need to be told at consent?
4. **Pre-ticked "Make changes".** On a new connection the box is ticked from the start
   if the app asked for write access (section 3.1); only deleting starts unticked. Is a
   pre-ticked permission acceptable as the member's choice, or should it start unticked?
   (Also a product question for Ken, not only a legal one.)
5. **Third-party content and direct messages.** Read reaches chats the member is in,
   direct messages included (section 3.2). Other participants did not choose that
   disclosure. Does the policy need to say so in plain words, and is the consent page
   (which does not mention messages or other people) enough for the member's side?
6. **The team owner sees the log.** The security log rows for connected apps carry the
   connection's default team id (the team of the call, for `mcp.destructive`), so the owner
   of that team can read them (section 3.5),
   including the IP address and user agent. Ken decided on 2026-11-07 that this is
   intended. Is that disclosure to the owner acceptable, and should it be stated to the
   member at consent? A person-only log (no team id) is technically possible but is not
   what the code does.
7. **How to describe Genos's own providers and connected apps together.** The live
   page lists Anthropic and OpenAI as processors of Genos's own AI features and
   search. A member may connect Claude or ChatGPT, whose provider is then a third party
   the member chose, under its terms. Should the policy name those providers again in
   this section, or only describe the category? Is "under that provider's own terms" a
   sufficient statement, given that Genos cannot see or promise what the provider does?
   (The draft deliberately makes no claim about training or retention at the provider.)
8. **Transfers to the EEA and the UK, and outside Japan.** The app, and its provider,
   may be anywhere. Production runs on Railway only (live page) and its region is Southeast
   Asia (Singapore) for now, as the operator stated on 2026-11-22. Does a member who connects a US-hosted app, from the EEA or the UK, create
   a transfer by Genos, by the member, or by the app, and does the policy need a transfer
   statement? Does anything change for members in the EEA or the UK given that the live
   page asserts no compliance regime?
9. **Stored credentials.** Does anything in the policy need to say how credentials
   are stored (section 3.5), or is "stored only in hashed form" a statement better left
   out? The draft text in section 2
   says "Both are stored only in hashed form" about the two long-lived credentials only
   (it is not true of every credential type; detail in Genos).
10. **What disconnecting does and does not do.** The draft says disconnecting does not
   delete what the app already received. Is there a wording counsel prefers, and does
   the policy owe the member a way to ask the app's provider to delete it (Genos cannot
   do it)?
11. **App names are chosen by strangers.** Any app can register under any name
    (`MCP_OAUTH.md` section 6), and the consent page warns about it. The name is stored
    and later shown in the member's and the owner's logs. Does the policy need a line
    that Genos does not verify who operates an app?
12. **Children and age.** Not addressed here and not checked. Whether the connect step
    needs any age statement is left to counsel.
13. **The Japanese text.** The live page is Japanese-operative. This draft is English
    only. The Japanese wording of the permissions should use the words the app already
    shows (`接続済みアプリ`, `取り消す`, `削除可`, `あなたが見られる内容を読む`,
    `変更を行う`, `削除と、アクセスできる人の変更を許可する`).
14. **Genos as an assistant (section 2.2).** The live privacy page mentions none of it:
    the activity markers and per-day counts (on by default), learned importance, the
    briefing state, scheduled reports (seeded for Core and up, new schedules push by default since
    2026-11-13, AI sentences with their cost shown). Is a new section needed before
    launch? Which lawful basis or purpose statement covers on-by-default activity
    records, and is an off switch that deletes everything enough? Do the stated
    retention periods (180 days, 365 days, 30 days) belong in the policy?
15. **Notices of what an app did hold titles. Answered by Ken on 2026-11-14.** These rows
    (section 3.5) hold up to five item titles per notice. Decided and shipped (genos-api
    #821, #827): kept 90 days, then deleted by a daily job (about a day's delay at most);
    deleted at once with the account; included in the data export as `ai_app_notices`. What
    remains for counsel is only whether 90 days is acceptable to state, and the wording in
    section 2.1. The production job's first run is not confirmed.
16. **Vendor list** (section 2.3). Ken decided that the terms say "for example" and this
    policy lists every company. Is the list as drafted complete and worded as counsel
    wants? In particular, the live page says Anthropic is used "when configured" and lists
    OpenAI for search only, while a member can pick either as the chat model (section 3.11);
    and is the sentence in the terms (articles 8-3, 9-2) that these companies do not train on
    the data safe, given that no vendor contract was read? (Also the terms draft, 9-2.)
17. **The private record of what an app called (section 2.1, proposed 2026-11-22,
    MIP-2007).** Ken decided the design on 2026-11-22 (MIP-1998, D1 to D8) and that the
    sentence goes to counsel first. Counsel: is the sentence acceptable as worded (kept:
    tool name, item ids, outcome, time, app; never kept: arguments, search text, results;
    visible to the member, counts to a team owner; 90 days; exported; deleted with the
    account)? Is a record of ids, with no text, personal data that needs its own purpose
    statement? Is the owner's view of counts per member per app enough to state? The Japanese
    on the live page is a draft for a native legal reader.

## 5. What was not verified, and assumptions in this draft

- **Production state.** Whether the OAuth server is switched on in production **now**
  (the docs record that it was on on 2026-11-07, when a real claude.ai connected,
  MIP-1080; the current setting was not read); the value of the security log retention setting; which plans are set per tier in
  production. The draft states the **code defaults** and the consent page text.
- **Real clients.** A real claude.ai connection to production was made on 2026-11-07
  (MIP-1080, `MCP_OAUTH_CLIENTS.md`); nothing was run against a real ChatGPT (a probe
  only, the real check is MIP-1116) or a separate Claude Desktop or mobile client. What
  those clients store or send beyond what the probe recorded is not known here.
- **The 97-tool count and the list of 12 delete-gated tools** were counted statically
  from `CATALOG` at genos-api `c0cba1e6` (2026-11-14), not from a running server. An
  operator can hide tools with `AGENT_DISABLED_TOOLS`; the production value was not read.
- **2026-11-14 decisions, not run:** the password reset, the owner-only email, the sign-up
  consent, the 90-day notices and their export were read in the code at `9d34c831` and
  `836e5dac` and in the merged PR bodies, not run against production or a browser. Not
  confirmed: that the `ai-app-notice-prune` cron exists and has run in production (it needs
  `railway config apply` and eight variables set by hand); that the sign-up checkbox is
  live in production (the frontend deploy was not checked); that the reset email, with its
  warning, is what Resend delivers; a real Google or GitHub sign-up round trip. The notice
  in the web app after a reset and `/terms` are **not shipped**.
- **2026-11-14 refresh, not run:** the "via MCP" chip, the team managers' list, the
  notices of what an app did and the assistant features were read in the code and the
  merged PRs, not exercised in a browser or against a live API. Whether report AI
  sentences run in production (`REPORT_AI_SENTENCES`) and whether reports use credits
  were not established.
- **"Delete off by default"** rests on the consent page code and the review package, not
  on a run of the page.
- **Host log retention** (Railway) and database backups: open items, tracked in Genos.
  Any copy of workspace content held by an AI app or provider: not checked.
- **The statement that the member can see the log entries** relies on the API
  (`/api/v2/user/security-events/`); whether the web app has a screen that lists these
  five actions for the member was not checked. The in-app Security log screen is the
  team owner's.
- **Examples** in the proposed text ("tasks, notes, chat messages (including direct
  messages) and to-dos", "sharing a note or adding someone to a
  project") are taken from the tool names and descriptions in `MCP_SERVER.md` and the
  list in section 3.1, not from an exhaustive review of every tool.
