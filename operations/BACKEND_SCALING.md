# Scaling the Backend

Practical reference for raising throughput on `backend-django` and
`backend-flask` when current capacity stops being enough. The optimization
pass that landed in early 2026 (Redis cache, gunicorn `gthread`, composite
indexes, query refactoring) was deliberately sized to "1 instance of each
service is plenty for now." This doc covers what to change, in what order,
and **which scripts/files need to be edited at each step**.

It does *not* cover what was already shipped — see [RAILWAY_DEPLOY.md](RAILWAY_DEPLOY.md)
for the current single-instance deploy procedure.

---

## Current state (baseline)

| Service          | Process model                                              | Concurrency      | Notes |
|------------------|------------------------------------------------------------|------------------|-------|
| `backend-django` | gunicorn, `--workers 1 --worker-class gthread --threads 4` | 4 requests       | psycopg2-safe; 1 process, 4 OS threads |
| `backend-flask`  | `python app.py` → `socketio.run()` with `async_mode=gevent`| ~1000 greenlets  | 1 process; gevent handles I/O concurrency cooperatively |
| `Redis`          | Railway plugin                                             | shared           | Backs Django cache; **not yet** wired to Flask SocketIO |
| `Postgres`       | Railway plugin                                             | direct           | `CONN_MAX_AGE=600`, `CONN_HEALTH_CHECKS=True` |
| Replicas         | 1 each                                                     | —                | No horizontal scaling yet |

**Current ceiling** (rough, depends on workload mix):
- Django: ~30-50 req/sec sustained on the hottest paths (heartbeat, message send) thanks to caching + indexes. CPU saturates one core first.
- Flask: gevent comfortably holds 1-2k concurrent WebSocket connections per process; message-handler latency dominates throughput, not connection count.
- Single PG instance: ~80-100 active connections before contention (Railway default `max_connections=100`).

---

## Signals: when to move to the next stage

Watch these in Railway → Service → Metrics:

| Signal                                                | Likely fix                  | Stage |
|-------------------------------------------------------|-----------------------------|-------|
| Django p95 > 500ms, CPU < 60%                         | More gthread threads        | 1     |
| Django CPU > 80% sustained                            | More gunicorn workers       | 2     |
| Flask `app.py` CPU > 80%                              | Switch to gunicorn (1.2); multi-worker (2.2) needs 1.3 + a handshake-affinity fix first | 1→2 |
| Container RAM hits cap                                | Replicas, not more workers  | 3     |
| `pg_stat_activity` rows > 80 of `max_connections`     | PgBouncer between app & PG  | 2/3   |
| Postgres CPU > 80% on reads                           | Read replica + router       | 4     |
| Frequent worker restarts (`SIGKILL`/OOM)              | Profile memory; bump tier   | any   |

