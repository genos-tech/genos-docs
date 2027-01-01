# Data map

One row per model field or group of fields that holds personal data (PII) or
user content: how it is protected, where it is copied, how long it is kept,
who can read it, and why we hold it. Written for MIP-2256 on 2026-11-24 from
the code on `origin/main`. It replaces the review note
"Personal-data minimization review (2026-11-21)" as the maintained inventory.

Names only, never values: no secret or personal data appears in this file.

## How this file stays current

- **Every column of every model is classified** in
  `genos-api/origin/data_map/model_field_classes.yaml` as `pii`, `content` or
  `none`. The test `origin.tests.test_data_map` (part of the normal CI test
  run) fails when a model field has no entry, when an entry has no field, or
  when a value is not one of the three. A new column therefore cannot merge
  without someone deciding what it holds.
- **A field classified `pii` or `content` needs a row here.** Add it in the
  same PR (genos-docs PR next to the genos-api PR). The test cannot check this
  file, so the PR author and reviewer do.
- Classes: `pii` = identifies or is about a person (email, IP, location, text
  they wrote about themselves). `content` = what users write or upload for the
  product. `none` = ids, flags, counters, timestamps, enums, relations, config.
  Credentials (tokens, hashes, keys) are class `none` in the YAML because they
  are not personal data in themselves; they are listed in the Credentials row
  below and in [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).
- Retention is what the code does today. Where a purge command exists but is
  not scheduled, the row says so (MIP-2251 schedules them).

## Inventory

