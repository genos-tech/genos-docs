# Migrating from Railway to GCP

Short answer: **medium effort, ~1-2 weeks of focused work for someone
already familiar with GCP, 3-4 weeks otherwise.** The application code
barely changes. Most of the work is infra plumbing — VPC, secrets, IAM,
service-to-service networking. The only meaningful headache is
**OpenSearch**, which has no drop-in managed GCP equivalent.

This doc is a brief roadmap, not a full runbook. AWS is similar in
structure; ECS/Fargate → Cloud Run, RDS → Cloud SQL, ElastiCache →
Memorystore, OpenSearch Service → has a managed equivalent on AWS
(this is the one place AWS is materially easier than GCP).

---

## Service mapping

| Railway today                | GCP                                                   | Notes |
|------------------------------|-------------------------------------------------------|-------|
| `frontend` (Vite/React)      | Cloud Storage + Cloud CDN, **or** Firebase Hosting    | Static site; either works. Firebase has nicer DX. |
| `backend-django` (HTTP)      | Cloud Run (gen2)                                      | Containerized as-is. Use Cloud Run's Min/Max instances for autoscaling. |
| `backend-flask` (WebSocket)  | Cloud Run (gen2) **or** GKE                           | See "WebSocket gotcha" below. |
| `backend-collab` (Node WS)   | Same as Flask                                         | Same WebSocket considerations. |
| `Postgres`                   | Cloud SQL for PostgreSQL                              | Direct managed equivalent; supports `CONN_MAX_AGE`, health checks. |
| `Redis`                      | Memorystore for Redis                                 | Direct managed equivalent. Same `REDIS_URL` shape. |
| `opensearch`                 | **No drop-in.** Options: self-managed on GKE/GCE, Elastic Cloud on GCP, Vertex AI Search (different product) | Biggest unknown — see below. |
| `opensearch-reindexer` (cron)| Cloud Scheduler + Cloud Run Jobs                      | Direct equivalent. |
| `demo-user-cleanup` (cron)   | Cloud Scheduler + Cloud Run Jobs                      | Direct equivalent. |
| Env-var references (`${{X.Y}}`) | Secret Manager + env var bindings                  | Code keeps reading `os.environ.get(...)` — only the wiring changes. |
| `railway.internal` DNS       | Serverless VPC Connector + internal DNS               | Cloud Run reaches Cloud SQL/Memorystore over private IPs via a VPC connector. |
| CI/CD (auto-deploy on push)  | Cloud Build trigger + Artifact Registry               | Or keep GitHub Actions and push images to Artifact Registry. |

---

## What stays the same (no code changes)

- All Python (Django + Flask) source code
- `Pipfile` / `Pipfile.lock`

  Both of these hold **only while the sockets service stays at one
  instance**. Scaling it needs a code + `Pipfile` change (the Redis message
  queue — Stage 1.3, and item 6 below); nothing about the migration itself
  forces that, but Cloud Run's autoscaling default will if you let it.

