# Switching Models / Providers

Operator runbook for changing the embedding model and the LLM (Agent) model used by the search engine. Both choices are env-driven and decoupled — you can swap one without touching the other.

| Layer | Env var | Options | Where it's used |
|---|---|---|---|
| Embedding | `EMBEDDING_PROVIDER` | `openai` (default), `vertex` | Chunk indexing + query embedding |
| LLM (Agent) | `LLM_PROVIDER` | `gemini` (default), `claude`, `openai` | Agent answer/tool-use loop, reranker, query rewriter |

`docker exec` commands assume the local dockerised stack (`genos-platform/docker`), where the Django service container is **`genos-api`** and the app lives at `/app` (so `docker exec genos-api python manage.py <cmd>`).

## Environments at a glance

The provider is chosen **per environment** (and per service — see the reindexer notes in `RAILWAY_DEPLOY.md`). The one rule that must hold **everywhere**: the embedding provider/model used to **index** must match the one used to **query**, or document and query vectors land in different spaces and search returns noise. Keep each environment internally consistent, and **reindex whenever you switch** the embedding provider.

| Env | Embedding | LLM | Vertex auth |
|---|---|---|---|
| **Local** (docker) | `openai` *or* `vertex` | `gemini` (AI Studio key or Vertex), `claude`, or `openai` | SA **key file** mounted into `genos-api`; set `GEMINI_SA_HOST_FILE` (host path) + `GEMINI_SERVICE_ACCOUNT_FILE=/secrets/gcp-sa.json` in `docker/.env` |
| **Railway** | `openai` *or* `vertex` | same options | SA JSON base64 → `GEMINI_SA_BASE64`, decoded to a file at container start (see `RAILWAY_DEPLOY.md`) |
| **GCP** (Cloud Run) | `vertex` | `gemini` on Vertex | runtime **service account** via ADC — no key file |

To run **the same models everywhere** (Vertex `gemini-embedding-001` + Vertex Gemini in all three), set `EMBEDDING_PROVIDER=vertex` + `GEMINI_USE_VERTEX=true` in each; only the *auth* differs (key file locally / Railway, ADC on GCP). The embedding **model** defines the vector space, **not the region** — a chunk embedded by any env with `gemini-embedding-001@1536` is comparable everywhere, so the index stays consistent across local/Railway/GCP.

### Region gotcha (Vertex): embeddings and the LLM can need different regions

Vertex serves models **per region**, and the sets don't overlap for every model (verified July 2026 on project `amplified-album-496413-t2`):

