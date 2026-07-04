# genos-docs

Canonical documentation for the **Genos** system — architecture, design,
implementation history, and operator runbooks. No code; docs only. Carved out of
`genos-platform` so documentation has a home of its own rather than riding along
with the infra/orchestration repo.

The system is split across service repos under the [`genos-tech`](https://github.com/genos-tech) org:

| Repo | Role |
| --- | --- |
| [genos-api](https://github.com/genos-tech/genos-api) | Django + DRF backend, Spotlight AI + OpenSearch |
| [genos-sockets](https://github.com/genos-tech/genos-sockets) | Flask Socket.IO real-time messaging |
| [genos-collab](https://github.com/genos-tech/genos-collab) | Hocuspocus/Yjs collaborative editing |
| [genos-frontend](https://github.com/genos-tech/genos-frontend) | React + Vite web client |
| [genos-platform](https://github.com/genos-tech/genos-platform) | Infra + local orchestration (docker-compose, Terraform) |
| **genos-docs** | This repo — all system documentation |

## What's here

- **Architecture & design** — `SPOTLIGHT_ARCHITECTURE.md`,
  `SPOTLIGHT_QUALITY_ARCHITECTURE.md`, `SPOTLIGHT_FUTURE_ARCHITECTURE.md`
  (the forward-looking Tier 1–4 roadmap), `SPOTLIGHT_OPTIMIZATION_ROADMAP.md`,
  `OPENSEARCH_SYSTEM_OVERVIEW.md`, `02_opensearch_mvp_search_engine_design.md`.
- **Progress logs** — `SPOTLIGHT_Q0_Q2_PROGRESS.md` (the Q0–Q2 + Tier 1/2
  execution record).
- **Implementation histories** — the numbered `NN_*_implementation.md` series
  (agent phases, URL-link modal, PR linkage, web push, multilingual search, …).
- **Operator runbooks** — `RAILWAY_DEPLOY.md`, `GCP_MIGRATION.md`,
  `ENVIRONMENTS.md`, `MODEL_SWITCHING.md`, `OPENSEARCH_COMMANDS.md`,
  `HOW_TO_TEST.md`, `FULL_TESTS.md`, `BACKEND_SCALING.md`,
  `EMAIL_DOMAIN_SETUP.md`.

## Note on code references

Docs link to source with **relative paths that assume the old monorepo layout**
(e.g. `../backend_django/origin/...`). Those are historical — map the prefixes to
the split repos when following them: `backend_django`→genos-api,
`backend`→genos-sockets, `backend_collab`→genos-collab, `frontend`→genos-frontend.