- Dockerfile build steps (you may need to add Cloud SQL's IAM auth plugin, otherwise unchanged)
- All `os.environ.get("X")` calls — env vars are env vars
- Database schema and migrations
- Redis cache code (key shapes, TTLs, `IGNORE_EXCEPTIONS=True`)
- React frontend (only `VITE_*` env-var values change)

---

## What needs code/config changes

1. **Internal hostnames.** Anywhere a service hardcodes
   `*.railway.internal`, replace with the VPC connector's resolved DNS
   (typically the Cloud SQL instance's private IP, or `redis-host:6379`
   for Memorystore). Grep for `railway.internal` across the repo before
   the cutover.

2. **File uploads (`/media/`).** Railway uses an ephemeral container
   filesystem or a mounted volume. On Cloud Run, the container is fully
   stateless — you **must** move uploads to Cloud Storage. Concretely:

   ```python
   # backend_django/apis/settings.py
   STORAGES = {
       "default": {
           "BACKEND": "storages.backends.gcloud.GoogleCloudStorage",
           "OPTIONS": {"bucket_name": os.environ["GCS_MEDIA_BUCKET"]},
       },
       "staticfiles": {"BACKEND": "whitenoise.storage.CompressedStaticFilesStorage"},
   }
   ```

   Add `django-storages[google]` to `Pipfile`. Existing files need a one-time
   sync (`gsutil -m cp -r` from a temporary Railway shell to the GCS bucket).

3. **Cloud Run request timeout.** Default is 5 min, max is 60 min (gen2).
   Long-lived Socket.IO connections must use Cloud Run gen2 with
   `--timeout=3600` AND `session affinity` enabled. What affinity is
   demonstrably for is the *polling handshake*: it is several separate HTTP
   requests, and one landing on an instance that doesn't hold the `sid` is
   answered `400 "Invalid session <sid>"` (measured — see below). An
   established WebSocket is a single upgraded TCP connection, so there is no
   follow-up request for a load balancer to misroute; treat that as inference
   from the protocol, **not** as a Cloud Run behaviour we measured. Enable
   affinity either way. If you outgrow 60 min, move the Flask service to
   **GKE** (Kubernetes) where there's no timeout cap.

4. **PostgreSQL connection method.** Cloud Run reaches Cloud SQL via
   either:
   - **Public IP** + Cloud SQL Auth Proxy sidecar (simplest)
   - **Private IP** via Serverless VPC Connector (recommended, no public exposure)

   Either way the `DATABASE_URL` shape stays the same; only the host
   changes. Add the Cloud SQL Auth Proxy to the Dockerfile if you pick
   the IAM-auth path.

5. **Secrets.** Replace Railway env vars with Secret Manager refs:
   ```bash
   gcloud secrets create JWT_SECRET_KEY --data-file=- <<< "$JWT_SECRET"
   gcloud run services update backend-django \
     --update-secrets JWT_SECRET_KEY=JWT_SECRET_KEY:latest
   ```

6. **Cap the sockets service at one instance** until the Redis message queue
   is wired (see [BACKEND_SCALING.md](BACKEND_SCALING.md) Stage 1.3).
   Cloud Run autoscales by default, and this is the one service that is not
   yet safe to scale horizontally:

   ```bash
   gcloud run services update backend-flask --max-instances=1
   ```

   Skipping this is worse than a crash, because nothing fails visibly: with
   two instances up, a message sent by a client on instance A is simply never
   delivered to a client on instance B. `/health` is green on both, and the
   sender sees their own message. It reads as "chat is flaky for some
   people". This is the one Railway→GCP difference that can bite *without*
   any code change, since Railway runs this service as a single replica
   today. Lift the cap only after 1.3 ships — and note that session affinity
   (item 3) is a separate prerequisite that solves a different problem.

---

## WebSocket gotcha (Flask)

This is the only piece where GCP is materially different from Railway.

**Cloud Run gen2** does support WebSockets, but:
- 60-minute hard cap per request (Socket.IO reconnects when hit; fine for most apps)
- Requires `--session-affinity`. Without it the follow-up requests of a
  polling handshake scatter across instances, and a `sid` the receiving
  instance doesn't know is answered `400 "Invalid session <sid>"` (that
  response measured against the Railway sockets host 2026-08-13), so
  clients re-handshake in a loop — each flap re-running the `/v3` connect
  handler's Django fan-out. No client forces `transports: ['websocket']`
  today, so every connection starts on polling — and making them
  websocket-only is not a one-line client flag (it needs the JWT moved off
  the handshake header first; see
  [BACKEND_SCALING.md](BACKEND_SCALING.md) §2.2 option 1). Assume polling,
  and enable affinity.
- Requires `--cpu-boost` for fast cold-start handshakes
- Concurrency setting matters — set `--concurrency=200` (default 80 is too low for gevent)

**GKE Autopilot** is the alternative if the 60-min cap is a problem (e.g.,
clients on cellular reconnecting constantly). GKE has no timeout but adds
significant infra overhead — a Deployment + Service + Ingress + autoscaler.

For an MVP, start with Cloud Run gen2 + session affinity. Cross-instance
broadcasts additionally need the Redis message queue, which is **not wired
yet**: genos-sockets constructs `SocketIO(...)` with no `message_queue`,
does not depend on `redis`, and does not read `REDIS_URL` anywhere
(verified 2026-08-13). So cross-instance broadcasts simply do not happen
today — and **setting `REDIS_URL` alone changes nothing**, because no code
reads it. Wiring it up is a code + `Pipfile` change: see
[BACKEND_SCALING.md](BACKEND_SCALING.md) Stage 1.3, which also covers the
failure mode where `message_queue` is set *without* the `redis` package.
That one is worth knowing precisely, because the obvious guess about it is
wrong in both directions: it does **not** fail at startup and it is **not**
silent. The process boots and `/health` stays 200, clients on the same
process still receive everything (local fan-out runs before the publish),
and only *cross-instance* propagation is lost — while the logs fill with
two ERROR lines per emit plus a retrying listener thread. So it is
invisible in a health check and at one instance, loud in the logs, and
harmless to same-instance delivery. Migrate to GKE only if Socket.IO
connection churn becomes the dominant cost.

---

## OpenSearch on GCP — the actual hard part

There is no managed OpenSearch on GCP. Pick one:

