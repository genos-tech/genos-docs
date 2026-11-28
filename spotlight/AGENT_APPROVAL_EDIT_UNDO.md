# Edit before approving, and undo

**Status:** written 2026-11-04 for MIP-889. genos-api #570 (edit before approving), #571
(undo: what a write keeps) and #572 (undo: the endpoint) are merged, and so are
genos-frontend #652 (the editors) and #653 (the Undo control and the "Can't be undone"
chip). Checked against genos-api `main` at `a89531c1` and genos-frontend `main` at
`c7103e42`, by reading the code and its tests. Nobody has driven the two features by hand
in a browser for this doc.

**Updated 2026-11-14 (MIP-889 closes):** two things this doc first listed as not built are
built and on. A **reason on reject** (§2.5): `/decide/` takes an optional `reason`, the step
stores it, and the model is told it behind `AGENT_REJECT_REASON`; the approval card sends one
since genos-frontend #964. **Telling the model about an undo** (§3.6), behind
`AGENT_TELL_MODEL_UNDO`. Both were built in genos-api #757 behind default-off flags and turned
on by default in #772 (MIP-1089, the grouped eval of 2026-11-14); the env value `false` on
either is the rollback. **Telling the model what an edit applied** was built too and then
dropped, by Ken's decision on 2026-11-13: the write tool's own result already carries the
values that ran.
§2.5 and §3.6 were checked against genos-api `main` at `75bb4f28` by reading the code and
its tests.

**Not built, and this doc does not imply otherwise:** **undo for 30 of the 37 write tools**,
among them bulk updates, plans, to-dos, the calendar and every delete (§3.3 says, tool by
tool, why).

**Read with:** [`SPOTLIGHT_ARCHITECTURE.md`](./SPOTLIGHT_ARCHITECTURE.md) §6 (the pause and
resume protocol this extends), [`SPOTLIGHT_AGENT_CHANGE_SAFETY.md`](./SPOTLIGHT_AGENT_CHANGE_SAFETY.md)
§4.2 (the new-tool checklist, which now has two items from this doc),
[`GENOS_CAPABILITY_ROADMAP.md`](./GENOS_CAPABILITY_ROADMAP.md) §6.5 (the product case), and
[`../mvp_roadmap/09_agent_phase7_implementation.md`](../mvp_roadmap/09_agent_phase7_implementation.md)
(the original approve and reject protocol).

## 1. The short version

- **Approve used to be yes or no.** A near-miss proposal (a wrong title, a date a week off)
  had to be rejected and asked for again. Now the card has an **Edit** button on nine of the
  37 approval-gated tools. The person changes plain values (text, a choice, a date, a
  reminder, tag names), and Approve sends only what changed. The server checks the edit
  **before** the approval is spent, so a typo is a 422 on a card that still works.
- **Approving used to be one-way.** Now an approved write keeps a **pre-image**, and the
  answer carries an **Undo** control for seven days. One click puts back what that write
  changed, through the same services the app's own pages use. No model, no second approval.
  It works for **five tools fully and two partly** (§3.3). The other 30 say so on the card
  **before** the person approves ("Can't be undone", with a reason).
- **Undo is state-based.** It is offered for a window, and then only while nothing has
  changed since. A field someone else changed is left alone and reported.
- **What the model is told.** An edit does not rewrite the model's own call; the write
  tool's result carries the values that ran, and nothing more is added (a separate edit
  note was dropped on 2026-11-13). An **undo is reported** to the model on its next look at
  that run or conversation (§3.6, `AGENT_TELL_MODEL_UNDO`). A **reject can carry the
  person's reason**, which the model gets with the rejection and may answer with one
  corrected proposal (§2.5, `AGENT_REJECT_REASON`). Both flags are on by default since
  2026-11-14.
- **Both are app-only.** MCP has no approval card and keeps no pre-image: `capture_undo`
  is set on the approve path alone.

```
/ask/  the model proposes a write
          │   AgentStep.arguments_json = the model's own call (never changed after this)
          ▼
   tool_call_pending_approval
     { arguments, editable: [paths], undoable, undo_reason?, approval_token, run_id }
          │
   card:  [Approve]  [Edit]  [Reject]  [Reject with a reason]   "Can't be undone" chip if undoable=false
          │
   POST /decide/  { run_id, approval_token, decision: "approve", edited_args?: {path: value} }
              or  { run_id, approval_token, decision: "reject", reason?: "their words" }  (§2.5)
          │
          ├─ the edit is checked against the paused step  ──►  422 { error, field_errors }
          │                                                    (token NOT spent, card still works)
          ├─ the one-shot token is consumed (one atomic UPDATE); the patch is stored on
          │  AgentStep.edited_arguments_json in the same transaction
          ▼
   resume_agent:  arguments_json + patch  ──►  tool.run(ctx with capture_undo=True)
          │
          ├─ the tool returns its pre-image under `__undo__`; the controller pops it and
          │  stores it on AgentStep.undo_json (never in result_json)
          ▼
   tool_call_result  { summary, edited?: true, edited_arguments?: {...}, undo?: {step_id, available_until} }
          │
   the person clicks Undo
          ▼
   POST /agent/runs/<run_id>/steps/<step_id>/undo/     no body; the click is the authorization
```

## 2. Edit before approving

### 2.1 The contract

**Request.** `POST /api/v2/agent/decide/` takes an optional `edited_args` on an approve: a
flat `{path: new value}` patch with **only the fields that changed**. A path is a top-level
argument (`title`) or, for the bulk tool, one field of one row (`updates[3].priority`: one
row index, at most four digits, no leading zero). Absent, `null` and `{}` all mean "approve
as proposed". The tool is the **paused step's**, never a name the request sends.

