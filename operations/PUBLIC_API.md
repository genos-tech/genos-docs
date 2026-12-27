# Public API and outbound webhooks

**Status:** shipped 2026-08-02 (genos-api #261–#264; scope, chat and
comment events in #274; the published spec in #275). Readiness plan
item 9 / [`PRODUCT_READINESS_PLAN.md`](./PRODUCT_READINESS_PLAN.md) §4.4.

This is the integrator-facing contract **and** the note to ourselves
about which parts of it we are not free to change. Deploy setup for the
delivery cron is [`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md) §4.18.

**Published documentation** — this file is the internal contract note;
the customer-facing versions are:

| Where                               | What                                         |
| ----------------------------------- | -------------------------------------------- |
| `/developers` on the landing page   | REST + webhooks + realtime, human-readable   |
| `GET /api/public/v1/openapi.json`   | the machine-readable spec, served by the API |
| `genos-sockets/WEBSOCKET_EVENTS.md` | every socket event and the room it goes to   |

The spec is served by the API rather than copied into the frontend, and
has a test that fails when a route is added without documenting it. That
is the only reason a hand-authored document is safe to keep.

Keys and webhooks are created in **Settings → Developer**
(frontend #351), or by calling `/api/v2/api-keys/` and
`/api/v2/webhooks/` with a session JWT.

**MCP** — the same keys also authenticate
`POST /api/public/v1/mcp`, which publishes the Genos agent tools to an
outside AI client so it can read and work tasks directly. It is the one
route here that is **not on every plan**: MCP needs Core or above, while
the REST endpoints below stay available to everyone. It is part of
this contract surface but has its own setup, tool list and protocol
notes: [`MCP_SERVER.md`](./MCP_SERVER.md). One thing to know here: it is
the single route where scope is **not** enforced by `HasRequiredScope`,
because every MCP message is a POST — see that page §5.1.

---

## 1. What is a contract and what is not

| Surface                                 | Stability                                                        |
| --------------------------------------- | ---------------------------------------------------------------- |
| `/api/public/v1/**`                     | **Contract.** Breaking it needs a `v2`.                          |
| Webhook event names (`task.created`, …) | **Contract.** An integrator writes `if event == "task.created"`. |
| Webhook payload field names             | **Contract.** Additive changes only.                             |
| Signature scheme + headers              | **Contract.**                                                    |
| `/api/v2/**`, `/api/v3/**`              | Internal. Changes whenever the client needs it to.               |

One acknowledged exception to the table above: `POST
/api/public/v1/mcp` was made **Pro-and-up** the day after it shipped
(genos-api #287) and widened to **Core-and-up** on 2026-11-07 (MIP-1138; widening
breaks no one). Narrowing who may call a route on a contract surface
is the kind of change §1 says needs a `v2` — it was accepted here
because the route was one day old with no integrators on it, and the
refusal is explicit rather than a behaviour change. Do not read it as a
precedent for the routes below.

The `public` in the path is doing that work. `v2` and `v3` are _our_
surfaces; anything under `/api/public/` belongs to people who are not in
this repository, and the prefix is the standing reminder that breaking
it is different in kind.

Field names are **snake_case** here, unlike the camelCase the app's own
endpoints return. That casing is an artefact of what the web client
wanted; diverging deliberately once beats exporting an accident forever.

---

## 2. Authentication

```
Authorization: ApiKey gnos_xxxxxxxxxxxxxxxxxxxx
```

**`ApiKey`, not `Bearer`.** SimpleJWT owns `Bearer`; sharing the keyword
would mean guessing the credential type from its shape, and a wrong
guess produces a confusing 401 from the wrong authenticator.

Two kinds of key, distinguished by whether a team is attached:

|                           | Acts as                                   | Scoped to                              | Use it for                                                       |
| ------------------------- | ----------------------------------------- | -------------------------------------- | ---------------------------------------------------------------- |
| **Personal access token** | the creating user, with exactly their ACL | nothing — name a `team_id` per request | scripts you run as yourself                                      |
| **Team key**              | still that user                           | one team, always                       | bots and integrations that must outlive one person's involvement |

A team key **ignores** a `team_id` naming a different team; otherwise the
binding would be advisory. The binding covers every route, including the
ones that name an object instead of a team: `GET/PATCH /tasks/<id>/`
answers 404 for a task outside the key's team, and `POST /tasks/` refuses
a `project_id` from another team, even when the key's owner can reach
both. (A personal token still spans its owner's teams; its owner's ACL
is what narrows it.)

**A team key works only while its owner is a member of that team**
(MIP-718). The membership is re-checked on every request, strictly:
`TeamMembers`, not guest or cross-team access. Leaving the team also
revokes the leaver's keys for it (`drop_in_team_access` →
`revoke_team_api_keys`), so the owner's list shows them as gone instead
of live-looking. Personal tokens are left alone, because leaving one team
is no reason to break a script that works in the others. Deleting an
account revokes every key the person held.

**A key authenticates under `/api/public/` and nowhere else**
(MIP-718). Before that, `ApiKeyAuthentication` was in DRF's
`DEFAULT_AUTHENTICATION_CLASSES`, so a key was a full session on every
`v2`/`v3` endpoint, none of which read its scope or team. A leaked
**read-only** key could export the account, delete it, or invite
members. Now the default is JWT only, and `PublicApiView` (which MCP
inherits) is the one view family that names the key class.
`test_api_keys.TestOnlyPublicViewsAcceptAKey` walks every route and fails
if any other view starts accepting a key, however it got there.

Both act as a _person_. There is no non-human principal in Genos — adding
one would mean teaching every ACL check, audit trail and attribution
surface about it — so **a key can never see anything its owner cannot see
in the UI.** Every read goes through the same `scope_guards` helpers the
app uses, deliberately, because a second ACL implementation is how the
two drift apart.

### Creating a key

Session-authenticated (JWT), not key-authenticated: **a leaked key must
not be able to mint further keys, or revoke the ones that would let you
notice.**

```bash
curl -X POST https://api.genosai.dev/api/v2/api-keys/ \
  -H "Authorization: Bearer <session JWT>" \
  -H "Content-Type: application/json" \
  -d '{"name":"CI bot","scope":"write","team_id":"<uuid>","expires_in_days":365}'
```

`scope` is `read` (default) or `write`. `team_id` is optional — omit it
for a personal token; supplying it requires owner/editor on that team.

`allow_destructive` opts a key into tools that can't be undone. Today that
is one MCP tool, `delete_calendar_event` (MIP-723, and
[MCP_SERVER.md](MCP_SERVER.md) §3.3 for why write scope alone isn't
enough). Leaving it out, or sending `null`, means `false`. Only a JSON
boolean is accepted (`"true"` or `1` is a 400), and `true` on a key that
isn't write-scoped is a 400 as well. It is set when the key is minted and
can't be changed afterwards. Responses carry it as `allowDestructive`.

**Every key expires.** `expires_in_days` is an integer from 1 to 365.
Omitting it, or sending `null`, means **90 days**; there is no "never",
and a boolean is a 400 rather than being read as `1`. (Until MIP-718 a
key defaulted to never expiring and could be set to last ten years, so
the keys that leak, the ones pasted into a CI config and forgotten,
were exactly the ones that never stopped working.) Replace any key that
Settings → Developer labels "Never expires — replace it" (made before that
change).

The response carries `key` **once**. Only a SHA-256 hash is stored, so
there is no recovery path; a lost key is re-created, not retrieved.

Revoke with `DELETE /api/v2/api-keys/<id>/`. Revocation is checked on
**every** request, not cached — the point of revoking is that it takes
effect the moment you realise a key leaked.

### The owner's view of team keys

`/api/v2/api-keys/` lists only the caller's **own** keys, so a team key an
editor minted, which acts on the team for up to a year, used to be
invisible to the person accountable for it. The team **owner** now has:

```
GET    /api/v2/team/api-keys/?team_id=<uuid>        every live key bound to the team
DELETE /api/v2/team/api-keys/<id>/?team_id=<uuid>   revoke one of them
```

Both use a session JWT. The list leaves out revoked and expired keys, and
adds `userId`, `userName` and `userEmail` to each entry so the owner can
see who made it. The owner gets this, but editors don't, even though
editors can mint team keys: an editor revoking another editor's
integration is a dispute between peers with no one above them to
appeal to. Anyone but the owner gets 404 (not 403), and so do a
malformed `team_id`, a personal token's id, and another team's key id.
None of those responses say whether the team or the key exists. In
Settings → Developer this is the "Team API keys" section, shown only
when the list call succeeds.

A key stops working immediately when its user is deactivated or deleted,
because the authenticator re-checks `is_active` and `is_deleted` itself.
(That check is _not_ inherited from SimpleJWT — it lives in simplejwt's
`get_user`. Getting this wrong once already cost us a bug on the OAuth
path; see readiness plan §5.4.)

---

## 3. Endpoints

Base: `https://<api host>/api/public/v1`

| Method  | Path           | Scope     |
| ------- | -------------- | --------- |
| `GET`   | `/me/`         | read      |
| `GET`   | `/projects/`   | read      |
| `GET`   | `/tasks/`      | read      |
| `POST`  | `/tasks/`      | **write** |
| `GET`   | `/tasks/<id>/` | read      |
| `PATCH` | `/tasks/<id>/` | **write** |

**Scope is enforced on the HTTP method, not per endpoint.** A read-only
key cannot reach any write path — including one added after this
document was written. New endpoints are safe by default rather than safe
if somebody remembered.

`GET /me/` is the call to make first: it tells you whether the key works
before anything else fails for a subtler reason.

```bash
curl https://api.genosai.dev/api/public/v1/me/ -H "Authorization: ApiKey gnos_..."
```

### Listing tasks

```
GET /tasks/?team_id=<uuid>&project_id=<int>&limit=50&offset=0
```

`team_id` is required for a personal token and ignored for a team key.
Without `project_id` the result is **every project you belong to** — never
the whole team. `limit` caps at 100. The envelope carries
`{tasks, total, limit, offset}`.

### Writing

`PATCH` accepts `title`, `status`, `priority` and nothing else. It is an
**allowlist, not a passthrough**: forwarding arbitrary keys would let
every new model field silently join this contract.

### The monthly task limit

A task made with `POST /tasks/` counts toward the monthly task limit of the
plan of the person who made the key, as a task made in the app or by an AI
tool does (MIP-4115). The month is the UTC calendar month.

At the limit no task is made, nothing is counted, and the answer is `429` with
the app's own body plus `resets_at`:

```json
{
  "error": "You've created all 50 tasks for this month. Upgrade your plan to keep going.",
  "limit_reached": true,
  "used": 50,
  "limit": 50,
  "category": "task_create",
  "resets_at": "2027-01-01T00:00:00+00:00"
}
```

A client tells it from a rate limit (§4) by `limit_reached`. Sending the request
again does not help before `resets_at` or a change of plan. There is no
`Retry-After` header: the wait can be weeks, and many HTTP clients sleep for that
header by themselves. A request with a wrong argument is still a `400` at the
limit. The API has no idempotency key: each `201` is a new task, counted once.

The other REST routes make nothing that has a monthly limit.

---

## 4. Rate limits

**120 requests/minute per KEY** (`PUBLIC_API_RATE`, env-overridable).

Per key rather than per user, so one noisy integration cannot spend
another's budget — and revoking a key frees it. Over the limit is `429`
(not the monthly task limit of §3, whose body has `limit_reached`).

**A daily cap per KEY on REST v1** (`PUBLIC_API_DAILY_RATE`, for example
`3000/day`), off while the variable is unset. It counts per UTC day, beside the
per-minute limit. Over it is `429` with `Retry-After` and a message naming the
daily limit. With Redis down it counts in each process, like the limit above.

> **With Redis down it counts in this process** (MIP-2266): each worker counts
> the key's requests itself, answers `429` past the rate, and logs
> `throttle.cache_unavailable ... action=count_in_process|refuse`. It is a
> safety net during an outage, not a precise limit. The MCP endpoint's
> own plan limits (calls per minute and per day, keys and connected apps per
> person) are separate and are switched by `MCP_TIER_LIMITS_MODE`
> (`off` | `shadow` | `enforce`; shadow only logs `mcp.tier_would_limit`).

---

## 5. Webhooks

### Creating an endpoint

```bash
curl -X POST https://api.genosai.dev/api/v2/webhooks/ \
  -H "Authorization: Bearer <session JWT>" \
  -H "Content-Type: application/json" \
  -d '{
        "team_id": "<uuid>",
        "url": "https://your.app/genos",
        "events": ["task.created", "task.comment_created"],
        "project_ids": [12],
        "channel_ids": []
      }'
```

Owner/editor only, and JWT only. A webhook is a standing instruction to
send this team's data to an address somebody chose, so a leaked API key
must not be able to add an exfiltration target.

The `secret` is returned **once**. Unlike an API key it is stored
_encrypted_ rather than hashed, because we must **use** it to sign each
payload rather than merely verify it.

### The URL is validated, and the rules are not negotiable

Refused: anything that is not `https`, anything with credentials in the
URL, and **anything that does not resolve to a public address** —
private ranges, loopback, and link-local (`169.254.0.0/16`, where cloud
instance metadata lives).

_Every_ resolved address must be public, not merely one of them: a
hostname with both a public and a private A record would otherwise pass
validation and then be delivered to the private one.

Redirects are **refused, not followed**, and DNS is re-checked
immediately before each send — a name that resolved publicly at
configuration time can resolve privately later.

This is not bureaucracy. The API runs inside a private network with
reachable neighbours (Postgres, Redis, OpenSearch, the sockets and
collab services, cloud metadata). Without these rules, "webhook" is a
request to make an outbound POST from inside that network to any address
a customer names.

**So `http://localhost:3000/hook` will be refused during development.**
Use a tunnel that terminates TLS on a public hostname.

### Events

| Event                  | Fires when                                    | Scoped by |
| ---------------------- | --------------------------------------------- | --------- |
| `task.created`         | a task is created                             | project   |
| `task.updated`         | a task's fields change                        | project   |
| `task.completed`       | a task's status becomes `Closed` or `Deleted` | project   |
| `task.rejected`        | a task's status becomes `Rejected`            | project   |
| `task.comment_created` | someone comments on a task                    | project   |
| `message.created`      | a chat message is posted                      | channel   |

**One event per task per user action**, not one per changed field and
not one per database write. Creating a task writes the row up to three
times internally (`root_task_id`, the milestone bridge); those are
collapsed, with `created > completed = rejected > updated` precedence, so a
create never also announces an update. An endpoint gets `task.rejected` only
if it subscribes to it.

Placeholder rows from the empty create form (`is_init_task`) never emit —
an integrator must not see a task that does not exist yet.

`message.created` fires from one place only: the endpoint genos-sockets
proxies every send through. It is deliberately not a hook on "a Message
row was written", because task comments are mirrored into their project
channel as Message rows — you get `task.comment_created` for those, not
a second `message.created` exposing how comments happen to be stored.

**`activity.created` is not a webhook event and will not become one.**
It is recipient-scoped: one row per person notified. A subscriber would
receive N copies of one message and have to de-duplicate them. It is
available on the WebSocket, where per-recipient delivery is the point —
see `genos-sockets/WEBSOCKET_EVENTS.md`.

### Scope: which objects you hear about

Subscribing to an event type does not have to mean the whole team. An
endpoint carries two filters, and **they deliberately mean opposite
things when empty**:

```
project_ids: []          → every project its maker is in   (a filter, left unset)
project_ids: [12, 15]    → only those projects

channel_ids: []          → NO channel         (an allow-list, left empty)
channel_ids: ["<uuid>"]  → only those channels
```

**An endpoint sends what the person who made it may see.** Task and
comment events come from the projects that person is a member of, messages
from the group chats they are in. It is asked at every event, so leaving a
project or chat stops its events. Naming one they are not in is answered
like an id that does not exist.

**It sends only while that person manages the team.** When they leave it,
or are no longer its owner or an editor, their endpoints are paused
(`is_active: false`, `disabled_at` set, `webhook.paused` in the security
log) and the team owner gets a mail. A paused endpoint stays off: someone
who manages the team adds it again.

Task events default to all of those projects. **Chat does not, and
cannot.** A chat payload
carries what people actually wrote, and a webhook is configured by one
admin on behalf of everyone who talks in that channel — "every
conversation in the team, including ones created after you subscribed"
is not something anyone can meaningfully consent to. So
`message.created` requires an explicit `channel_ids`, and a request
without one is a 400.

**Direct messages can never be subscribed to.** A group channel has
visible, shared membership; a private one-to-one does not, and whoever
configures the webhook usually is not in it. Naming a DM is rejected at
subscribe time, and refused again at emit time — the two guard different
mistakes: one keeps a DM out of the outbox, the other keeps its text out
of the code path at all.

A task with no project (project deletion is `SET_NULL`) reaches no
endpoint: nobody is a member of its project.

#### Chat payload

```json
{
  "id": 8412,
  "channel_id": "c0f39cee-…",
  "channel_kind": 2,
  "channel_title": "Engineering",
  "team_id": "…",
  "author_id": "…",
  "body_text": "Deploy is green, shipping it",
  "thread_root_id": null,
  "is_thread_reply": false,
  "created_at": "2026-08-02T04:31:00+00:00"
}
```

`body_text` is the plain-text projection, not the BlockNote `body`
array. The array is an editor format whose inline node types change —
custom emoji and GIFs each added one — so publishing it would make an
internal schema into a public contract.

### Payload

```json
{
  "id": 1234,
  "display_id": "PRJ-12",
  "title": "Ship the thing",
  "status": "Open",
  "priority": "High",
  "project_id": 7,
  "team_id": "…",
  "assignee_id": "…",
  "reporter_id": "…",
  "due_date": "2026-08-09",
  "created_at": "2026-08-02T01:00:00+00:00",
  "updated_at": "2026-08-02T01:00:00+00:00"
}
```

Same field names as `GET /tasks/<id>/`, on purpose: someone reading the
API and someone receiving a webhook should be looking at the same object.

### Headers and signature verification

| Header              |                                            |
| ------------------- | ------------------------------------------ |
| `X-Genos-Event`     | e.g. `task.created`                        |
| `X-Genos-Delivery`  | delivery UUID — use it to de-duplicate     |
| `X-Genos-Timestamp` | unix seconds, **inside the signed string** |
| `X-Genos-Signature` | `sha256=<hex>`                             |

The signature is HMAC-SHA256 over `<timestamp>.<raw body>`.

**Verify against the raw bytes**, before any JSON parse-and-re-serialise —
re-encoding changes the bytes and the signature will not match.

```python
import hashlib, hmac, time

def verify(secret: str, headers, raw_body: bytes, tolerance=300) -> bool:
    ts = headers["X-Genos-Timestamp"]
    if abs(time.time() - int(ts)) > tolerance:
        return False                      # reject replays
    expected = "sha256=" + hmac.new(
        secret.encode(), f"{ts}.".encode() + raw_body, hashlib.sha256
    ).hexdigest()
    return hmac.compare_digest(expected, headers["X-Genos-Signature"])
```

Use a constant-time compare, and **check the timestamp** — that is why it
is in the signed string. (Our own _inbound_ GitHub verifier signs the
body alone and has no replay window; we deliberately did not export that
flaw to the people we ask to trust these signatures.)

### Delivery semantics

**At-least-once.** Deduplicate on `X-Genos-Delivery`.

Deliveries go through a durable outbox drained about once a minute, so a
receiver being down loses nothing — that is the normal case, not the
exception, which is why this is not an inline POST. Treat the interval as
best-effort: it is a dispatcher's schedule, not a latency guarantee.

Retries back off exponentially: **1m, 2m, 4m, 8m, 16m**, then the
delivery is marked `FAILED`. Any 2xx is success; a redirect is not.
Timeout is 10s.

After **10 consecutive failures the endpoint is disabled** and stops
receiving anything until re-created. A long-dead URL should not consume
delivery budget forever.

---

## 6. What is deliberately not here yet

- **Delivery log UI.** `WebhookDelivery` rows carry `last_status_code`
  and `last_error`, but there is no way for a customer to read them —
  the first thing an integrator asks for when a delivery goes missing.
- **Per-endpoint event editing.** Endpoints are create/delete only, so
  changing a scope means recreating the endpoint — and therefore
  rotating its signing secret, which is worse than it sounds.
- **Note and project events.** No emit points.
- **Account-level audit log** (readiness plan §5.2): key creation and
  webhook creation are both events it should record, and it does not
  exist.
