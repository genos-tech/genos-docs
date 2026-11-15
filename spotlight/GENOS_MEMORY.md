# What Genos remembers, and how a person clears it

**Status:** written 2026-11-03 for MIP-891. genos-api #553 (delete conversations) and
#554 (answers shared with your team) are merged, and §2 to §7 and §9 were checked
against `main` after the merge. The genos-frontend "What Genos remembers" page (§8) was
described from its branch before its PR was opened, so check §8 against the merged
code. What happens when sharing is turned back on (§5, §9, §10) was written from
genos-api #556 at `90f5219` before it merged, so check it against `main` if review
changed that PR.

**Read with:** [`../operations/SUBSCRIPTION_TIERS.md`](../operations/SUBSCRIPTION_TIERS.md)
§1.1 (what each plan sells), [`../operations/UX_TIER_MODEL_PLAN.md`](../operations/UX_TIER_MODEL_PLAN.md)
§6 (the design of the memory ladder), [`SPOTLIGHT_ARCHITECTURE.md`](./SPOTLIGHT_ARCHITECTURE.md)
§7 _Answer reuse_ (the team lane), and
[`../operations/PRODUCT_READINESS_PLAN.md`](../operations/PRODUCT_READINESS_PLAN.md)
§5.4 (account deletion).

**Not covered here:** what the secretary keeps about a member from their activity (the
ledger of what their AI apps opened, the per-day counts, their marks and tuning) is a separate
set of tables with its own switch and its own delete, in
[`../operations/MCP_SERVER.md`](../operations/MCP_SERVER.md) §3.15 (MIP-1088).

## 1. The short version

- **"Remembers" is not one store.** It is conversation rows in Postgres, two kinds of
  index document built from them, and two profile preferences. The plan setting
  `agent_memory` (`none` / `own` / `team`) stores nothing; it decides what may be
  **read** (§3).
- **Every plan writes the same data.** A Free user's completed answers are indexed
  into the two lanes exactly like a Max user's (the team lane under the rule in §5).
  The plan only changes what Genos is allowed to look up.
- A person can now **see** which of their answers are shared with their team, **stop
  sharing** (everything, or one answer), and **erase** conversations (one, or all in a
  team). Erasing removes the rows and the index documents; the history window on a
  plan only hides (§7).

## 2. What Genos holds about a person

| What                                                                       | Where it lives                                                                                                                                                                | Who can see it                                                                          | What reads it                                                                                                                                                                                  | How a person clears it                                              |
| -------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------- |
| The turns of a conversation: question, answer, steps, tool results, thumbs | Postgres: `AgentSession`, `AgentRun`, `AgentStep`, `AgentLlmCall`, `AgentRunJudgement`, `AgentRunFeedback`                                                                    | The owner, in the history list (scoped `(team_id, user_id)`)                            | The next ask in the same session: the last 10 answered turns verbatim, each answer clipped at 12,000 characters (code defaults of `SESSION_MAX_PRIOR_TURNS`, `SESSION_PRIOR_ANSWER_MAX_CHARS`) | Delete the conversation (§4)                                        |
| A rolling summary of the older turns                                       | `AgentSession.rolling_summary_text` and `rolling_summary_through`                                                                                                             | Nobody: no endpoint returns it                                                          | The next ask, once a session has more than 10 turns: older turns are folded into one short summary (`RAG_SESSION_ROLLING_SUMMARY`, on by default)                                              | Goes with its session                                               |
| The **recall lane** `conversation`                                         | OpenSearch, one chunk `conversation:<run_id>` per completed run; the audience is the asker alone                                                                              | Only the asker                                                                          | `search_past_conversations`, a tool of the agent, declared to the model at `own` and `team` and not at `none`; cut to the plan's history window                                                | Delete the conversation                                             |
| The **team lane** `spotlight_answer`                                       | OpenSearch, one chunk `spotlight_answer:<run_id>` per clean first-turn answer; anonymous; the audience is everyone who may see every source of the answer, the asker included | That audience, as a "Previous answer" card in typeahead; the card never names the asker | Typeahead only, and only for viewers on a `team` plan. **Never the agent**                                                                                                                     | Delete the conversation; withdraw one answer; turn sharing off (§5) |
| Timezone and language                                                      | `CustomUser.timezone`, `CustomUser.language` (and the UI locale the browser sends)                                                                                            | The owner                                                                               | Every ask: today's date in the owner's timezone, and the answer-language directive                                                                                                             | Settings; not part of this feature                                  |
| Usage and cost rows                                                        | `AiSpendEvent`, `AiRequestCost`, keyed by a plain `run_id` (no foreign key)                                                                                                   | Operators                                                                               | Credits, billing, cost reports                                                                                                                                                                 | **Survive** a conversation delete; removed by account deletion      |