The client never holds the raw arguments (the card shows `_friendly_arguments`, with ids
turned into labels), which is why an edit is a **patch merged on the server** onto the stored
arguments and not "send the new arguments".

**Answers** (`AgentDecideView`, `origin/search_engine/agent_views.py`):

| Status | When |
| --- | --- |
| 400 | `run_id` or `approval_token` missing, or any of `run_id` / `approval_token` / `decision` / `reason` not text; `decision` not `approve` / `reject`; `edited_args` on a **reject**; `edited_args` not an object; a `reason` on an **approve**; a `reason` over 500 characters after trimming (§2.5). None of these spends anything. |
| 403 | The caller did not start the run; the token does not match |
| 404 | No such run, or a `run_id` that is not a UUID (the same answer; it was a 500 until MIP-986). Also "Team not found." when the caller is no longer in the run's team (MIP-2613) |
| 409 | The run is not awaiting approval; there is no pending step to edit; or another request spent the token first |
| 410 | `code: approval_expired`: the card is more than 7 days old, counted from the pause (MIP-2613). Approve and reject alike; nothing is spent and the run stays awaiting approval |
| **422** | `{error, field_errors}`: some edits cannot be applied. `field_errors` maps each offending path to a sentence for a person. **The token is not consumed and the run stays awaiting approval**: fix and approve again |
| 503 | The pending step could not be checked, or the consume failed. Nothing ran; the same click can be retried |
| 200 | The NDJSON stream of the resumed run |

**Events.** These are new fields on existing event types, not new event types.

| Event | New field | Meaning |
| --- | --- | --- |
| `tool_call_pending_approval` | `editable` | The paths of this call the card may render as editable, and the **only** paths `/decide/` accepts. `[]` when none. At those paths `arguments` holds the value as the tool will receive it (§2.3, "Typed text is not a copy of a fence") |
| `tool_call_start` (on resume) | | After an edit, `arguments` is the **effective** arguments, so the strip shows what is running |
| `tool_call_result` | `edited: true`, `edited_arguments` | Only when the approve carried at least one real edit. `edited_arguments` is `{path: value}` as typed. It is on the event only: never in `result_json` |

### 2.2 What is editable

`EDITABLE_FIELDS` in `origin/search_engine/agent/approval_edits.py` is the allow-list. It
is **one map with every approval-gated tool as a key**; a tool with nothing editable is an
explicit `{}`. Nothing outside it is editable. Version 1 is plain values only: **no target
id** (`task_id`, `note_id`, `project_id`, `assignee_id`, `milestone_id`, `folder_id`),
nothing that needs a picker, no delete, approve, decline, restore, sharing or members tool,
no `create_task_plan` rows, no calendar tool.

| Kind | Fields | Rule the new value must meet |
| --- | --- | --- |
| `text` | titles | Not blank; at most the column length after stripping: **255** (task), **255** (note: the smallest of the three note tables), **512** (to-do) |
| `body` | descriptions, note content, comments, to-do notes, text to add | At most `AGENT_MAX_BODY_BYTES` of UTF-8 (default **262144**, 256 KB). A comment, `body_append` and `body_prepend` may not be blank. A description, a note's content and a to-do's notes may be blank (on an update a blank clears it) |
| `enum` | priority, effort, status | One of the tool's own schema enum. `update_task` also takes `Deleted`; an edit does not offer it |
| `date` | due date, start date, a to-do's day | `YYYY-MM-DD` and a real date. `''` is accepted only where the tool reads `''` as "none": task due and start dates yes, a to-do's `target_date` no |
| `remind_at` | a to-do's reminder | A local date-time in the person's zone, in the future, within a year. `''` is accepted on create (no reminder) and refused on update (there it means "leave the reminder alone") |
| `tags` | `update_task.tags` | A list of text. Whether each tag exists in the task's project is left to the tool |

The nine editable tools and their paths are in the merged table in §3.3. Four of them
(`update_comment`, `update_tasks_bulk`, `create_todo_item`, `update_todo_item`) are
editable but **not undoable**; two (`restore_task_body`, `restore_note_version`) are
undoable but **not editable**.

### 2.3 The rules, and why

- **Checked before the approval is spent.** `approval_edits.prepare` runs between the checks
  on the run and the atomic consume of the token. The alternative, validating inside the
  resumed run, burns the approval and then refuses the write. The tools' own `ToolError`
  texts are written for the model and are never passed on; the rules are restated in words
  for a person.
- **The edit is held to the stricter rule.** An edit must never be accepted here and refused
  by the tool, because that is a spent approval on a write that then fails. Where the tool is
  looser (it reads the date `20261120`, this does not), the edit follows the stricter one.
  `test_agent_approval_edits` runs the same value through `check_edits` and through the
  real tool, field by field.
- **An edit changes a value the model proposed. It never adds a field.** An editable path
  must be present in this call (`editable_paths`). So `content_text` and `body_append`
  cannot end up in one call, and an edit **cannot change whether a call is undoable**,
  which is decided from which fields are present.
- **An edit cannot widen access.** The tool that runs is the same `tool.run`, on the same
  context, with the merged arguments: the same permission checks, the same ACL. No
  reference-typed field is editable, so `resolve_call` is not re-run. A test holds the
  allow-list apart from every reference argument.
- **`arguments_json` is never mutated.** It is replayed to the model as its own
  `function_call`, with its `thought_signature`; changing it would change what the model
  sees. The patch is stored beside it as `AgentStep.edited_arguments_json`, so the audit can
  show proposed against what ran. An edit that only restates the proposal is dropped, and an
  approve with nothing left is stored as null and emits no `edited`.
- **Typed text is not a copy of a fence.** Every tool strips a `<workspace_content>` fence
  the *model* copied from a read result. Applied to text a person typed, that would change
  it. So edited strings are escaped on the way in (`escape_user_arguments`) and the tool
  receives exactly what was typed. The other half: a proposal can carry a fence the model
  copied, so the card shows editable values as the tool would receive them (`for_card`).
  Otherwise someone who fixed one word of a note would save the tags as text.
