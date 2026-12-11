# GCP Deploy — day-to-day operations

> ⚠️ **2026-07-30 — the GCP environment was DESTROYED** (see the
> banner in [`ENVIRONMENTS.md`](./ENVIRONMENTS.md) for what happened
> and the side effects). Everything below is the runbook for an
> environment that no longer exists — kept for a future re-apply, not
> current operations. Its DNS records and domain mappings were removed on
> 2026-12-11, so `<frontend-domain>` and `<api-domain>` below stand for hosts you
> would have to create. Production runs on Railway
> ([`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md)).

How to ship changes to the **GCP environment** (Cloud Run, Tokyo /
`asia-northeast1`, project `amplified-album-496413-t2`). Scope of this
doc: the commands you actually run once the environment exists.

Related docs — read those for what this doc deliberately skips:

| Doc | Covers |
| --- | --- |
| `genos-platform/infra/gcp/README.md` ([repo](https://github.com/genos-tech/genos-platform/blob/main/infra/gcp/README.md)) | **Canonical bootstrap runbook** — first-time Terraform apply, image bootstrap, OAuth/custom-domain/Vertex setup, post-apply verification |
| [`ENVIRONMENTS.md`](./ENVIRONMENTS.md) | What is still used in Google Cloud, and production hosts |
| [`GCP_MIGRATION.md`](./GCP_MIGRATION.md) | Historical Railway→GCP migration rationale and service mapping |
| [`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md) | The Railway environment (still the config source of truth) |

---

## TL;DR — what kind of change → what you run

| Change | What deploys it |
| --- | --- |
| App code in `genos-api` / `genos-sockets` / `genos-collab` / `genos-frontend` | **Nothing — merge to `main`.** Each repo's CI has a deploy job that ships to Cloud Run automatically (gated on `DEPLOY_TO_GCP`, see below). |
| Infra (anything under `genos-platform/infra/gcp/*.tf`) | `terraform apply` from `genos-platform/infra/gcp` (§Terraform) |
| A scheduled job's command/cadence (`jobs.tf`) | `terraform apply` (§Scheduled jobs) |
| A **newer api image** onto the cron jobs | Automatic — CD re-pins them on every deploy (not `terraform apply`). Manual only for toggle-off/emergency: `gcloud run jobs update` (§Scheduled jobs) |
| A secret's **value** | `gcloud secrets versions add …` (§Secrets) |
| A **new** secret or new env wiring | Edit `secrets.tf` / `cloudrun.tf` + `terraform apply` |
| The **default emoji** catalog (`genos-api fixtures/default_emoji.zip`) | `gcloud run jobs execute genos-seed-emoji` (§Media storage) |

---

## Continuous deployment (the normal path)

Merging to `main` in each app repo triggers that repo's deploy job
(`ci.yml`; for `genos-api` it lives in `agent-evals.yml`, because the api
deploy is additionally **gated on the agent-eval quality gate**). The job
authenticates keylessly via Workload Identity Federation (repo secrets
`GCP_WIF_PROVIDER` + `GCP_DEPLOY_SA`), builds the image for
`linux/amd64`, pushes `:$GITHUB_SHA` + `:latest` to Artifact Registry,
then:

```bash
gcloud run deploy genos-<svc> --project amplified-album-496413-t2 \
  --region asia-northeast1 --image <AR>/<svc>:$GITHUB_SHA
gcloud run services update-traffic genos-<svc> --to-latest   # self-heal after an auto-revert
```

The api job also runs a **post-deploy smoke** (one real streamed
`/agent/ask/` on the new revision, with rollback to the previous
revision on failure). On smoke success it then **re-pins the four cron
jobs** (`genos-reindexer`, `genos-demo-cleanup`, `genos-judge-sampler`,
`genos-os-maintenance`) to the same `:$GITHUB_SHA` image, so the crons
move in lockstep with the service — they'd otherwise stay pinned to an
old digest (§Terraform "what apply does").

### The `DEPLOY_TO_GCP` switch

Deploy jobs run only when the per-repo GitHub Actions **variable**
`DEPLOY_TO_GCP` is `"true"`. Unset/false = Railway-only (CI still runs;
only the GCP ship is skipped).

```bash
gh variable list --repo genos-tech/genos-api            # check
gh variable set DEPLOY_TO_GCP --repo genos-tech/genos-api --body true   # or false
# repeat per repo: genos-sockets, genos-collab, genos-frontend
```

⚠️ Turning it **off freezes deploys, not the bill** — Cloud SQL, the
OpenSearch VM, Redis and warm Cloud Run keep billing. To actually cut
cost, stop or destroy the resources themselves.

### Did my merge actually deploy?

```bash
gh run list --repo genos-tech/genos-api --branch main --limit 3   # find the run
gh run view <run-id> --repo genos-tech/genos-api --json jobs \
  --jq '.jobs[] | .name + ": " + .conclusion'
gcloud run services describe genos-api --region asia-northeast1 \
  --format 'value(status.latestReadyRevisionName, status.url)'
```

Don't diagnose "stale bundle on GCP" by feel: for the frontend, `curl`
the live `assets/index-*.js` and grep for the value you shipped —
`VITE_*` is baked into the bundle, so the bundle *is* the config.

---

## Manual deploy (toggle off, or an emergency ship)

Backend services (api shown; sockets/collab are the same shape with
their repo + image name):

```bash
AR=asia-northeast1-docker.pkg.dev/amplified-album-496413-t2/genos
cd genos-api   # clean main
docker build --platform linux/amd64 -t $AR/api:manual-$(git rev-parse --short HEAD) .
docker push $AR/api:manual-$(git rev-parse --short HEAD)
gcloud run deploy genos-api --region asia-northeast1 \
  --image $AR/api:manual-$(git rev-parse --short HEAD)
gcloud run services update-traffic genos-api --region asia-northeast1 --to-latest
# Manual deploy bypasses CD, which is what re-pins the crons — so move the
# jobs onto this image too, or they keep running the old digest:
for j in genos-reindexer genos-demo-cleanup genos-judge-sampler genos-os-maintenance; do
  gcloud run jobs update "$j" --region asia-northeast1 \
    --image $AR/api:manual-$(git rev-parse --short HEAD)
done
```

**Frontend is special — do not hand-type the build args.** `VITE_*`
values are baked at build time, and the arg list keeps growing; a
hand-typed subset silently ships a bundle with features off (this
exactly happened with PostHog and, before that, web-push VAPID). Copy
the **exact** `docker build` command from the `deploy` job in
`genos-frontend/.github/workflows/ci.yml` — that job is the single
source of truth for the GCP arg set (it builds `Dockerfile.cloudrun`
with that environment's URLs).

---

## Terraform (infra changes)

All infra lives in `genos-platform/infra/gcp`. **State is local and
holds generated secrets** (DB password, JWT/Django keys) — it exists on
the maintainer's machine only, is gitignored, and must not be committed.

Because state is local, **apply and git must not drift**: merge the
`genos-platform` PR (and `git pull` on `main`) *before* applying, and
never apply from a stale checkout — an apply from an old commit reverts
whatever the newer commits changed.

```bash
cd genos-platform/infra/gcp
git pull                       # be on latest main FIRST
terraform fmt -check && terraform validate
terraform plan                 # read it — check nothing unexpected reverts
terraform apply
terraform output               # service URLs, IPs, WIF provider
```

What apply does / doesn't touch:

- **Cloud Run services**: their `image` is under `ignore_changes` — CI
  owns app versions; apply changes infra only.
- **Cloud Run jobs** (the crons): `image = var.images.api` (`…/api:latest`),
  **not** under `ignore_changes` — but `terraform apply` still does **not**
  move a job onto a newer api build. `var.images.api` is the literal `:latest`
  tag, so config == state == `:latest` and the plan is a **no-op** ("No
  changes") even though the job still runs whatever digest `:latest` resolved
  to at its *last* deploy. (`apply` only re-pins when that tag *string* changes,
  e.g. you pin `var.images.api` to a specific `:<sha>`.) **CD handles this on
  the normal path** — the `genos-api` deploy job re-pins all four jobs to the
  image it just built + smoke-verified (`:${GITHUB_SHA}`), so a merged fix
  reaches the crons in lockstep with the service. You only re-pin by hand for
  the toggle-off / emergency **manual deploy** (§Manual deploy), or to move a
  job without a full redeploy — **per job**: `gcloud run jobs update <job>
  --image …/api:latest --region asia-northeast1` (re-resolves `:latest` to
  today's digest; no tf drift, live keeps reporting the tag). See §Scheduled jobs.

---

## Scheduled jobs (Cloud Run Jobs + Cloud Scheduler)

Four crons mirror the Railway cron services (`jobs.tf`), all UTC:

| Job | Schedule | Command | Purpose |
| --- | --- | --- | --- |
| `genos-reindexer` | `0 * * * *` (hourly — slowed from Railway's 10 min for cost) | `opensearch_setup && opensearch_reindex --since-minutes 61` | Keeps search fresh; owns index recreation |
| `genos-demo-cleanup` | `0 3 * * *` | `cleanup_demo_users` | Sweeps >24 h demo users + their data |
| `genos-judge-sampler` | `0 4 * * *` | `agent_judge_sample` | Online LLM-judge quality trend |
| `genos-os-maintenance` | `0 5 * * *` | `opensearch_maintain` | Index health log + deleted-doc expunge at ≥ 5% share (see [`../search/OPENSEARCH_SYSTEM_OVERVIEW.md`](../search/OPENSEARCH_SYSTEM_OVERVIEW.md) §Index maintenance) |

Operate them:

```bash
gcloud run jobs execute genos-os-maintenance --region asia-northeast1   # run now
gcloud run jobs executions list --job genos-os-maintenance --region asia-northeast1
gcloud scheduler jobs run genos-os-maintenance --location asia-northeast1  # test the scheduler→job auth path
gcloud scheduler jobs describe genos-os-maintenance --location asia-northeast1 --format 'value(status)'

# Move a job onto the CURRENT api build. CD already re-pins the jobs on every
# deploy — run this by hand only for the toggle-off / emergency manual deploy,
# or to re-pin without a full redeploy. (`terraform apply` is a no-op here —
# see §Terraform "what apply does".)
AR=asia-northeast1-docker.pkg.dev/amplified-album-496413-t2/genos
for j in genos-reindexer genos-demo-cleanup genos-judge-sampler genos-os-maintenance; do
  gcloud run jobs update "$j" --image "$AR/api:latest" --region asia-northeast1
done
```

Job stdout (the reindex/maintenance JSON reports) is in Cloud Logging —
easiest via Console → Cloud Run → Jobs → job → execution → Logs.

> Keep the reindexer's `EMBEDDING_PROVIDER` in lockstep with the api
> (both pinned to Vertex via `local.job_env` in `jobs.tf`). Divergence =
> document and query vectors in different embedding spaces = k-NN noise.

---

## Media storage (uploads + default emoji)

> ⚠️ **Cloud Run truncates the upload tier ladder, and nothing in
> Terraform mitigates it.** Cloud Run rejects non-streamed requests over
> **32 MiB** at the edge — before Django, so the response is a Google
> 413 with no body, no `limit_reached`, and no `limit_mb`. The per-file
> tier ceilings are 5 / 25 / 50 / 100 / 200 MB
> ([`SUBSCRIPTION_TIERS.md`](./SUBSCRIPTION_TIERS.md) §1.2), so **pro,
> max and enterprise would all silently cap at ~32 MB** on GCP. Railway
> (today's prod) has no such ceiling: Django's
> `DATA_UPLOAD_MAX_MEMORY_SIZE` does not apply to multipart FILE parts,
> and gunicorn has no body-size setting — so the tier limit is reached
> and answers properly there.
>
> This matters at restore time, not now (the GCP env was destroyed
> 2026-07-30). Whoever brings it back must either raise the limit,
> switch those uploads to a streamed/resumable path, or lower the top
> tiers to match — and say which. It is written here rather than filed
> because the tier docs assert the ladder is correct and needs no work,
> which is true of the application and not of the edge.

User uploads — avatars, task attachments, custom + default emoji — are
`FileField`s under `MEDIA_ROOT`, which Django serves `/media/*` from
directly (`apis/urls.py` `serve_media`, in prod too — **not** the
DEBUG-gated `static()` helper). On GCP `MEDIA_ROOT` is backed by a
**private GCS bucket** (`amplified-album-496413-t2-media`) mounted via a
**GCS FUSE volume** at `/mnt/media` on the api service
(`DJANGO_MEDIA_ROOT=/mnt/media`; `execution_environment = GEN2` —
required for GCS volumes). This is the Cloud Run equivalent of Railway's
persistent Volume; without it `MEDIA_ROOT` is the **ephemeral
per-instance disk** and every upload vanishes on redeploy / isn't shared
across the up-to-4 instances. Defined in `media.tf` + the api service in
`cloudrun.tf` (`terraform apply`).

### Default emoji catalog

The global defaults (`team=NULL` rows, served like any custom emoji) are
seeded from `genos-api/origin/fixtures/default_emoji.zip` by the
`seed_default_emoji` command. It is **manual** — wired into no deploy
config — so it must be run per environment (fresh GCP had **0** rows). On
GCP it runs as the on-demand **`genos-seed-emoji`** Cloud Run job (no
scheduler; it mounts the same media bucket, so the images land where the
api serves them). Idempotent:

```bash
gcloud run jobs execute genos-seed-emoji --region asia-northeast1 --wait
```

After changing `default_emoji.zip`, re-pin the seed job to the new build
FIRST (its `:latest` is a `terraform apply` no-op, like the crons —
§Terraform), then execute:

```bash
AR=asia-northeast1-docker.pkg.dev/amplified-album-496413-t2/genos
gcloud run jobs update genos-seed-emoji --image "$AR/api:latest" --region asia-northeast1
gcloud run jobs execute genos-seed-emoji --region asia-northeast1 --wait
```

Verify (create a throwaway demo user — public + self-cleaning):

```bash
# objects present in the bucket?
gcloud storage ls gs://amplified-album-496413-t2-media/team_emoji/global/ | head
# end-to-end: POST /api/v2/user/demo/ → {access, team_id}; then
# GET /api/v2/team-emoji/?team_id=<team_id> → non-empty list of isDefault
# entries whose `url` returns HTTP 200 image/*.
```

> The `genos-demo-cleanup` cron does **not** mount the bucket, so
> demo-user-uploaded media orphans there over time — acceptable for this
> parallel env. If media ever needs CDN-grade delivery, swap to
> django-storages + signed URLs and drop the volume (see the `MEDIA_ROOT`
> comment in `genos-api apis/settings.py`).

---

## Secrets

Secret **containers** are Terraform-managed; **values** are seeded by
hand and never touch git or state-diffable files:

```bash
printf '%s' "$VALUE" | gcloud secrets versions add genos-tavily-api-key --data-file=-
```

Adding a *new* secret or wiring one into a service env = `secrets.tf` /
`cloudrun.tf` change + `terraform apply`. ⚠️ Seed the version **before**
the apply that references it — Cloud Run refuses to start a revision
whose `secret_key_ref` points at a versionless secret.

---

## Data operations (Cloud SQL)

`genos-pg` (PostgreSQL 18) is **private-IP only** — you cannot `psql` to
it from a laptop. Bulk loads/replaces go through GCS import
(`gcloud sql import sql genos-pg gs://…`), and small one-offs run from a
Cloud Run context (e.g. `gcloud run jobs execute` a management command).

**After any full DB replace, run `genos-reindexer` once by hand** — the
`RagChunk` tracking table arrives with the dump and no longer matches
the live OpenSearch index:

```bash
gcloud run jobs execute genos-reindexer --region asia-northeast1
```

---

## Verify after any deploy

Fast smoke (the full checklist is in the infra README §Verify):

```bash
curl -sS https://<api-domain>/api/v2/health/    # 200 + DB ping
# Frontend loads, and one real Spotlight ask returns sources — a Vertex
# embedding-dimension mismatch fails SILENTLY (empty results, no error),
# so exercise search, don't just boot-check.
```
