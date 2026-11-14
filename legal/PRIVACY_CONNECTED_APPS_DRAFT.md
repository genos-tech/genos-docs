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
> people see only the mark.
>
> **What your team's managers see.** The owner and the editors of a team can see which
> connected apps can work in that team: who connected each one (name and email address),
> the app's name, what it may do and when it was last used. The owner, and an editor for
> some members, can end an app's access to their team; your other teams are not affected. The team's owner can also read the
> security log entries described below for that team, including the internet address and
> browser string. [Ken, 2026-11-07: the owner reading the log is intended. The managers'
> list was added on 2026-11-10 (MIP-1371). Counsel to confirm the wording, questions 3 and 6.]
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
> 180 days, deleted when you delete your account, and included if you export your data.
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
> off unless you turn it on. [Added 2026-11-14, MIP-1432. Retention: the code has no job that
> deletes these notices, and deleting the account does not delete them. Ken to decide,
> question 15.]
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
> their credentials are removed.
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
the Settings → Developer page as `TeamConnectedAppsSection`): the member's name and
**email**, the app, the scope, whether deleting is allowed, whether this is the default team,
how many other teams, last used and created. They can end the app's access to **their**
team only (`drop_team`): the owner for anyone, an editor for a viewer or guest and for
themselves. The member's other teams keep working; a connection left with no team ends.
Logged as `mcp.updated` with reason `removed_by_team`, with the manager as the actor (the
request's user; read, not run). Nobody can forbid connected apps for a team in advance.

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

**The credentials.** Authorization codes (60 seconds, single use) are stored in the
library's `Grant` table **in plaintext** (`MCP_OAUTH.md` section 6). Access and refresh
tokens are stored hashed. A credential names only which person and which app; what it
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
target, source, IP). How long the host keeps those lines was not checked.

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
**Retention:** no job deletes them, and `account_deletion.py` does not delete `Activity`
rows (the account is soft-deleted, so no cascade runs); they are not in the data export
(`account_export.py`). Question 15.

**Retention.** The security log is deleted by a scheduled job once a row is older than
a number of days that defaults to **365** and can never be set below **90**
(`origin/services/security_events.py`, `apis/settings.py`, `railway-security-event-prune.toml`).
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
- **A password reset does not end connections** (`MCP_OAUTH.md` section 6, same as API
  keys). Worth knowing before telling members that resetting a password is enough
  after a suspected compromise.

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
  `what_is_left`, `milestone_updates`): Core and up (`schedules_enabled` false only for Free).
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
   can see every connected app that works in the team, with the member's name and email,
   and end its access to the team, after the fact; nobody can forbid connecting in
   advance (a member can connect any team they belong to, if their plan allows). Is
   showing a member's email and app to the team's editors, not only its owner, acceptable,
   and does the member need to be told at consent?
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
   may be anywhere. Production runs on Railway only (live page) and its region was not
   verified. Does a member who connects a US-hosted app, from the EEA or the UK, create
   a transfer by Genos, by the member, or by the app, and does the policy need a transfer
   statement? Does anything change for members in the EEA or the UK given that the live
   page asserts no compliance regime?
9. **Credentials and plaintext codes.** Authorization codes sit in plaintext for up to
   60 seconds (section 3.5). Does anything in the policy need to say how credentials
   are stored, or is "stored only in hashed form" a statement better left out, since it
   is true of access and refresh tokens but not of codes? The draft text in section 2
   says "Both are stored only in hashed form" about the two long-lived credentials only.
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
15. **Notices of what an app did hold titles and are never deleted.** These rows
    (section 3.5) hold up to five item titles per notice, have no deletion job, are not
    deleted when the account is deleted, and are not in the data export. Is that
    acceptable under the deletion and access promises on the live page ("Settings →
    Account → Delete account", "Export your data")? Ken must decide a retention period
    and whether account deletion and export should cover them (a code change).

## 5. What was not verified, and assumptions in this draft

- **Production state.** Whether the OAuth server is switched on in production (the
  docs describe it as built and dark, with the live client checks pending, MIP-1080);
  the value of the security log retention setting; which plans are set per tier in
  production. The draft states the **code defaults** and the consent page text.
- **Real clients.** Nothing was run against a real claude.ai, Claude Desktop or ChatGPT
  (`MCP_OAUTH_CLIENTS.md`). What those clients store or send is not known here.
- **The 97-tool count and the list of 12 delete-gated tools** were counted statically
  from `CATALOG` at genos-api `c0cba1e6` (2026-11-14), not from a running server. An
  operator can hide tools with `AGENT_DISABLED_TOOLS`; the production value was not read.
- **2026-11-14 refresh, not run:** the "via MCP" chip, the team managers' list, the
  notices of what an app did and the assistant features were read in the code and the
  merged PRs, not exercised in a browser or against a live API. Whether report AI
  sentences run in production (`REPORT_AI_SENTENCES`) and whether reports use credits
  were not established.
- **"Delete off by default"** rests on the consent page code and the review package, not
  on a run of the page.
- **Host log retention** (Railway), backups of the database (and how long a deleted row
  survives in them), and any copy of workspace content held by an AI app or provider:
  not checked.
- **The statement that the member can see the log entries** relies on the API
  (`/api/v2/user/security-events/`); whether the web app has a screen that lists these
  five actions for the member was not checked. The in-app Security log screen is the
  team owner's.
- **Examples** in the proposed text ("tasks, notes, chat messages (including direct
  messages) and to-dos", "sharing a note or adding someone to a
  project") are taken from the tool names and descriptions in `MCP_SERVER.md` and the
  list in section 3.1, not from an exhaustive review of every tool.