- **It is checked twice.** `resume_agent` runs `prepare` again after the consume (the
  function is callable on its own, and the clock moves: a reminder can pass between the
  two). If that second check fails, **the approval is already spent**: the step ends in a
  `tool_call_error` ("Your edits could not be applied, so nothing was changed") and nothing
  is written. The same holds for the two things only the database can say, which the tool
  answers when it runs: a tag that does not exist in the task's project, and a task the
  person may not change. The 422 promise is "a typo never burns an approval", not "an
  approval is never burnt".

### 2.3.1 The card of a calendar write (MIP-1059, `AGENT_PARITY_TOOLS`, on by default since 2026-11-15)

A paused `create_`, `update_` or `delete_calendar_event` used to show the model's arguments as they were: an
`event_id` that means nothing to the person approving, no account, and for a change no idea what the event is
now. While the flag is on, the pause adds **data, never a sentence** (the client words it in the member's
language, so no English copy lives on the server: the MIP-929 rule) to the card's `arguments`
(`agent/calendar_card.py`; the stored arguments stay what the model sent):

| Key | Meaning |
| --- | --- |
| `account_label` | The address of the Google account the write goes to (the default one when `account` is not given), or `null` when `account` is not one of the member's accounts (the tool will refuse it) |
| `account_default` | `true` when the call names no account |
| `account_count` | How many Google accounts the member has: show the account line when it is above one |
| `member_time_zone` | The member's IANA zone (the server's `TIME_ZONE` when they have set none). The times the model proposes are naive (no offset), and this is the zone they are read in when `time_zone` is not given: **it is also the `timeZone` the tool sends for such a time** (see below) |
| `current` | Update and delete only: the event as Google has it *now* (`summary`, `start_iso`, `end_iso`, `all_day`, `time_zone`, `location`, `description` (cut at 1,000 characters), `attendees` (addresses, at most 50), `add_meet`), keyed by the argument names a change uses so the card can diff old and new. Left off when Google could not be read |
| `event_found` | `false` when Google says there is no such event on that account and calendar (a delete or an update on the wrong account); then there is no `current` |

**The zone a naive time is sent in** (flag on or off). Google's rule (events.insert / patch, `start.dateTime`): "A time
zone offset is required unless a time zone is explicitly specified in `timeZone`". The tools used to send a naive
"YYYY-MM-DDTHH:MM:SS" with neither when the model gave no `time_zone`, which Google rejects (HTTP 400), so the
card's "read in `member_time_zone`" was a promise the request did not keep. The tool sends
`timeZone` = the model's `time_zone`, else the member's zone, for a timed value with no offset (create, and an
update that moves an event); a value with an offset, an all-day date and a zone the model named are left as they
are. The app has nothing to mirror: its form turns the local time into an instant (`toISOString()`), so its body
always carries a `Z`. This part is not behind the flag (decided 2026-11-15): with the flag off the same request was rejected with
HTTP 400, so it is sent in the member's zone either way; the card keys above are still flag-only. Compare `current.start_iso` (offset)
with the proposed time as instants, the proposed one read in `time_zone` or `member_time_zone`.

`current` is read **once, at the pause** (`_friendly_arguments(card=True)`), not for the start event after an
approval or a rejection, which is built from the same arguments, and it is best effort: a slow answer, an
error or a sign-in Google no longer honours leaves the card as it was (5 seconds at most). It is read as the
member with the account the write would use, **after the ownership check every calendar tool makes**, so an
account id that is not theirs reads nothing. "Can't be undone" is not new: `undoable` and `undo_reason` on the
same event already say so for all three (above). **After an approved write** the `tool_call_result` carries a
`calendar_event` ref (`action` `create` / `update` / `delete`, `account_id`, `calendar_id`, `event_id`, and
`start`, `end`, `all_day` when the write returned the event; `deleted: true` for a delete), because the
calendar is Google's and nothing pushes a change to the browser: the open calendar re-reads that source.

### 2.4 The UI (genos-frontend, `src/features/agentQA/`)

`ApprovalCard.tsx` is one component for Spotlight, the Genos page, thread ask and note ask.
`approval/editableFields.ts` holds the client's table, `approval/useApprovalEdit.ts` the
state, `approval/ApprovalEditFields.tsx` the editors.

- **Edit** appears only when the pending event lists at least one path this client has an
  editor for. A tool with nothing editable renders exactly as before.
- **Edit mode** turns the editable values into inputs, shows "Genos proposed: ..." beside
  anything changed and, where the event carries a `current` snapshot, "Now: ...". The
  button reads "Approve with your changes" and a counter says how many.
- **Approve sends only the fields that changed** (a field is changed when it moved off what
  its editor *started* with, so a reminder the model wrote as `2026-11-06` is not turned
  into an edit by being shown as `2026-11-06T09:00`). Nothing changed is a plain approve
  with no `edited_args` at all. **Reject never carries edits.**
- **Cheap checks** (required, length, a real date) mirror the server's and switch Approve
  off while a changed field fails. The server stays the authority.
- **Enter** in a field does not approve; **Escape** cancels the edit and does not close the
  Spotlight overlay. Keys during an IME composition are left to the IME.
- **A 422** comes back to the card as `fieldErrors` plus the `restoredEdits` the person had
  typed. The card remounts in edit mode on what they typed, with each sentence beside its
  field and a role=alert line. A sentence for a path with no editor on this card is listed
  in that alert.
- **After the write**, the tool strip shows an "Edited" mark with what ran, from
  `edited_arguments`.

### 2.5 A reason on reject

Built in genos-api #757, on by default since #772 (2026-11-14); the card sends one since
genos-frontend #964.

