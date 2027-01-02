# Environments: production is Railway only

**Railway is the only environment.** Merged is not live: Railway deploys the
branch `release`, which the [release command](https://github.com/genos-tech/genos-platform/blob/main/tools/release/README.md)
moves to `main` once a day, at 13:00 Japan time
([`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md)).

There used to be a second, parallel copy of Genos on Google Cloud. It is retired:

- **2026-07-30:** the app environment was destroyed with Terraform (Cloud Run,
  Cloud SQL, Memorystore, the OpenSearch VM). The destroy stalled on the
  SQL/service-networking resources and was cleared with `terraform state rm`, so
  the local tfstate managed zero resources afterwards.
- **2026-12-11:** its four DNS records and four Cloud Run domain mappings were
  removed. There is no Genos host on Google Cloud.

The Terraform in `genos-platform/infra/gcp` is kept for reference. ⚠️ An
untargeted `terraform apply` there would try to build the whole environment again
(about $150/mo).

## What is still used in Google Cloud

Project `amplified-album-496413-t2`:

| Resource | Used by |
| --- | --- |
| Vertex AI (Gemini LLM and embeddings), through the `gemini-api-service@` service account | Production on Railway (`GEMINI_SA_BASE64`) and CI evals |
| The `…-ai-cost-reports` bucket (that service account has `storage.objectAdmin` on it) | The three Railway AI cost dashboard crons |
| Artifact Registry repo `genos` (the multilingual OpenSearch image) | CI: `agent-evals`, `agent-eval-bakeoff`, `opensearch-image-cache` |

A `…-media` bucket is left over from the destroyed environment
([`BACKUP_RESTORE.md`](./BACKUP_RESTORE.md) §8.1).

The `stale-run-reaper` and `ai_cost_report --alert` crons ran only on Google
Cloud when it was destroyed.

## CI and Google Cloud

The `agent-evals` workflow in genos-api still uses Vertex and Artifact Registry.
The repo variable `RUN_AGENT_EVALS` turns it on; `DEPLOY_TO_GCP` stays `false`.
There is no Cloud Run deploy job in `agent-evals.yml` any more; see
[`MCP_SERVER.md` §6.2](MCP_SERVER.md).

## Production hosts

| Service | Host |
| --- | --- |
| Frontend | `genosai.dev` |
| API (django) | `api.genosai.dev` |
| Sockets (flask) | `app.genosai.dev` |
| Collab (node) | Railway's own domain |

> ⚠️ **The sockets host is `app.genosai.dev`, and it is NOT the web client.**
> Verified 2026-08-13: `CNAME` to a Railway name,
> and every response carries `server: railway-hikari` with **no `cf-ray`**. Those
> two together are the load-bearing signals: Railway served it, and no Cloudflare
> proxy was in the socket path on that date — i.e. the record was DNS-only (grey
> cloud). Responses also carry `x-railway-edge: hnd1`, but that is whichever
> Railway edge PoP served the probe (Tokyo, here), not a per-service constant —
> don't treat a different value as evidence the topology changed. And the grey/orange
> state is a per-record Cloudflare toggle that nothing in this doc pins, so it can be flipped at any time without a repo change. **Before blaming
> or clearing the proxy for a header-less socket failure, re-check for a `cf-ray`
> header rather than relying on this note.**
> `https://app.genosai.dev/` returns
> `{"service":"chat-app-flask","status":"ok"}` and any SPA route on it 404s from
> Werkzeug; the client is the apex `genosai.dev`. Triage recipe for socket/CORS
> errors: [RAILWAY_DEPLOY.md](RAILWAY_DEPLOY.md) → "CORS / WebSocket blocked".

## Shared secrets

`JWT_SECRET_KEY` (api) and `JWT_SECRET` (collab) must share one value. sockets
has none since MIP-621 (it forwards tokens to the api).
`COLLAB_INTERNAL_SECRET` (api + collab) is a second shared value, never equal to
the JWT one. `SOCKETS_INTERNAL_SECRET` (api + sockets, MIP-1336) is a third,
equal to neither.
