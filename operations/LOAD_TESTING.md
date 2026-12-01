# Load testing the API (local scratch stack only)

How to load test `genos-api` reproducibly, and the first baseline (MIP-632, milestone MIP-631). The
tooling lives in [`genos-platform/loadtest/`](https://github.com/genos-tech/genos-platform/tree/main/loadtest).

**Rules**

- **Never production.** A load test writes messages and rows, and production has one user's data and
  the owner's go is needed for any write there. The Locust file refuses every host that is not a local
  scratch stack, with no override.
- **No AI calls.** The scratch API runs on the credential-free environment of `docker/test.env`, so a
  scenario cannot spend AI credits even by mistake. Search runs with `use_vector=false` (keyword lane:
  no embedding, no rewrite, no rerank). `/agent/ask` is not scripted.

## Why Locust (not k6)

- Scenarios are Python, like the API and its seed code; a scenario can import the same payloads the
  tests use. k6 means a second language and a Go binary to install.
- It runs from one pinned image (`locust==2.47.0`, built by `run.sh`): nothing to install on a machine.
- k6 generates more load per CPU, which would matter at thousands of requests per second. The target is
  one gunicorn worker that saturates near 20 requests per second, so the generator is never the limit.
  If the target is scaled out later and Locust becomes the limit, `--processes` (distributed mode) is the
  next step before switching tools.

## Run it

```
cd genos-platform/loadtest
./stack.sh up          # scratch API on http://127.0.0.1:18890 + its own Postgres (about 1 minute)
./stack.sh seed        # 50 users, 1 team/project/channel, 300 tasks (indexed for search) -> out/seed.json
./run.sh baseline 20 5 3m      # name, users, spawn rate per second, duration
./stack.sh down        # remove it all
```

Results are in `out/<name>_stats.csv` (p50/p95/p99 and max per endpoint), `out/<name>_failures.csv` and
`out/<name>.html` (charts). `out/` is gitignored.

What `stack.sh up` starts, and why:

| Choice | Reason |
| --- | --- |
| gunicorn, `gthread`, 1 worker, 8 threads, `--max-requests 1000` | the production command line (`genos-api/Dockerfile`), not the dev `runserver` |
| own Postgres container, data in RAM | the dev database is never touched; no disk noise |
| Redis database 7, OpenSearch index `loadtest_chunks` | the dev stack's throttle counters and index are not shared or polluted |
| `docker/test.env` (no credentials) | no AI spend is possible |
| `ACCESS_TOKEN_LIFETIME_MINUTES=480` | one seeded token lasts a whole run (the only behaviour change from production) |
| `DJANGO_DEBUG=true` by default | the dev OpenSearch has no TLS or login, which `settings.py` refuses with DEBUG off. Django then keeps every query in memory: a small overhead. `LOADTEST_PROD_MODE=1` runs with DEBUG off and placeholder OpenSearch settings; search then fails, so also set `LOADTEST_SEARCH_WEIGHT=0` |

Knobs: `WEB_CONCURRENCY` and `GUNICORN_THREADS` (try 2 workers), `LOADTEST_SEARCH_WEIGHT`, `LOADTEST_HOST`.
On Docker Desktop (the Ubuntu desktop machine) a container cannot be reached on `localhost` from another
container, so `run.sh` targets the API by its container name; `stack.sh` publishes `127.0.0.1:18890` for
curl from the host.

## Production size, realtime, and a realistic workspace (MIP-2736)

The MIP-632 baseline below ran on an **uncapped** container on a 31-core machine, with one channel and no
history. Its numbers are not what production would do. The stack now starts at production size by default:

| Part | Setting | Where it comes from |
| --- | --- | --- |
| API container | `--cpus 0.5 --memory 1g` (`LOADTEST_API_CPUS`, `LOADTEST_API_MEM`; `0` = uncapped) | backend-django on Railway (`genos-platform/.railway/railway.ts`) |
| gunicorn | 1 worker x 8 threads, `--max-requests 300` + jitter 100 (`GUNICORN_MAX_REQUESTS`) | `genos-api/Dockerfile` |
| sockets, collab | `--cpus 0.5 --memory 500m` (`LOADTEST_RT_CPUS`, `LOADTEST_RT_MEM`), started with `LOADTEST_REALTIME=1` | the same file |
| DB timeouts | the web process gets `statement_timeout` like production (genos-api #1457, once merged) | |

`LOADTEST_REALTIME=1 ./stack.sh up` also starts `genos-sockets` and `genos-collab` next to the API (one network
namespace, so they reach the API and Postgres on `127.0.0.1`), turns on the API's pushes to them, and lifts their
per-user and per-IP connection limits (a load generator is one IP). Postgres and Locust are not capped: in
production the database is a separate service. `./stack.sh stats` prints CPU and memory per container.

Seed knobs (`./stack.sh seed`): `LOADTEST_USERS` (50), `LOADTEST_TASKS` (300), `LOADTEST_CHANNELS` (1; channel 0
holds everyone, the others a random `LOADTEST_CHANNEL_MEMBERS` = 10), `LOADTEST_MESSAGES` (0 = no history). A
production-like set is 100 / 3000 / 20 / 10 / 200. `seed.json` lists each user's channels. Documents for the collab
test come from the seeded tasks (`task-body:<id>`), and the client writes the size you ask for, so no notes are seeded.

## User classes (`LOADTEST_CLASSES`, default `Member SignIn`)

| Class | What it does |
| --- | --- |
| `Member` | single endpoints (the table below) |
| `PageOpen` | a person opening the app: the requests of a real page load, six at a time like a browser, plus one `JOURNEY open app (tasks\|chat)` row with the time until the last one returned. `LOADTEST_ROUTE=tasks\|chat`, `LOADTEST_OPEN_EVERY_S` per user |
| `IdleTab` | a tab left open: heartbeat every 45 s, `/changes/` and runtime-config every 60 s |
| `TokenRenewal` | what an open tab re-runs when its access token renews (30 min in life; `LOADTEST_RENEW_EVERY_S` here), see MIP-2719 |
| `WebSocketUser` | both Socket.IO namespaces, the 60 s heartbeat, and with `LOADTEST_SOCKET_SEND_EVERY_S` a message sent over the socket. Rows: `WS connect /`, `WS connect /v3`, `WS message.send ack`, `WS message.created (send -> a listener)` (one row per listener, so 100 users in a channel is 100 listeners) |
| `SignIn` | real sign-ins, paced under the throttle |

Shapes: `LOADTEST_SHAPE=Spike` (`LOADTEST_BASE`, `_SPIKE_USERS`, `_SPIKE_AT`, `_SPIKE_RAMP`, `_SPIKE_HOLD`, `_SPIKE_AFTER`) or
`Soak` (`LOADTEST_SOAK_USERS`, `_SOAK_RAMP`, with `-t 4h`); `-u`/`-r` are then ignored.

Collab: `./collab.sh --docs 20 --editors 2 --size 10240 --edit-every 2000 --hold 60` opens documents with `@hocuspocus/provider`
and prints connect+sync and editor-to-editor propagation times as JSON, with the collab container's memory before and after
(memory per open document is the difference over the document count).

### Browser journeys (what `journeys.py` replays)

Measured 2026-11-30 with headless Chrome against the local stack (MIP-2715; the browser driven over the DevTools
protocol, with auto-attach to the Web Workers, whose requests the page's own network log misses): a reload of `/workspace/tasks`
sent 45 API requests, `/workspace/chat` 57-66 (10 channels warmed with messages, threads and members), `/workspace/notes` 44,
an idle tab about 3 a minute. `journeys.py` holds those requests with their query strings. If the app's boot changes
(MIP-2718, MIP-2720), update that file, or the test measures a page nobody loads any more.

## Smoke runs of the new pieces (2026-11-30, NOT measurements)

Each piece was run once, short, on a Mac that was busy with other work, only to show it works. Do not quote them. The
real runs are MIP-633, MIP-634 and MIP-636.

| Run | Result |
| --- | --- |
| `PageOpen` (tasks), 3 users, 45 s, API at 0.5 vCPU, 1000 tasks, 12 channels x 100 messages | 15 opens, 0 failed requests of 510; `JOURNEY open app` p50 960 ms, max 2.2 s |
| `WebSocketUser`, 5 users, 40 s, a message every 5 s | 0 failures; connect `/` about 250 ms, `/v3` about 200 ms; send ack and receipt p50 about 72 ms |
| `TokenRenewal` + `IdleTab`, 4 users, 75 s | 0 failures; `JOURNEY token renewal` p50 330 ms |
| `Spike` shape, 2 -> 20 -> 2 users | the user count follows the shape |
| `collab.sh`, 10 documents x 2 editors, 10 KB | connect+sync p50 175 ms, propagation p50 3 ms, collab memory 59 -> 67 MiB |

## First runs at production size, 2026-12-01 (MIP-633)

Full numbers, caveats and the commands: the task note "Findings: API ceiling and app-open burst on the production-sized stack
(MIP-633) 2026-12-01" on MIP-633. In short, on a Mac (so probably faster than Railway's 0.5 vCPU), one run each, `PageOpen` (tasks route):

| Question | Answer |
| --- | --- |
| What limits the API? | CPU. The container sits at its 0.5 vCPU cap from about 30 users opening the app every 20 s (about 50 req/s). Sockets and collab stay at 0% CPU. |
| Does it fail? | No: 0 failed requests in about 60,000. It gets slower: mean request 115 ms at 4 users, 300 ms at 12-16, 680 ms at 40. |
| Do more workers help? | No. At 0.5 vCPU, 2x4 and 2x8 were slower than 1x8 (mean app open 5.7 s and 7.0 s against 3.7 s at 40 users; 2x8 p95 19 s with a 16 ms database round trip) and use more memory. |
| What does a burst of app opens cost (1x8)? | 25 opens in 10 s: p50 0.9 s, p95 1.7 s (2.1 s and 6.1 s with 16 ms per query). 50 in 10 s: p50 9 s, p95 11 s (10 s and 15 s). |
| Which endpoint is the problem? | None: all are slowed alike by the queue. The levers are fewer requests per page open and a lower fixed cost per request. |

`stack.sh delay <ms>` adds a database round trip like production's (about 16 ms a query against 0.5 ms locally). The numbers
need the production `cpu_ms` per route to be turned into a statement about Railway.

## Scenarios (`locustfile.py`, class `Member`)

| Scenario | Request | Weight | Notes |
| --- | --- | --- | --- |
| open a task | `GET /api/v2/task/getTask/` | 5 | the most frequent task call |
| task list | `GET /api/v2/task/getTeamTasks/` | 3 | |
| post a chat message | `POST /api/v3/channels/<id>/messages/`, then `GET .../messages/` | 2 | writes; one row per member in `origin_activity` |
| search | `POST /api/v2/search/` with `use_vector=false` | 2 | keyword lane only |
| sign-in | `POST /api/v2/user/signin/` | 1 user, one request every 4 s | real credentials; paced under the 20/min per-IP throttle on purpose; a 429 would count as a failure |

All other requests use pre-minted tokens: the sign-in endpoint is throttled per IP, and a load test
must measure endpoints, not the throttle.

## Baseline, 2026-11-25 (Ubuntu desktop, 31 cores, shared with other agents)

Scratch stack as above (DEBUG on, 1 worker x 8 threads, 50 users, 300 tasks), Locust in a container on
the same machine. Each virtual user waits 1 s between requests. Times in ms, no request failed in any run.

**20 users, 3 minutes** (`baseline-u20`, about 20 requests/s, machine load average 5):

| Endpoint | Requests | p50 | p95 | p99 | max |
| --- | --- | --- | --- | --- | --- |
| GET getTask | 1247 | 21 | 210 | 370 | 713 |
| GET getTeamTasks | 761 | 35 | 210 | 320 | 662 |
| GET channel messages | 524 | 84 | 320 | 810 | 1544 |
| POST channel message | 524 | 150 | 530 | 910 | 1212 |
| POST search (keyword) | 516 | 29 | 240 | 420 | 939 |
| POST sign-in | 43 | 150 | 380 | 600 | 597 |
| **All** | 3615 | **46** | **320** | **570** | 1544 |

**50 users, 3 minutes** (`baseline-u50`, load average 8.5): throughput stays at about 22 requests/s, so
this is past saturation and latency is queueing: all p50 1200, p95 2900, p99 3600, no errors.

**Reading it**

- One worker with 8 threads saturates near 20 to 22 requests/s on this mix (the work is CPU bound in
  Python, so threads share one core). The milestone target (p95 below 300 ms at peak) holds at 20
  users here only for single-row reads; the aggregate p95 is 320.
- Posting a message is the slowest call by a wide margin (p50 150 ms) because it writes one
  `origin_activity` row per other channel member: 1049 messages in a 50-member channel made 51412
  activity rows. The cost grows with channel size.
- `GET channel messages` without `since` returns the newest 500 top-level messages
  (`MAX_MESSAGES_PER_DELTA`), not the whole channel, and has no cursor for older ones. In a run that
  keeps posting, the response grows from tens to hundreds of rows until it reaches that cap, and its
  p95 rises with it (3.7 s at 50 users, while the single worker was saturated).

**Caveats, read before quoting a number**

- The machine runs other agents' work. During the later runs its load average was 20 to 24 (it was 3 to
  8 for the two runs above), so the DEBUG-off comparison runs (`prod-nosearch-u20`, p95 820 to 1200 ms)
  and the 4-minute repeat (`repro1`, p95 2800 ms) are NOT valid comparisons: the stack was fighting for
  CPU. Repeat them on a quiet machine before drawing a conclusion about DEBUG off or on.
- DEBUG on adds a small overhead (all queries are logged in memory); not isolated cleanly for the reason
  above.
- Search is the keyword lane over 300 documents written without vectors; with real chunks and vectors it
  is slower.
- Not covered here: WebSockets (genos-sockets), collab, AI queues, soak and spike tests. The tooling for the first,
  second, fourth and fifth now exists (see above); the runs are the other tasks of MIP-631.

### One unexplained stall

After one run (`baseline-u20` series, 19:39 UTC) the gunicorn worker stopped answering for more than
4 minutes: every request, including `/api/v2/health/`, timed out from the host and from inside the
container, while the worker process was alive and all 8 threads were idle. It had been booted by the
`--max-requests 1000` recycle about a minute earlier and no `Autorestarting worker` line was logged for
it. `docker restart` cleared it; a 4-minute repeat (three recycles) did not reproduce it. It may be an
artifact of the Docker Desktop port forwarding or of the machine load, and it may not; it is filed as a
task to investigate, because production runs the same `--max-requests` and `gthread` flags.

## Next

Scale-out comparison (`WEB_CONCURRENCY=2`), the stress run to the breaking point and the spike/soak runs
(the other tasks of MIP-631) can reuse this setup unchanged. A staging environment that mirrors
production, which the milestone lists as a dependency, would replace the local stack for absolute numbers.