Run this when triaging connection issues. It runs inside the container, over
the private network. `railway connect Postgres` needs the public TCP proxy,
which should be off ([`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §5). The api
image has no `psql`, so ask Django:
```bash
railway ssh --service backend-django "python manage.py shell -c \"
from django.db import connection as c; k = c.cursor()
k.execute('SELECT state, count(*) FROM pg_stat_activity GROUP BY state'); print(k.fetchall())
k.execute('SHOW max_connections'); print(k.fetchone())\""
```

---

## Stage 1 — Vertical scaling (in-process)

Smallest changes, biggest immediate win. **No replicas, no new services.**

### 1.1 Bump Django thread count

File: [`backend_django/Dockerfile`](../backend_django/Dockerfile)

Change the `--threads` flag. Memory cost is negligible — each thread is a
few MB of stack.

```diff
-  --workers 1 \
+  --workers 1 \
-  --threads 4 \
+  --threads 8 \
```

Then `railway redeploy --service backend-django --yes`.

**Watch:** Django CPU % after the change. If still under 60% and latency
still high, the bottleneck is downstream (PG, OpenSearch) — go to 2.x.

### 1.2 Switch Flask from `python app.py` to gunicorn

File: **the start command** (`genos-sockets/railway.toml`, and genos-platform
`.railway/railway.ts`), not the Dockerfile's `CMD`. Railway builds this service
from `genos-sockets/Dockerfile` (read 2026-11-29, MIP-2635) but the stored
`startCommand = "python app.py"` overrides its `CMD`, so editing the `CMD`
alone is a no-op in production; change the start command instead (and
update the Dockerfile too, for anyone running it directly). Today the Flask
service runs `python app.py` which calls `socketio.run()` — convenient for
dev, less robust for prod (no graceful reload, no `--max-requests` worker
recycling, harder to swap worker counts).

Change `[deploy] startCommand` in `railway.toml` — it's a single TOML string,
so the multi-line form above can't be pasted as-is:

```toml
[deploy]
startCommand = "gunicorn --bind 0.0.0.0:$PORT --workers 1 --worker-class geventwebsocket.gunicorn.workers.GeventWebSocketWorker --worker-connections 1000 --timeout 60 --keep-alive 5 --max-requests 5000 --max-requests-jitter 500 app:app"
```

Required Pipfile additions. `gevent` and `gevent-websocket` are already
there from the earlier optimization pass; **`gunicorn` is not** — it is in
neither `Pipfile` nor `Pipfile.lock`, and not importable in the running
image (verified 2026-08-13). Add it and re-lock:
```
gevent = "*"
gevent-websocket = "*"
gunicorn = "*"
```

The `geventwebsocket` worker class is the only gunicorn worker that
correctly speaks the Socket.IO WebSocket upgrade. Plain `gevent` worker
breaks `/socket.io/` traffic.

### 1.3 Wire Redis to Flask SocketIO (gates Stage 2)

File: [`backend/app.py`](../backend/app.py:1)

Adds Redis as a message queue so future workers can broadcast across
processes. **`message_queue` and `REDIS_URL` appear nowhere in
genos-sockets today** (grepped 2026-08-13, zero hits in the tree) — this
stage is the change that would introduce both, so everything below is a
prospective failure mode, not a current one. **It is not safe to ship as
written.** `redis` is in neither `backend/Pipfile` (the sockets repo's
Pipfile) nor `backend/Pipfile.lock`, and is not importable in the image
(verified 2026-08-13), so `message_queue=` swaps the in-process manager
for `RedisManager`, which connects lazily: the process boots, `/health`
stays 200 and sockets still connect, but every cross-process publish
fails and is swallowed by `RedisManager._publish` (bare `except
Exception`, two attempts → **two** ERROR lines per emit, `Cannot publish
to redis... retrying` then `... giving up`; the first is not a recovery).
Local fan-out is unaffected — `PubSubManager.emit` calls `_handle_emit`
before `_publish`, so clients on the same process still receive
everything (measured in the pinned image 2026-08-13, python-socketio
5.16.3 / Flask-SocketIO 5.6.1). Only **cross-replica** propagation is
lost, which is invisible while one process is serving and shows up only
once 2.2 or 3.1 lands. Add `redis = "*"` to **`genos-sockets/Pipfile`**
(not `backend/Pipfile` — a 139-byte dead stub left behind by the monorepo
split, empty `[packages]` table, unrelated to this service's real
dependencies) and re-lock in the same change. That Pipfile pins
`flask-socketio = "*"`, so an ordinary re-lock can move both the
construct-vs-raise boundary and the local-delivery ordering with no
signal — re-verify the behaviour above after any re-lock.

```diff
 socketio = SocketIO(
     app,
     async_mode=_ASYNC_MODE,
+    message_queue=os.environ.get("REDIS_URL"),
     cors_allowed_origins=Config.CORS_ORIGINS,
     manage_session=True,
 )
```

Add the env var on Railway:
```bash
railway variables --service backend-flask \
  --set "REDIS_URL=${{Redis.REDIS_URL}}"
```

> Flask-SocketIO will **not** fail at startup if `message_queue` is set but
> Redis is unreachable — or if the `redis` package is missing entirely.
> `RedisManager` connects lazily, so the process boots, `/health` returns
> 200 and sockets connect (measured in the pinned image 2026-08-13,
> python-socketio 5.16.3 / Flask-SocketIO 5.6.1). What you get instead is
> log noise: **two** ERROR lines per failed emit — `Cannot publish to
> redis... retrying` then `... giving up`, and the first is not a recovery
> — plus a listener thread logging ERROR forever with backoff capped at
> 60s. CI won't catch it, but not because CI is thin: it runs an import
> smoke (`python -c "import app"`) **and** the full pytest suite (400+
> tests as of 2026-08-13). Neither exercises `message_queue` — no test in
> the sockets repo references `message_queue` or `REDIS_URL`. Local
> compose won't catch it either: the `sockets` service in
> `genos-platform/docker/docker-compose.yml` gets no `REDIS_URL`.
> So sequence it concretely: ship the `Pipfile` + `app.py` change
> together, and set `REDIS_URL` on `backend-flask` only once a Redis
> service is actually reachable. Until then leave the variable unset or
> `""` — falsy, which keeps the in-process manager (verified 2026-08-13).
> Verify with a real cross-worker broadcast between two clients, never
> with a health check.

---

## Stage 2 — More workers per container

Once one worker saturates a CPU core, add more workers. Memory cost is
linear (~150-200 MB per Django worker, ~80-100 MB per Flask worker).
A typical Railway container ($5/mo) holds 4-6 workers comfortably.

### 2.1 Django: bump `--workers`

File: [`backend_django/Dockerfile`](../backend_django/Dockerfile)

```diff
-  --workers 1 \
+  --workers 4 \
```

Combined with `--threads 8` from Stage 1.1 → 32 concurrent requests per container.

### 2.2 Flask: bump `--workers` (only after 1.3 is shipped, AND a handshake-affinity fix below)

File: **`genos-sockets/railway.toml`** — same reason as §1.2: whatever
`--workers` value is live in production lives in `[deploy] startCommand`,
which is what Railway actually runs, not the Dockerfile `CMD`. Bump it there
(and mirror the change in the Dockerfile for local/compose):

```diff
-  --workers 1 \
+  --workers 4 \
```

**Sticky sessions caveat.** Socket.IO's HTTP long-polling fallback
requires consecutive HTTP requests from the same client to land on the
same worker process during the initial handshake. Three options — but
option 1 needs a client **and** a server change before it is even safe to
set, and option 2 does not solve the handshake at all, which leaves
option 3 as the only drop-in:

1. **Force the WebSocket transport — three steps, in this order: two
   prerequisites, *then* the flag. The flag on its own is an
   outage.** With `transports: ['websocket']` set
   client-side the long-polling phase is skipped and sticky sessions are
   unnecessary. **No call site sets it today** — `transports` appears
   nowhere in `genos-frontend/src` (grepped 2026-08-13, zero hits), so
   every client polls first. But setting it and nothing else **breaks auth
   on both namespaces**: all three `io()` sites carry the JWT only in
   `extraHeaders`, and in a browser engine.io-client discards those
   headers on the websocket transport — `BaseWS.doOpen` assigns
   `opts.headers = this.opts.extraHeaders`, but `WS.createSocket` forwards
   `opts` to the `WebSocket` constructor **only** under `isReactNative`;
   otherwise it calls `new WebSocketCtor(uri, protocols)` and the headers
   are dropped (read from `engine.io-client` 6.6.3 / `socket.io-client`
   4.8.1 in `genos-frontend/node_modules`, 2026-08-14).

   Server-side the two namespaces then fail *differently*, and neither
   failure is a clean error — expect this asymmetry rather than a uniform
   refusal:
   - **`/v3` hard-refuses.** Its connect handler calls `disconnect()` and
     `return False` on a missing `Authorization`.
   - **The default (legacy) namespace connects anyway, then goes deaf.**
     Its missing-token path is `emit("auth_error", …)` followed by a bare
     `return` — and `None` is not a refusal: python-socketio only rejects
     on `if success is False`, so the socket stays open, having joined none
     of its user/team/project rooms (verified in the pinned image,
     Flask-SocketIO 5.6.1 / python-socketio 5.16.3).

   There is no query or `auth` fallback on either. So the prerequisites
   come first:
   1. Move the credential off the handshake header. The two candidates are
      **not** interchangeable, and the difference decides step 2. Also
      update the test that pins the current shape —
      `genos-frontend/src/__tests__/useChannelServiceBootstrap.test.ts`
      asserts `opts.extraHeaders.Authorization`, and `frontend-test` is a
      required check, so step 1 does not merge without it:
      - **A query param** is readable as `request.args` at *every* later
        event (the handshake query string is fixed for the connection's
        lifetime), so it is the only form that step 2 can satisfy
        directly. The plumbing already exists — the handshake carries
        `userId`/`teamId` in `request.args` today. Cost: a JWT in a query
        string is written to the access logs of every hop that records
        request lines — the Railway edge, the sticky proxy option 3 adds,
        Cloud Run request logs — where the header form never appeared. If
        you take this route, keep the token short-lived.
      - **socket.io `auth: { token }`** keeps the credential out of URLs,
        but it reaches the **connect handler only**: Flask-SocketIO passes
        `auth` just for the `connect` event (`_handle_event`: `if message
        == 'connect': auth = args[1] …`), while every other event rebuilds
        its context from the handshake environ, where the auth payload
        does not exist (verified in the pinned image, Flask-SocketIO
        5.6.1). Choosing it therefore adds work: verify once at connect
        and stash the resulting identity per `sid` server-side, then have
        the per-event sites read that store.
   2. Add a server-side read for it in **both** connect handlers *plus*
      the other **38** `request.headers.get("Authorization")` sites (40
      total, see §3.2 — every event re-reads the handshake header).
   3. Only then set `transports: ['websocket']` on the three `io()` sites
      — `src/hooks/common/useWebSocket.ts`,
      `src/services/channel/useChannelServiceBootstrap.ts` and
      `src/features/admin/components/joinTeamFrom.tsx` (there is no
      `socket.ts`; `services/channel/socketRouter.ts` only routes events)
      — and mirror it in the integrator-facing sample at
      `src/lp/DevelopersPage.tsx`, which prints the same header-based
      `io()` call for third parties and would otherwise keep them polling.

   Note what you give up even after all that: forcing the upgrade removes
   the polling fallback on networks that block WebSockets.
2. **Single worker per container, multiple replicas (Stage 3).** Each
   container has exactly one Flask process — but that alone does **not**
   buy handshake affinity. A single upgraded WebSocket is one TCP
   connection and stays on the replica that accepted it, but nothing on
   the platform pins the Socket.IO `sid`, and a polling handshake is
   several separate HTTP requests: a poll whose `sid` was created on
   another replica is answered `400 "Invalid session <sid>"` and the
   client re-handshakes, each flap re-running the `/v3` connect handler's
   Django fan-out. So N>1 is blocked by **two independent** things: the
   missing message queue (§1.3 — an emit on replica A never reaches
   clients on replica B, silently) *and* `sid` affinity. Option 2 fixes
   neither; what it buys is process-count simplicity.
3. **Run nginx / a sticky-session proxy in front of gunicorn.** With
   option 1 gated on a client *and* server auth change and option 2
   buying no handshake affinity, this is the only path that fixes the
   handshake without touching the client. The proxy must pass the original
   handshake headers through unmodified (§3.2) or it removes the JWT that
   every subsequent event depends on.

**A foreign `sid` is not a CORS failure.** A polling GET carrying a `sid`
the receiving process doesn't know is answered `400 "Invalid session
<sid>"` **with** `access-control-allow-origin` and
`access-control-allow-credentials`, and a preflight with a bogus `sid`
still returns `200` plus the full header set — the OPTIONS branch never
inspects the `sid` (both measured against `app.genosai.dev` 2026-08-13).
So the N>1 symptom to look for is a CORS-clean `400 Invalid session` plus
re-handshake churn, *not* a missing `Access-Control-Allow-Origin` header;
for the failures that really do strip CORS headers see
[RAILWAY_DEPLOY.md](RAILWAY_DEPLOY.md) → "CORS / WebSocket blocked".

### 2.3 Postgres connection accounting

Django workers × threads = max concurrent DB connections per container.

| Config                            | Connections per container |
|-----------------------------------|---------------------------|
| 1 worker × 4 threads (current)    | 4                         |
| 1 worker × 8 threads (Stage 1.1)  | 8                         |
| 4 workers × 8 threads (Stage 2.1) | 32                        |
| 4 replicas × 4 workers × 8 threads (Stage 3) | 128                |

Railway's default Postgres allows `max_connections=100`. The Stage 3
column above already exceeds it. Two mitigations:

**Quick fix:** raise `max_connections` on the Postgres service. Click
"Configure" on the Postgres plugin → set `max_connections=200` or `300`.
Each connection costs ~10 MB of RAM on the Postgres side, so watch the
Postgres container RAM headroom.

**Proper fix:** add **PgBouncer** as a separate Railway service in
transaction-pooling mode (see Stage 3.3 below).

### 2.4 Cache pressure under multi-worker

Once 4+ workers share the same Redis, watch:
- `INFO stats.evicted_keys` on Redis — if growing, the 256 MB cap on the
  `redis` service is too small. Raise it on the Railway dashboard.
- Cache stampedes: when a hot key expires, all workers will recompute
  simultaneously. The current `cache.set(...)` pattern is fine for our
  60s TTLs but if you cache anything expensive (>500ms recompute), wrap
  it with a probabilistic-early-expiration pattern or
  `cache.get_or_set()` with a lock.

---

## Stage 3 — Multiple Railway replicas (horizontal)

When a single container can't be bumped any higher (RAM tier maxed out,
or you want zero-downtime deploys), add replicas. **Each replica is an
independent container running the same image.**

### 3.1 Bump replica count

Dashboard: `railway open` → service → **Settings → Deploy → Replicas** → 3.

Or via CLI:
```bash
railway service set --replicas 3 --service backend-django
railway service set --replicas 3 --service backend-flask
```

### 3.2 What MUST be stateless before going past 1 replica

Audit each item below before the first `replicas > 1` deploy:

| State                      | Current location                  | Multi-replica fix                       |
|----------------------------|-----------------------------------|------------------------------------------|
| Django request cache       | Redis (✓ already shared)          | nothing — already correct                |
| Django sessions            | DB-backed (`django.contrib.sessions`) | nothing — already correct           |
| Flask session              | `manage_session=True` in-memory   | switch to `flask-session` w/ Redis backend |
| SocketIO rooms / broadcasts| in-process                        | **Two independent prerequisites: Stage 1.3 (Redis message_queue, incl. adding `redis` to the Pipfile) for cross-process fan-out, AND for the handshake either `sid` affinity (a sticky proxy, §2.2 option 3) or websocket-only clients — which is not just a `transports` flag, see §2.2 option 1** |
| File uploads (`/media`)    | Ephemeral container filesystem    | S3 / R2 / Railway volume + `MEDIA_URL` rewrite |
| In-process locks / counters| any `threading.Lock` in handlers  | move to Redis-backed lock if cross-replica correctness matters |
| In-process background tasks| any `Thread(...)` in handler code | move to Celery or Railway cron service   |

**The JWT lives in the handshake headers.** genos-sockets re-reads
`request.headers.get("Authorization")` on *every* event — 40 sites, none
in tests, only 2 of them connect handlers (counted 2026-08-13) — and
Flask-SocketIO builds each event's request context from the environ
captured at handshake, so what those sites read is always the **handshake**
header. Three consequences: a `sid` flap is not a cosmetic reconnect (it
re-establishes the credential every subsequent event depends on, and
re-runs the `/v3` connect handler's Django fan-out); any sticky proxy
in front of gunicorn — option 3 in §2.2 — must pass the original handshake
headers through unmodified; and a browser handshake that skips polling
never sends that header at all, which is why §2.2 option 1 is a two-part
change and not a `transports` flag.

**Flask sessions fix** (concrete, file-level):

File: **`genos-sockets/Pipfile`** — add `flask-session = "*"`, and
`redis = "*"` if Stage 1.3 hasn't already added it. (Not `backend/Pipfile`:
that path is a 139-byte dead stub with an empty `[packages]` table, left
behind by the monorepo split — see §1.3.) The snippet below calls
`redis.from_url`, which needs both an `import redis` line and the `redis`
package — not a dependency of the sockets service today (verified
2026-08-13), so without it this raises `NameError` (or `ModuleNotFoundError`)
at import.

File: [`backend/app.py`](../backend/app.py):
```python
import redis  # new import — requires `redis` in the Pipfile
from flask_session import Session  # new import

app.config["SESSION_TYPE"] = "redis"
app.config["SESSION_REDIS"] = redis.from_url(os.environ.get("REDIS_URL"))
Session(app)
```

**File uploads fix** is more involved — defer until users actually
upload enough to fill a single container.

### 3.3 PgBouncer in front of Postgres

Once you have replicas × workers × threads > 80 connections, you need
connection pooling.

Add as a Railway service:
```bash
railway add --service pgbouncer --image edoburu/pgbouncer:latest

railway variables --service pgbouncer \
  --set "DATABASE_URL=${{Postgres.DATABASE_URL}}" \
  --set "POOL_MODE=transaction" \
  --set "MAX_CLIENT_CONN=1000" \
  --set "DEFAULT_POOL_SIZE=20"
```

Then point Django and any other PG consumer at PgBouncer instead of
Postgres directly:
```bash
railway variables --service backend-django \
  --set "DATABASE_URL=postgresql://USER:PASS@pgbouncer.railway.internal:6432/origin"
```

(You'll need to substitute the actual user/pass from `${{Postgres.PGUSER}}`
/ `${{Postgres.PGPASSWORD}}` — Railway reference vars don't auto-rewrite
the hostname when nested.)

> **Transaction mode caveat.** `pgbouncer` in transaction-pool mode
> breaks prepared statements and `LISTEN/NOTIFY`. Django uses neither by
> default. Verify before flipping — read the
> [PgBouncer compatibility list](https://www.pgbouncer.org/features.html).

---

## Stage 4 — Database scaling

Only relevant once Postgres CPU or storage becomes the bottleneck, which
on this workload is probably far past 10x current traffic.

### 4.1 Read replica + router

Railway exposes Postgres read replicas as a separate plugin. Add one:
```bash
railway add --database postgres-replica
```

Wire Django to route reads:

File: `backend_django/apis/settings.py` (extend the existing
`DATABASES` block):
```python
DATABASES = {
    "default": dj_database_url.parse(os.environ["DATABASE_URL"], ...),
    "replica": dj_database_url.parse(os.environ["DATABASE_REPLICA_URL"], ...),
}
DATABASE_ROUTERS = ["origin.routers.ReplicaRouter"]
```

File: new `backend_django/origin/routers.py`:
```python
class ReplicaRouter:
    def db_for_read(self, model, **hints):
        return "replica"
    def db_for_write(self, model, **hints):
        return "default"
    def allow_relation(self, *args, **kwargs):
        return True
    def allow_migrate(self, db, *args, **kwargs):
        return db == "default"  # never run migrations on replica
```

**Replication lag caveat.** A read immediately following a write may not
see the write yet. Endpoints that POST-then-GET inside the same handler
(or that the client expects to be read-your-writes consistent) should
opt out by routing to default explicitly:
```python
Model.objects.using("default").filter(...)
```

### 4.2 Partitioning chat message tables

When `origin_dmmessages` / `origin_gmmessages` / etc. exceed
~50M rows, partition them by `chat_id` range (preferred) or `ts_sent_at`
month. Django itself doesn't manage partitions — use raw SQL in a
migration or `django-postgres-extra`.

This is a long migration that needs careful planning; budget a sprint
and dual-write through the change.

---

## Cheat sheet: file changes per stage

| Stage | Change                                            | Files                                                                                      |
|-------|---------------------------------------------------|--------------------------------------------------------------------------------------------|
| 1.1   | Django threads ↑                                  | `backend_django/Dockerfile`                                                                |
| 1.2   | Flask → gunicorn                                  | **`genos-sockets/railway.toml` → `[deploy] startCommand`** (builder is NIXPACKS, so Railway never runs the Dockerfile) + `genos-sockets/Pipfile` (**add `gunicorn`**, re-lock); `Dockerfile` for local/compose only |
| 1.3   | SocketIO message_queue                            | `genos-sockets/Pipfile` (**add `redis`**, re-lock) + `backend/app.py` (code change) — separately, once both ship: Railway env var `REDIS_URL` on `backend-flask` (deploy-time step, no file change) |
| 2.1   | Django workers ↑                                  | `backend_django/Dockerfile`                                                                |
| 2.2   | Flask workers ↑ (after 1.3)                       | `genos-sockets/railway.toml` → `startCommand` (not the Dockerfile — see §1.2); **plus handshake affinity** — either a sticky proxy (§2.2 option 3) or the two-part websocket-only change: move the JWT off `extraHeaders` (3 FE `io()` sites + `src/lp/DevelopersPage.tsx`) **and** read it from the handshake query in both connect handlers + the other 38 per-event sites (40 total), *then* set `transports: ['websocket']`. Setting `transports` alone breaks auth on both namespaces (`/v3` hard-refuses; legacy connects anyway and joins no rooms), not a uniform refusal; `auth: { token }` reaches connect only, so it needs a per-`sid` store (§2.2 option 1) |
| 2.3   | Postgres `max_connections` ↑                      | Railway dashboard → Postgres → Configure                                                   |
| 3.1   | Replicas                                          | Railway dashboard (or `railway service set --replicas N`)                                  |
| 3.2   | Flask sessions → Redis                            | `genos-sockets/Pipfile` (**add `flask-session` + `redis`**, re-lock; not the dead `backend/Pipfile` stub), `backend/app.py` |
| 3.2   | File uploads → object storage                     | `backend_django/apis/settings.py` (`DEFAULT_FILE_STORAGE`, `STORAGES`)                     |
| 3.3   | PgBouncer service                                 | New Railway service; rewrite `DATABASE_URL` on Django                                      |
| 4.1   | Read replica + router                             | `backend_django/apis/settings.py`, new `backend_django/origin/routers.py`                  |
| 4.2   | Partitioning                                      | New migration files; coordinated multi-deploy                                              |

---

## Rolling back

Every change above is a single-file or single-env-var revert. Specific
gotchas:

- **Reverting `--workers 4` → `--workers 1`** is instant. Existing
  in-flight requests on the killed workers will 502; for zero-downtime,
  set `--graceful-timeout 30` first and let in-flight finish.
- **Reverting Redis message_queue (Stage 1.3)** is safe to do at any
  worker count down to 1, but **NOT** while running multi-worker — room
  broadcasts will silently break across processes.
- **Reverting PgBouncer** requires pointing `DATABASE_URL` back at
  Postgres directly. Connections will jump on the next deploy; if PG
  `max_connections` was lowered in the meantime, raise it back first.
- **Reverting read replica routing** — `DATABASE_ROUTERS = []` and
  redeploy. Reads instantly hit the writer again.

---

## What this doc does NOT cover

- CDN / edge caching for static assets and `/media/` (separate concern;
  Railway already serves via whitenoise + edge).
- Frontend scaling (handled by Vercel/Railway-Vite automatically).
- OpenSearch sharding (current single-node is fine for MVP; see
  `01_agentic_ai_opensearch_mvp_roadmap.md` for the longer plan).
- Disaster recovery / multi-region (out of scope until paid tier).