A plain Spotlight session older than `SESSION_TTL_MINUTES` (30) is not reused unless
the client resumes it from history, and then only inside the plan's history window.
Sessions scoped to a thread, a note or a task or milestone (MIP-1057, `AGENT_PARITY_TOOLS`, on by default since 2026-11-15) never expire.

## 3. What `agent_memory` actually switches

| Level  | Plans      | `search_past_conversations`           | "Previous answer" cards in typeahead | Grounding of the agent's answer |
| ------ | ---------- | ------------------------------------- | ------------------------------------ | ------------------------------- |
| `none` | Free       | Not declared: the model never sees it | No cards                             | Never reads either lane         |
| `own`  | Core       | Declared                              | No cards                             | Never reads either lane         |
| `team` | Pro and up | Declared                              | Shown                                | Never reads either lane         |

- **`none` against `own` changes what the agent can answer.** At `own` the model can
  call `search_past_conversations` and ground a reply in an earlier conversation; at
  `none` the tool does not exist. The old wording that the setting affects only "Spotlight
  search results, not the agent's answers" was wrong for this step and is corrected in
  `SUBSCRIPTION_TIERS.md` §1.1.
- **`own` against `team` changes only typeahead.** `search_knowledge_base` pins both
  lanes out for every plan (the "grounding guard", so a past answer can never feed a new
  one), and only the `/search/` entry point applies the plan's exclusions. So a `team`
  plan buys "Previous answer" cards, not better answers.
- **The switch gates reading, never storage.** The conversation chunker, the
  on-completion hook `ingest_conversation_run` and the team-lane rule
  (`shared_answers.judge_run`) never look at a plan.
- **The asker's plan is never checked when an answer is collected.** A Free or Core
  user's answer can appear as a card for a teammate on `team`, while the asker sees no
  cards at all. That is the reason sharing needs a control on every plan (§5).

## 4. Deleting conversations

Two new verbs on the existing session routes (contract in §6).

- **Delete one conversation.** The session, **all** of its runs (including runs the
  history window hides), and its rolling summary.
- **Delete all conversations in a team.** Every session of the caller in that team
  (Spotlight, thread-scoped, note-scoped and task-scoped) and every run of the caller in that team,
  including standalone runs that belong to no session and runs the window hides.
  `team_id` is required. The scope is **one user and one team**: another member's
  conversations, and the same person's conversations in their other teams, are
  untouched. There is no "all teams" form; account deletion is the whole-account erase.

**Removed.** In one transaction, runs first and then sessions:

- The runs. They go first because `AgentRun.session` is `SET_NULL`: deleting the
  session first would leave every run alive with no session, and a former follow-up
  would then read as a first turn to the team-lane chunker.
  A run holds the question as the member typed it (`query`) and, while `AGENT_PARITY_TOOLS` is on, the question as
  the model read it when a mention token was replaced (`model_query`, MIP-1585): the member's own words with each
  token turned into an id, so it is deleted with the run and holds nothing that `query` does not.
- Everything that cascades from a run: steps, LLM-call rows, judgements, feedback.
- The sessions, and with them the rolling summary.

Then, right after the commit, both index lanes for every deleted run (best-effort, below).

**Kept:**

- The cost ledger (`AiSpendEvent`, `AiRequestCost`): plain `run_id` columns, not
  foreign keys, so nothing cascades to them.
- Shared thread and note summaries (`ThreadSummary`, `NoteSummary`): summaries of the
  thread or note, not of a person's conversation.
- Anything copied out of a conversation, such as a note saved from an answer: it is
  ordinary workspace content.

Behaviour worth knowing:

