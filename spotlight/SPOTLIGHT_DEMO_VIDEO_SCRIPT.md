# Spotlight Demo Video — Script & Prompt Library

A repeatable script for recording a Spotlight (Cmd-K) demo video against a freshly-seeded demo workspace. Every prompt below is calibrated to the data produced by [demo_seeder.py](../backend_django/origin/services/demo_seeder.py), so you can record it once, sign out, sign back in with a new demo user, and re-record verbatim.

> **TL;DR for the videographer:** pick your language in the sign-in page's language button → click *Try with Demo User* → press **Cmd-K** → run the prompts in order. Each section is one "act" of the video.

> **Every expected result below was measured against a real seeded workspace**, not read off the blueprint — including which rows rank where in the typeahead, which activity rows each task carries, and which prompts come back empty. Where a claim used to be optimistic, the correction is called out inline with **⚠ Measured:** so you can tell at a glance what changed. If you re-seed and see something different, the seeder moved and this doc is stale — trust the workspace, not the page.

---

## 0. Setup (off-camera)

1. Sign out of any existing session.
2. **Choose the recording language** — the language button sits under the sign-in page's subtitle. It offers **English / 日本語 / Español / Français / 中文 / हिन्दी**, but only two of those change the *workspace*: the demo endpoint seeds a **Japanese** dataset for 日本語 and an **English** one for everything else. Pick before you click, because the language you're on when you press the button is the language the data is seeded in, and it can't be changed afterwards without a fresh signin.
   - Recording in Spanish / French / Chinese / Hindi gives you **translated UI chrome around English content** — fine for a UI tour, wrong for a content-driven one. Record those in English unless the localised chrome is the point.
3. Click **Try with Demo User**.
4. **Wait ~5 seconds, then ~60 for the full index.** Seeding itself is fast (**0.7s**, inside the signin request), and the OpenSearch reindex it fires runs in a background thread. Typeahead returns its first rows about **4 seconds** after signin; the reindex finishes around **54 seconds** (84 entities / 393 chunks). So Act I is safe almost immediately, but **don't start the AI acts until a minute has passed** — an agent answer that lands mid-reindex can cite half the workspace and look like it missed things.
   - Verify by typing `framer-motion` into Cmd-K. Rows present = warm enough for Act I.
5. Position the window centred on screen, dark mode optional but looks great with Spotlight's translucent purple.

---

## 1. What's in the workspace (1-slide primer for the video)

The pitch this dataset is built to support is **"this is what Genos looks like after three months of real work"** — so the primer is worth reading out. The workspace is not a fresh install with a few sample rows; it has a **visible 84-day history**, and the AI acts later depend on that history existing.

Measured contents of a freshly-seeded team:

| What | How much |
| --- | --- |
| Projects | **2** — Website Redesign, Q2 Roadmap |
| Milestones | **3** — v1.0 Public Launch, Q2 Discovery Sprint, Billing & Plans Revamp |
| Tasks | **25** — 7 top-level + 18 sub-tasks |
| Task statuses | Open **10**, Blocked **7**, WIP **4**, Closed **3**, Pending **1** |
| Dependencies | **10** blocker edges |
| Task comments | **92** |
| **Task activity rows** | **74** — every one of the 25 tasks has at least one |
| Chat messages | **201**, of which **115** are threaded replies |
| Channels | **4 DMs** (Alice / Bob / Carol + your own self-DM), **1 group channel**, **2 project channels** |
| Notes | **6** — 4 personal, 1 task note, 1 chat note |
| Todos | **3 days** — today (6 items + 2 subitems), yesterday (4), three days ago (3) |
| **Span of visible history** | **84 days** — oldest message 12 weeks back, newest today |

Cast:

- **You** (the demo user)
- **Alice Chen** — Product Lead
- **Bob Martinez** — Engineer
- **Carol Park** — Designer
- **Dan O'Connor** — QA

Projects:

- **Website Redesign · demo-&lt;short&gt;** — pre-launch build of the marketing site. Milestone *v1.0 Public Launch*. Contains the *Investigate slow homepage load on mobile Safari* task (**WRD-9**) whose comments read like a checklist ("let's add those as sub-tasks") — the raw material for Act VIII's task-breakdown. Also holds the closed *Spike: framer-motion vs native CSS animations* task (**WRD-2**), the spine of the story.
- **Q2 Roadmap · demo-&lt;short&gt;** — discovery cycle ending in a Q3 bets proposal. Milestones *Q2 Discovery Sprint* and *Billing & Plans Revamp*. The latter is **deliberately messy** — a blocker at Low priority, due dates that contradict the dependency order — the raw material for Act VIII's reprioritize flow.

The **group channel** also carries a *mobile speed* scoping thread ending with "…someone turn this thread into a milestone with tasks when you get a minute." — the raw material for Act VII's plan-from-a-thread.

> **⚠ Measured — two things the primer should NOT claim.**
>
> **Sprints are not filmable as history.** Each project has 3 sprints (Sprint 1 and 2 `completed`, Sprint 3 `active`), which sounds like visible cadence — but **all 25 tasks sit in Sprint 3**. Sprints 1 and 2 are empty shells with dates and no work. Don't open the sprint picker on camera and don't say "three sprints of history"; the history that's really there is in timestamps, comments and activity rows.
>
> **All 6 notes are one day old.** Backdating covers messages, tasks, comments and activity, but not notes. If you pan a note's metadata the "created yesterday" will contradict the 3-month story — so cite notes by *content* (Acts III / V / IX all do) and don't linger on their dates.

### Why the workspace looks lived-in (worth one line of voice-over)

Two seeder decisions do the work, and both are worth knowing so you don't accidentally contradict them:

- **Display timestamps are backdated; index timestamps are not.** Messages, tasks, comments and activity rows carry *old* `sent`/`created` dates — that's the 84-day span — while their `updated` timestamps stay at now, which is what keeps everything searchable and undecayed. So the agent can say "back in July the team decided…" and still find it instantly.
- **The demo team is on the `pro` plan.** Not the user — the *team*. That's what unlocks the write tools Acts VI–IX depend on (`agent_tool_level = organize`), team-scoped agent memory, and unlimited chat retention so the backdated messages can't be hidden by a retention window. A `free` demo user would hide every write tool and Acts VI–IX would silently degrade into "here's some text you could paste".

---

## 2. Demo flow (~15–17 min core, ~19–21 min with all optional acts)

> Acts I–X run end-to-end on a freshly-seeded demo workspace. **Acts VII–IX are the headline of the agent release — the Work Agent that plans, organizes, and writes notes; every action is a one-click approval.** **Act X is the decision-history act** and needs no AI at all — it's the cheapest proof that the workspace has real history. Acts XI–XIV are optional and have prerequisites (Tavily key, GitHub OAuth, Google Calendar OAuth). Skip the ones whose setup isn't in place — the script flows fine without them.

### Act I — Pure search (typeahead, no AI) · ~45s

> **Voice-over angle:** "Spotlight is also just a fast cross-workspace finder. Type any keyword and chats, tasks, notes and todos show up live."

**Press Cmd-K** to open the overlay.