**Request.** `POST /api/v2/agent/decide/` takes an optional `reason` with `decision:
"reject"`: the person's own words. Absent, `null` or `""` is a plain reject. It is text or a
400; with an approve it is a 400; over **500 characters after trimming**
(`approval_reason.MAX_CHARS`) it is a 400, not a silent cut, so the card can say so. On the
way in it is cleaned (`approval_reason.clean`): tabs and newlines become one space, other
control characters and the bidirectional overrides are dropped, it is trimmed and capped.

**Stored** on the step as `AgentStep.decision_reason` (migration `0033`), whatever the flag
says, and never in `result_json` or `error` (those are replayed to the model on every later
leg).

**What the model sees** (`agent/approval_reason.py`, behind `AGENT_REJECT_REASON`, default
**on**; `false` is the rollback):

- on: the rejected call's result is `{"error": "user_rejected", "reason": "<their words>"}`,
  cleaned and capped again on the way out, so a row written by any other path cannot hand
  the model more. The `error` key stays exact (the prompt, the UI and the evals match it).
  System-prompt rule 7 gains one line: a `user_rejected` result that carries a `reason` is
  the person's own explanation, and the model may propose **one** corrected call that
  answers it. A later leg's replay of the rejection carries the same reason.
- off: the result is `{"error": "user_rejected"}` and the prompt is byte-identical to
  before (pinned by golden hashes in `test_agent_reject_reason.py`).

The reason is **not** wrapped as workspace content: it is the person's own text, typed on
their own card.

**The UI** (`ApprovalCard.tsx`, `src/services/agentRejectReason.ts`). Reject stays one click and
sends what it always sent. Beside it, a small plain "Reject with a reason" opens a text
field (Approve and Edit step aside: the person is rejecting); that field's Reject sends
the reason trimmed, or a plain reject when nothing was typed, and Back closes it. Edit mode
and the reason field never show together: in edit mode Reject is the plain one. The field
holds the 500 cap itself (it counts UTF-16 units, the server code points, so the client is
never the looser of the two) and shows a counter near it. Keys follow edit mode: Escape
closes the field and does not close the Spotlight overlay or a modal, Enter is a new line
and never rejects, and keys during an IME composition are left to the IME. The same card
on all four hosts (the Spotlight overlay, the Genos page, the thread and note Ask modals),
through the one `decide` in `useAgentQA`, which also refuses a second decision on the same
approval token. Copy in seven locales (`agentApproval.rejectReason`).

## 3. Undo

### 3.1 The contract

**On the pending approval**, `undoable` (bool) and, when false, `undo_reason`: one of
`irreversible_delete`, `notified_people`, `no_snapshot`, `unsupported_fields`, `not_yet`.
This is a **prediction** from the proposed call (`undo.proposal`), so the card can say
"Can't be undone" *before* the person approves.

**On the result of an approved write**, `undo: {step_id, available_until}`. **This, not
`undoable`, decides whether to show Undo.** It is present only when a pre-image was stored,
and a tool that is `full` or `partial` in the map can still end without one: the replaced
body's history row was not found, the call touched something undo cannot restore, the
pre-image weighs more than 64 KB (`MAX_STORED_BYTES`; dropped and logged), saving it failed,
or the write changed nothing. The write stands in every case.

**On a restored conversation**, each turn carries `undo: [{step_id, step, tool_name,
available_until, undone_at | null}]`, one per approved write that has an undo. It comes from
`_build_turns_payload`, which three endpoints share: the session detail, the thread summary
and the note summary. It does **not** say the undo will still work: the window and the
state are checked when it is tried, so a restored turn shows Undo and the click may be
refused.

**The endpoint.** `POST /api/v2/agent/runs/<run_id>/steps/<step_id>/undo/` (`AgentStepUndoView`).
No body. Only the run's own asker may undo a step of it.

| Status | `code` | When |
| --- | --- | --- |
| 200 | | Undone. Body below |
| 404 | `not_found` | No such run or step, not the caller's, or an id that does not parse. One answer for all of them, so a guessed id confirms nothing |
| 409 | `not_undoable` | The step has no stored undo, or it is a schema version this code does not know, or it names another tool, or its shape cannot be read |
| 409 | `already_undone` | `undone_at` is set |
| 410 | `expired` | Now is past `captured_at` + 7 days (`UNDO_WINDOW`). Measured from the write, not from the proposal |
| 403 | `permission_lost` | The person is no longer in the team, or no longer has the access the write was authorized by |
| 409 | `changed_since` | The thing is not as the write left it. May carry `skipped: [{field, reason}]` (a task) or `detail` (a note) |
| 429 | | The `agent_undo` throttle, `THROTTLE_AGENT_UNDO`, default `30/min`. A DRF body, no `code` |

The checks run in the order above (the step, then a readable pre-image, then once, then
the window, then the team, then the thing itself). A refusal changes nothing: the claim on
the step rolls back with the rest.

A 200 body is `{run_id, step_id, tool_name, undone_at, action, restored, skipped, entity,
summary, ...}`. `action` is `restored` (put back; re-read it) or `deleted` (what the agent
made is gone; close it). `restored` lists what came back (`title`, `status`, `priority`,
`effort_level`, `due_date`, `start_date`, `tags`, `body`). `skipped` lists fields left alone
because they changed since. `entity` is `{kind: "task", task_id, project_id, display_id}`,
`{kind: "comment", ..., comment_id}` or `{kind: "note", note_type: personal|task|chat,
note_id, title}`. Extras: `comment_count` for a comment; `live_editor`
(`sent` / `failed` / `skipped` / `deferred`) for a note edit, saying whether the open editor
was handed the restored text. `summary` is English and is only the fallback for a client
with no sentence for the code.