| Option                                  | Effort  | Cost            | Notes |
|-----------------------------------------|---------|-----------------|-------|
| Self-manage on GKE                      | High    | ~$50-200/mo     | Use the OpenSearch Helm chart. You own backups, upgrades, security. |
| Self-manage on a single GCE VM          | Medium  | ~$25-100/mo     | Mirrors current Railway "single Docker container" setup. Easy for MVP, no HA. |
| **Elastic Cloud on GCP marketplace**    | Low     | starts ~$95/mo  | Fully managed by Elastic. Drop-in for OpenSearch (close enough; small client-library diffs). |
| Migrate to Vertex AI Search             | Highest | usage-based     | A different product (managed RAG). Would require rewriting `origin/search_engine/` substantially. |

Recommendation: **Elastic Cloud** unless cost is a hard ceiling. The
~$95/mo buys back probably two engineer-weeks of operational burden.

If you self-manage on GCE: replicate the docker-compose `opensearch` block as
a one-off VM with `gcloud compute instances create-with-container`. The
existing `opensearch_setup` + reindexer cron then work unchanged.

---

## Migration order (suggested)

Do this *in parallel* with Railway still running — flip DNS only at the
end. Total wall-clock ~10 days assuming familiarity with GCP.

1. **Day 1-2: Foundation.**
   Create GCP project. Enable APIs (Cloud Run, Cloud SQL, Memorystore,
   Cloud Build, Artifact Registry, Secret Manager, Serverless VPC). Set up
   VPC + Serverless VPC Connector. Provision Cloud SQL + Memorystore.

2. **Day 3: Postgres snapshot + restore.**
   `pg_dump` from Railway Postgres → `pg_restore` into Cloud SQL. Verify
   row counts. Save the dump as a snapshot for the cutover.

3. **Day 4-5: Build images + deploy Django.**
   Push the existing `backend_django/Dockerfile` image to Artifact Registry.
   Deploy to Cloud Run. Point it at the new Cloud SQL + Memorystore.
   Smoke test with `curl` against the Cloud Run URL.

4. **Day 6: Deploy Flask + collab.**
   Same pattern. Enable `--session-affinity`, `--cpu-boost`, and
   `--max-instances=1` on the Flask service (item 6 above). Test WebSocket
   round-trip from a local browser.

5. **Day 7: Search engine.**
   Spin up Elastic Cloud (or your chosen option). Run
   `manage.py opensearch_reindex` against the new endpoint. Verify
   queries return results.

6. **Day 8: Cron jobs.**
   Create Cloud Run Jobs for `opensearch-reindexer` and
   `demo-user-cleanup`. Wire up Cloud Scheduler with the same cron expressions.

7. **Day 9: Frontend.**
   Build the React bundle with new `VITE_*` URLs pointing at the GCP
   services. Deploy to Firebase Hosting or Cloud Storage+CDN.

8. **Day 10: Cutover.**
   Re-snapshot Postgres for any data drift since Day 3.
   Flip DNS for the public domains (use a low-TTL `CNAME` switch).
   Stop the Railway services after 24h of stable traffic on GCP.

**Rollback at any stage** = flip DNS back. The Railway stack stays
running and warm throughout the migration.

---

## Cost ballpark

For workload similar to current Railway usage (~$30-50/mo total):

| Component                          | GCP cost (approx)   |
|------------------------------------|---------------------|
| Cloud Run (3 services, min=0)      | $5-15/mo            |
| Cloud SQL (db-f1-micro)            | $10-15/mo           |
| Memorystore (1 GB Basic)           | $35/mo              |
| Cloud Storage (uploads + static)   | $1-3/mo             |
| Cloud Scheduler + Cloud Run Jobs   | <$1/mo              |
| Egress + load balancer             | $5-15/mo            |
| **OpenSearch (Elastic Cloud)**     | **$95/mo**          |
| **Total**                          | **~$150/mo**        |

GCP is **roughly 3-5× more expensive** than Railway at this scale,
primarily because Memorystore and Elastic Cloud both have per-hour
minimums. The trade-off is mature infra: native VPC, IAM, audit logs,
multi-region readiness, better autoscaling at large scale.

---

## Should you do it?

**Stay on Railway if:**
- You're under ~1000 daily active users
- You don't need multi-region
- You're happy with the operational defaults
- Cost matters more than fine-grained control

**Move to GCP (or AWS) when:**
- You need compliance certifications (SOC 2, HIPAA, etc.) that Railway
  doesn't formally cover
- You're hitting Railway's per-service resource limits
- You want VPC-isolated services with custom networking
- You're integrating with other GCP products (BigQuery, Vertex AI,
  Pub/Sub) — colocation matters
- A specific GCP service (Vertex AI, BigQuery streaming, etc.) is
  central to a new feature

The optimizations from the Redis + indexes + worker tuning pass that
landed earlier work identically on GCP — none of that work is wasted by
a migration. Same Dockerfile, same `Pipfile`, same query patterns. The
migration is plumbing, not a rewrite.