- **A streaming run refuses the delete (409, nothing deleted).** A run in `running` has
  a worker still writing steps and spend rows to it. The whole request is refused so a
  history is never left half deleted. The runs are read `FOR UPDATE` inside the
  transaction so a resumed approval cannot turn `done` into `running` between the check
  and the delete.
- **A run waiting for approval is deleted.** No worker is alive for it. A later
  `POST /agent/decide/` for it answers 404.
- **The plan's history window does not gate it.** A downgraded user can still erase what
  the list no longer shows. Delete-all reaches those rows; a single delete needs the
  session id.
- **A deleted thread, note or task conversation comes back empty** the next time the person
  asks about that thread, note or task.
- **The index purge is best-effort.** `purge.purge_agent_runs` removes the tracked
  chunks and the two deterministic chunk ids (`conversation:<run_id>`,
  `spotlight_answer:<run_id>`), swallows every error, and runs after the commit, so an
  unreachable OpenSearch cannot fail or undo the delete. When it fails, the tracking
  rows are kept, and the run row is already gone, so `sweep_orphans` finishes the job.
- **`sweep_orphans` is the retry.** It runs at the end of every `opensearch_reindex`
  pass, which on Railway is the `opensearch-reindexer` cron every 10 minutes (its start
  command does not pass `--no-purge-orphans`). Since #554 it also reports a team-lane
  chunk dead when its run is withdrawn or its owner opted out, which used to be
  invisible to it because those run rows still exist.

## 5. Sharing answers with your team

**The rule** lives in one function, `shared_answers.judge_run`, used by the chunker, by
the list endpoint and by the sweep, so they cannot drift. A run is collected into the
team lane when it is:

1. a clean `done` answer with a question, an answer and a team;
2. the first turn of its session (or a standalone ask), because a follow-up can lean on
   a private source its own steps do not record;
3. not withdrawn (`AgentRun.withheld_from_team_answers`);
4. from an owner whose preference is on (`CustomUser.share_answers_with_team`, default
   **on**, which is what every account did before the choice existed);
5. built only from sources that some audience may see (`shareable_acl_for_sources`,
   fail-closed: one source it cannot classify and the answer is not collected). What
   the ask pointed at counts as a source too: a `message` mention counts as the chat (or
   thread) it is in, so the audience can only narrow to that chat's readers, and **a
   selected passage is never collected** (the browser sent the text, so nothing says
   where it came from; MIP-1058, `AgentRun.mentions` keeps a marker so the audit knows).

The audience is the **intersection** of the sources' audiences, so a viewer never sees
an answer built on something they cannot open. An audience of one is collected: the
answer then returns only in the asker's own typeahead. **Anonymity is a rule, not a
default:** the chunk carries no author id or name, and the card shows the question and
answer without the asker.

**Opt out of everything: the preference.** `PATCH` it to `false` and the user's existing
team-lane documents are purged at once, after commit. The purge also removes the user's
**own** typeahead cards, because an audience-of-one answer lives in the same lane. The
preference is saved even if the index is unreachable, and every repeat of "off" retries a
failed purge. Their private recall lane is untouched.