- `gemini-embedding-001` → `us-central1`, `asia-northeast1` (regional; **not** on `global`).
- `gemini-3.5-flash` → `asia-northeast1` and the **`global`** endpoint — but **NOT `us-central1`**.
- `gemini-3.8-flash`, `gemini-3.6-flash` and `gemini-3.5-flash-lite` → **`global` only**. A real tool-calling request returned 404 in both `asia-northeast1` and `us-central1` and succeeded on `global` (verified 2026-11-02, same project). A deployment that pins a regional `GEMINI_LLM_LOCATION`/`GEMINI_LOCATION` for the LLM will 404 every call.
  **`gemini-3.8-flash` also timed out on 6 of 14 trivial requests on `global`** (`504 DEADLINE_EXCEEDED`; `gemini-3.6-flash` 14/14 fine, ~1.5 s), and a billed bakeoff on it finished 7 of 81 cases in 66 minutes (genos-api #487). *Serving* an id is not the same as being usable: time 10+ sequential requests before promoting a Gemini model.
- `gemini-4-hydrogen` (the server default since MIP-2366) → Google lists **`global`**, `us` and `eu`; production uses `global`. **Not called live before the switch** (read from Google's model page on 2026-11-27).
- `gemini-4-neon` is **not** in our catalog: Google's page says it "is available to verified enterprise customers in select regions". Confirm access with one call on the production project before listing it.
- `*-preview` LLM models (e.g. `gemini-3.1-pro-preview`) → typically **`global`** only.

`GEMINI_LOCATION` drives BOTH the embedder and the LLM. When no single region serves both, set **`GEMINI_LLM_LOCATION`** to override the LLM region only (it falls back to `GEMINI_LOCATION`), keeping embeddings on a region that serves `gemini-embedding-001`. A combo that works for everything: **`GEMINI_LOCATION=us-central1`** (embeddings) + **`GEMINI_LLM_LOCATION=global`** (flash + preview). Railway production sets `GEMINI_LOCATION=global` (the LLM client is what matters there). GCP prod used `asia-northeast1` + `global` the same way (`vertex_location` + `vertex_llm_location` in `infra/gcp`; that environment has since been torn down).

---

## A. Switching the embedding model

The embedding model affects every chunk stored in OpenSearch. Two flavours of change:

| Change | Index recreate? | Reindex? |
|---|---|---|
| Same dim, different model name (e.g. OpenAI → Vertex at 1536, or `text-embedding-3-small` → `gemini-embedding-001`) | No | **Yes** — every chunk re-embeds |
| Different dim (e.g. 1536 → 768 or 3072) | **Yes** — bump `OPENSEARCH_INDEX` suffix | **Yes** |

The reindex is automatic: `RagChunk.embedding_model` is checked at ingestion time and any mismatch triggers a re-embed of the chunk ([ingestion.py:144](../../genos-api/origin/search_engine/ingestion.py#L144)).

### A1. Switch from OpenAI to Vertex AI (same 1536 dim — no index recreate)

```bash
# .env (or Railway env)
EMBEDDING_PROVIDER=vertex
VERTEX_EMBEDDING_MODEL=gemini-embedding-001      # default; truncated via Matryoshka
VERTEX_EMBEDDING_DIMENSIONS=1536                  # default; matches existing index

# Reuse the same Vertex auth that the Gemini LLM uses:
GEMINI_USE_VERTEX=true
GEMINI_PROJECT=<gcp-project-id>
GEMINI_LOCATION=us-central1                       # serves gemini-embedding-001
GEMINI_LLM_LOCATION=global                        # if your LLM model isn't in
                                                  #   GEMINI_LOCATION (see region gotcha)
GEMINI_SERVICE_ACCOUNT_FILE=/path/to/sa.json      # or use GOOGLE_APPLICATION_CREDENTIALS
```

> **Local docker:** the compose `api` service forwards these vars from `docker/.env` and bind-mounts the key read-only. Set `GEMINI_SA_HOST_FILE=/abs/host/path/sa.json` (host path, kept out of git) and `GEMINI_SERVICE_ACCOUNT_FILE=/secrets/gcp-sa.json` (the in-container path it's mounted to), then `docker compose up -d api`.

Then re-embed all existing chunks:

```bash
docker exec genos-api python manage.py opensearch_reindex
```

Expected output: `chunks_changed` ≈ `chunks_total` (every chunk's `embedding_model` differs from the previous run, so they all re-embed).

### A2. Switch back to OpenAI

```bash
# .env
EMBEDDING_PROVIDER=openai     # or just unset
OPENAI_API_KEY=sk-...
# OPENAI_EMBEDDING_MODEL and OPENAI_EMBEDDING_DIMENSIONS keep their defaults

docker exec genos-api python manage.py opensearch_reindex
```

### A3. Same provider, different model with the same dim

Example: stay on OpenAI but switch from `text-embedding-3-small` (1536) to `text-embedding-3-large` (3072).

```bash
# .env
OPENAI_EMBEDDING_MODEL=text-embedding-3-large
OPENAI_EMBEDDING_DIMENSIONS=3072

# Bump the physical index so the new dim takes effect:
OPENSEARCH_INDEX=knowledge_chunks_v3

# Recreate the index, then reindex:
docker exec genos-api python manage.py opensearch_setup --recreate
docker exec genos-api python manage.py opensearch_reindex
```

The `--recreate` wipes the old physical index and rebuilds it with the new `knn_vector.dimension`. The `OPENSEARCH_ALIAS` (`knowledge_chunks_current`) is repointed to the new physical index, so the query path picks it up with no code change.

### A4. Vertex with a different dimension

`gemini-embedding-001` is natively 3072-dim, truncatable via Matryoshka to any size:

```bash
EMBEDDING_PROVIDER=vertex
VERTEX_EMBEDDING_MODEL=gemini-embedding-001
VERTEX_EMBEDDING_DIMENSIONS=3072        # or 768, etc.
OPENSEARCH_INDEX=knowledge_chunks_v2    # bump because dim changed
```

Then run `opensearch_setup --recreate` + `opensearch_reindex` as in A3.

### Vertex batch-size gotcha

If you see `HTTP 400 "instances must contain at most 1 element"` during reindex, the Vertex model you picked has a per-request batch limit lower than the default `EMBEDDING_BATCH_SIZE=100`. Fix:

```bash
SEARCH_EMBEDDING_BATCH_SIZE=1
```

`gemini-embedding-001` is fine with batches in the current `asia-northeast1` region; this is mostly a concern if you swap to `gemini-embedding-2-preview` or a regionally restricted model. See [`vertex_embedder.py`](../../genos-api/origin/search_engine/embeddings/vertex_embedder.py) docstring.

---

## B. Switching the LLM (Agent) model

The LLM model affects the agent answer loop, the optional reranker, and the optional query rewriter. **No reindex needed** — only ephemeral request-time calls change.

### B1. Switch from Gemini to Claude

```bash
LLM_PROVIDER=claude
CLAUDE_API_KEY=sk-ant-...
CLAUDE_MODEL=claude-sonnet-5-5        # default (the catalog's middle rung)
CLAUDE_MAX_TOKENS=4096                # default; adaptive thinking spends from this too
```

Claude is called **directly on api.anthropic.com** with `CLAUDE_API_KEY` (not through Vertex Model Garden) and bills outside GCP. Restart the Django container so the worker process re-reads env:

```bash
docker compose up -d api    # recreate so the container re-reads docker/.env
```

No reindex, no setup command — the next `/api/v2/agent/ask` request uses Claude.

Things that are specific to the current Claude catalog (`claude-haiku-5-5` / `claude-sonnet-5-5` / `claude-opus-5-5`):

- **They think by default.** The catalog's per-model `effort:` (haiku `low`, sonnet `medium`, opus `medium`) makes the client send `thinking: {type: adaptive}` plus `output_config.effort`. A model with no `effort:` gets neither, which is what the older models require (Haiku 4.5 rejects both). Thinking tokens come out of `CLAUDE_MAX_TOKENS`; a `max_tokens` stop is logged as a warning.
- **No `temperature`.** All three return a 400 for a non-default value (`supports_temperature: false`).
- **Refusals.** Claude can decline with HTTP 200 and `stop_reason: "refusal"`. The agent ends that run with "The AI model declined to answer this request" and the request is scored `safety_refusal`, which is not billed.
- **Haiku 5.5 is tiered:** a request whose prompt (cache reads and writes included) is over 100K tokens is billed at $0.50/$2.50 instead of $0.10/$0.50; the catalog's `long_prompt_price` models that in the cost ledger.

### B2. Switch back to Gemini (AI Studio)

```bash
LLM_PROVIDER=gemini
GEMINI_API_KEY=AIza...                # from https://aistudio.google.com/apikey
GEMINI_USE_VERTEX=false               # or unset

docker compose up -d api    # recreate so the container re-reads docker/.env
```

### B3. Switch Gemini auth from AI Studio to Vertex AI

Same model family, different auth/billing. Useful when moving to GCP-native deployment.

```bash
LLM_PROVIDER=gemini
GEMINI_USE_VERTEX=true
GEMINI_PROJECT=<gcp-project-id>
GEMINI_LOCATION=us-central1
GEMINI_LLM_LOCATION=global                      # if GEMINI_MODEL isn't served in
                                                #   GEMINI_LOCATION (region gotcha)
GEMINI_SERVICE_ACCOUNT_FILE=/path/to/sa.json    # or GOOGLE_APPLICATION_CREDENTIALS
# GEMINI_API_KEY is ignored when GEMINI_USE_VERTEX=true

docker compose up -d api    # recreate so the container re-reads docker/.env
```

Note: the service account must have `roles/aiplatform.user`.

### B4. Same provider, different **server default** model

This changes what users with **no saved preference** get. It does not add or remove anything from the picker — for that see B5.

```bash
GEMINI_MODEL=gemini-4-hydrogen          # the committed default
GEMINI_LLM_LOCATION=global              # the 3.x flash models and *-preview are global-only on Vertex; Gemini 4 is global, us or eu
# or
CLAUDE_MODEL=claude-opus-5-5
# or
OPENAI_MODEL=gpt-5.6-terra

docker compose up -d api    # recreate so the container re-reads docker/.env
```

The value **must exist in the catalog** (B5). `test_default_models_are_in_catalog` enforces that for the committed defaults, but an env override bypasses it: `_server_default_choice()` deliberately does *not* validate, as an operator escape hatch. A stale override therefore ships silently — the loop runs a model the picker never offers, and it may be retired at the provider.

> If that test fails on your machine and not in CI, check your local `docker/.env` for a stale `GEMINI_MODEL` / `CLAUDE_MODEL` pin.

> **Production pins these.** Railway's `backend-django` sets `GEMINI_MODEL` (and a `CLAUDE_MODEL`), and an env var beats the code default. After any catalog swap, update those variables in the same change, or the server default stays on an id the catalog no longer lists: it is then `unpriced` in the cost ledger and has no per-model quota. (At the 2026-11-02 refresh prod had `GEMINI_MODEL=gemini-3.6-flash` and `CLAUDE_MODEL=claude-sonnet-4-6`.) Read them with a name filter, never a full dump: `railway variables --service backend-django | grep -E 'LLM_PROVIDER|GEMINI_MODEL|CLAUDE_MODEL|OPENAI_MODEL|GEMINI_LLM_LOCATION|GEMINI_LOCATION'`.

---

### B5. Adding, removing or swapping a **user-selectable** model

Since genos-api #154 the catalog lives in **[`genos-api/apis/llm_models.yaml`](../../genos-api/apis/llm_models.yaml)** — one file, hand-editable, loaded at boot. Each provider offers exactly three rungs: **light / middle / highend**.

**The edit is the whole job:**

```yaml
- model: gemini-4-hydrogen       # exact id sent to the provider API
  class: light                   # light | middle | highend (a COST bucket, picks the daily cap)
  label: Gemini 4 Hydrogen       # shown in the Settings picker
  note: Balanced speed and quality — the default.
  price: { input: 1.50, output: 7.50, cached_input: 0.075, cache_write: 1.875 }  # USD / 1M, all four required
  thinking_level: medium         # Gemini 4: see below
  explicit_cache: false
  group_parallel_calls: true
  supports_temperature: false    # optional; omit `temperature` for models that reject or ignore it
```

**Gemini 4 needs three more keys** (MIP-2366). Without them its requests fail:

| Key | What it does |
| --- | --- |
| `thinking_level: low\|medium\|high` | Sends `thinking_level`, never `thinking_budget` (a 400 on Gemini 4). Thinking cannot be turned off: a caller's budget becomes `low`, and an output cap gets 4,096 tokens of room for it. |
| `explicit_cache: false` | No explicit context cache (not supported), even with `GEMINI_EXPLICIT_CACHE=true`. Implicit caching still applies. |
| `group_parallel_calls: true` | Replays one parallel turn as one turn of calls and one turn of results, with the thought signature on the first call only. The interleaved form is a 400. |

When you swap a model, give the new entry `replaces: [<old id>]`: a member whose saved model is the old one then keeps that effort level instead of dropping to the default (low).

Optional per-model keys: `supports_temperature`, `caps:` (per-tier override), `effort:` (Claude: `low|medium|high|xhigh|max`, pins thinking depth), and `long_prompt_price:` (a second rate card for a request whose prompt is over `above_tokens`; today only `claude-haiku-5-5`). The full field list is the comment block at the top of the YAML.

No migration, no frontend change (labels and notes are served from here via `GET /agent/models/`), and **no per-tier quota edit** — daily caps are declared per *class* in the same file, so a swapped model inherits its predecessor's cap.

That last point is the reason the caps moved out of `settings.py`. **A model missing from `model_daily` is UNLIMITED, not zero.** Under the old hand-written table, adding a rung and forgetting one of four tiers silently uncapped a premium model — no error, no 429, just an unbounded subsidy that only showed up on the invoice. Deriving caps from the catalog makes that mistake unexpressible.

**Rules the loader enforces at boot** (it raises rather than starting — every one of these fails silently otherwise):

| Rule | Why |
| --- | --- |
| Each provider's list is ordered **cheapest first** | `cheaper_models_same_provider()` treats list order *as* cost order. A rung in the wrong slot makes quota fallback step **up** in price while reporting a step down. Equal-priced capability rungs are allowed. |
| Every tier declares a cap for all three classes | A missing class = unlimited for every model in it. |
| `caps:` overrides name a real tier | A tier typo would be a silent no-op — the intended exception just never applies. |
| No duplicate model ids, all fields present | — |

**Before adding any model, prove it serves with ONE real tool-using request** — the only thing that actually shows an id works, and the catalog's standing rule. Claude and OpenAI are called directly (`api.anthropic.com`, `api.openai.com`; Model Garden is not involved and is not a constraint), so a Claude/GPT id is proven with its API key. A **Gemini** id must be proven on **Vertex in the location you run**: serving differs per region (see the region gotcha above), and the Gemini Developer API listing is not evidence. Test the request exactly as the client sends it, with and without `temperature`: some families return a 400 (Claude 5.x), others accept and ignore it (Gemini 3.x on Vertex: measured on 3.8-flash, where temperature 0.0 and 2.0 both returned the same answer 10/10) — record which in `supports_temperature`.

**Existing users' saved preferences.** A user whose saved model you removed keeps their **provider** — they resolve to that provider's server default, not to the global one. Without that, every catalog refresh would silently move all Claude and GPT users onto Gemini while the picker still displayed their old choice. Pinned by `test_stale_model_KEEPS_a_non_default_provider`.

**Held-back providers.** Genos offers Gemini only for now (MIP-2246, Ken 2026-11-29). `HELD_BACK_PROVIDERS` in `origin/search_engine/llm/choice.py` (`claude`, `openai`) makes `PATCH /api/v2/user/preferences/llm-model/` refuse them, and a preference saved earlier resolves to the default provider at ask time (the stored value is kept). Their catalog entries stay, so the settings picker keeps showing them greyed out (`HELD_BACK_PROVIDERS` in genos-frontend's `SettingsModal.tsx`). To offer one again: remove it from both sets, confirm the API key, and update the [subprocessor register](./SUBPROCESSORS.md) first.

**Extended-thinking models and `temperature`.** Some model families reject `temperature` with a hard 400 (Claude 5.x); Gemini 3.x on Vertex accepts it and ignores it. Declare `supports_temperature: false` on those entries — `claude_client.py` and `gemini_client.py` both read it from the catalog and omit the parameter. It used to be a `startswith("claude-opus-4-7")` string test in the adapter, which stopped covering the family the moment a new thinking model was added, i.e. on the next swap. Models that think by default also need an explicit `effort:` (Claude) so the request does not depend on whatever each model's default happens to be.

**Checklist:**

1. Edit `apis/llm_models.yaml`.
2. Update `GEMINI_MODEL` / `CLAUDE_MODEL` / `OPENAI_MODEL` in `settings.py` if you removed a default — **and the same variables on Railway** (see the production-pin note under B4).
3. `docker compose up -d api` — a bad catalog fails the boot loudly.
4. Run the api tests.
5. **Effort interplay** (`AGENT_EFFORT_LEVELS`): effort = list position, so a swap remaps efforts automatically — but **rung 1 of the default provider IS the default experience** (the medium invariant in [EFFORT_LEVELS.md](./EFFORT_LEVELS.md)); swapping that slot is a default-model change with the usual eval bar.
6. If the new model's cost class differs from the one it replaced, re-check [`LLM_TIER_COST_OPTIMIZATION.md`](./LLM_TIER_COST_OPTIMIZATION.md) §12 — caps are sized on the **priciest model in each class**, so a more expensive rung widens the subsidy envelope without changing a single number.

---

## C. Switching both embedding and LLM together

Just stack the env vars from sections A and B. **Order matters locally:** set env → **recreate the container so it has the new env** → run the embedding-side commands (`opensearch_setup --recreate` if dim changed, then `opensearch_reindex`). The reindex runs *inside* the container via `docker exec`, so it uses whatever env the container booted with — reindex before recreating and it re-embeds under the OLD provider.

```bash
# Example: move everything to Vertex AI / GCP-native (mirrors GCP prod)
EMBEDDING_PROVIDER=vertex
LLM_PROVIDER=gemini
GEMINI_USE_VERTEX=true
GEMINI_PROJECT=<gcp-project-id>
GEMINI_LOCATION=us-central1                  # embeddings region
GEMINI_LLM_LOCATION=global                   # LLM region (flash + preview)
GEMINI_SERVICE_ACCOUNT_FILE=/secrets/gcp-sa.json
GEMINI_SA_HOST_FILE=/abs/host/path/sa.json   # local docker: host path to mount

docker compose up -d api                             # 1. recreate: pick up new env
docker exec genos-api python manage.py opensearch_reindex   # 2. re-embed under Vertex
```

---

## Verification

After any switch, smoke-test inside the container:

```bash
# 1. Confirm the active embedder + a real query embedding end-to-end.
#    Prints e.g. "OpenAIEmbedder" or "VertexEmbedder"; a 200 from the
#    provider proves auth/region are good before you reindex.
docker exec genos-api python manage.py shell -c "
from origin.search_engine.embeddings import embed_one, _get_embedder
print('embedder:', type(_get_embedder()).__name__)
print('dims:', len(embed_one('hello world')))
"

# 2. (Vertex LLM) Confirm the Gemini model is served in the LLM region.
#    A 404 'Publisher model ... was not found' means the model isn't in
#    GEMINI_LLM_LOCATION (or GEMINI_LOCATION) — see the region gotcha above.
docker exec genos-api python manage.py shell -c "
from django.conf import settings
from origin.search_engine.llm.gemini_client import _get_client
m = settings.SEARCH_ENGINE['GEMINI_MODEL']
print(m, '->', (_get_client().models.generate_content(model=m, contents='Reply OK').text or '').strip())
"

# 3. Hit the search endpoint to confirm OpenSearch returns hits with the new index
curl -s -X POST http://localhost:8890/api/v2/search/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <jwt>" \
  -d '{"query": "any seeded query string"}' | jq '.'

# 4. Hit the agent endpoint to confirm the LLM swap
curl -s -X POST http://localhost:8890/api/v2/agent/ask \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <jwt>" \
  -d '{"query": "what tasks do I have?"}' | jq '.'
```

### What to watch out for

- **Empty search results after embedding switch** → the reindex didn't run or didn't finish, OR the index vectors are from a different provider than the query path. Check the `RagChunk.embedding_model` distribution — after a clean switch every row should show the new model: `docker exec genos-api python manage.py shell -c "from origin.search_engine.models import RagChunk; from collections import Counter; print(Counter(RagChunk.objects.values_list('embedding_model', flat=True)))"`
- **HTTP 400 from Vertex during reindex** → batch size; see Section A's "Vertex batch-size gotcha".
- **`RuntimeError: Unknown EMBEDDING_PROVIDER ...`** → typo in env var; valid values are `openai` or `vertex` ([embeddings/__init__.py](../../genos-api/origin/search_engine/embeddings/__init__.py)).
- **`RuntimeError: Unknown LLM_PROVIDER ...`** → typo in env var; valid values are `gemini`, `claude` or `openai` ([llm/__init__.py](../../genos-api/origin/search_engine/llm/__init__.py)).
- **404 `Publisher model ... was not found` from Vertex** → the Gemini model is not served in the configured LLM location; use `GEMINI_LLM_LOCATION=global` for the 3.x flash models.
- **Claude `401 invalid x-api-key`** → `CLAUDE_API_KEY` is wrong or revoked; every model fails identically, so it is not an id problem.
- **Vertex auth errors** (`PermissionDenied`, `Unauthenticated`) → service account missing `roles/aiplatform.user`, or `GEMINI_SERVICE_ACCOUNT_FILE` path not mounted into the container.

---

## Reference: full env-var matrix

```bash
# --- Embedding ---
EMBEDDING_PROVIDER=openai|vertex                  # default: openai

# OpenAI path
OPENAI_API_KEY=sk-...
OPENAI_EMBEDDING_MODEL=text-embedding-3-small     # default
OPENAI_EMBEDDING_DIMENSIONS=1536                  # default

# Vertex path (requires GEMINI_USE_VERTEX=true)
VERTEX_EMBEDDING_MODEL=gemini-embedding-001       # default
VERTEX_EMBEDDING_DIMENSIONS=1536                  # default (Matryoshka-truncated from 3072)

# Shared
SEARCH_EMBEDDING_BATCH_SIZE=100                   # lower if Vertex returns 400

# --- LLM (Agent) ---
LLM_PROVIDER=gemini|claude|openai                 # default: gemini

# Gemini path — Mode A (AI Studio)
GEMINI_API_KEY=AIza...
GEMINI_MODEL=gemini-4-hydrogen                    # default (must be in apis/llm_models.yaml)

# Gemini path — Mode B (Vertex AI). Also used by EMBEDDING_PROVIDER=vertex.
GEMINI_USE_VERTEX=true|false                      # default: false
GEMINI_PROJECT=<gcp-project-id>
GEMINI_LOCATION=us-central1                       # default; drives EMBEDDINGS + LLM
GEMINI_LLM_LOCATION=                              # optional: LLM-only region override
                                                  #   (falls back to GEMINI_LOCATION).
                                                  #   Set to `global` for a *-preview
                                                  #   or a flash not served in your
                                                  #   embedding region — see region gotcha.
GEMINI_SERVICE_ACCOUNT_FILE=/path/to/sa.json      # or GOOGLE_APPLICATION_CREDENTIALS
# Local docker only: host path of the SA key, bind-mounted read-only to
# GEMINI_SERVICE_ACCOUNT_FILE by docker-compose. Keep out of git.
GEMINI_SA_HOST_FILE=/abs/host/path/sa.json
# Railway only: base64 of the SA JSON, decoded to a file at container start.
GEMINI_SA_BASE64=<base64>

# Claude path
CLAUDE_API_KEY=sk-ant-...
CLAUDE_MODEL=claude-sonnet-5-5                    # default (must be in apis/llm_models.yaml)
CLAUDE_MAX_TOKENS=4096                            # default; thinking tokens count against it

# OpenAI path (shares OPENAI_API_KEY with the OpenAI embedder)
OPENAI_MODEL=gpt-5.6-terra                        # default
OPENAI_MAX_TOKENS=4096                            # default

# --- Index (only relevant when changing embedding dim) ---
OPENSEARCH_INDEX=knowledge_chunks_v1              # bump suffix on dim change
OPENSEARCH_ALIAS=knowledge_chunks_current         # stable; what the app queries
```