**History.** The undo is stamped `via: {kind: "app", undo_of: {run_id, step}}` (`step` is the
step *index*), so a task's history, and `get_task_history` over MCP, tell it from the
agent's write and from a plain edit by the same person.

### 3.2 Why it is built this way

- **The pre-image is not in `result_json`.** `result_json` is replayed to the model as the
  tool's own output, and the model-visible function response must be identical with and
  without capture. It is also blanked by retention (`agent_step_results` clears
  `result_json` and nothing else). A pre-image is neither of those things, so it has its own
  column, `AgentStep.undo_json`.
- **A tool captures only on the approve path.** `ToolContext.capture_undo` defaults to
  false and `resume_agent` sets it for the one call. MCP, the evals and every direct caller
  get the result they always got. The consequence: a write made over MCP keeps no
  pre-image and cannot be undone from the app.
- **Text is not copied into `undo_json`.** It holds ids, version numbers, hashes and a few
  short values. The history already keeps the text a write replaces: a task's
  `description_edited` row (`BodyCapture` asks for it to be kept, then finds it and checks it
  holds exactly the replaced body) and a note's version rows. The pre-image points at them.
- **State-based, not time-based.** A window alone says nothing about whether putting a
  value back is safe: someone else may have changed it since. So every guard compares what
  is there *now* with a stamp the write left, and a mismatch is `changed_since`. For the
  same reason availability is never in the payload that restores a conversation.
  `update_task` is field by field: a field somebody changed is skipped and reported, the rest
  is put back, and it is `changed_since` only when nothing could be put back.
- **Newest first.** The stamps are the thing's own fields (a task's fingerprint, a note's
  title-and-body hash), not a mark on its history. A history mark would refuse an undo after
  something later was itself undone. Undoing a created task while a later write built on it
  (a comment, a sub-task, a dependency, a delivery link, an attachment) is refused.
- **No model, no tool, no second approval.** The click is the authorization. `undo_apply.py`
  never calls a tool's `run`, the registry or an LLM. It calls the service the app's own page
  calls (`soft_delete_comment`, `delete_note`, `restore_note_version`, `put_back_task_body`)
  or does a plain model save, so signals, history rows, the sync watermark and caches behave
  as for any edit.
- **Re-checked, not remembered.** The person must still be allowed, by the rule the write was
  authorized by (`can_access_task`, `has_write_permission`, the author-or-owner rule for a
  note delete). Access lost since is `permission_lost`, never a quiet success.
- **Once, atomically.** The step is locked (`select_for_update`) and claimed (`undone_at`) in
  the transaction that does the work, so two clicks run it once, and a refusal rolls the
  claim back. What cannot be in the transaction (the live-editor push, the session's tool
  cache) runs after the commit.

### 3.3 Per tool

Generated from `EDITABLE_FIELDS` and `UNDO_SUPPORT` / `UNDO_REASONS` on `main`, so the two
maps can be read side by side. `full` means every call of the tool is undoable, `partial`
means each call is judged from its arguments, `none` means never.

