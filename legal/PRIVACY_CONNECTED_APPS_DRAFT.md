# Privacy policy: connected AI apps — DRAFT FOR COUNSEL

> ⚠️ **DRAFT — 弁護士レビュー前。公開禁止。**
> **DRAFT — NOT FOR PUBLICATION. For counsel review only.**
> This is a working draft for counsel about one section of the privacy policy, on
> connected AI apps. It is **not legal advice** and has **not** been reviewed by a
> lawyer. Changing this file does **not** change the live privacy page (`/privacy`,
> `genos-frontend/src/lp/PrivacyPage.tsx`) or any other live legal text. The section
> on connected AI apps has been on that page since 2027-01-02 with the owner's
> approval (section 2.1); nothing else here should be copied there until counsel
> has approved the wording. Everything below is a statement of fact taken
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


**Brought up to date 2027-01-02** (task MIP-4326), facts only: read in genos-api `origin/main`
at `ec672e44` and genos-frontend `origin/main` at `3f9aeb638`; the tool numbers were counted by
loading the catalog, everything else was read, not run, and no production setting was read. The
main change: **the live privacy page now has a section on connected AI apps** (genos-frontend
#2339). The owner approved its words on 2027-01-02; **no lawyer has read them**. Section 2.1 now
quotes the published English, and the counsel questions are about that text. This file stays a
draft and changes nothing on the site.

**Corrected 2026-11-22** (task MIP-1931), a factual sync with no new legal wording, read in genos-api
`origin/main` `origin/services/account_export.py`: the "Data export, what it carries" paragraph in
section 3.5 said `task_body_attachments` carries file type and size (it carries only task id, file
name and time; type and size are in `message_attachments` only) and did not list `workspace_changes`
(MIP-1758; 5,000 rows; project, sprint, label and tag changes the member made). Both are now
stated as the code does them. Nothing else in that paragraph changed.
---

## 1. Where this would go, and what it has to sit beside

The live privacy page is Japanese-operative with an English summary, and both are
written from one list of processors (`src/lp/privacyProcessors.ts`). Since 2027-01-02 it has a
section **"4. 接続した AI アプリ" / "Connected AI apps"**, after the processors
(`src/lp/PrivacyPage.tsx`), and "Retention & deletion" states the periods for the records named
here (security records, AI-app notices, the AI-app call log, chat drafts).

Two things in the live text are worth reading together with it:

- The processors list names Anthropic and OpenAI as providers **Genos itself calls** for its own
  AI features and search. A connected app is a different thing: the member chooses the AI app,
  and the AI app (not Genos) sends workspace content to its own provider. The connected-apps
  section says who receives what ("Who receives it"). Question 7.
- "Retention & deletion" says account deletion revokes API keys and removes sign-in connections;
  that connected AI apps end too is said in the connected-apps section ("Ending it").

## 2. The text, for counsel to edit

### 2.1 Connected AI apps (published 2027-01-02)

The English below is copied from the live page (`CONNECTED_APPS_EN` in
`genos-frontend/src/lp/PrivacyPage.tsx` at `3f9aeb638`). The Japanese there is the operative text.
If the page and this copy differ, the page is right.

> ### Connected AI apps
>
> You can connect an AI app, such as ChatGPT or Claude, to Genos. It then uses Genos as you, in the teams you choose. When you connect with a sign-in, Genos shows what the app asks to do: “Read what you can see” (always part of it), “Make changes” (you can untick it) and “Allow deleting and changing who has access” (off unless you tick it).
>
> **What the app receives:** what it asks Genos for, within what you allowed. With read access that can be anything you can see in those teams, such as chat messages (including direct messages), tasks, notes, to-dos, file names and pictures, and your teammates’ names and email addresses. If you connected Google Calendar or GitHub, it can also read your calendar events and the pull requests your account can see, whichever teams you chose. With change access it can also create and change things as you. With the third permission it can also delete things and change who has access.
>
> **Who receives it:** the company that runs the app (for example OpenAI for ChatGPT, Anthropic for Claude). What the app has received is handled under that company’s terms and privacy policy, not ours, and we do not control it.
>
> **Who in your team sees it:** the owner and editors of a team you chose can see that you connected the app, what you allowed and when it was last used (the owner also sees your email address), and can end the app’s access to that team, as their role allows. The team’s owner can also read security log entries about the connection, with the IP address and browser.
>
> **Ending it:** Settings → Developer → Connected apps → Revoke. The app’s tokens are deleted and it is refused from its next request. What it already received stays with that company. What it wrote stays in Genos, except chat drafts you have not sent, which are deleted. Resetting your password or deleting your account also ends every connection. An app you connected with an API key is ended by revoking that key under Settings → Developer → API keys.
>
> **What we keep:** to check each request and to show you your connections, we keep the app’s name and registered address, what you allowed, the teams and when it was last used. This record is deleted 90 days after you disconnect the app, or when you delete your account. The AI-app call log and the security records are described under Retention & deletion.
>
> **What your AI apps opened or changed:** Genos notes which items your connected AI apps open or change (tasks, notes, milestones, projects, chats and threads), so that summaries such as your briefing can include them and Genos can estimate which tasks matter to you. An entry holds the kind of item and its ID, whether it was opened or changed, when and how many times, the team and the app’s name (for an API key, only that it was a key). It holds no title or text, and nothing the app sent or received.
>
> Whether or not you use an AI app, the same record also keeps these changes made by you, or for you by an AI app or the Genos assistant: task collaborators and dependencies added or removed, to-dos edited or deleted, and notes shared or unshared. For these it keeps the kind of change, how it was made, when and how many times, the team, and the IDs of the item and of the other person (for a dependency, the other task), never a title or text.
>
> From this record and the history saved in your workspace, Genos also keeps a daily count of activity on each task (numbers only). The record is deleted after 180 days and the counts after 365. Neither is shown to your teammates or team owners; an AI app you connected can read them as you. Both are deleted when you delete your account and are included if you export your data (the counts only for tasks you can still open). Recording is on by default. You can delete both under Settings → Genos → What Genos remembers. Turning off “Note my activity” there deletes both at once, together with the importance settings you made (marks on tasks and adjustments), and records nothing more.
>
> **Notices of what your apps did:** Genos tells you, and only you, about some of what a connected AI app does for you (such as creating something, changing a status or deleting), and sends a push notification too if you have them on. A notice names the app, what it did and up to five of the items, sometimes with their titles. By default you are told only about higher-risk actions, for example deleting a comment, note, milestone or to-do, changing who can open a note or who is in a project, changing the status of ten or more tasks at once, a burst of refused requests, and a new app or API key. Under Settings → Notifications → What my AI apps do you can turn each kind on or off, or all of them together. The one exception is the notice that an API key of yours was found in public and revoked: it is always sent. Notices are deleted after 90 days, or when you delete your account, and are included if you export your data.

Published under "Retention & deletion" on the same page, about the same apps: AI-app notices and
the AI-app call log are deleted after 90 days; security records after up to 365 days (the IP
address and browser after 90 days); a chat draft left by a connected app is deleted when you send
or discard it, and after 7 days at the latest.

The page's paragraph on the **AI-app call log** says: for each call Genos keeps one private record
(the tool, the ids of the items it touched, whether it succeeded or was refused, when, and which
app), never what the app sent or received; it keeps the same record when an API key reads through
the public API; only the member sees the records and a team owner sees only counts per member per
app; teammates who can open a task the member's app changed see for 30 minutes that it was theirs;
records are kept 90 days, are in the data export and are deleted with the account. (This is a
summary: quote the page, not this paragraph.)

**What the earlier proposal in this file said and the published section does not** (for counsel
to decide whether any of it belongs): that other members see "via MCP" on a task's history and
comments; the plan a connection needs; how long a sign-in lasts (section 3.6); that a team's
owner also sees the list of the team's API keys.

### 2.2 Genos as your assistant (new, proposed 2026-11-14)

Of the following, the live privacy page now covers only the record of what AI apps opened or
changed, the per-day counts and the importance settings (section 2.1 above). It does not describe
the briefing's stored times or scheduled reports (`PrivacyPage.tsx` at `3f9aeb638`). The facts are
in section 3.9; the open points are question 14.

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

### 2.3 Who processes your data: the complete list

The proposal of 2026-11-14 that stood here is replaced by the live page, which carries the list
(`src/lp/privacyProcessors.ts`). At `3f9aeb638` it has 18 rows: Railway, Google Cloud Storage,
Google (Gemini), Anthropic (Claude), OpenAI, Cohere, Tavily, Stripe, Resend, PostHog, GIPHY,
Google (sign-in and calendar), Apple (sign-in), GitHub, the browser makers' push services, Apple
(iPhone app notifications), Cloudflare and LiveKit. AI apps a member connects are not on it: the
member chooses them (section 2.1, "Who receives it").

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
`ec672e44` (2027-01-02): 123, of which 65 reads, 44 writes without the delete opt-in, 14
behind it. The 14 are `delete_comment`, `delete_task_attachment`, `delete_todo_item`,
`delete_calendar_event`, `delete_milestone`, `delete_sprint`, `delete_note`,
`delete_note_folder`, `delete_my_schedule`, `manage_project_members`, `manage_group_access`,
`approve_join_request`, `manage_note_sharing` and `forget_my_memory`. That is why the checkbox
says "deleting **and changing who has access**". The same opt-in is also required for
`update_task` with status Deleted and `edit_note_block` with the delete operation
(`DELETING_ARGUMENTS`), and for a calendar create or update that reaches a guest outside the
team or uses a calendar other than the member's main one (`mcp/outside_calendar.py`). An operator can hide tools, so a running server may offer fewer.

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

**The connection** (`McpConnection`, one row per member and app; deleted 90 days after it was
revoked, by the daily `housekeeping-prune` job, `CREDENTIAL_REVOKED_GRACE_DAYS`): the member, the app,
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
180 days (rows older than that are deleted for every member by the daily `member-memory-sweep`
job, `prune_member_memory`, and are never read past that age). Deleted with the account. **On by default**;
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
administrator, never to the in-app Genos agent), kept 365 days (the same daily job), deleted when they turn the
Settings switch above off and with the account, and included in their data export
(`item_activity`; only for tasks the member can open when they export). A "last seen" time per task is read from the markers above and is one time,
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

