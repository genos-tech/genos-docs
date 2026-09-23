# MCP server — Genos tools, published to outside agents

**Status:** genos-api #285 (endpoint), on top of #282 (markdown task
bodies), #283 (`ts_updated_at` on tool writes) and #284 (comment
notification parity). Roadmap item **G4** in
[`../spotlight/GENOS_CAPABILITY_ROADMAP.md`](../spotlight/GENOS_CAPABILITY_ROADMAP.md) §8.

Genos speaks [MCP](https://modelcontextprotocol.io) at
`POST /api/public/v1/mcp`, authenticated with the same API key as the
rest of the public API. An AI coding agent connected to it reads and
works your Genos tasks directly.

## 1. The point

The loop this removes:

1. Write a milestone and its tasks in Genos.
2. Set one to WIP.
3. **Copy the description out of Genos and paste it into the agent.**
4. The agent works. You update the task by hand afterwards.

Step 3 is the whole problem, and step 4 is the reason things go stale.
With MCP the agent does both itself: it reads the task, implements it,
opens the PR, comments the link back on the task, and closes it. **You
fill in the description; that is the interface.**

That also sets where the effort goes. A task description is now a spec
handed to a machine, so the things that make specs good — acceptance
criteria, the file you think it lives in, what "done" means — pay off
directly. #282 exists because of this: descriptions used to arrive
flattened, with checkboxes and code fences reduced to prose.

---

## 2. Setup

> **MCP needs the Pro plan or above.** Everything else in the public API
> — REST, webhooks, the realtime stream — is on every plan. If your
> workspace is on Free or Core, `tools/list` answers `403` with a
> message saying so; upgrading makes the existing connection start
> working with no change on your side.

### 2.1 Create a key

**Settings → Developer** in Genos. Two decisions:

| Decision | Take it this way |
| --- | --- |
| **Scope** | `write` if you want the agent to set status and comment back — which is the point. A `read` key still works for everything else. |
| **Team binding** | Bind it to a team. A personal token works but has to name a team in the URL (§2.3). |

Keys are shown once. `gnos_…`, stored as a SHA-256 hash.

### 2.2 Connect the client

```bash
claude mcp add --transport http genos \
  https://api.genosai.dev/api/public/v1/mcp \
  --header "Authorization: ApiKey gnos_..."
```

Then `/mcp` in Claude Code lists the tools. Locally, the URL is
`http://localhost:8890/api/public/v1/mcp`.

Any MCP client works — nothing here is Claude-specific — but Claude Code
is what it has been verified against end to end.

### 2.3 If you used a personal token

Append the team:

```
https://api.genosai.dev/api/public/v1/mcp?team_id=<uuid>
```

A person can be in several teams, so the key cannot infer one. A
**team-bound** key ignores the parameter entirely — letting a key name a
different team would make the binding advisory.

### 2.4 Check it

```bash
curl -s -X POST https://api.genosai.dev/api/public/v1/mcp \
  -H "Authorization: ApiKey gnos_..." \
  -H 'content-type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | jq '.result.tools[].name'
```

---

## 3. The tools

14 of the 57 in the agent registry. The cut is deliberate: every tool
costs the connected agent context on **every** request it makes, and
most of the 57 answer questions Genos's own assistant gets asked ("who
closed the most tasks last sprint"), not questions something
implementing a task has.

| Tool | Does |
| --- | --- |
| `get_task` | One task in full — description, status, assignee, comments |
| `list_my_tasks` | The caller's own queue, most urgent first |
| `list_tasks` | Filter by project, milestone, status, priority, assignee, overdue |
| `list_projects` | Projects, with the ids and codes other tools take |
| `list_milestones` | Milestones in a project, with progress |
| `get_milestone_summary` | One milestone in depth — its tasks and what remains |
| `get_task_blockers` | What a task is waiting on |
| `search_workspace` | Semantic search over tasks, notes, chat, todos |
| `get_note` | A note's full body |
| `get_current_user` | Who the key acts as |
| `get_team_members` | Members and their ids |
| **`update_task`** | Status, title, description, priority, effort, due date |
| **`add_comment`** | Comment on a task — how the agent reports back |
| **`create_task`** | Split discovered work into its own task |

The three in bold write and need a **write-scoped** key. A read-only key
is not shown them at all, and is refused with an actionable message if it
asks for one anyway (a client may be working from a cached list).

### 3.1 Naming a task

`get_task`, `update_task`, `add_comment` and `get_task_blockers` all
accept any of:

```
PRJ-123                                          the display id
https://app.genosai.dev/workspace/…/task/2923    a pasted URL
2923                                             the raw id
```

Numeric ids are the one form nobody has to hand. Resolution is
**team-scoped** — `PRJ-123` is only unique within a team, and resolving
across teams would be a quiet ACL hole.

### 3.2 What the agent may see

Exactly what you may see. Every tool enforces its own ACL against the
key's user, using the same `scope_guards` helpers the app uses — MCP adds
no second, laxer path. A task in a project you are not a member of comes
back as a permission error even when its display id resolves.

---

## 4. Using it

Say what you would say to a colleague:

> "Work on PRJ-142."
> "What's in the auth milestone, and what's blocked?"
> "Pick up my highest-priority open task."

A worked loop, verified end to end against a live stack:

1. `get_task PRJ-161` — reads the description, checklist and code fences
   intact.
2. `update_task` → status `WIP`.
3. …the agent implements and opens a PR…
4. `add_comment` → the PR link. It lands in the task's thread and
   notifies the assignee (#284).
5. `update_task` → status `Closed`.

Writes show up in the Genos activity feed **with your name as the
actor** — the key is you, and the audit trail says so.

---

## 5. Protocol notes

Worth recording, because the spec moved recently and the shape here is
not the one most references describe.

**MCP split into two eras at revision `2026-07-28`.** That revision
**removed** the `initialize` handshake, protocol-level sessions, and the
standalone GET stream. Version and capabilities now travel in each
request's `params._meta`. Anything up to `2025-11-25` still handshakes.

**Genos answers both**, and which one a client picks changed under us:

- **Modern is what connects today.** Claude Code **2.1.236** opens with
  `server/discover` at `2026-07-28` and, seeing that version supported,
  never sends `initialize` at all.
- **Legacy is still what older clients send.** Claude Code 2.1.201 sends
  `initialize` at `2025-11-25`, then `notifications/initialized`, then a
  GET for the removed stream (it accepts the `405`), then `tools/list`.

Both transcripts were captured off the wire against a probe server and
are replayed as tests. The modern path was written as fall-forward
insurance — the spec's compatibility matrix has one broken cell, a modern
client against a legacy-only server, with no client-side fallback — and
it became the live path **within one minor client version**. Worth
knowing before assuming which branch your traffic takes.

**Stateless, single JSON response, no SSE.** The API runs gunicorn
`gthread` with 8 threads and `--max-requests 1000`: a held-open stream
would hold one of eight slots and then be killed mid-flight on recycle.
No session ids are minted or echoed.

Deliberately not implemented: sessions, resumable streams, MRTR /
`inputRequests`, `subscriptions/listen`, `x-mcp-header`, pagination.
None of it serves this loop.

### 5.1 `tools/list` must carry cache hints on the modern era

**Status:** genos-api #347.

`2026-07-28` made `tools/list` a *cacheable* result, which adds two
required fields to it — `ttlMs` and `cacheScope`. Clients validate them
as a pair, and a missing pair fails in a way that reads like anything but
a schema problem: **the server shows as `Connected` with zero tools.**
Claude Code 2.1.236 reports

```text
Invalid result for tools/list:
  path ["ttlMs"]:      expected number, received undefined
  path ["cacheScope"]: expected one of "public"|"private"
```

Genos sends `ttlMs: 0` and `cacheScope: private` — don't store this. Both
values are load-bearing, not timidity: the visible tool set depends on the
key's **scope**, so a shared entry would be wrong for whoever asked
second, and on `AGENT_DISABLED_TOOLS`, a kill switch a cached list would
keep contradicting. Raise the TTL only once the list stops depending on
the caller.

The hints go on `tools/list` alone. They are only in the schema for
results the spec calls cacheable, so stamping them onto `ping`,
`server/discover` or `tools/call` would invent fields — and a tool call
is a side-effecting answer that must never be replayed from a cache.
Legacy results carry neither field, since its schema has no such thing.

### 5.2 Scope is enforced per tool, not per method

Everywhere else in the public API, `HasRequiredScope` keys read-vs-write
on the **HTTP method**, so a new endpoint inherits the rule instead of
having to remember it.

**MCP is all-POST.** `tools/list` and a read-only `tools/call` are POSTs
too, so inheriting that rule unchanged would 403 a read-scoped key on
every request it ever makes, including pure reads. Scope is therefore
checked per *tool*, in `views/public/mcp/tools.py`, which is the only
place that knows whether a given message writes.

This gives up the safe-by-default property, so it is re-proven directly
in `test_mcp_endpoint`. There is also no "new endpoint" to forget: one
view, one dispatcher, and a write tool cannot reach the registry without
passing the check.

### 5.3 Access is a plan capability; writes are a key scope

Two different gates, deliberately, because they answer different
questions.

**Can this workspace use MCP at all?** — the plan. `mcp_enabled` in
`TIER_QUOTAS`, **Pro and above**. Checked once in `McpView._context`,
which is the single point both `tools/list` and `tools/call` pass
through, so neither can be reached without it.

`initialize`, `ping` and `server/discover` stay open on every plan. They
carry no workspace data, and answering them lets the client finish its
handshake and *show* the upgrade message — a client refused at
`initialize` reports a bare connection failure instead.

The check **fails open** (`get_mcp_enabled` defaults to `True`), like
every capability key except `digest_cadence`. That looks wrong for a
paid gate until you weigh the two failures: a Pro user whose agent dies
mid-task during a Redis incident loses work and files a ticket; a Free
user who briefly reaches MCP costs a few tool calls. `digest_cadence`
fails closed because its doubtful action — sending an unsolicited email
— cannot be taken back. Answering a tool call can.

**May this key write?** — the API key's scope, not the agent tier ladder
(`tool_tiers.disabled_tools_for_level`), which governs what *Genos's own
LLM* may do autonomously. See §5.2 for why scope cannot be read off the
HTTP method here.

Note the asymmetry with REST, which is intended: `POST
/api/public/v1/tasks/` has **no** tier gate, so a Free workspace can
still automate Genos — it just cannot hand the workspace to an AI agent.
The refusal message says so, because someone told "your plan doesn't
include this" will otherwise assume their key is dead.

Quotas still apply on top of both: they are checked **inside** the tool
bodies, so direct invocation cannot bypass them.

---

## 6. Operations

| Concern | Where |
| --- | --- |
| **Rate limit** | `PublicApiThrottle`, 120/min per key, shared with the rest of the public API. Fails **open** on a Redis outage. |
| **Kill switch** | `AGENT_DISABLED_TOOLS` hides and refuses a tool here too — it names registry tools, so switching one off means everywhere, not just in the Genos UI. |
| **Cost attribution** | Calls run inside `metered_request(surface="mcp")`, so `search_workspace`'s embedding spend lands on the team's ledger instead of `unattributed`. Filter `AiRequestCost` on `surface="mcp"` to see what an integration costs. |
| **Spec** | `GET /api/public/v1/openapi.json` documents the route; a test fails if it is added without documenting it. |

### 6.1 Troubleshooting

| Symptom | Cause |
| --- | --- |
| `401` on every call | Key revoked, expired, or the header is missing the `ApiKey` scheme. |
| `400`, "team_id is required" | Personal token with no `?team_id=` on the URL (§2.3). |
| `404`, "Team not found" | The key's user is no longer a member of the team it names. A key outlives the membership that justified it — the check runs per request. |
| Write tools missing from `/mcp` | Read-scoped key. Mint a write key; the read one keeps working for reads. |
| "Connected" but **no** tools, `Invalid result for tools/list` naming `ttlMs` / `cacheScope` | The server answered a modern `tools/list` without its cache hints (§5.1). Fixed server-side; a deploy predating that fix does this to any client on `2026-07-28`. Nothing to change on your side. |
| "Connected" but no tools, no error shown | Same shape as above — run the `curl` in §2.4 and compare against §5.1. `claude mcp list` prints the validation error that `/mcp` may not. |
| `403` with an Origin message | A browser is calling it. Real MCP clients send no `Origin`; the check exists for DNS rebinding. |
| `403` saying the plan doesn't include MCP | The workspace is on Free or Core. Upgrade under Settings → Plan & Usage; the connection needs no change. REST keeps working meanwhile. |
| Tool returns a permission error | The key's **user** cannot see that task. Same ACL as the UI (§3.2). |

---

## 7. What is deliberately not here yet

- **OAuth.** API keys are right for v1. OAuth matters when a third party
  connects on a user's behalf rather than you connecting your own agent.
- **Chat and note writes.** Read-only for both today. Worth adding once
  usage shows what is actually missing rather than guessing.
- **The other 43 registry tools.** Same reason — the cost of a tool is
  paid on every request, so they earn their way in.
- **An API key is broader than this endpoint.** `ApiKeyAuthentication` is
  a global authentication default, so a key also authenticates the
  internal `/api/v2/` surface, not only `/api/public/`. Pre-existing,
  unrelated to MCP, and worth its own security PR — but it means an MCP
  key grants more than this page describes.
