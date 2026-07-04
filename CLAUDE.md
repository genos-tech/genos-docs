# genos-docs — documentation repo

**Docs only, no code.** This repo is the canonical home for Genos system
documentation, carved out of `genos-platform` (it kept riding along with the
infra repo, which was awkward). Its git history predates the split — the docs'
full commit history was preserved when it moved here.

## The repos

Genos is split across repos under the `genos-tech` org
(`git@github.com:genos-tech/genos-*`), expected as siblings under
`~/git/genos-split/`:

| Repo | Role |
| --- | --- |
| `genos-api` | REST API, auth, chat/task/note/project, Spotlight AI + OpenSearch |
| `genos-sockets` | Real-time messaging (Flask + Socket.IO) |
| `genos-collab` | Collaborative BlockNote editing (Hocuspocus/Yjs) |
| `genos-frontend` | Web client (React 19 + TS + Vite) |
| `genos-platform` | Infra + local orchestration (docker-compose, Terraform) |
| `genos-docs` | This repo — all documentation |

## Where to start

- **Spotlight / Genos AI**: `SPOTLIGHT_ARCHITECTURE.md` (current state) →
  `SPOTLIGHT_QUALITY_ARCHITECTURE.md` → `SPOTLIGHT_FUTURE_ARCHITECTURE.md`
  (Tier 1–4 roadmap) → `SPOTLIGHT_Q0_Q2_PROGRESS.md` (execution log).
- **Search engine**: `OPENSEARCH_SYSTEM_OVERVIEW.md`,
  `02_opensearch_mvp_search_engine_design.md`, `22_multilingual_search_implementation.md`.
- **Ops**: `RAILWAY_DEPLOY.md`, `GCP_MIGRATION.md`, `ENVIRONMENTS.md`,
  `MODEL_SWITCHING.md`, `HOW_TO_TEST.md`.
- **Implementation history**: the numbered `NN_*_implementation.md` series.

## Conventions

- **Delivery**: one branch + GitHub PR per change, off `main`; the maintainer
  merges. Commit trailer: `Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>`.
- **Stale code links**: docs reference source with old-monorepo relative paths
  (`../backend_django/...` etc.). Map prefixes to the split repos:
  `backend_django`→api, `backend`→sockets, `backend_collab`→collab,
  `frontend`→frontend. These are historical and mostly not re-pathed.
- Cross-doc links between files in this repo are plain relative
  (`[X](X.md)`) and resolve within the repo.