| Category | Fields (model) | Class | Encrypted at rest in the app | Copies (index, cache, browser, vendors, backups) | Retention today | Who can read | Purpose / legal basis |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Identity | `CustomUser.email` (+ `email_hash` blind index), `username`, `role` (job title), `custom_status` | pii | email: Fernet; the rest plaintext | Stripe (email, name); Resend; the AI model via `get_current_user`; OpenSearch `author_name`; browser IndexedDB roster | Anonymised at account deletion | Self; team roster; the agent and MCP; Stripe | Contract (account and sign-in) |
| Profile | `CustomUser.current_location`, `about_me`, `timezone`, `location_shared`, `language`, `last_seen`, `ui_settings` | pii | location and about_me: Fernet | Team roster API; browser IndexedDB | Nulled at account deletion | Team members (location can be opted out) | Contract (profile the user chose to share) |
| Removed field | `CustomUser.phone_number` | gone | n/a | Only backups taken before the values were deleted | Not collected since MIP-2464. Stored values deleted by genos-api migration 0297 (approved by Ken 2026-11-27); the empty column is dropped by migration 0309 (MIP-2471) | n/a | n/a |
| Removed field | `CustomUser.base_country` | gone | n/a | n/a | Removed from the model and blanked in genos-api migration 0287 (MIP-2256): nothing read or edited it, it was only copied through payloads; the empty column is dropped by migration 0310 (MIP-2630) | n/a | n/a |
| Avatar and images | `CustomUser.profile_image_*`, `Channel` / `ProjectMaster` / `TeamMaster` images, uploaded files | pii (user avatar), content (others) | No (media volume) | Media volume; weekly Railway volume backup | Avatar deleted at account deletion | Avatars are public; other files per-file ACL | Contract |
| Credentials | OAuth tokens, push keys, webhook secrets, password / reset / verify hashes, API keys (SHA-256), DOT tokens (hashed), the renewal tokens of signed-in phone apps (`AppSession`, SHA-256; MIP-3484), and for push to a signed-in iPhone its Apple notification token and the key its previews are sealed with (`AppPushDevice`, the key with Fernet; deleted with its session; MIP-3487; Apple gets the token and the sealed preview) | none (secret) | Fernet or hashed | The provider | Deleted on disconnect or deletion; revoked at the provider. A phone session is deleted at sign-out, when it ends, or by `prune_housekeeping` (set `app_sessions`) after 30 days without use, 180 days after the sign-in at the latest. The person sees their phones in Settings > Security (when each signed in and was last used, no device name) and can sign them out (MIP-3538) | Server only | Contract, security |
| Browser sign-in for the apps, new person | `AppSignInGrant.new_account` (address, name, the provider's id and tokens of a person who has no account yet, and when they agreed to the terms) | pii | Fernet | None | Emptied when the person presses Continue and the account is made; deleted at Cancel. A request nobody answers expires after 5 minutes; its row goes with the next app sign-in or by `prune_housekeeping` (set `app_signin_grants`). Off while `APP_BROWSER_SIGNIN_ENABLED` is off (MIP-3495) | Server; the page `/oauth/app` shows the name and address to that same browser | Steps before a contract (signing up) |
| Passkeys | `UserPasskey.label` (the name shown in Settings; defaults to device and browser, renamable); the credential id and public key are not secret and not personal | pii (label) | No | None | Deleted with the passkey, at account deletion, or by the operator reset | Self (never the credential id or key) | Contract (sign-in) |
| Known browsers | `KnownBrowser`: the SHA-256 of a random value in the `known_browser` cookie, and when it was first and last seen, so that a sign-in from a new browser is mailed to the person (MIP-3834). Nothing about the browser or its place | none | Hashed | None | 400 days after the last sign-in there (`prune_housekeeping`, set `known_browsers`); at account deletion | Server only | Legitimate interest (security) |
| Network | `SecurityEvent.ip`, `user_agent`, `actor_label`, `target_label`; `PushSubscription.user_agent` | pii | No | None (not in logs) | 365 days; blanked at account deletion. A push subscription goes with the sign-in it was made in | The team owner sees members' IP and user agent; self | Legitimate interest (security) |
| Invites | `TeamInvite.invited_email` (+ hash) | pii | Fernet + blind index | Resend | Housekeeping prune (purge jobs run since 2026-11-28, MIP-2251) | Team admins | Contract |
| Team contact and billing | `TeamMaster.team_email`, `CustomUser.stripe_customer_id`, `TeamMaster.stripe_customer_id` | pii | team_email: Fernet; ids plaintext | Stripe | Kept after deletion for bookkeeping (MIP-874) | Operator | Legal obligation (accounts), contract |
| Chat | `Message.body`, `body_text`, attachments, reactions, reminders | content | **No** (accepted, R-16); Railway disk encryption | OpenSearch (text, snippet, author, embedding); the embedding provider; Redis embedding cache (600 s); browser IndexedDB (wiped at sign-out); email excerpts; tenant webhooks | Deleted text is blanked; the index is swept every 10 min | Channel members, the agent, MCP, API keys | Contract (the product) |
| Chat drafts | `ChatDraft.body`, `body_text` (a message waiting for its owner to send or discard) | content | No | None: not indexed, not read by the agent or MCP, not in the account export | Erased at discard, after 7 days, when the owner leaves the chat or team, when the chat or project is archived, when the app is disconnected or its key ends, and at account deletion; the reminder tick (every 5 minutes) removes what no other step did. Off while `CHAT_DRAFTS_ENABLED` is off (MIP-3525) | The owner only | Contract |
| Reports of content or a person | `ContentReportText.note` (the reporter's words), `item_copy` (the reported message, comment, note, profile or assistant answer as it was) | content | Fernet | None: not indexed, not read by the agent or MCP, not in logs or the security log. The account export has the person's own note, never the copy, and does not say that others reported them | 90 days after the answer; the rest of the report (`ContentReport`: who, about whom, which item, reason, answer) 365 days after it; both by `prune_housekeeping` (sets `content_report_texts`, `content_reports`). An open report is not removed by age. Account deletion takes out the reporter's link and note, and the profile copy in a report about the person. Off while `REPORT_AND_BLOCK_ENABLED` is off (MIP-3627) | The team's owner and editors, or Genos support (staff); never the reported person | Legitimate interest (safety); to be confirmed by counsel |
| Reports of a skill | `SkillReport.text` (the reporter's note, up to 1,000 characters); with it, class none: the skill and its version, the reporter, the reason, the status, who decided and when | content | No | None: not indexed, not read by the agent or MCP. The operator's mail names the skill and the reason, never the reporter or the note. The account export has the person's own reports, with their note | The note is cleared 90 days after the report is decided and the report is deleted 365 days after it, both by `prune_housekeeping` (sets `skill_report_notes`, `skill_reports`). A report that waits for a decision is not removed by age. Account deletion takes out the reporter's link and note (MIP-3733). Deleted with the skill | Genos operators (`skills_moderate`); never the skill's author | Legitimate interest (safety); to be confirmed by counsel |
| Blocks | `UserBlock` (who blocked whom, and when) | none (ids and a timestamp; who blocked whom is still about two people) | No | None: not indexed, not read by the agent or MCP, not in logs. The account export lists the people the person blocked and does not say that others blocked them | Until the person undoes it, or until one of the two accounts is deleted. Off while `REPORT_AND_BLOCK_ENABLED` is off (MIP-3627) | The person who blocked; never the blocked person | Contract (the feature) |
| Allowed words of a team | `TeamAllowedWord.word` | content | No | The account export of the person who added it | Until removed, or the team is removed for good. Off while `REPORT_AND_BLOCK_ENABLED` is off (MIP-3627) | The team's owner and editors | Contract |
| Huddle records (MIP-3530) | `HuddleParticipant` (who, which huddle, when they joined and left, the connection id), `Huddle` (chat, team, who started it, LiveKit room id, when it ran), `HuddleStarterUsage` (who started, month, seconds of everybody in their huddles; MIP-4074), `HuddleUsage` (team, month, seconds: no person) | none (ids and timestamps; who was in which call is still about a person) | No | LiveKit relays voice, camera, screen, reactions and raised hands while a huddle runs and receives the IP address and random ids; Genos stores none of the sound or picture. Short-lived Redis counters; backups. Not indexed, not read by the agent or MCP. On for every team since 2026-12-26 | 90 days after the huddle ended (approved 2026-12-24, MIP-3534; policy `huddles`), with `RETENTION_HUDDLES_DAYS=90` set on `retention-purge` since 2026-12-26. A person's rows go at account deletion; a chat's or team's go when it is removed for good; a row for someone who never got in goes when the call ends. The team's monthly seconds stay; a starter's go at account deletion, and otherwise with the first huddle time of a later month | The chat's members see who is in a running huddle; the person's own account export lists their huddles. No screen shows past huddles | Contract (the feature) |
| Tasks | `TaskMaster.content`, `title`, `TaskComments.comment_body`, `TaskAttachments`, `TaskActivity.old_value` / `new_value` (full previous bodies) | content | No | OpenSearch; embedder; IndexedDB; `yjs_documents` | Deleted tasks: `purge_deleted_tasks` (`FILE_PURGE.md`; open item, tracked in Genos, MIP-2281); history forever | Project members, the agent, MCP | Contract |
| Automation rules | `AutomationRule.name`, `trigger_value`, `conditions`, `add_tag` | content | No | The rule's name is also copied into task history (`TaskActivity.metadata`) and into the old project chat's line (OpenSearch, embedder, IndexedDB, tenant webhooks); not in the team export | Until the rule or its project is deleted; the copies stay with the history and the chat | Project owner and editors (rules); the task's readers and the old chat's members (the name) | Contract (the feature) |
| Quick status action titles | `ProjectStatusAction.title` | content | No | Not copied: not in history, chat, search or the team export | Until the action, one of its two statuses or the project is deleted | Every project member (read); owner and editors (write) | Contract (the feature) |
| Automation runs | `AutomationRun.payload` (the status, tags or assignee that set a rule off) | content | No | None | 90 days after the run finished, by `prune_housekeeping` (set `automation_runs`; purge jobs run since 2026-11-28, MIP-2251); with its task at the latest | Server only (the run log API shows state and reason, not the payload) | Contract |
| Notes | Note bodies (chat, personal, task notes), `NoteVersionMaster.body` (no cap), `NoteHtmlRevision.html` (cap 20), Yjs docs | content | No | OpenSearch; embedder; IndexedDB; Postgres backups | Versions forever | Note ACL | Contract |
| AI history | `AgentRun.query`, `final_answer_text`; `AgentStep.arguments_json`, `summary`, `result_json`; `AgentSession.rolling_summary_text`; `ThreadSummary` / `NoteSummary` text | content | No | OpenSearch conversation lane (per user) and shared-answer lane (team); embedder; judge sampler; localStorage Spotlight session (survives sign-out) | Deleted with the account; otherwise under the 180-day policy (purge jobs run since 2026-11-28); open items tracked in Genos | Self; team via shared answers | Contract (the AI feature) |
| Agent memory | `MemberEvent` (180 d), `MemberItemDay` (365 d): references and counts, no text | none | No | None | Pruned only when that member next writes | Self; MCP `get_my_memory` | Contract |
| Outbound | `EmailNotificationEvent` title, body, actor; `WebhookDelivery.payload` | content, pii (actor) | No | Resend log; tenant URLs | Email 90 d (purge jobs run since 2026-11-28); webhooks: open item, tracked in Genos | Operator | Contract |
| Service notices (MIP-4062) | `ServiceNoticeDelivery`: the notice's name, the account id, a keyed hash of the address the notice was mailed to (the same HMAC as `CustomUser.email_hash`; not the address), when | pii | Hashed | Resend log (the mail itself) | Kept, also after account deletion: it is the record that the notice was given, and what stops a second mail. No purge job | Operator | Legal obligation / contract (Terms Article 14: notice of a change) |
| Analytics | PostHog `identify(userId, {role, teamId})` after consent; page paths; six events with no content (task, note, message created or sent, Genos asked, agent question answered, AI app connected), only from people who accepted the text that names them, not demo accounts or guests | n/a | n/a | PostHog (IP discarded) | PostHog's own; deleted by hand per the runbook | Operator | Consent |
| Backups | Everything in Postgres and the uploads volume | all | Railway's disk encryption | Railway only | Up to 27 days | Railway account members | Security (availability) |

**Not stored at all:** the contact form, calendar events (except inside agent
tool output) and card numbers (Stripe holds them).

## Decisions recorded here

- `phone_number` is removed (Ken, 2026-11-27, MIP-2464): holding it is a
  risk and nobody needs to set it. It is no longer asked for, accepted, shown,
  returned or exported. The values stored earlier were deleted (genos-api
  migration 0297); the empty column is dropped by migration 0309 (MIP-2471).
- `base_country` is removed: no screen showed or edited it and no logic read
  it. The API, the exports and the roster no longer carry it, and the column
  is blanked and removed from the model (genos-api migration 0287). The empty
  column stayed for one release, because the previous release still selected it
  during a deploy; migration 0310 drops it (MIP-2630).

## Open items

Open items are tracked in Genos under the security milestone MIP-2200
(MIP-2245, MIP-2252, MIP-2253, MIP-2255, MIP-2281).