**Turning it back on re-collects the newest answers at once, in the background**
(genos-api #556). Only a real change from off to on does it: a `PATCH` that keeps it on
does nothing extra, and off to off is still just the purge retry above. After the commit,
a daemon thread in the web worker (`shared_answers.reshare_team_lane_for_user`) takes the
user's newest `RESHARE_SCAN_LIMIT` (500) completed runs, newest first and across all
their teams, and feeds them through the same per-run builder as the batch reindex (so
`judge_run` decides) and the ordinary ingestion path: hash-diff against `RagChunk`, embed
what is new, bulk write. A withdrawn run, a follow-up turn, a run built from private
sources and every other user's runs stay out exactly as in the reindex, and a full
reindex afterwards finds everything unchanged. The `PATCH` never waits for the job and
returns the new value whatever happens to it.

What the job does not promise:

- **The bound is 500 runs audited, not 500 answers.** It counts every `done` run with an
  answer, so follow-ups, withdrawn runs and runs with private sources use up part of the
  500 and index nothing. Older runs are not visited (the log says when the bound was
  hit). The cron pass is incremental (`--since-minutes 11 --catch-up`: the last 11
  minutes, or since the last successful pass if that is earlier) and the chunker windows
  on the run's start time, so they come back only on a full `opensearch_reindex`, which no
  cron runs; an operator has to.
- **An unreachable index or embedder is not retried.** A chunk that failed is not
  recorded as indexed, and the pass stops after 3 failed runs in a row instead of
  embedding all 500 for nothing. What it did not reach returns on the next incremental
  pass if it is from the last few minutes, otherwise on a full reindex or when the user
  turns sharing off and on again.
- **A restart loses the job.** It lives on one thread of one web worker. A deploy, or a
  gunicorn recycle from `--max-requests`, kills it, and nothing records that this user
  "still needs re-collecting". The newest runs go first, so what is lost is the oldest;
  it waits for a full reindex or the next off to on.
- **Off wins.** The job checks the preference when it starts, again before each write
  and once more at the end, where it purges anything that landed after the off purge. The
  orphan sweep (§4) is the backstop.
- **Rapid toggles can run two jobs for one user.** Ingestion is idempotent (the same
  chunk ids and text), so at worst the same work, embeddings included, is done twice.

Nothing here has been run against a real OpenSearch or embedder (§9).

**Withdraw one answer.** `DELETE` on the run sets the flag and purges that run's team
document. The conversation, the run and the asker's recall chunk stay. It is
**one-way**: there is no "share this one again", and turning the preference off and on
does not clear it. It is idempotent, and a 200 even for an own run that was never
collected; only a missing, malformed or someone else's run is a 404.

**See what is shared.** `GET` returns the caller's runs that `judge_run` collects right
now, newest first, at most 50, auditing at most 500 candidates (each audit costs a few
queries); `has_more` says when either cap cut it short. It is not limited by the history
window, includes audience-of-one answers, and is empty when the preference is off.
`audience_size` counts the people the sources allow, the caller included. It is **not**
the number who will see a card: viewers below a `team` plan never get cards, and an
answer is only in the index once a reindex pass has visited it or, after sharing is turned
back on, the background re-collection above has (the list is ahead of the index until
that job finishes). Deleting the conversation removes its answer from the list.

## 6. API contract

All routes need the bearer token (401 otherwise) and are self-only
(`route_access.py`: `self_only`). Bodies below are the JSON responses.

| Route                                              | Does                                                                                                        | 200                                                                        | Errors                                                                                                                                                                                                            |
| -------------------------------------------------- | ----------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `DELETE /api/v2/agent/sessions/<session_id>/`      | Delete one of the caller's conversations and all its runs. No `team_id`; addressed by id like the pin route | `{"deleted_sessions": 1, "deleted_runs": n}`                               | 404 `{"error": "Session not found."}`, identical for missing, malformed and someone else's. 409 `{"error": "A conversation is still answering. Wait for it to finish, then try again.", "code": "run_in_flight"}` |
| `DELETE /api/v2/agent/sessions/?team_id=<id>`      | Delete all the caller's conversations in that team                                                          | `{"deleted_sessions": n, "deleted_runs": n}`; zeros when there was nothing | 400 `{"error": "team_id is required."}`. 409 as above                                                                                                                                                             |
| `GET /api/v2/agent/shared-answers/[?team_id=<id>]` | The caller's answers in the team lane now                                                                   | see below                                                                  | none                                                                                                                                                                                                              |
| `DELETE /api/v2/agent/shared-answers/<run_id>/`    | Withdraw one answer from the team lane                                                                      | `{"run_id": "<uuid>", "shared": false}`                                    | 404 `{"error": "Answer not found."}`, identical for missing, malformed and someone else's                                                                                                                         |
| `GET /api/v2/user/preferences/share-answers/`      | Read the preference                                                                                         | `{"share_answers_with_team": true}`                                        | none                                                                                                                                                                                                              |
| `PATCH /api/v2/user/preferences/share-answers/`    | Set it; body `{"share_answers_with_team": true \| false}`, a real JSON boolean                              | `{"share_answers_with_team": <bool>}`                                      | 400 `{"error": "share_answers_with_team must be true or false."}`                                                                                                                                                 |

None of the routes takes a body except the `PATCH`. After a successful delete the client
should drop the sessions from its history list and any cached detail.

`GET /api/v2/agent/shared-answers/` returns:

```json
{
    "share_answers_with_team": true,
    "answers": [
        {
            "run_id": "<uuid>",
            "session_id": "<uuid> | null",
            "team_id": "<id>",
            "question": "...",
            "answer_snippet": "...",
            "started_at": "<iso>",
            "audience_size": 2
        }
    ],
    "has_more": false
}
```

`question` is cut at 300 characters with an ellipsis. `answer_snippet` is about 280
characters with `[task:12]`-style citation tokens removed. `session_id` is `null` for a
standalone ask. `answers` is `[]` when the preference is off.

## 7. Hide, erase, expire: four mechanisms that are easy to confuse

| Mechanism                                                                                          | Who triggers it          | Effect                                                                                                                                                                                                             | Reversible                  |
| -------------------------------------------------------------------------------------------------- | ------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------- |
| **Plan history window** (`agent_history_retention_days`: 30 / 180 / 365 days, then unlimited)      | Automatic, by plan       | Hides sessions from the list, 404s the detail, cuts `conversation` recall and resume to the window. **Erases nothing.** The team lane was never windowed                                                           | Yes: an upgrade restores it |
| **Delete a conversation** (§4)                                                                     | The owner                | Erases rows and both index lanes                                                                                                                                                                                   | No                          |
| **Operator retention** (`retention_purge`, `RETENTION_AGENT_RUNS_DAYS`, MIP-728)                   | An operator              | Deletes finished runs older than N days. Defaults to keep forever, and the `retention-purge` cron is not in `railway.ts` ([`ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §1.2). It has no session policy | No                          |
| **Account deletion** ([`PRODUCT_READINESS_PLAN.md`](../operations/PRODUCT_READINESS_PLAN.md) §5.4) | The owner, whole account | Deletes sessions, runs, feedback **and the cost ledger**. It does not purge the index; the sweep collects the dead chunks later                                                                                    | No                          |

## 8. The page in Genos settings

The frontend adds a card, "What Genos remembers", to the Genos settings (the **Genos** tab
of Settings, and the dialog behind the gear on the Genos bar). It opens a page that says
Genos keeps no separate store of memories, and shows three sections for the **current
team**:

1. **Your Genos conversations.** The recent history list, each row deletable after a
   confirmation, and "Delete all conversations", whose confirmation is scoped to the
   current team and asks the person to acknowledge that it cannot be undone. Delete-all
   also removes conversations the list does not show (past its cap, hidden by the plan's
   window), and says so. The list does include conversations started from a thread, a
   note or a task: `GET /agent/sessions/` filters by team, user, the plan's window, the search
   text and, since MIP-1590, whether the person can still open the thread, note or task the
   conversation was about (one they can no longer open is left out of the list and its detail is a
   404; it is kept, and comes back with the access). Such a row is labelled only by its first
   question, not by the thread, note or task it was about; its `scope` field carries the kind and
   ids of the object (no title, no text) for a client that wants to tell them apart.
2. **Answers shared with your team.** The "Let my answers help teammates" switch
   (account-wide, and labelled as applying in all the person's teams), and the list from
   `GET /agent/shared-answers/?team_id=`, each answer with its audience ("Only you can
   see this", or "Visible to N people, including you") and "Stop sharing this answer".
   Turning the switch off asks first and says existing answers leave the teams at once
   and the conversations stay.
3. **Settings Genos uses.** The time zone (detected from the device, read-only here) and
   the answer language, with a way to change it.

Deleting a conversation refreshes the shared-answers list, because its answer goes with
it. The page never shows the rolling summary, because no endpoint returns it. The same
branch renames the Settings tab and the dialog title from "Spotlight" to "Genos"; the
"Spotlight" strings that remain name the search feature.

> **Check against the merged code.** This section was written from the frontend branch
> before its PR was opened. Wording and layout may have moved.

## 9. Known gaps

- **Never run against a real OpenSearch.** The API PRs test the purge, the sweep, the
  chunkers and the re-collection (#556) against an in-memory index that honours deletes
  (and, since #556, index and update writes), with a stubbed embedder and, for the
  re-collection, the thread stubbed and the job run inline. Until someone deletes a real
  conversation on a real index, the purge path is untested end to end. Turning sharing
  back on is in the same state: the real thread, the real embedder and the real index
  write have not run together. (#556's author drove a real daemon thread after a real
  commit once, by hand, on the test database; that run is not committed.)
- **A stuck run blocks deletion until someone reaps it.** A worker that dies leaves its
  run in `running`, and the 409 lasts until `reap_stale_agent_runs` closes it (default
  threshold 2 hours). That command has **no cron in `.railway/railway.ts`**: its
  docstring says "hourly, `jobs.tf`", which was the destroyed GCP stack, and
  [`ENVIRONMENTS.md`](../operations/ENVIRONMENTS.md) recorded in August that the
  GCP-only reaper ran nowhere. Until one exists the block lasts until an operator runs
  the command, not "2 to 3 hours".
- **Withdrawing is one-way.** There is no per-answer "share again"; the only way back is
  a database edit that clears `withheld_from_team_answers`.
- **Re-enabling sharing starts at once but is not durable** (§5): the newest 500 runs
  are re-collected in the background, and nothing records that the job is unfinished. A
  restart (a deploy, a gunicorn recycle) loses it, and runs past the 500 need a full
  reindex that nothing schedules.
- **The page can list an answer the re-collection never visited.** The job's 500 are the
  user's newest runs across all their teams. The list the page shows (`?team_id=`)
  audits up to 500 candidates inside that one team. For someone with more than 500 runs
  across teams, the page can list an answer that teammates cannot find. The list without
  `team_id` audits the same newest 500 as the job. (Read from `collectable_runs_for_user`
  and `reshare_team_lane_for_user`, not exercised.)
- **A document with no tracking row is invisible to the sweep.** If OpenSearch is down at
  delete time and `RagChunk` never tracked the document, nothing retries it. (Read from
  the code, not exercised.)
- **Deletion does not reach copies outside the app.** Railway's backups (schedule and
  retention are still `TBD`, [`THREAT_MODEL.md`](../operations/THREAT_MODEL.md) §4.1) and
  the model providers' own retention
  ([`THIRD_PARTY_REVIEW.md`](../operations/THIRD_PARTY_REVIEW.md)) are outside it.
- **The question text of a shared answer is not itself ACL-checked**, only its sources
  are ([`SPOTLIGHT_ARCHITECTURE.md`](./SPOTLIGHT_ARCHITECTURE.md) §7). Exposure is bounded
  to the source audience, which is why the withdraw control matters.
- **The page's strings were English only** in the frontend branch when this was
  written; the other six locales had none of them yet. Unchecked after merge.

## 10. Where it lives (genos-api)

| Piece                        | File                                                                                                                                                     |
| ---------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Delete verbs, list, withdraw | `origin/search_engine/agent_views.py` (`_delete_agent_conversations`, `SharedAnswersView`, `SharedAnswerDetailView`)                                     |
| The collection rule          | `origin/search_engine/shared_answers.py` (`judge_run`, `still_shareable`, `collectable_runs_for_user`, `reshare_team_lane_for_user`)                     |
| Team-lane chunker            | `origin/search_engine/chunkers/spotlight_answer_chunker.py` (`spotlight_answer_chunks_for_run`)                                                          |
| Recall-lane chunker and hook | `origin/search_engine/chunkers/conversation_chunker.py`, `ingestion.ingest_conversation_run`                                                             |
| Purge and sweep              | `origin/search_engine/purge.py` (`purge_agent_runs`, `sweep_orphans`, `_RESOLVERS`)                                                                      |
| Plan gates                   | `origin/search_engine/search.py` (`memory_exclude_lanes`), `agent/tool_tiers.py` (`memory_disabled_tools`), `agent/tools/search_kb.py` (grounding guard) |
| Preference                   | `origin/views/common/user_views.py` (`ShareAnswersPreferenceView`, which starts the re-collection); migrations `origin/0215`, `search_engine/0029`       |
| Tests                        | `origin/tests/test_agent_conversation_delete.py`, `test_shared_answers.py`, `test_shared_answers_reshare.py`, `test_memory_lanes.py`                     |