**Notices of what an app did (MIP-1432, 2026-11-13; defaults changed since).** After an app's
write succeeds, the member may get an `Activity` row in their own feed, with live push and Web Push
(`origin/services/mcp_notice.py`). One row per call. It stores the app's name (at most 100
characters), the tool, the verb, the kind, a count and up to five items, some **with their titles**
(at most 120 characters each; a comment notice names the task, not the comment's text). Unlike the
markers above, these rows hold titles.
**Which actions raise one by default** (`ON_BY_DEFAULT`, `origin/services/ai_app_switches.py`):
deleting a comment, task, milestone, note or to-do; changing who can open a note, or a project's
members; a burst of refused requests; a new app or key. A change of ten or more items at once
(`BULK_THRESHOLD`) is announced unless the member chose otherwise for that kind. Creating, editing,
commenting and single status changes are **off** unless the member turns them on. A member's own
choice always wins. Not emailed, and left out of `list_my_unread`. The notice that an API key was
found in public and revoked is always sent (as the live page says). The in-app agent does not
create these.
**Retention of notices (Ken, 2026-11-14: 90 days; MIP-1541, genos-api #821 and #827, merged).** The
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

**The private AI-app call log (`AgentCall`, MIP-2006; built).** One row per call: the tool, the
ids of the items it touched, the outcome, the time and the app or key. Never the arguments, search
text or results. It is behind the environment switch `AGENT_CALL_LOG`, **off by default in code**
(`origin/services/agent_calls.py`); the production value was not read here (the live page describes
the log as kept). Kept 90 days (`RETENTION_DAYS`, daily `agent-call-prune` job), in the data export
(`agent_calls`, newest 50,000), deleted with the account. A team owner sees counts per member per
app only.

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
whether the set was cut to its newest rows. The export has grown since (`ROW_LIMITS` in `account_export.py` at `ec672e44`): it also holds
`ai_app_notices`, `item_activity`, `importance`, `agent_calls`, huddles, Skills and skill tags and
reports, reports sent and people blocked, allowed words, repeating tasks and pairs marked as not
the same.
Limits: 2,000 AI questions; 20,000 task-history rows;
5,000 each of feedback, reactions, message attachments, task-body attachments, workspace changes
and security events; 1,000 API keys and connected
apps; 100 connected accounts. Not yet exported: flags, reminders, pins, mentions, push
subscriptions, the credit ledger, note versions, chat and task notes the member wrote, and
task-file attachments (the row records no uploader, so they cannot be told from someone else's).

**Retention.** The security log is deleted by a scheduled job once a row is older than
a number of days that defaults to **365** and can never be set below **90**
(`origin/services/security_events.py`, `apis/settings.py`, the `security-event-prune` service in `.railway/railway.ts`).
Two shorter periods are retention policies of their own (`origin/services/retention.py`),
each acting only when its period is configured: the IP address and user agent are blanked after
90 days, and the repetitive entries (`api_key.used`, `api_key.rejected`, `mcp.used`,
`mcp.rejected`) can be removed after 90 days. The live page states the first; the production
settings were not read here.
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
  the design, not a promise from the provider. What the app wrote stays, except chat drafts
  that were not sent, which are deleted; a draft lasts 7 days at most
  (`origin/services/chat_drafts.py`). An app connected with an API key is ended by revoking
  that key.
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
  `CustomUser.terms_version` (a server constant, `TERMS_VERSION = "2027-01-interim-v1"` at `ec672e44`
  (it was `2026-11-draft` when this was first written)), written in the same insert as the account.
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

The list is `src/lp/privacyProcessors.ts` in genos-frontend (its header names its source,
`operations/THIRD_PARTY_REVIEW.md`). The chat models a member can choose are in genos-api
`apis/llm_models.yaml`. Production settings (which vendors are switched on, where Gemini runs) were
not read, and no vendor contract was read.

---

## 4. Questions for counsel

Each is something this draft states as fact or leaves blank because it could not be
settled from the code.

1. **Retention of the security log.** The code default is 365 days with a 90-day floor
   (section 3.5), and the live page says "up to 365 days (the IP address and browser after 90
   days)". Is that acceptable for rows that hold an IP address and a user agent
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
13. **The Japanese text.** The live page is Japanese-operative and its connected-apps section is
    published (`CONNECTED_APPS_JA`), drafted by an AI assistant. Does it say what the English
    says, and is it good legal Japanese?
14. **Genos as an assistant (section 2.2).** The live page now describes the record of what AI
    apps opened or changed, the per-day counts (on by default) and the importance settings, and
    their periods (180 and 365 days). It does not describe the briefing's stored times or
    scheduled reports (set up for Core and up, new schedules push by default since 2026-11-13, AI
    sentences with their cost shown, reports kept 30 days). Is that needed? Which lawful basis or
    purpose statement covers on-by-default activity records, and is an off switch that deletes
    everything enough?
15. **Notices of what an app did hold titles.** Answered by the owner on 2026-11-14 (90 days,
    deleted with the account, exported) and published. What remains for counsel is the wording on
    the live page.
16. **Vendor list** (section 2.3). The live page lists every company. Is it complete and worded as
    counsel wants, and is the sentence in the terms (articles 8-3, 9-2) that these companies do not
    train on the data safe, given that no vendor contract was read? (Also the terms draft, 9-2.)
17. **The private record of what an app called** is on the live page (section 2.1 above). Is the
    published wording acceptable? Is a record of ids, with no text, personal data that needs its own
    purpose statement? Is the owner's view of counts per member per app enough to state? No native
    legal reader has checked the Japanese.

## 5. What was not verified, and assumptions in this draft

- **2027-01-02, not checked:** any production setting or job run (the call log switch, the
  retention periods, which tools are hidden, plan overrides); no request was made to a running
  server or a browser for this refresh; the Japanese on the live page was not compared with the
  English sentence by sentence; sections 3.2, 3.3, 3.4, 3.6, 3.8 and 3.9 were not re-read line by
  line against today's code (their dates stand).

- **Production state.** Whether the OAuth server is switched on in production **now**
  (the docs record that it was on on 2026-11-07, when a real claude.ai connected,
  MIP-1080; the current setting was not read); the value of the security log retention setting; which plans are set per tier in
  production. The draft states the **code defaults** and the consent page text.
- **Real clients.** A real claude.ai connection to production was made on 2026-11-07
  (MIP-1080, `MCP_OAUTH_CLIENTS.md`); nothing was run against a real ChatGPT (a probe
  only, the real check is MIP-1116) or a separate Claude Desktop or mobile client. What
  those clients store or send beyond what the probe recorded is not known here.
- **The tool counts** (section 3.1) were counted from `CATALOG` at genos-api `ec672e44`
  (2027-01-02), not from a running server. An operator can hide tools with
  `AGENT_DISABLED_TOOLS`; the production value was not read.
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