| Tool | Editable before approving | Undo | Why not (reason code: the code's own one-liner) |
| --- | --- | --- | --- |
| `create_task` | `title`, `content_text`, `priority`, `effort_level`, `due_date`, `start_date` | **full** | |
| `update_task` | `title`, `content_text`, `body_append`, `body_prepend`, `status`, `priority`, `effort_level`, `due_date`, `start_date`, `tags` | **partial** | `unsupported_fields`: a call that touches collaborators, custom fields, or a move to another project, parent or milestone (or a milestone's own task) has no stored old value |
| `restore_task_body` | nothing | **full** | |
| `add_comment` | `body_text` | **full** | |
| `update_comment` | `body_text` | none | `no_snapshot`: the comment's previous text is not kept |
| `delete_comment` | nothing | none | `not_yet`: a soft delete, so recoverable in principle; the restore is not built |
| `delete_task_attachment` | nothing | none | `irreversible_delete`: a hard delete: the file leaves storage and the row goes, and no snapshot of either is kept; only the task's history records that the file was removed, by name. **Flag-gated** (`AGENT_PARITY_TOOLS`, MIP-1563): the tool exists only while the flag is on (the default since 2026-11-15), and is in the map from the start so the card says "can't be undone" from the first day it is offered |
| `update_tasks_bulk` | `updates[*].status`, `updates[*].priority`, `updates[*].effort_level`, `updates[*].due_date`, `updates[*].start_date` | none | `not_yet`: per-row undo of a bulk update is a follow-up |
| `create_task_plan` | nothing | none | `not_yet`: undoing a milestone with its tasks as one step is a follow-up |
| `assign_task` | nothing | none | `not_yet`: the assignee changes and nobody is told; putting the old assignee back is not built |
| `add_task_delivery` | nothing | none | `not_yet`: unlinking what it linked is not built |
| `remove_task_delivery` | nothing | none | `not_yet`: relinking what it removed is not built |
| `update_task_dependencies` | nothing | none | `not_yet`: putting the old dependencies back is not built |
| `create_note` | `title`, `content_text` | **full** | |
| `update_note` | `title`, `content_text` | **partial** | `unsupported_fields`: a folder move is not covered; title and body are put back from the note's versions |
| `restore_note_version` | nothing | **full** | |
| `delete_note` | nothing | none | `irreversible_delete`: a hard delete: the note, its versions and its index entries go |
| `delete_note_folder` | nothing | none | `irreversible_delete`: a hard delete of the folder and every note in it |
| `manage_note_folder` | nothing | none | `no_snapshot`: the folder's old name and place are not kept |
| `favorite_note` | nothing | none | `not_yet`: a toggle; putting it back is not built |
| `manage_note_sharing` | nothing | none | `not_yet`: access is given or taken away and nobody is told; putting it back is not built |
| `create_todo_item` | `title`, `notes_text`, `target_date`, `remind_at` | none | `not_yet`: a to-do has no history; deleting it again is not built |
| `update_todo_item` | `title`, `notes_text`, `target_date`, `remind_at` | none | `no_snapshot`: a to-do keeps no history of its old values |
| `delete_todo_item` | nothing | none | `irreversible_delete`: a hard delete: a to-do keeps no history |
| `create_calendar_event` | nothing | none | `notified_people`: the guests are invited by the calendar |
| `update_calendar_event` | nothing | none | `no_snapshot`: the event is not read before it is changed. Unchanged by `AGENT_PARITY_TOOLS` (MIP-1059), whose card reads the event *for the person*, once, at the pause: that is not a stored copy |
| `delete_calendar_event` | nothing | none | `irreversible_delete`: the calendar deletes the event for good |
| `manage_milestone` | nothing | none | `no_snapshot`: the milestone's old values are not kept. Covers every action, including the two that `AGENT_PARITY_TOOLS` adds (MIP-1564, on by default since 2026-11-15): a `convert` drops the milestone's folder and sprint (and its tasks' sprint) and a move to another project clears its sprint, folder and tags and renumbers its tasks, none of which a stored value could put back; the opposite call would not either |
| `delete_milestone` | nothing | none | `irreversible_delete`: it detaches its tasks and removes it |
| `manage_sprint` | nothing | none | `no_snapshot`: the sprint's old values are not kept |
| `delete_sprint` | nothing | none | `irreversible_delete`: it removes the sprint and detaches its tasks |
| `manage_project` | nothing | none | `no_snapshot`: the project's old values are not kept |
| `manage_project_members` | nothing | none | `not_yet`: a member is added or a role changes and nobody is told; putting it back is not built |
| `add_project_tag` | nothing | none | `not_yet`: removing the tag it added is not built |
| `manage_project_labels` | nothing | none | `no_snapshot`: the labels' old values are not kept |
| `approve_join_request` | nothing | none | `notified_people`: the person is let in and told |
| `decline_join_request` | nothing | none | `notified_people`: the person is told no |
| `delete_project` | nothing | none | `irreversible_delete`: it removes the project and everything in it |

Reading the table: 38 tools (with the flag-gated `delete_task_attachment`), **9 editable, 7 undoable
(5 full, 2 partial), 31 not**. The 31
split by reason: `not_yet` 12 (restorable in principle, not built), `no_snapshot` 8 (the old
values are not kept anywhere), `irreversible_delete` 8, `notified_people` 3 (the two
join-request answers and a calendar invite). The two partial tools carry `unsupported_fields` for the calls they cannot cover. Only the `not_yet` and
`no_snapshot` rows are gaps a later PR can close. A hard delete, or a write that tells
another person, is not something undo should pretend to take back.

**This is not the MCP "can't be undone" list.** `views/public/mcp/tools.py` marks ten tools
`destructive=True`, and a key needs `allow_destructive` to call them. The two lists answer
different questions and overlap only partly: `delete_comment` is destructive on MCP and
`not_yet` here; `restore_note_version` is not destructive on MCP and is `full` here;
`update_tasks_bulk` and `create_calendar_event` are not destructive on MCP and have no undo here;
`manage_milestone` is not destructive as a tool and has no undo here, but, while `AGENT_PARITY_TOOLS`
is on (the default since 2026-11-15, MIP-1564), a call that converts a milestone to a task or moves a milestone to another project is held
like a delete over MCP (it drops what no undo returns).

**What each undo does, and when it refuses (`origin/search_engine/agent/undo_apply.py`):**

| Tool | Undo does | Refuses (`changed_since` unless noted) when |
| --- | --- | --- |
| `create_task` | Sets the task's status to `Deleted`, as the app does (a soft delete) | Any field differs from the stamp taken when it was made, or someone has since added a live sub-task, a comment, a dependency, a delivery link or an attachment |
| `update_task`, `restore_task_body` | Puts back each of `title`, `status`, `priority`, `effort_level`, `due_date`, `start_date`, `tags` and the body that the write changed | A field no longer equals what the write left: skipped and reported; `changed_since` only when none could be put back. Also the task is deleted or is a milestone's backing task. The body comes from the kept history row: if retention removed it, the body is skipped |
| `add_comment` | Soft-deletes the comment | Not the caller's own comment (`permission_lost`), edited or already deleted |
| `create_note` | **Hard-deletes** the note: nothing else holds it, it is its own note and its versions | The person is neither the note's Owner nor its author (`permission_lost`; an author a later grant made a mere reader of their own note no longer counts); the title and body, the newest version or who has access differ from the stamp; it now has sub-notes |
| `update_note`, `restore_note_version` | Restores the version the write replaced (which appends a new version holding the earlier text), then pushes it to the open editor | No write permission (`permission_lost`); the note, **by content**, and its newest version are no longer what the write left; the replaced version is gone |

By content and not by version number, because an editor's own save within five minutes
rewrites the newest version in place (the number does not move while the text does), and
the undo of a later write adds a version holding the very text an earlier write left.

### 3.4 What undo cannot recall

An undo files no mention, notification, email or push, and takes none back. **Already sent
stays sent:** notifications, mentions, emails and pushes; outgoing webhooks already
delivered; a calendar event already synced; a display id (`PRJ-12`) already used. The
downstream sync that follows any edit (an outgoing webhook, a calendar auto-sync) follows
an undo too. A restored body does not re-notify the people it mentions.

### 3.5 The UI

- **Placement.** `UndoControls.tsx`. Not in the per-turn action bar, which is revealed on
  hover: Undo is time-sensitive, so it has a slot of its own under the steps and is always
  on screen, on desktop and touch.
- **One control per write, newest first.** One write gets a plain "Undo"; several get one
  each, labelled with the tool's phrase ("Creating a task").
- **No confirm dialog.** The click is the authorization; the tooltip says what it does
  ("Deletes the task Genos created.") and that nothing already sent is recalled.
- **States** (`undoStore.ts`, one module-level store keyed by `step_id`): idle, "Undoing...",
  then undone (a status line that names what came back and what was left alone) or
  refused. A **second click is refused by the store before any request**, so a turn shown
  twice (Spotlight's overlay and the Genos page) cannot double-submit. A write the server says
  is already undone shows "Undone" with no button; a write past `available_until` on the
  browser's clock gets no button (the server remains the authority).
- **Refusal copy** is one sentence per `code`, plus four decided by the client from the
  transport: `throttled` (429), `unauthorized` (401), `network`, `server` (5xx). A button
  to try again comes back **only** for those four. For 404, 409, 410 and 403 the answer is
  about the state of the workspace and asking again gets the same no. A code the client
  does not know shows the server's own English `error`.
- **A restored turn** gets its controls from the `undo` list of the session payload, a live
  turn from its tool events, and a turn promoted to history keeps the list it had
  (`undoSteps.ts` merges the three; an entry that says "undone" wins).
- **Refresh after an undo** (`undoRefresh.ts`, fired from the request's own completion,
  once): a task re-reads its table, diagram and open preview and its activity feed; a
  comment re-reads the task's comments; a note is re-read, closed (if deleted) or pushed
  into its Yjs document.
- **"Can't be undone"** (`approval/UndoChip.tsx`): a chip on the approval card when
  `undoable === false`, with a sentence per `undo_reason`. `irreversible_delete` is
  stronger (danger colour). Only `false` is a claim: absent (an older backend) or `true`
  shows nothing.
- **Seven locales** (`ar`, `en`, `es`, `fr`, `hi`, `ja`, `zh`) carry the copy
  (`agentApproval.edit` and `agentApproval.undo`).

### 3.6 Telling the model about an undo

Built in genos-api #757, on by default since #772 (2026-11-14), behind
`AGENT_TELL_MODEL_UNDO` (`agent/approval_notes.py`; `false` is the rollback).

The problem it fixes: after an undo, the next turn's context still held the answer that
described the write as done, and a replay of the run still showed its result, so the model
could speak as if the write stood. Now the undo's outcome is stored on the step
(`AgentStep.undo_outcome_json`: `{action, restored, skipped}`, migration `0034`, written in
the same transaction as `undone_at`, whatever the flag says), and with the flag on:

- a **replayed result** of an undone write carries `undone_by_user`: `{restored: [fields],
  not_restored: [{field, reason}]}`, plus `what_was_created_is_deleted: true` when the undo
  deleted what the write created;
- the **earlier answer** in the next ask's conversation ends with one bracketed note, e.g.
  `[Note: after this answer the person undid update_task (step 2): put back title, due_date.]`
  (after the prior-answer cap, so it is not cut).

Only system data: tool names, field names and reason codes, no text of the workspace, and
no instruction to the model. Off, the replay is exactly what it was.

**An edit is not reported separately.** A version that also told the model what an approval
edit applied was built and dropped (Ken, 2026-11-13): the write tool's own result already
echoes the values that ran.

## 4. Adding a write tool

A new approval-gated tool cannot merge without deciding two things. Both maps are held to
the registry **in both directions** by a test, in the style of `tools/categories.py`.

1. **`EDITABLE_FIELDS`** in `approval_edits.py`: the plain values a person may fix, or an
   explicit `_NONE`. `test_agent_approval_edits` fails with the missing name until you do,
   and spells the whole v1 list out (`V1_ALLOW_LIST`), so adding a field is a visible change to
   that file. If you list a field, its rule must be **at least as strict as the tool's own**:
   the parity tables run the same value through both. Never a target id, a person, a pick
   from a list, or anything the tool resolves from a reference.
2. **`UNDO_SUPPORT`** in `undo.py`: `full`, `partial` or `none`. A tool that is not `full`
   needs an entry in `UNDO_REASONS` (the code the card shows before the person approves).
   `test_agent_undo_map` fails with the missing name until you do.
   - A **`partial`** tool needs a branch in `undo.proposal` that decides per call; without
     one it is predicted not undoable. Every argument of a partial tool must be classified
     as restorable or not (`UPDATE_TASK_RESTORABLE_ARGS` and its sibling; the test holds that
     they cover the schema), so a new argument cannot slip in unclassified.
   - A tool that **can** be undone returns its pre-image under `__undo__` **only when
     `ctx.capture_undo`**, and gets a handler in `undo_apply.HANDLERS`. The map and
     `HANDLERS` are held together by the test. A tool that deletes for good, notifies
     people or keeps no old values is `none`.
   - Capture is best effort: if the pre-image cannot be built the call is not undoable and the
     tool says nothing. Never let capture fail the write.
3. **The web client, and no test binds these three.** (a) `approval/editableFields.ts` is a
   **hand copy** of `EDITABLE_FIELDS`, with the title caps (255 / 255 / 512) and
   `MAX_BODY_BYTES = 262144` hard-coded where the API reads column lengths and an env
   override. A tool missing there just keeps its read-only card; if an operator raises
   `AGENT_MAX_BODY_BYTES`, the client still refuses early and says "256 KB". (b) The
   per-tool `agentApproval.undo.hints` in seven locales: a tool without one reads "Reverses
   this change." (c) A new undoable *entity kind* needs a case in `undoRefresh.ts`; an
   unknown one refreshes nothing.
4. The usual tool checklist (`origin/search_engine/agent/tools/README.md`,
   [`SPOTLIGHT_AGENT_CHANGE_SAFETY.md`](./SPOTLIGHT_AGENT_CHANGE_SAFETY.md) §4.2) still applies.

## 5. Where retention and schema change reach it

- **Deleting runs deletes undos.** `AgentStep` cascades from `AgentRun`. The operator
  retention policy `agent_runs` (`RETENTION_AGENT_RUNS_DAYS`, off by default) deletes
  finished runs, and so does erasing a conversation
  ([`GENOS_MEMORY.md`](./GENOS_MEMORY.md) §4). `UNDO_WINDOW`'s comment says seven days sits
  below any configured retention, but **nothing enforces it**: set `agent_runs` retention to
  fewer than seven days and undo ends early.
- **`agent_step_results` is harmless to undo.** It blanks `result_json` only.
- **A task body needs its history row.** Undoing a task body reads the `description_edited`
  row the write kept. If task-activity retention removed it, the body is reported as
  changed and skipped.
- **Changing the shape of a pre-image strands the undos still in their window.**
  `undo_json` carries `v: 1` (`SCHEMA_VERSION`). A reader refuses a version it does not
  know, and a shape a handler cannot read, as `not_undoable` (logged). Bump the version
  and keep the old reader for seven days.

## 6. Known gaps and open items

- **The reason on reject and the undo note are built and on** (§2.5, §3.6; MIP-1089 turned
  both flags on after the grouped eval of 2026-11-14). What is left is by decision: **an
  edit is not reported to the model** beyond the write tool's own result (the model's
  replay shows its original call beside the result of what ran), and the dedicated edit note
  was dropped on 2026-11-13.
- **The reason never reaches MCP.** There is no card over MCP, so there is no reason to give.
- **Undo coverage is 7 of 38.** The `not_yet` rows in §3.3 are restorable in principle and
  not built, bulk updates and task plans among them (a follow-up in the code's own words,
  with no date). Deletes are `irreversible_delete` by design.
- **`undoable` is a prediction.** Treat the result's `undo` as the truth.
- **A refused edit after the consume** (§2.3, last rule) burns the approval.
- **Nothing binds the web client's copies** (§4, step 3). The new fields are fields on
  existing events, so the cross-repo event-name list
  ([`SPOTLIGHT_AGENT_CHANGE_SAFETY.md`](./SPOTLIGHT_AGENT_CHANGE_SAFETY.md) §4.3) does not
  cover them, and neither does it cover the undo route. The client reads them defensively:
  a malformed `undo` is no control, not a broken one.
- **Over MCP there is no edit and no undo.** There is no card, and `capture_undo` is false.

## 7. Where it lives

| What | Where |
| --- | --- |
| The edit allow-list, the rules, the merge | genos-api `origin/search_engine/agent/approval_edits.py` |
| `/decide/` (the 422, the consume, the stored patch), the undo view, the per-turn `undo` list | genos-api `origin/search_engine/agent_views.py` (`AgentDecideView`, `AgentStepUndoView`, `_build_turns_payload`) |
| Where the edit is applied and re-checked, `capture_undo` set, `undo_json` stored, the events built | genos-api `origin/search_engine/agent/controller.py` (`resume_agent`, and the pause in the main loop) |
| The undo map, reasons, window, what is stored, the capture helpers | genos-api `origin/search_engine/agent/undo.py` |
| Doing an undo: guards, handlers, the lock and claim | genos-api `origin/search_engine/agent/undo_apply.py` |
| Columns `edited_arguments_json`, `decision`, `decided_at`, `undo_json`, `undone_at`, `decision_reason`, `undo_outcome_json` | genos-api `origin/search_engine/models.py` (`AgentStep`), migrations `0030`, `0031`, `0033` and `0034` |
| The reason on reject: cleaning, the cap, what the model gets; rule 7's extra line | genos-api `origin/search_engine/agent/approval_reason.py`, `agent/prompts.py` (`agent_system_prompt`), flag `AGENT_REJECT_REASON` in `apis/settings.py` |
| Telling the model about an undo | genos-api `origin/search_engine/agent/approval_notes.py`, flag `AGENT_TELL_MODEL_UNDO` in `apis/settings.py` |
| The `via` stamp | genos-api `origin/middleware/current_user.py` (`via_override`) |
| The throttle | genos-api `origin/services/throttles.py` (`AgentUndoThrottle`), `apis/settings.py` (`agent_undo`) |
| Tests | genos-api `origin/tests/test_agent_approval_edits.py`, `test_agent_decide_edits.py`, `test_agent_undo_map.py`, `test_agent_undo_capture.py`, `test_agent_undo_endpoint.py`, `test_agent_reject_reason.py`, `test_agent_tell_model_undo.py` |
| The editors, the 422 round trip, the edited mark, the reason on reject | genos-frontend `src/features/agentQA/ApprovalCard.tsx`, `approval/editableFields.ts`, `approval/useApprovalEdit.ts`, `approval/ApprovalEditFields.tsx`, `ToolProgressList.tsx`, `src/services/agentApi.ts` (`decideAgent`), `src/services/agentRejectReason.ts` |
| The Undo control, store, refresh, chip, copy | genos-frontend `src/features/agentQA/UndoControls.tsx`, `undoStore.ts`, `undoSteps.ts`, `undoRefresh.ts`, `undoCopy.ts`, `approval/UndoChip.tsx`, `src/services/agentApi.ts` (`undoAgentStep`) |
| Tests | genos-frontend `src/__tests__/ApprovalCardEdit.test.tsx`, `approvalEditFields.test.ts`, `decideEditsClient.test.ts`, `AgentTurnUndo.test.tsx`, `undoStore.test.ts`, `undoClient.test.ts`, `ApprovalCardUndoChip.test.tsx`, `ApprovalCardRejectReason.test.tsx`, `AgentQARejectReason.test.tsx`, `agentRejectReasonLocales.test.tsx`, `ApprovalEditContainers.test.tsx` (every host) |
