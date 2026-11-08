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
`MIP-1109-chatgpt-review-package` (the file is not on `main` at the time of writing,
so it is cited by name only). What could **not** be checked is in section 5.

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
> What you allowed is checked again on every request. If you narrow it or disconnect
> the app, the change applies to the app's next request.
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
> include them. For each item it keeps the kind of item (a task, note, milestone or
> project), its identifier, whether the app opened or changed it, when, and the app's name.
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
> **How long access lasts.** An app is given an access credential that lasts one hour
> and a renewal credential that lasts 60 days. Each renewal replaces both, and using
> an old renewal credential a second time ends the connection's credentials. Both are
> stored only in hashed form.
>
> **Disconnecting.** You can disconnect an app at any time in Genos under
> Settings → Developer → Connected apps (**Revoke**). Disconnecting deletes the app's
> credentials and the app can no longer use Genos from its next request. You can also
> narrow what an app may do there (**Change**). Disconnecting does not delete what
> the app already received. If you delete your Genos account, your connected apps and
> their credentials are removed.
>
> **Plans.** Connecting an AI app is available on the Core plan and above.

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
`CHATGPT_PLUGIN_REVIEW.md` counts the published tools as 88 (genos-api after MIP-1170):
48 reads, 29 writes without the delete opt-in, 11 behind it. The 11 are
`delete_comment`, `delete_todo_item`, `delete_calendar_event`, `delete_milestone`,
`delete_sprint`, `delete_note`, `delete_note_folder`, `delete_my_schedule`,
`manage_project_members`, `approve_join_request`, `manage_note_sharing`. That is why
the checkbox says "deleting **and changing who has access**".

### 3.2 What read reaches

A connected app acts as the member and gets no more than they have (`MCP_OAUTH.md`
section 7: "it inherits their access and no more"; consent page: "Only what you can
see in these teams."). `MCP_SERVER.md` lists the read tools: search across tasks, notes,
chat and to-dos; `list_my_chats` and `get_chat_thread`, and it states that a read key
"can read its owner's chats, direct messages included"; calendar events; and the
member's own schedules (`list_my_schedules`, MCP only). A connected app uses the same
tools by the same rules as an API key does.

### 3.3 Teams

One connection per member per app, covering the teams picked at consent, with a
default team (Ken's decision of 2026-11-06, `MCP_OAUTH.md` section 4). A call works in
one team (the default, or one it names), only inside the granted list, and only while
the member is still in it, checked on each call. A team the member leaves is dropped
from the connection for good (about once an hour, when the connection is used; logged
as `mcp.updated` with reason `left_team`); rejoining does not restore it.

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
| `mcp.updated` | the member changes the connection, or a left team is dropped | scope, whether deleting is allowed, number of teams (or reason `left_team` and number of teams) |
| `mcp.used` | an app makes a call, at most once per connection, address and hour | request path and method |
| `mcp.rejected` | a credential Genos recognises is refused, at most once per connection, reason and hour | reason (`expired`, `scope`, `audience`, `connection_revoked`, `account_inactive`), path, method |
| `mcp.disconnected` | the member disconnects the app | none |
| `mcp.destructive` | an app (or an API key) calls a tool that deletes something or changes who has access, or does so by setting a task's status to Deleted; one row per call, except that a refusal repeated within the hour is one row | the **name of the tool**, the outcome (`done`, `failed` or `refused`), whether it was an app or a key, and the **identifiers** the call named (ids, plus the values of `action`, `status`, `note_type` and `role`) |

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
stored for destructive calls only** (`mcp.destructive`): the eleven tools that need the
delete opt-in, and `update_task` with status Deleted. Those rows also hold the identifiers
the call named (ids, and the value of `action`, `status`, `note_type` and `role` when it is
one of the values the tool lists), so that after a delete there is still a record of which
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
agent (question 6).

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

**Writes made through an app** appear in the workspace like any other change. A task's
history records them as made through an OAuth credential, with the app's name
(`MCP_OAUTH.md` section 6, last bullet).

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

- **Member:** Settings → Developer → Connected apps → **Revoke**, then confirm
  ("Revoke {name}? It stops working immediately."). The screen's own text: "Revoke one
  and it stops working on its next request." Server side, `revoke_connection` marks the
  connection revoked, **deletes** the member's refresh tokens, access tokens and
  pending codes for that app, and writes `mcp.disconnected`, in one transaction. The
  authenticator also refuses the credential at once because the connection is no
  longer live. The same screen lets the member narrow an app (**Change**: untick
  "Make changes" or "Allow deleting and changing who has access", remove a team, pick
  the default team). Adding a team is a new decision and goes through the app's connect
  flow again.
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
was not checked against production. Note this differs from the shorthand "Free-plan
members cannot connect": Core cannot either.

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
   connected apps for their team? Today there is none (a member can connect any team
   they belong to, if their plan allows).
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
   including the IP address and user agent. Is that disclosure to the owner acceptable,
   and should it be stated to the member at consent? A person-only log (no team id) is
   technically possible but is not what the code does.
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

## 5. What was not verified, and assumptions in this draft

- **Production state.** Whether the OAuth server is switched on in production (the
  docs describe it as built and dark, with the live client checks pending, MIP-1080);
  the value of the security log retention setting; which plans are set per tier in
  production. The draft states the **code defaults** and the consent page text.
- **Real clients.** Nothing was run against a real claude.ai, Claude Desktop or ChatGPT
  (`MCP_OAUTH_CLIENTS.md`). What those clients store or send is not known here.
- **The 88-tool count and the list of 11 delete-gated tools** were counted from the
  catalog on the genos-api MIP-1170 branch (the worklog tools removed), not from `main`
  once that merged, and not run against a live server.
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