| Type | Expected result (measured, in rank order) | Why it's interesting |
| --- | --- | --- |
| `framer-motion` | 1. task *Spike: framer-motion vs native CSS animations* · 2. todo *Review framer-motion vs CSS animations spike notes* · 3. chat *Bob Martinez* | One keyword, three surfaces — task, todo, chat |
| `Plausible` | 1. task *Set up Plausible events tracker* · 2. todo *Set up Plausible events tracker on the marketing site* · 3. chat (your self-DM) | Per-row entity icons: task vs todo vs chat |
| `synthesis` | 1. task *Roadmap proposal v1* · 2. note *Customer interview synthesis methodology* · 3. todo *Draft customer interview synthesis outline* | Three entity types from one query — task / note / todo |
| `Cmd-K` | The *How to get the most out of Spotlight (Cmd-K)* personal note, ranked #1 | Meta moment: Spotlight finds itself |

> **⚠ Measured — the old version of this table was wrong on three of four rows.** It promised "Bob's DM appears at the top" for `framer-motion` (the task ranks first; Bob is third), a "GM thread message" for `Plausible` (**the group channel does not rank for `Plausible` at any threshold** — with the score floor removed entirely it's 12 rows and still no GM), and "Alice's DM" for `synthesis` (a todo takes that slot). The rankings above are what the overlay actually shows.
>
> **Each of these queries returns exactly 3 rows, and that's not truncation.** The overlay asks for up to 20 results but drops anything scoring below half the top hit, so you get a tight, confident-looking list. Useful to know so you don't go hunting for a fourth row that isn't coming.

Press **↑ / ↓** to highlight a row, press **Enter** to navigate to it (deep-links straight to the chat bubble / task / note view). Press **Esc** to return.

---

### Act II — AI ask, single-tool (one query → instant answer) · ~75s

> **Voice-over angle:** "Press Enter on any query and Spotlight switches to a chat with an AI agent. It picks the right tool from a registry of ~57, ranging from semantic search to project analytics, then writes a cited answer."

For each prompt: clear the input, type the prompt, **press Enter** (or click *Ask*). Wait for the streaming answer to land. Read out the cited title chips below the answer.

**Prompt 1 — `What's the perf budget for the marketing site?`**
- Tool fired: `search_knowledge_base`
- Answer pulls from Bob's DM thread + the spike task. Cites *DM with Bob* and the *framer-motion vs CSS animations* spike.
- Why it shines: the answer surfaces a specific number ("Lighthouse mobile ≥ 95, bundle JS ≤ 120KB gzip") that's buried in a thread reply from **about two months back**.

**Prompt 2 — `What are my open tasks?`**
- Tool fired: `list_tasks` with `assignee_id=<you>`
- Answer enumerates the tasks assigned to the demo user with status & due date. Citations link straight to each task.
- Why it shines: structured-tool path, no LLM hallucination risk — the agent picks `list_tasks` instead of search.

**Prompt 3 — `How is the Website Redesign project going?`**
- Tool fired: `get_project_summary`
- Answer returns counts by status (Open / WIP / Blocked / Pending / Closed) and overdue count.
- Why it shines: shows the analytics-tool path. The agent recognises "how is X going" as a status-rollup question. The seeded spread is genuinely mixed (10 Open / 7 Blocked / 4 WIP / 3 Closed / 1 Pending across both projects), so the rollup has shape instead of being all-Open.

**Prompt 4 — `Who is on this team?`**
- Tool fired: `get_team_members`
- Answer lists Alice / Bob / Carol / Dan with their roles.
- Why it shines: zero-cost roster lookup; the agent uses `get_team_members` instead of full-text search.

---

### Act III — Multi-step reasoning · ~90s

> **Voice-over angle:** "When a question doesn't fit one tool, the agent chains them. Watch the activity strip on each answer — every step is shown live."

**Prompt 5 — `Why did we rule out framer-motion?`**
- Tools fired (visible in the activity strip): `search_knowledge_base` → maybe `fetch_chat_thread`
- Answer summarises Bob's reasoning (bundle size vs perf budget) with citations to his DM AND the spike task.
- Why it shines: **this is the money shot of the whole video.** The conversation it's answering from opens ~11 weeks back, the decision lands ~9, the spike closed ~6 — and the visitor gets it in one sentence with citations. That's the "three months of context, one question" pitch, and it only works because the workspace has real history.

**Prompt 6 — `What's blocking the homepage rebuild?`**
- Tools fired: `search_knowledge_base` + `fetch_task` (depending on which chunk ranks highest)
- Answer surfaces Carol's hero-illustration handoff dependency and the FeatureGrid container-query breakpoint as the open issues.
- Why it shines: aggregates context from the task body, sub-task comments, and Carol's DM. There are **10 real blocker edges** in the workspace, so "what's blocking X" has a genuine graph behind it.

**Prompt 7 — `Summarize the customer-interview signal so far.`**
- Tools fired: `search_knowledge_base` (likely fetches multiple chunks)
- Answer pulls Alice's DM, the *Customer interview synthesis methodology* task note, and the kickoff PM thread.
- Why it shines: cross-entity synthesis — chat + note + task all contribute. The agent quotes the "proactive surfacing vs search" theme that Alice raised, and the "12 interviews / 8 themes / Dovetail" specifics.

**Prompt 8 — `Which tasks are stale?`** *(optional — see the warning)*
- Tool fired: `get_stale_tasks`
- **⚠ Measured: this always answers empty.** Every window from 1 to 90 days returns nothing, because staleness is computed from the *updated* timestamp and the seeder deliberately keeps those fresh so the search index stays warm. It's not a flake you can wait out.
- **Keep it only if you want to show the agent refusing to fabricate** — "no stale tasks in that window" is an honest answer and a fair thing to demo. If your cut is tight, drop this prompt; it's the weakest 15 seconds in the script.

---

### Act IV — Multi-turn conversation (follow-ups) · ~60s

> **Voice-over angle:** "Spotlight remembers the conversation. Follow-up questions resolve references like 'that task' or 'the next step' without re-asking."

After Prompt 5 (the framer-motion decision):

**Prompt 9 — `And what's the in-app animation decision?`**
- The agent uses the prior turn's context, fires `search_knowledge_base`, and explains that the in-app decision was **deferred until after launch** — the marketing pages carry a perf budget, the app doesn't, so framer-motion may still win there.
- Why it shines: the word "in-app" alone wouldn't be enough; the agent uses the prior turn to know we're still talking about animation framework choices.

**Prompt 10 — `Who owns it?`**
- The agent resolves "it" → the in-app animation decision. **Bob is filing the spike ticket**; the "wait until after launch" call was **yours** ("Good catch. Let's wait on that spike until after launch — no rush.").
- Why it shines: pronoun resolution across two turns.
- **⚠ Measured: the old script had the attribution backwards** — it credited Bob with the deferral. In Bob's DM, Bob proposes revisiting framer-motion for in-app and offers to file the spike; *you* ask for it to be tracked separately and then park it until post-launch. Worth getting right, since the whole act is about the agent attributing correctly.

Click **Back to search** in the conversation header to demonstrate returning to the search-only view.

---

### Act V — Per-thread Q&A (Ask about this thread) · ~90s

> **Voice-over angle:** "Long threads in chats can pile up dozens of replies and become impossible to catch up on. There's a sibling agent that lives in every thread header — click ✨ Ask, the agent generates a summary of the whole thread, then takes follow-up questions scoped strictly to that conversation. Summaries are cached per thread, so the second teammate to click pays nothing."

**Prerequisite:** open a chat thread that already has substantive content. **115 of the workspace's 201 messages are threaded replies**, so there's plenty to pick from. Good seeded options:

- **Bob's DM** → click the reply icon on his message about *framer-motion vs CSS animations* to enter the spike's discussion thread. **This is also where the perf-budget literals live** (Lighthouse ≥ 95 / JS ≤ 120KB gzip / framer-motion's 40KB) — it's the richest thread in the workspace.
- **Q2 Roadmap PM channel** → open the kickoff thread on the *customer interview synthesis* message — multi-speaker, a few decisions, a few open questions.
- **Group channel** → the *mobile speed* scoping thread (also Act VII's raw material).

> **⚠ Measured: there is no perf-budget thread in the Website Redesign PM channel.** The old script sent you there for it. The perf-budget discussion — Lighthouse score, JS budget, the 40KB framer-motion figure — is in **Bob's DM**, hanging off his 4th message. Use the DM.

In the thread header (right-side action bar) you'll see a ✨ sparkle icon between *Open Note* and *Close*. Click it.

**Behaviour 1 — auto-generated summary.** The modal opens with a "Summarising thread…" spinner for a few seconds, then renders a markdown summary with bulleted sections covering **Participants**, **Key topics**, **Decisions / blockers**, and **Open questions**. A timestamp badge reads "updated just now".

**Prompt 11 — `What did Bob argue against?`** *(for the framer-motion thread — substitute a thread-relevant question if you opened a different thread)*

- Tool fired (shown live in the conversation strip): `fetch_chat_thread` — and ONLY that one. The workspace search, write tools, and web tools are all hidden from the model on this code path; the activity strip proves it.
- The answer quotes specific messages by speaker name and timestamp — and those timestamps are **weeks old**, which sells the "catch up on an old thread" framing better than a same-day conversation would.
- Why it shines: the agent's tool surface is locked. It cannot drift into "let me also search the wider workspace" — the whole conversation stays inside the thread the user opened.

**Prompt 12 — `What were the suggested alternatives?`**

- Follow-up that resolves "alternatives to what?" from the prior turn's context.
- Why it shines: same multi-turn memory as Act IV, but scoped per-thread instead of per-Spotlight-session.

**Prompt 13 — `Who needs to act next?`**

- Surfaces the action items / next-step decisions baked into the seeded thread (e.g. Bob filing the spike, Carol delivering hero illustrations).

**Behaviour 2 — Save the Q&A as a Chat Note.** Click **💾 Save as Chat Note** in the footer. A new chat note appears in the notes panel for this thread, titled `Thread summary — <chat name> (<today>)`. Open it: the summary and every Q&A turn are rendered as BlockNote blocks the user can edit, share, or re-search like any other note. The note is indexed by the next `opensearch_reindex` cycle, so future Spotlight searches surface it.

**Behaviour 3 — Cache hit on re-open.** Close the modal. Click ✨ Ask again — the summary appears **instantly**, no spinner, no LLM cost. The composite fingerprint (max thread-message id : non-deleted count : max edit timestamp) hasn't drifted, so the cached row is served. Open the network tab in DevTools to show the `/agent/thread-summary/` response with `"generated": false`.

**Behaviour 4 — Stale detection (optional, requires a second tab).** In a second browser session, post one reply in the same thread (or have another seeded user do it). Within 30 seconds, the modal in the first session shows a yellow banner: *"New messages have arrived in this thread."* with a **Refresh summary** button. Click it — the fingerprint diverges, the cache is invalidated, and a fresh summary regenerates.

Why this whole act shines:

- **Locked-down agent.** One read tool only (`fetch_chat_thread`). No writes possible, no workspace drift possible.
- **Shared cache.** Multi-member teams pay the LLM once per thread-state, not once per click.
- **Closes the loop.** Save-as-Note converts an ephemeral Q&A into a permanent, searchable note that Spotlight itself can later find.

---

### Act VI — Daily todos (read + write) · ~90s

> **Voice-over angle:** "Spotlight also talks to your daily todo list. The same agent surface reads what's on for today, surfaces what slipped, and can add or check items off — every write goes through an approval card so nothing fires silently."
>
> **Setup:** the seeder writes 3 days of todos for the demo user — **today (6 top-level items + 2 subitems), yesterday (4 items), three days ago (3 items)**. The topics intentionally overlap with the rest of the seeded data so cross-entity searches in Acts I–III also light up matching todos.

**Prompt 14 — `What's on my todo list today?`**

- Tool fired: `list_today_todos` (read, no approval)
- Answer enumerates today's items grouped by tag, with completion state. Source chips appear below — each one is a deep-link to that todo via the `todo:YYYY-MM-DD:item:<id>` entity id.
- Why it shines: zero-cost structured tool — no semantic search, no LLM hallucination. The agent recognises "what's on for today?" as a list-lookup question.
- **⚠ Measured: today's items render across 4 lanes, not 3.** Three are real tags (*Website Redesign*, *Q2 Roadmap*, *Personal*) and the fourth is an untagged item — *"Drink 2L water before EOD"* has no category, so it lands in a `(none)` / *General* lane. Harmless, but don't say "three tags" on camera while four are on screen.

**Prompt 15 — `What's still open from earlier this week?`**

- Tool fired: `list_uncompleted_todos` with a 14-day window
- Answer surfaces yesterday's **"File spike ticket for in-app animation framework"** carryover (the one item that didn't get done). Today's open items follow.
- Why it shines: closes the loop on todos that slipped — the kind of question that's annoying to answer by scrolling. It also ties straight back to Act IV: that carryover *is* the in-app spike the DM deferred.

**Prompt 16 — `Add a todo: review the Plausible dashboard before standup`**

- Tool fired: `create_todo_item` (write, **REQUIRES APPROVAL**)
- The stream PAUSES on an Approval card showing the proposed `title` and `target_date` (defaults to today). Approve → the item lands in today's *General* lane; the new item id is returned and a source chip rendered.
- Why it shines: same approval pattern as `create_task` / `add_comment` — even small writes go through the gate.

**Prompt 17 — `Mark the framer-motion review todo as done.`**

- Tools fired (live in the activity strip): `list_today_todos` (so the agent resolves "framer-motion review" to the right item id) + `update_todo_item` (write, **REQUIRES APPROVAL**)
- Approval card shows the proposed `item_id` + `is_completed: true`. Approve → the row checks off; the ratio chip on the group header increments.
- Why it shines: pronoun-style resolution against the live list, then a gated write. The agent never blindly checks an item by title alone.

**Prompt 18 — `Anything left for Website Redesign today?`** *(optional, ~15s)*

- Tools fired: `list_today_todos`
- Answer narrows to the *Website Redesign* tag and reports just the remaining open items (e.g. the hero handoff and its subitems).
- Why it shines: the agent slices its own list response by tag without needing a new tool call.

**Cross-entity payoff.** Switch back to pure-search mode (Esc → click *Search*) and type **`framer-motion`** again. The results include the todo *"Review framer-motion vs CSS animations spike notes"* at **rank 2**, between the spike task and Bob's DM. Same icon system, same router — proves the todo entity is a first-class citizen of the search index.

---

### Act VII — Work Agent: build a plan from a chat thread · ~90s

> **Voice-over angle:** "Everything so far was read-only or single writes. Here's the headline: Genos can now do the *organizing*. Describe messy work in a sentence and it proposes a whole plan — a milestone, its tasks, sub-tasks, and the dependencies between them — which you approve in a single click."
>
> **Setup:** the group channel has a *mobile speed* scoping thread. Its closing line is verbatim: **"…someone turn this thread into a milestone with tasks when you get a minute."** That's the raw material — and worth reading aloud, because it makes the next prompt feel like the obvious thing to do rather than a scripted one.

**Prompt 19 — `Create a milestone with tasks from the mobile speed discussion in the group chat.`**

- Tools fired (activity strip): `fetch_chat_thread` → `create_task_plan` (the stream then PAUSES for approval).
- The approval card is a **structured plan preview**, not a JSON dump: a milestone header (title / due / assignees) above an indented task tree with priority / effort / due chips and *"blocked by …"* sublines. Expand a task to see its templated body.
- Click **Approve once** → the milestone, every task, and the dependencies appear in the task view **without a reload** (the refresh bus).
- Why it shines: one approval for a whole plan. The old flow was one approval per write — 11 clicks for a milestone + 10 tasks. This is the core unlock.

---

### Act VIII — Work Agent: break down & re-organize · ~90s

> **Voice-over angle:** "Two more shapes of the same propose-approve loop: nesting sub-tasks under work that already exists, and re-prioritizing a messy milestone from its dependency graph."

**Prompt 20 — `Break the "Investigate slow homepage load on mobile Safari" task into sub-tasks based on its comments.`**

- Tools fired: `fetch_task` (reads the task's comments) → `create_task_plan` in **sub-task mode** (`parent_task_id`), paused for approval.
- The preview header reads *"Sub-tasks of WRD-9"* with the proposed children — **no new milestone**.
- Approve → the sub-tasks nest under the task, inheriting its milestone and sprint.
- Why it shines: the agent recognizes that the work already lives in a task and nests under it, instead of inventing a milestone. (Contrast this directly with Act VII — same tool, different intent.)

**Prompt 21 — `Reprioritize the tasks in the "Billing & Plans Revamp" milestone: blockers first, fix due dates that contradict the dependency order, and explain each change.`**

- Tools fired: `list_tasks` + `list_task_dependencies` (read current state first) → `update_tasks_bulk` (paused for approval).
- The approval card is a **diff table**: each changed task with its old value struck through next to the proposed one (priority / due date), plus a one-line rationale per row.
- Approve once → every priority and due date updates in a single write.
- Why it shines: the seeded *Billing & Plans Revamp* milestone (in the **Q2 Roadmap** project) is genuinely, verifiably messy. **Measured: 10 dependency edges and 5 real due-date contradictions.** The clearest one to narrate:
  - *Define billing plans and entitlements matrix* — **Open / Low**, due **2026-10-21**
  - …blocks *Integrate payment provider sandbox* (**QRD-12**) — **Blocked / Critical**, due **2026-10-03**
  - …and *Usage metering pipeline* — **Blocked / Normal**, due **2026-10-01**
  - A Low-priority task due *three weeks after* the Critical work it blocks. The agent reads the graph and fixes the ordering in one gated batch, with a reason per row.

---

### Act IX — Work Agent: research, plan & refine notes · ~2 min

> **Voice-over angle:** "The same propose-approve loop writes and maintains your notes — and it's collaboration-safe, so it works even on a note a teammate has open right now."

**Prompt 22 — `Research best practices for accessible color contrast and save it as a note called "Contrast research".`**

- Tools fired: `search_web` (and/or `search_knowledge_base`) → `create_note` (personal, paused).
- The preview is **"New personal note"** with the proposed body rendered as formatted markdown (Overview / Key findings / Recommendations / Sources, with real web links).
- Approve → a **note chip** appears below the answer; click it to open the note. Its version history already shows v1.
- Why it shines: research and filing in one gated step — and the saved note is a first-class, searchable note like any other.
- **Prerequisite:** `TAVILY_API_KEY` must be set for the web half. The demo team's plan *does* grant web search (see Act XI), so the only thing that can stop this is a missing key.

**Prompt 23 — `Write a plan document for the mobile Safari task and save it as a note on that task.`**

- Tools fired: `fetch_task` → `create_note` with `note_type='task'` (paused).
- The preview is **"New task note"** with project + task chips and a plan body whose **Goal line opens with a link back to the task** ("Plan for WRD-9 Investigate slow homepage load…").
- Approve → open the note; that task link is **clickable** and deep-links to the task (note-body entity links). This is a *document*, so the agent picks `create_note`, **not** `create_task_plan`.
- Why it shines: notes the agent writes can now link back into the workspace, exactly like its chat citations — no more plain-text task titles.

**Prompt 24 — `Refine my "How to get the most out of Spotlight" note — tighten the structure but keep all the content.`**

- **Setup:** open that personal note first (Act I's `Cmd-K` → type *Cmd-K* finds it at rank 1). For the money shot, open it in a **second browser tab** too.
- Tools fired: `fetch_note` → `update_note` (paused). The approval card shows the full proposed body as formatted markdown.
- Approve → the note's body updates **in place, live in both tabs, with no reload**, and a new version row appears (restore-able).
- Why it shines: a note's body lives in two stores — the saved copy and the live collaborative (Yjs) document. A naive server write would be silently lost the moment someone had the note open; Genos pushes the approved body into the live collaborative doc, so a refine is safe even mid-collaboration. This is the subtle, impressive one — call it out.

---

### Act X — Decision history: how the work got here · ~90s · **no AI required**

> **Voice-over angle:** "Everything so far asked the AI. This act doesn't. Open any task and you can read its whole life — when it was filed, who pushed its priority up, who pushed it back down, when it got reassigned, when it stalled. Three months of decisions, in the order they happened."
>
> **Why this act exists:** it's the cheapest, most literal proof that the demo workspace has real history. No LLM, no latency, no API keys — just rows. **74 activity rows across all 25 tasks**, every task with at least one.

**How to get there** (worth a slow beat on camera — it isn't the default tab):

1. Open a task — **double-click a task row**, or single-click its ticket-id cell. A resizable panel opens on the right.
2. The panel opens on **Comments**. Click the **4th tab, "Activity"**. It is never auto-selected, so you have to click it every time.
3. The feed renders every row at once — **no pagination, no "load more", no virtualization**. Whatever the task has, you see in one scroll.

Each row reads: **[icon] Actor** verb-phrase `old` → `new` … *relative time*. So a real row is: **Carol Park** changed priority from `Normal` → `High` · *7 weeks ago*.

**Three tasks worth filming.** The *sequence* of rows below is fixed by the seeder and re-seeds identically; the ages are approximate because the whole dataset is anchored to your signin time and the offsets drift by a day or two as the calendar rolls. Match on the verbs and the values, not on the number of weeks.

**A. `WRD-2` Spike: framer-motion vs native CSS animations** — Website Redesign · **Closed / Low**

| When (approx) | Who | What |
| --- | --- | --- |
| ~9 weeks ago | You | created this |
| ~8 weeks ago | Carol Park | changed priority from `Normal` → `High` |
| ~7 weeks ago | Carol Park | changed priority from `High` → `Low` |
| ~6 weeks ago | Carol Park | changed status from `WIP` → `Closed` |

This is **the shot that ties the whole video together.** It's the same spike the AI cited in Act III, and the feed shows the shape of the decision without a word of prose: urgent, then deliberately de-prioritised once the answer was known, then closed. Pair it with Act III's answer and the point lands — *the AI didn't invent that story, it read it.*

**B. `QRD-8` Define Q3 OKRs draft** — Q2 Roadmap · **Open / High** · the richest feed in the workspace (5 rows)

| When (approx) | Who | What |
| --- | --- | --- |
| ~5–6 weeks ago | You | created this |
| ~5 weeks ago | Alice Chen | changed due date from `2026-10-27` → `2026-11-06` |
| ~4 weeks ago | You | changed priority from `Normal` → `High` |
| ~3 weeks ago | You | reassigned from `Alice Chen` → `You` |
| ~1–2 weeks ago | You | changed due date from `2026-11-06` → `2026-10-23` |

Five different kinds of decision on one task — a slip, a bump, a handoff, then a pull-in. Best single frame if you only have room for one.

**C. `QRD-12` Integrate payment provider sandbox** — Q2 Roadmap · **Blocked / Critical**

| When (approx) | Who | What |
| --- | --- | --- |
| ~3 weeks ago | You | created this |
| ~2–3 weeks ago | You | changed status from `WIP` → `Blocked` |
| ~2 weeks ago | Bob Martinez | changed priority from `Normal` → `High` |
| ~1–2 weeks ago | Bob Martinez | changed priority from `High` → `Critical` |
| ~1 week ago | Bob Martinez | reassigned from `Alice Chen` → `Bob Martinez` |

The escalation story: blocked, then pushed to Critical in two steps, then pulled onto the engineer's own plate. This is also the task Act VIII reprioritizes, so the two acts reinforce each other — **film this one before Act VIII** if you want the "before" state on camera.

**Then zoom out — the Velocity chart.** Dashboard → **Sprint Insights** tab (also on **My Tasks**) → the **Velocity** section, subtitled *"Tasks created, started, closed & updated over time"*. The in-view total line reads like *"In view — 25 created, 2 started, 3 closed, N updated"* over the 14-week window.

Why this act shines:

- **It's rows, not rhetoric.** Anyone can claim their demo data is realistic; this shows the audit trail.
- **It costs nothing to run.** No LLM, no keys, no waiting on the reindex — record it first if the backend is flaky.
- **It sets up the AI acts.** Once a viewer has *seen* the history, "why did we decide this?" stops being a party trick and starts being an obvious question.

> **⚠ Two traps in this act.**
>
> **Creation rows show YOUR name.** Every task was seeded as the demo user, so all 25 `created this` rows read as whoever's recording. Bot teammates (Alice / Bob / Carol / Dan) own the *changes*, which is where the interesting rows are anyway — so narrate the changes, not the creations, or the workspace sounds like a solo project.
>
> **Don't confuse this with the chat sidebar's "Activity".** That's a different system entirely (the notification/activity inbox). The task activity feed is the 4th tab inside a task panel. Saying "activity" without pointing is the easiest way to confuse a viewer who's about to go look for it themselves.

---

### Act XI — Hybrid internal + web (optional, ~30s)

> Only run if `TAVILY_API_KEY` is configured on the backend.
>
> **⚠ Measured: the demo user already has web access** — no feature grant needed. The demo *team* is on the `pro` plan, which grants the `web` integration (alongside `google_calendar` and `github`) and declares **all 57 agent tools with none hidden** by tool level or reach. The old script said web search was "off by default for the demo user"; that was true of the old `free` demo team and is no longer the case. **A missing Tavily key is now the only thing that can break this act.**

**Prompt 25 — `How can I unblock the framer-motion spike using web best practices?`**
- Tools fired: `search_knowledge_base` (pulls the spike task internally) + `search_web` (Tavily) for external CSS-animation guidance.
- Why it shines: the answer cites internal sources AND a real web URL in the same paragraph.

---

### Act XII — Write tools with approval (optional, ~45s)

> Demonstrates that write actions never fire silently — every one shows an Approval card with the proposed arguments. (Acts VII–IX already showed the composite write tools; this is the simplest single-write case.)

**Prompt 26 — `Add a comment to the responsive nav task: "Let's add a 320px Storybook story before merging."`**
- Tool fired: `add_comment` (write, gated)
- The agent's stream PAUSES on an `Approval required: add_comment` card showing the proposed `task_id` + `body_text`.
- Click **Approve** → the comment lands on the task. Open the task to verify — it joins **92 existing comments**, so it reads as one more entry in a live discussion rather than the first thing anyone ever said.
- Click **Reject** → the agent acknowledges and moves on without writing.

**Prompt 27 — `Create a task in Q2 Roadmap: "Send draft proposal to leadership"`**
- Tool fired: `create_task` (write, gated)
- Approval card shows `title`, `project_id`, etc. Approve → task appears in the project's task list.
- **Nice follow-through into Act X:** open the task you just created and click its **Activity** tab. It has exactly one row — `created this`, *just now* — next to neighbours carrying months of history. The contrast is the clearest possible illustration of what the activity feed is *for*.

---

### Act XIII — GitHub PR archaeology (optional, ~60s)

> Requires the recording account to have GitHub connected via *Settings → Integrations* AND access to at least one PR you can show on camera. **The seeded demo user has no GitHub connection** — the `pro` plan declares the `github` integration, but declaring a tool is not the same as having an OAuth token, so **record this act on a real account**.
>
> Pick a PR with at least one comment, one review, and 3+ changed files (a single-commit "fix typo" PR makes for a flat demo). Have the URL on the clipboard before recording.
>
> **Voice-over angle:** "Ask about any pull request by URL — the agent reads it directly from GitHub via your OAuth token, no leaving the app."

**Prompt 28 — `Summarize PR https://github.com/<owner>/<repo>/pull/<number>`**
- Tool fired: `fetch_pr`
- Answer returns title, branches (head → base), state (open/draft/merged/closed), diff stats (+/-/changed-files), author, and a wrapped body excerpt. Citations link to the PR.
- Why it shines: GitHub becomes another searchable surface; the agent treats it like any other content store.

**Prompt 29 — `What's the review discussion on that PR?`**
- Tools fired (chained): `list_pr_comments` + `list_pr_reviews`
- Answer summarizes reviewer feedback, citing each comment by author. Issue-level comments and inline review threads live on different GitHub endpoints — the agent stitches them together transparently.
- Why it shines: the activity strip shows two distinct tool calls — proof the agent picked the right combo without being told.

**Prompt 30 — `Which files changed and what's the rough scope?`**
- Tool fired: `list_pr_files`
- Answer enumerates changed files with `+N/-M` stats and often groups them by directory to suggest scope ("most changes in `src/auth/...`").
- Why it shines: structured tool path, no diff scraping required.

**Prompt 31 — `When was each commit pushed, and by whom?`** *(skip on single-commit PRs)*
- Tool fired: `list_pr_commits`
- Answer lists commits with author + timestamp + truncated message. Useful for "when did this PR go off the rails?" reviews.

---

### Act XIV — Google Calendar operations (optional, ~90s)

> Requires the recording account to have **Google Calendar connected with the calendar.events scope** (*Settings → Tasks → Grant Calendar access*, or the matching button under *Integrations*). **The seeded demo user has no Calendar connection** — same distinction as Act XIII: the plan declares the integration, the account still needs the OAuth grant. Record on a real account, ideally one with a test calendar so on-camera events aren't sensitive.
>
> **Voice-over angle:** "The same agent surface manages your calendar. Read upcoming events, create them, even attach Meet — and every write is approval-gated."

**Prompt 32 — `What's on my calendar this week?`**
- Tool fired: `list_calendar_events` (with `from`/`to` derived from the current week)
- Answer enumerates events with start/end times and attendee counts. The agent surfaces hangout links and event URLs as citations.
- Why it shines: no alt-tab to Google Calendar; the same conversation surface handles it.

**Prompt 33 — `Schedule a 30-minute sync with alice@example.com tomorrow at 3 PM, add a Meet link.`** *(replace email with a real one — your own throwaway is fine)*
- Tool fired: `create_calendar_event` (write — **REQUIRES APPROVAL**)
- The stream PAUSES on an Approval card showing the proposed `summary`, `start_iso`, `end_iso`, `attendees`, `add_meet`. Approve → event is created; the response includes the Meet link.
- Why it shines: same approval pattern as `create_task` / `add_comment` — write actions never fire silently across ANY tool. Reviewers see the exact event before it lands on Google.

**Prompt 34 — `Move that meeting to 4 PM.`**
- Tools fired (chained): `list_calendar_events` (if the agent dropped the event id from context) + `update_calendar_event` (**REQUIRES APPROVAL**)
- Approval card shows the new `start_iso` / `end_iso`. Approve → event moves.
- Why it shines: multi-turn context — "that meeting" resolves to the one from the prior turn.

**Prompt 35 — `Actually, cancel it.`**
- Tool fired: `delete_calendar_event` (**REQUIRES APPROVAL**)
- Approval card shows the event id and calendar id. Approve → event is removed; reject → agent acknowledges and the event survives.
- Why it shines: closes the loop on the schedule-and-then-bail flow. Optionally use **Reject** to demonstrate the no-op path.

---

## 3. Recording in Japanese (日本語)

The seeder is bilingual: pick **日本語** in the sign-in language button *before* clicking *Try with Demo User* and the whole workspace seeds in Japanese — chats, tasks, notes, todos, comments, project and milestone titles. Everything above applies unchanged; only these notes differ.

**What's Japanese, and what isn't.** Measured on a real JA workspace: **245 of 251 visitor-facing strings contain Japanese** (0.976). The exceptions:

- **The 6 sprint names** — `Sprint 1` / `Sprint 2` / `Sprint 3`, in both languages. This is a real gap, not a rendering artifact: the name is the same literal in both content tables, so the EN↔JA parity check can't see it. Since Act X already tells you not to open the sprint picker (all tasks are in Sprint 3), this costs a JA recording nothing — just don't film it.
- **Teammate names stay Latin** — Alice Chen / Bob Martinez / Carol Park / Dan O'Connor. Deliberate: the eval suites match those names exactly. Latin names in a Japanese tech-company workspace are unremarkable, so this reads fine on camera.
- **Proper nouns and numerals are kept verbatim inside Japanese sentences** — `framer-motion`, `Lighthouse`, `95`, `120KB`, `Dovetail`, `Plausible`. That's intentional: they're the concrete details that make an AI answer credible in either language.

**Ask in Japanese and you get Japanese back.** The answer language follows the *asking* language, not the data's — so a Japanese question against the Japanese workspace is the natural recording, and a mismatch degrades gracefully instead of breaking. Japanese retrieval is a first-class lane in the index (a dedicated Japanese analyzer, weighted *above* the generic multilingual one), so this is not a machine-translation veneer.

**Japanese equivalents of the spine prompts** (measured to retrieve the same content):

```
framer-motion を採用しなかった理由は?
アニメーションライブラリの決定について教えて
モバイルの表示速度の議論をまとめて
顧客インタビューからわかったことは?
今日のToDoは?
```

**One caveat worth knowing before you record.** If you approve a Work-Agent write (Acts VII–IX) in a Japanese session, the *answer prose* is reliably Japanese, but the **titles the agent writes into tasks and notes may come out in English** — no write tool reads the session locale; the model simply puts whatever it chose into its arguments. Check the approval card before you click: what's on the card is what gets written. If the titles come out English and that matters for your cut, re-run the prompt with an explicit "日本語でタスク名をつけて".

---

## 4. Prompt cheat-sheet (printable)

> Prompt numbers match the acts above and **do not repeat** — the previous revision of this sheet numbered Prompts 11–13 and 16–21 twice, which made "run prompt 17" ambiguous.

```
Pure search (Cmd-K then type) — 3 rows each, in this order:
  framer-motion   — spike task / todo / Bob's DM
  Plausible       — tracker task / todo / your self-DM
  synthesis       — Roadmap proposal task / methodology note / todo
  Cmd-K           — the Spotlight tips note

AI ask (Enter) — Acts II–III:
  1  What's the perf budget for the marketing site?
  2  What are my open tasks?
  3  How is the Website Redesign project going?
  4  Who is on this team?
  5  Why did we rule out framer-motion?            <- the money shot
  6  What's blocking the homepage rebuild?
  7  Summarize the customer-interview signal so far.
  8  Which tasks are stale?                        <- ALWAYS empty; optional

Follow-ups (after prompt 5) — Act IV:
  9  And what's the in-app animation decision?
  10 Who owns it?

Per-thread Ask (open Bob's DM framer-motion thread -> click ✨) — Act V:
  (auto-summary fires on open)
  11 What did Bob argue against?
  12 What were the suggested alternatives?
  13 Who needs to act next?
  -> Save as Chat Note
  -> Reopen for cache-hit demo
  -> Post a reply in another tab for stale-banner demo

Daily todos (read + approval-gated write) — Act VI:
  14 What's on my todo list today?
  15 What's still open from earlier this week?
  16 Add a todo: review the Plausible dashboard before standup
  17 Mark the framer-motion review todo as done.
  18 Anything left for Website Redesign today?

Work Agent — plan / organize / notes (Acts VII–IX, one-click approval):
  19 Create a milestone with tasks from the mobile speed discussion in the group chat.
  20 Break the "Investigate slow homepage load on mobile Safari" task into sub-tasks based on its comments.
  21 Reprioritize the tasks in the "Billing & Plans Revamp" milestone: blockers first, fix due dates that contradict the dependency order, and explain each change.
  22 Research best practices for accessible color contrast and save it as a note called "Contrast research".
  23 Write a plan document for the mobile Safari task and save it as a note on that task.
  24 Refine my "How to get the most out of Spotlight" note — tighten the structure but keep all the content.

Decision history (Act X — NO AI, no prompts, just clicks):
  open a task -> 4th tab "Activity"
  WRD-2  Spike: framer-motion       4 rows  (Closed/Low  — ties back to prompt 5)
  QRD-8  Define Q3 OKRs draft       5 rows  (richest feed)
  QRD-12 Integrate payment sandbox  5 rows  (film BEFORE prompt 21)
  then Dashboard -> Sprint Insights -> Velocity chart

Hybrid web (Act XI, needs TAVILY_API_KEY):
  25 How can I unblock the framer-motion spike using web best practices?

Single writes (Act XII, approval-gated):
  26 Add a comment to the responsive nav task: "..."
  27 Create a task in Q2 Roadmap: "Send draft proposal to leadership"

GitHub PR introspection (Act XIII, requires GitHub OAuth on a real account):
  28 Summarize PR https://github.com/<owner>/<repo>/pull/<n>
  29 What's the review discussion on that PR?
  30 Which files changed and what's the rough scope?
  31 When was each commit pushed, and by whom?

Google Calendar (Act XIV, requires Calendar OAuth on a real account):
  32 What's on my calendar this week?
  33 Schedule a 30-minute sync with <email> tomorrow at 3 PM, add a Meet link.
  34 Move that meeting to 4 PM.
  35 Actually, cancel it.
```

---

## 5. What to highlight on-camera

- **The 84-day history itself.** Relative timestamps ("7 weeks ago") on messages, comments and activity rows are the single most persuasive thing in the workspace — they're what make every AI answer read as memory rather than autocomplete. Let one linger.
- **The activity strip** under each answer (`✓ search_knowledge_base`, `✓ fetch_task`, etc.) — proves the agent isn't a black box.
- **Source chips below each answer** — every claim has a citation; clicking a chip deep-links to the matching chat bubble / task / note. Same router as the search-result rows.
- **The structured approval card** (Acts VII–IX) — for the Work Agent, the pause isn't a raw argument dump: a milestone + task tree, an old→new diff table, or a rendered note body. Linger on it — this is what makes "approve once" trustworthy. Every write, big or small, goes through this gate; nothing fires silently.
- **The task activity feed** (Act X) — the audit trail behind the story the AI tells. Cheapest credibility in the whole video.
- **Working links inside agent-written notes** (Act IX plan note) — the agent's notes cite workspace entities as real, clickable in-app links, not plain-text titles. Click the task link in the generated plan note to prove it deep-links.
- **Italicised inline citations** inside the answer — e.g. *Welcome to your demo workspace* — show the agent referencing an entity by its real title rather than a raw `[note:personal:50]`-style token.
- **Streaming feel** — the answer types character-by-character; emphasise that it's not a pre-canned response.
- **Cmd-K shortcut** — visible in the macOS overlay or shown briefly via a hotkey overlay app like KeyCastr.
- **Demo banner** — the sign-in page calls out *"Your demo account is automatically deleted after 24 hours (or when you sign out)"*. Worth a one-second pan to reinforce the "no commitment to try" angle.

---

## 6. Recovery playbook

| Problem | Why it happens | Fix |
| --- | --- | --- |
| Spotlight types a query but no results appear | OpenSearch reindex hasn't reached that entity yet | First rows land ~4s after signin; the full index takes **~54s**. Wait a minute and retry — and don't start the AI acts before then, or answers will cite a partial workspace |
| Agent answer is "I don't have access to that information" | Either the reindex is still running, or `OPENAI_API_KEY` / `GEMINI_API_KEY` are unset | Check the backend service env vars; the demo seeder doesn't configure these for you |
| `Which tasks are stale?` returns nothing | **Expected, not a bug.** Staleness reads the *updated* timestamp, which the seeder deliberately keeps fresh so the search index stays warm. Every window 1–90 days is empty | Nothing to fix. Either keep it as an honest-refusal moment or cut the prompt (Act III, Prompt 8) |
| `get_task_throughput_stats` / "how many did we close?" / "who closes the most?" answer **0 closed** | **A real product bug, not missing data.** Three agent tools count closes by an activity type nothing emits, while the Velocity chart derives them correctly from status changes. Same rows, two readers: the chart reports **25 created / 2 started / 3 closed**, the tools report 0 | Don't ask throughput/closer questions on camera. Use the **Velocity chart** (Act X) for any "how much did we ship" moment. Tracked for a fix in genos-api |
| Activity tab looks empty or you can't find it | It's the **4th tab** in the task panel and is **never** auto-selected — the panel always opens on Comments | Click **Activity** explicitly. If a task genuinely shows one row, you're on a task you created during the recording (see Act XII) |
| Sprint picker shows two empty sprints | **Expected.** All 25 tasks are in Sprint 3; Sprints 1–2 are dated shells with no work | Don't film the sprint picker. Act X's activity feeds are the history shot |
| A note's "created" date says yesterday, contradicting the 3-month story | **Expected.** Backdating covers messages / tasks / comments / activity, but not notes — all 6 seed one day old | Cite notes by content, don't pan their metadata |
| Every `created this` activity row shows the recorder's own name | **Expected.** All 25 tasks are seeded as the demo user | Narrate the *changes* (Alice / Bob / Carol / Dan own those), not the creations |
| Demo data is missing some entity (e.g. no DMs) | A seeder step failed silently | Check `CustomUser` count for `is_demo=True` (should be 5 — you + 4 bots); if not, sign out and sign in again |
| Daily-ask limit hit mid-recording | The demo team is on `pro`, so the budget is **250 asks/day** per visitor — you will not hit this in a recording session | If you somehow do, sign out and sign back in: a new demo user gets a fresh budget. (There is **no** `AGENT_FREE_DAILY_LIMIT` env var — the previous revision of this table invented it. The real knob is `SEARCH_ENGINE["TIER_QUOTAS"][tier]["llm_ask_daily"]` in `apis/settings.py`) |
| Web-search prompts (Act XI) fail | `TAVILY_API_KEY` is unset. **Not** a permissions problem — the `pro` demo team already grants the `web` integration and declares all 57 tools with none hidden | Set the key on the backend service and restart |
| Act XIII / XIV answer "GitHub is not connected" / "Google is not connected" | The demo user has no OAuth grant. The plan *declares* these integrations; the account still has to connect them | Record those acts on a real account (*Settings → Integrations*, then *Settings → Tasks → Grant Calendar access* for Calendar). Or skip them — the graceful "not connected" answer is itself a decent agent demo |
| Work-Agent prompts (Acts VII–IX) answer conversationally but never propose a plan / note | The composite tools are turned off via the `AGENT_DISABLED_TOOLS` env kill-switch (their dark-launch lever), so the agent can't call them | Remove `create_task_plan` / `update_tasks_bulk` / `create_note` / `update_note` from `AGENT_DISABLED_TOOLS` on the backend service and restart |
| Work-Agent plan/note preview shows a raw `key: value` list instead of the structured card | Frontend is older than the approval-preview PRs, or the tool name has no renderer | The composite tools each need a renderer in `../genos-frontend/src/features/agentQA/approval/approvalRenderers.tsx`; the key:value fallback is harmless but unstructured |
| Act IX refine says it saved, but the open note doesn't change | genos-collab (the Yjs collaboration service) is down, so the approved body couldn't be pushed into the live document | Confirm the collab service is up in the local stack; the REST body is saved regardless, so a reload shows the refined note |
| Act VI todos say "No todos for today yet" / are missing the carryover | The seeder didn't run, or the user signed in before the todo seeder shipped | Sign out, sign back in with *Try with Demo User*. The seeder writes 3 groups (today / yesterday / 3 days ago); a fresh signin recreates them |
| Today's todos show **4** tag lanes, not 3 | **Expected.** One item ("Drink 2L water before EOD") has no category, so it renders in a `(none)` / *General* lane | Nothing to fix — just don't say "three tags" on camera |
| Japanese workspace shows `Sprint 1/2/3` in English | **Expected, known gap.** The sprint name is the same literal in both content tables, so the EN↔JA parity check can't see it | Don't film the sprint picker in a JA recording (Act X says the same for EN) |
| Japanese session writes English task titles on approval | No write tool reads the session locale — the model puts whatever it chose into its tool arguments | Read the approval card before clicking; re-run with "日本語でタスク名をつけて" if it matters |
| Cited source chip click goes to inbox instead of the right page | An older bug — should be fixed; if it recurs, the source dict is missing `task_id` / `chat_id` / `note_id` from the agent's `_ui_source_for_match` mapping | Check the agent's [controller.py](../backend_django/origin/search_engine/agent/controller.py) `_ui_source_for_match` |
| `fetch_pr` returns "PR not found or not accessible" | PR is in a private repo the OAuth token can't see | Use a PR in a repo the connected GitHub account has read access to |
| Thread Ask modal stuck on "Summarising thread…" | LLM provider unreachable (same as Spotlight failures) — `OPENAI_API_KEY` / `GEMINI_API_KEY` unset, or the configured model id is not enabled for the project | Check backend env vars and `SEARCH_ENGINE["MODEL_CATALOG"]`; the modal surfaces the underlying error in the red alert below the spinner |
| Thread Ask answers "Not authorized to read this thread" | Recording user isn't a member of the underlying chat | Pick a thread in a chat the demo user is part of — Bob's DM, the group channel, or either project channel all work |
| Stale-summary banner never appears after a new reply | Either the parent message wasn't actually persisted (check Network tab), or you're hitting the cached row in the second tab before the poll fires | Wait at least 30 s between posting the reply and expecting the banner; the poll interval is `FINGERPRINT_POLL_MS` in [useThreadAsk.ts](../genos-frontend/src/features/threadAsk/useThreadAsk.ts) |
| Save-as-Chat-Note button shows "Nothing to save yet" | Modal has only a summary so far, no Q&A turns | Ask at least one follow-up question before clicking Save — the saved note layout assumes Summary + Q&A |

---

## 7. Why these specific prompts work

The seeder ([demo_seeder.py](../backend_django/origin/services/demo_seeder.py), with per-language content in `demo_content_en.py` / `demo_content_ja.py`) intentionally writes overlapping context across DMs / tasks / notes / todos so each prompt has at least 2 sources the agent can cite — **and it spreads them across 84 days**, so the answers read as institutional memory rather than a lookup. Examples baked in:

- **Perf budget** (`Lighthouse ≥ 95`, `JS ≤ 120KB`) → Bob's DM thread AND the responsive-nav task's body AND the *v1.0 Public Launch* milestone description AND yesterday's *"Approve perf budget thresholds with Bob"* todo.
- **"Proactive surfacing vs search"** → Alice's DM, the PM thread, the synthesis-methodology task note, and today's *"Reply to Alice about the Q3 bets draft"* todo.
- **framer-motion rejection** → Bob's DM (~8–10 weeks ago), the spike task, the group-channel thread, Carol's DM, today's *"Review framer-motion vs CSS animations spike notes"* todo — **and WRD-2's 4-row activity feed**, which shows the decision being made rather than described.
- **Plausible analytics** → the *"Set up Plausible events tracker"* task AND the matching completed todo from 3 days ago.

The story's spine, in the order it happened — this is the arc worth narrating, and every step is a real row you can open on camera:

| When (approx) | Where | What |
| --- | --- | --- |
| ~11 weeks ago | Bob's DM opens | Unrelated nav work — this is just how old the conversation is |
| ~9–10 weeks ago | Bob's DM | *"What ruled out framer-motion in the end?"* — the question is asked |
| ~9 weeks ago | group channel | The decision in public: responsive-nav PR up, drawer animation in pure CSS, no framer-motion |
| ~9 weeks ago | `WRD-2` filed | The spike task, posted as a card into the Website Redesign channel |
| ~8 weeks ago | Bob's DM thread | The **rationale**: 40KB gzip vs a Lighthouse ≥95 / JS ≤120KB budget — a third of it on one library |
| 8 → 6 weeks ago | `WRD-2` activity rows | Priority bumped to High, then dropped to Low once the answer was known, then Closed |
| ~6 weeks ago | project channel reply | The findings land: the WAAPI prototype at 800 bytes vs framer-motion's 40KB |
| today | a todo | "Review framer-motion vs CSS animations spike notes" |
| now | the visitor's question | *"Why did we rule out framer-motion?"* → cited answer across the DM and the spike |
| now | the visitor's next ask | *"Break the remaining animation work into tasks"* → an approval-gated plan |

⚠️ **Measured, and worth knowing before you narrate it:** the ages above are
approximate on purpose. Every row is anchored to your signin time, so the exact
day-offsets shift by a day or two as the calendar rolls — two seeds on the *same*
day are byte-identical, two seeds a week apart are not. The **order** is fixed by
the seeder and is what the story depends on; don't read exact dates aloud.

Note the group channel confirms the decision (~9w) slightly *before* Bob spells
out the numbers in the DM thread (~8w). That's realistic rather than broken — the
call was made in the open, the arithmetic was explained when asked — but don't
narrate it as "first they discussed, then they announced."

If you change the seeder, walk through this script and update any prompt whose target content no longer exists. Prompts that are **content-dependent** and will break first:

- *"What's the perf budget for the marketing site?"* — depends on the Lighthouse-95 / 120KB literals.
- *"Summarize the customer-interview signal so far."* — depends on the "12 interviews / 8 themes / Dovetail" details.
- *"Why did we rule out framer-motion?"* — depends on the bundle-size phrasing in Bob's DM.
- *Act X's three task tables* — depend on the seeded activity rows and on `WRD-2` / `QRD-8` / `QRD-12` keeping their display ids. Those ids are derived from per-project creation order and are **stable across re-seeds** (verified by seeding twice), so they only change if the blueprints are reordered.

> **Re-verifying this doc after a seeder change.** Most claims here are countable, so don't re-read the blueprint — seed a workspace and read the rows. The primer's counts, Act I's rankings (at `limit=20, min_score_ratio=0.5`, which is what the overlay sends), Act X's feeds, and the JA string ratio were all measured that way. Reading the blueprint is how the previous revision ended up asserting a GM hit that doesn't rank and a perf-budget thread in the wrong channel.
