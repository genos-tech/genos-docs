# OpenSearch system — recap & reference

A single-pager reference for how the OpenSearch indexing + search layer
works end-to-end. Use this when you need to remember: *what's in the
index, how does a query get answered, where do I tune X*. Phased
implementation history lives in `01_...md` through `14_...md`; this
doc is the steady-state snapshot.

Last refreshed for **`INDEX_SCHEMA_VERSION = "v2"`** (see
[index_config.py](../backend_django/origin/search_engine/index_config.py)).

---

## TL;DR

- One OpenSearch index holds **chunks** from chats, tasks, notes,
  thread summaries, and note summaries. Each chunk has a vector
  embedding + keyword fields + tenant/ACL metadata.
- Two consumers query it: **Spotlight Cmd-K** (`/api/v2/search/`) and
  the agent's **`search_knowledge_base`** tool. Both route through the
  same `search()` function with different `mode=` settings.
- Search is **hybrid**: BM25 (keyword lane) + k-NN (vector lane), fused
  via **Reciprocal Rank Fusion (RRF)**, then chunk-type re-weighted,
  freshness-decayed, grouped per entity, and (optionally) reranked.
- Thread Q&A and Note Q&A endpoints are **DB-only** — they read note /
  thread rows directly. They don't hit OpenSearch.
- Writes go through the **chunker → ingestion pipeline** — diff against
  `RagChunk` tracking table, embed only the new/changed chunks, bulk-
  index, delete stale. Idempotent.

---

## Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│  Postgres (source of truth)                                       │
│  ChatMaster / DMMessages / TaskMaster / Note*Master / ...        │
│         │                                                         │
│         │ python manage.py opensearch_reindex                     │
│         ▼                                                         │
│  ┌───────────────┐    ┌────────────────────┐                     │
│  │   Chunkers    │ →  │  ingestion.py      │                     │
│  │ (5 modules)   │    │  diff/embed/upsert │                     │
│  └───────────────┘    └────────────────────┘                     │
│         │                       │                                 │
│         │ EntityChunks          │ embed_texts() (OpenAI/Vertex)  │
│         ▼                       ▼                                 │
│  ┌─────────────────────────────────────────────────────────────┐ │
│  │  OpenSearch index (alias: knowledge_chunks_current)          │ │
│  │   ─ chunks with embedding + keyword + text fields            │ │
│  │   ─ HNSW (cosine, Lucene)                                    │ │
│  └─────────────────────────────────────────────────────────────┘ │
│         ▲                                                         │
│         │ hybrid query                                            │
│  ┌──────┴──────────────┐                                          │
│  │  search.py          │ ← Spotlight UI (/api/v2/search/)         │
│  │  hybrid pipeline    │ ← Agent tool (search_knowledge_base)     │
│  └─────────────────────┘                                          │
└──────────────────────────────────────────────────────────────────┘
```

---

## What's indexed

Each chunker produces `EntityChunks` (a batch of chunks for one
logical entity). The ingestion pipeline diffs incoming chunks against
the `RagChunk` tracking table by `text_hash` and only re-embeds the
new/changed ones.

| Chunker | Entity type | Chunk type(s) | When | Notes |
|---|---|---|---|---|
| [chat_chunker.py](../backend_django/origin/search_engine/chunkers/chat_chunker.py) | `chat` | `chat_message`, `chat_thread_window` | DM/GM/PM/MDM messages, threads | Focal message + N preceding messages folded into `search_text` for context (`RAG_CHAT_CONTEXT_WINDOW=2`). Window chunks suppressed when a `ThreadSummary` row exists. |
| [task_chunker.py](../backend_django/origin/search_engine/chunkers/task_chunker.py) | `task` | `task_title_content`, `task_content_chunk` (long bodies), `task_comment` | TaskMaster + TaskComments | Long bodies (>1500 chars) split: title chunk + content chunk. Comments get one chunk each. All carry `task_status`/`assignee_id`/etc. |
| [note_chunker.py](../backend_django/origin/search_engine/chunkers/note_chunker.py) | `note` | `note_section` | PersonalNote / TaskNote / ChatNote | Heading-bounded sections. Title prepended to every section's `search_text` so topical queries still surface the right section. |
| [note_folder_chunker.py](../backend_django/origin/search_engine/chunkers/note_folder_chunker.py) | `note_folder` | `note_folder` | PersonalNoteFolder (My Notes, Team Notes, cross-team shared) | One chunk per folder: the name, plus its parents as gated context (MIP-841). Typeahead only. |
| [thread_summary_chunker.py](../backend_django/origin/search_engine/chunkers/thread_summary_chunker.py) | `thread_summary` | `thread_summary` | `ThreadSummary` rows (created on-demand when a user clicks ✨ Ask) | One chunk per summary. |
| [note_summary_chunker.py](../backend_django/origin/search_engine/chunkers/note_summary_chunker.py) | `note_summary` | `note_summary` | `NoteSummary` rows (created on-demand) | One chunk per summary. |

**Why overlapping coverage** (e.g. a chat message + the thread window +
a thread summary all referencing the same content): each captures a
different granularity. Keyword search benefits from individual
messages; semantic search benefits from thread-level or LLM-curated
abstracts. Overlap is handled at query time via `RAG_DEDUP_BY_HASH` +
chunk-type re-weighting (`_MODE_CONFIG[mode].chunk_type_weights`).

---

## Index schema (v2)

Defined in [index_config.py](../backend_django/origin/search_engine/index_config.py).
Mappings, by purpose:

**Identity / grouping** — used for filtering, deletion, and entity
roll-up at the response layer:

| Field | Type | Notes |
|---|---|---|
| `chunk_id` | keyword | PK; also the OpenSearch `_id` |
| `entity_type` | keyword | `chat` / `task` / `note` / `thread_summary` / `note_summary` |
| `entity_id` | keyword | Grouping key — `dm:5:thread:3`, `task:42`, `note:chat:18`, etc. |
| `chunk_type` | keyword | `chat_message`, `task_title_content`, `note_section`, etc. — drives chunk-type re-weighting |

**Tenant / ACL** — applied as `filter` clauses (no scoring impact):

| Field | Type | Notes |
|---|---|---|
| `team_id` | keyword | Mandatory tenant boundary |
| `acl_user_ids` | keyword (multi) | Denormalized — query filters by `terms` on the requesting user |

**Type-specific identifiers** — populated by the chunker that owns the
entity; nullable on other chunk types:

| Field | Set by |
|---|---|
| `chat_type`, `chat_id`, `thread_id` | chat / note chunkers (when note attached to chat) |
| `task_id` | task chunker / task-note chunker |
| `note_id`, `note_type` | note / note-summary chunkers |
| `project_id` | task / PM-chat / task-note chunkers |

**v2 overlays** — added so hybrid search can filter "what did Bob
say", "my open tasks about X", "my notes about Y" without DB round-trips:

| Field | Set by | Unlocks |
|---|---|---|
| `author_id`, `author_name`, `chat_message_id` | chat focal-message chunks | "What did Bob say about X" filter; source-chip rendering without DB |
| `task_status`, `task_priority`, `task_assignee_id`, `task_milestone_id`, `task_sprint_id` | task chunker (incl. comments) | Status/priority/assignee filters in hybrid search |
| `task_display_id` (keyword, as typed: `MIP-739`) | task chunker (incl. comments); milestone chunker (its backing task's id) | Finding a task by its id (MIP-739): the display-id lookup below. Null when the project has no code |
| `note_owner_id`, `note_parent_id` | note + note-summary chunkers | "My notes about X"; parent-note traversal |
| `context_text` (text, `.icu`/`.ja`), `context_path` (keyword, stored only), `context_acl` (keyword) | note chunker (MIP-839) | Searching a note by what contains it, and showing where it lives: see "Note containers" below |

**Searchable text fields**:

| Field | Type | Analyzer | Notes |
|---|---|---|---|
| `title` | text | standard (+ `.prefix` edge n-gram subfield) | Boosted `^3` in BM25; `.prefix^4` for typeahead |
| `search_text` | text | standard (+ `.en` English-stemmer subfield) | Full chunk body for embedding + BM25; `.en` recovers conjugation variants |
| `snippet_text` | text | standard | Short UI excerpt; boosted `^2` |

**Vector**:

| Field | Type | Notes |
|---|---|---|
| `embedding` | knn_vector (1536-dim, HNSW, cosine, Lucene engine) | Always excluded from `_source` projections |

**Cross-entity / housekeeping**:

| Field | Type | Notes |
|---|---|---|
| `related_entity_ids` | keyword (multi) | Task→chat link, note→parent-note, etc. Surfaced in source chips as a deep-link fallback |
| `created_at` / `updated_at` | date | Date-range filters + freshness decay |
| `text_hash` | keyword | SHA-256 of `search_text`; dedup at query time |
| `embedding_model` | keyword | Recorded so a provider/model swap triggers re-embed |
| `index_schema_version` | keyword | Currently `"v2"`; the reindex command warns on mismatch |

**Index-level settings** (configurable via env so production can tune
without code changes):

| Setting | Env var | MVP default |
|---|---|---|
| `number_of_shards` | `OPENSEARCH_SHARDS` | 1 |
| `number_of_replicas` | `OPENSEARCH_REPLICAS` | 0 |
| `refresh_interval` | `OPENSEARCH_REFRESH_INTERVAL` | `1s` |
| `index.knn` | (fixed) | true |

---

## Search pipeline

Owner: [search.py](../backend_django/origin/search_engine/search.py).

```
search(query=..., mode=...)
  │
  ├─ build filter: team_id + acl_user_ids + optional entity_types + date range
  │
  ├─ (optional) query rewriting → N variants  [RAG_USE_QUERY_REWRITE]
  │
  ├─ for each variant:
  │    ├─ _run_keyword  → BM25 multi_match over title^3 / title.prefix^4 /
  │    │                  snippet_text^2 / search_text / search_text.en^0.8
  │    │                  typeahead: + all-words and exact-phrase queries
  │    │                  (one msearch), each hit tagged with a lexical tier
  │    └─ _run_vector   → k-NN over embedding, per-mode ef_search
  │
  ├─ _rrf_fuse(keyword_hits, vector_hits)   per variant
  ├─ weighted-sum across variants            (original=2.0, others=1.0)
  ├─ chunk-type re-weight                    (per-mode weights)
  ├─ freshness decay  exp(-age / half_life)  [RAG_FRESHNESS_HALF_LIFE_DAYS=90]
  ├─ text-hash dedup                         [RAG_DEDUP_BY_HASH=true]
  ├─ group by entity                         (keep highest score per entity)
  ├─ relevance threshold                     (absolute floor + ratio)
  ├─ representation floor                    (optional, off)
  ├─ lexical tiers                           (typeahead only, see below)
  ├─ (optional) Cohere/LLM reranker          [RAG_USE_RERANKER=false]
  ├─ display-id lookup                       (not in eval; see below)
  └─ apply friendly chat titles → return
```

### Search modes

Set via the `mode=` kwarg. Picks a hyperparameter set from `_MODE_CONFIG`:

| Mode | Caller | `pool_size` | `ef_search` | Freshness | Chunk-type weights |
|---|---|---|---|---|---|
| `typeahead` | Spotlight UI (default when `for_agent=False`) | 20 | 64 | on | **Precision-favoured** — raw messages/sections/task titles outrank LLM summaries |
| `ai_search` | `search_knowledge_base` tool (default when `for_agent=True`) | 60 | 128 | on | **Recall-favoured** — `thread_summary` / `note_summary` ranked higher (LLM reads abstracts better) |
| `eval` | `agent_eval --retrieval` harness | 100 | 256 | off | **Flat** — retrieval-quality numbers reflect raw BM25 + vector + RRF |

### Agent-search latency (MIP-843)

`ai_search` (the in-app agent's `search_knowledge_base`, MCP `search_workspace`)
used to take 10-17 s. The time was not OpenSearch (about a second for all
variants): it was the rewrite LLM call, the reranker LLM call (both on a
thinking model, hundreds of thought tokens each), and one query embedding per
variant run one after another. Now:

- **Thinking is off for the rewrite and rerank sub-calls**:
  `RAG_SUBPROCESS_THINKING_BUDGET` (default `0`; `default` or empty = the
  model's own behaviour; a number caps it). It is the rollback lever if the
  evals regress. Gemini only.
- **The variants' lanes run side by side**, and the merge still sums scores in
  variant order, so the ranking cannot depend on which lane finished first.
- **The original query's lanes start while the rewrite runs** (they don't
  depend on it); only the rewrites run after it.
- The OpenSearch client keeps 10 connections per host (`pool_maxsize`); its
  default of 1 made concurrent requests open and discard connections.
- Every non-typeahead search logs one line:
  `search timing mode=… total_ms rewrite_ms retrieve_ms rerank_ms graph_ms results`.
  Grep it for the production breakdown. (Typeahead logs it at DEBUG.)

Measured locally with the LLM reranker: p50 9-10 s to about 3.1 s, p95 13-14 s
to under 4.5 s. `RAG_REWRITE_MODEL` / `RAG_RERANKER_MODEL` pointed at the
light model take p50 to about 2.7 s, at a quality cost nobody has measured on a
real corpus.

### Reciprocal Rank Fusion (RRF)

Score for chunk `c` is `Σ 1 / (RRF_K + rank_c)` across all lanes that
ranked it. `RRF_K=60`. Each lane is bounded to a `pool_size` of
candidates. Chunks ranked by ONE lane only still pick up some score —
hybrid degrades gracefully if e.g. the embedding API is down.

### Lexical tiers (Spotlight)

Typeahead only. People mostly search with a word or a few, and when they
type a sentence that exists verbatim they expect that document. Plain
BM25 + RRF does neither reliably: `best_fields` scores each word on its
own, so a long body holding the exact sentence can fall out of the
20-chunk keyword pool behind short titles sharing one of its words, and
RRF lets a vector-only neighbour outrank a document containing every
word typed.

So the keyword lane tags each hit with its best tier:

| Tier | Meaning | Found by |
|---|---|---|
| 0 | exact phrase (2+ words, or 2+ CJK characters) | `multi_match` `phrase` on title / snippet_text / search_text |
| 1 | every query word appears, in any fields | `multi_match` `cross_fields`, `operator: and`, same fields |
| 2 | some query words appear | the existing any-word query |
| — | vector-only | the vector lane |

The lane is ordered tier-first (inside a tier, the any-word query's order;
tier hits outside its pool follow), the tier survives RRF, entity grouping
(an entity takes its best chunk's tier) and the milestone-mirror merge,
and the final order is:

- **tier 0 always first**, restored if the relevance threshold cut it;
- **short query** (≤ 3 words, or ≤ 6 CJK characters, since CJK has no
  spaces): tier 1 > tier 2 > vector-only, score inside a tier;
- **long query**: plain RRF score after the tier-0 hits (meaning matters).

`ai_search` and `eval` keep the single any-word query and plain RRF, so
the agent's grounding and the retrieval suite don't move with it (and the
suite does not measure Spotlight's order; `test_search_lexical_tiers.py`
does).

### Display-id lookup (MIP-739)

A task's id ("MIP-739") isn't in its text, and the `standard` analyzer
splits a typed id into `mip` + `739`, so the lanes above can't find a task
by it. When the whole query is shaped like an id (`#?<code>-<digits>`, the
number optional so `MIP-` and `MIP-7` work while typing), one more `_search`
runs: a case-insensitive `term` OR `prefix` on `task_display_id`, limited to
`task_title_content` / `milestone_title_content` chunks, under the same ACL
and filters as every lane. Its entities (at most 10) go ahead of everything
else — the exact id first, then by number — with `display_id_match: true`.
Typeahead and `ai_search`; never `eval`.

A renamed project code marks the project (`mark_projects_dirty`), so the
next incremental pass re-emits its tasks and milestones with the new prefix.
No normalizer on the field: a normalizer is an index setting, which
`put_mapping` can't add, so the query does the case folding.

New mapping fields reach the live index before the first write: the bulk
writer puts any field `build_mappings` declares that the index lacks, once
per process (`mapping_guard.py`). Otherwise the first chunk carrying a new
field would dynamically map it as `text`, and its type could never be
changed in place.

**A new field reaches existing documents only when their chunks are
re-synced.** The mapping guard adds the field; the documents already in the
index get a value only when the ingestion pass sees their chunk's metadata
change, and the incremental cron only re-sees entities changed in its window.
After shipping a field that old documents need (MIP-739's `task_display_id`
was missing on every untouched task until MIP-853), run
`opensearch_reindex --entity-types <types> --dry-run`, check that the work is
`chunks_metadata_only` (updates, no re-embedding), then run it for real. If
the run logged bulk errors (for example OpenSearch redeployed mid-run), check
the field's count in the index: a failed write is still recorded as indexed in
`RagChunk` and a plain rerun will not retry it (MIP-855). The repair is to
blank `RagChunk.meta_hash` for the chunk ids the index lacks, then rerun.

### Note containers (MIP-839)

The notes sidebar files a note under a container: a folder chain (My, Team
and Shared notes), project › milestone › parent task › task (task notes),
or the chat it hangs off (chat notes; a DM is its members' names). Each note
chunk carries `context_text` (the names, searched), `context_path` (the same,
shown) and `context_acl` (who may see them). Two notes titled "Meeting
notes" in different folders are now told apart, and "Specs roadmap" finds the
roadmap note in Specs.

**Who may see the names.** A note can be readable by someone who can't see
what contains it (a note shared out of a private folder, a task note granted
to a non-member, a subfolder granted on its own), so the names are not a
property of the note's readers. `context_acl` is the people who can read
EVERY container on the path:

| Notes | `context_acl` |
|---|---|
| My Notes folder chain | the owner |
| Team Notes folder chain (incl. cross-team shares) | the intersection of every folder's readers on the chain; `team:<id>` stays a sentinel only when every level has it |
| Task notes | the project's members |
| Chat notes | the chat's members |

Where the rule is unclear the person is left out: they lose a folder-name
match, never gain a leak. Known limit: a guest let into one shared folder
sees the share as the root of their tree, but a note in it carries its host
path, whose parents they can't see, so they're left out of its `context_acl`
and find those notes by title and body.

**Search.** For a viewer, every keyword clause (any-word, all-words, phrase)
becomes `bool.should[ clause, bool{ filter: context_acl ∋ viewer, must: the
same clause with context_text added } ]`. A field can't be ACL-gated inside
one `multi_match`, so the second branch's filter is the gate; the OR (rather
than a replacement) lets an all-words query span fields ("Specs" in the
folder, "roadmap" in the title). `context_text` weighs below the title and
body (`^0.8` any-word, base weight in the tiers), so a folder name never
outranks the note that IS the query. Not in `eval`. Typeahead and
`ai_search`.

**Result.** The row gets `context_path` only if the viewer is in
`context_acl`; `context_acl` itself is removed from every row before
`search()` returns. A chat note's path is the viewer-relative chat name (a DM
shows the partner), resolved like chat rows. The agent's `search_workspace`
returns it as a fenced `context_path` string.

**Staying fresh** (incremental reindex; no re-embedding, since the text is
unchanged and only the metadata hash moves): a folder renamed or moved (any
scope) re-emits its whole subtree, including child notes; a renamed or moved
task, milestone or project re-emits the task notes beneath it (a task's
sub-tasks included); a renamed channel re-emits its chat notes. A folder
**move** of a note changes its context without touching `ts_updated_at`
(which would reorder the sidebar), so the move re-indexes the note and its
children itself, best-effort like the purge beside it.

### Folders as results (MIP-841)

Typing a folder's name finds the folder: one `note_folder` entity per
`PersonalNoteFolder` (`entity_id = note_folder:<id>`), with `folder_id` and
`folder_scope` ("personal" = My Notes, "team" = Team Notes) on the chunk. A
result opens `/workspace/notes/folder/<id>`, which switches the sidebar to the
folder's space, unfolds its ancestors and flashes the row.

- **`acl_user_ids`** = who can read THIS folder: the owner for a My Notes
  folder; for a Team Notes folder the grants along its chain plus the
  `team:<id>` sentinel when it resolves public (the rule the notes inside
  already use, `folder_ancestor_grant_user_ids`). Cross-team shared folders
  carry their guests' grants, so a guest finds the share in their Team Notes.
- **Parents are gated context**, on the same terms as a note's container
  (above): `context_text` / `context_path` hold the parent names and
  `context_acl` the people who can read every parent. Someone granted only a
  subfolder finds the subfolder, not through the name of the folder above it.
- **`title` and `search_text` are the folder's own name, and `snippet_text` is
  empty.** Anything searched for every reader of the folder must not carry the
  parents' names, or `context_acl` gates nothing. (My first version put the
  path in `snippet_text`; querying a real index showed the subfolder-only user
  matching the parent's name.)
- **Typeahead only.** A folder has no body to ground an answer on, so the
  default agent and eval searches exclude `note_folder` (like
  `spotlight_answer`); `list_note_folders` is the agent's way to read the tree.
  An explicit `entity_types` request still opts in. The Spotlight "Notes" chip
  includes folders.
- **Fresh:** re-emitted when the folder, or any folder above it, changes (a
  rename or move changes everything beneath's path; an access change on a
  parent changes who reads the children).
- **Removal:** deleting a folder purges its subtree's folder chunks in the
  delete view; narrowing a team folder's access purges them too (the next
  reindex restores them with the new, smaller ACL); and the orphan sweep
  knows the type, so a missed purge is retried.
- **Reindex:** `opensearch_reindex --entity-types note_folder` (also in the
  default set).

### Chunk-type re-weighting (v2)

Applied after RRF, multiplicative on the score. Lets typeahead favour
literal-keyword hits and ai_search favour LLM-curated abstracts without
changing the schema or requiring a reindex. See `_MODE_CONFIG` in
search.py:51-110.

### Freshness boost

`score *= exp(-age_days / half_life)`. Default `half_life=90` days.
Disabled by setting `RAG_FRESHNESS_HALF_LIFE_DAYS=0`. Off in
`mode="eval"` to keep retrieval-quality numbers deterministic.

### Result shape

The Spotlight UI shape returns one row per entity with a snippet and
metadata. The agent's `search_knowledge_base` path (`for_agent=True`)
gets the same shape plus up to `max_chunks_per_entity` full chunk
bodies (`search_text`) so the LLM has grounding context.

---

## ACL & tenant isolation

Every chunk carries `team_id` + `acl_user_ids`. Every search query
filters on:

- `term: {team_id: <requesting team>}`
- `term: {acl_user_ids: <requesting user>}`

Both are in the `filter` context (no scoring impact). ACL is
**denormalized** — the chunker resolves the allowed user set once and
stamps it on each chunk, so retrieval is a single `terms` clause with
no joins.

ACL helpers per entity type live in
[agent/acl.py](../backend_django/origin/search_engine/agent/acl.py):

- `chat_acl_user_ids(chat_type, chat_id)` — DM members / GM members /
  PM members / MDM members
- `task_acl_user_ids(project_id, assignee_id, reporter_id)` — project
  members + assignee + reporter
- `personal_note_acl_user_ids(...)`, `task_note_acl_user_ids(...)`,
  `chat_note_acl_user_ids(...)` — owner + parent-context members +
  explicit `NotePermissionMaster` grants

**Permission changes** (adding or removing a project or channel member)
require re-ingesting every entity in that scope, so the new
`acl_user_ids` lands in OpenSearch. The incremental cron selects by
content timestamp and can't see a membership change, so membership
writes queue their scope in `SearchAclDirty`
([acl_dirty.py](../backend_django/origin/search_engine/acl_dirty.py)):

- `post_save` / `post_delete` receivers on `ProjectMembers` and
  `ChannelMember`, plus a hand-placed mark wherever a queryset
  `.update()` changes membership (no receiver sees those). A new
  `.update()` on either table must mark too.
- Each `opensearch_reindex` pass claims the queue, re-emits everything
  in the claimed scopes (a metadata-only update, so nothing is
  re-embedded) and deletes the rows it claimed. A pass with errors, a
  dry run, or an `--entity-types` subset that skips an ACL-bearing type
  keeps them for the next pass.
- A scope with no readers left is tombstoned, so its old chunks are
  purged rather than kept under the old ACL.

So a removal takes effect within one cron tick (10 minutes), not
instantly. Pending marks: `SearchAclDirty.objects.all()`.

---

## Embedding pipeline

Owner: [embeddings/](../backend_django/origin/search_engine/embeddings/).

- **Provider** — `EMBEDDING_PROVIDER=openai` (default, `text-embedding-3-small`, 1536-dim) or `vertex` (`gemini-embedding-001`, truncated to 1536-dim via Matryoshka so we can swap providers without re-creating the index).
- **Batching** — `SEARCH_EMBEDDING_BATCH_SIZE=100` items per provider request.
- **Caching** — two-tier:
  - **L1**: per-worker `lru_cache` (256 entries, model+text key). Survives keystroke bursts in Spotlight typeahead.
  - **L2**: Redis-backed, TTL `RAG_EMBEDDING_CACHE_TTL_S=600s`. Shared across workers, survives restart.
- **Asymmetric encoding** — Vertex distinguishes "document" vs "query" task types. OpenAI ignores it.
- **Retry** — up to 3 attempts with exponential backoff on transient errors.

**Cost model**: only new/changed chunks (different `text_hash`) get
embedded on each reindex. Unchanged chunks pay zero. Switching
embedding model (different `embedding_model` recorded in `RagChunk`)
forces a full re-embed.

---

## Ingestion / write path

Owner: [ingestion.py](../backend_django/origin/search_engine/ingestion.py).

Triggered by:

- `python manage.py opensearch_reindex` — full or incremental (via
  `--since-minutes` / `--since`). The Railway cron also passes
  `--catch-up`, which starts the window at the cron's last successful run
  (its `CronHeartbeat.last_succeeded_at`, minus the same overlap) when that
  is earlier. Without it, anything written during a skipped or failed tick
  was never re-emitted and stayed out of search until a manual full
  reindex.
- Demo signin handler — kicks off an incremental reindex so the demo
  workspace's content surfaces in Spotlight within ~12 s

Per-entity flow:

1. Chunker yields `EntityChunks(entity_type, entity_id, chunks=[...])`
2. Compute `text_hash` per chunk
3. Diff against `RagChunk` rows for this `entity_id`:
   - **new** — never seen → embed + index
   - **changed** — same chunk_id, different text_hash or model → re-embed + index
   - **unchanged** — skip
   - **stale** — present in RagChunk but missing from this run → delete
4. Bulk-index new+changed (one `_bulk` call per entity batch)
5. Bulk-delete stale
6. Mirror to `RagChunk` so the next run can repeat steps 1-3

**Refresh policy (v2)**: with `RAG_BULK_REFRESH=false` (default), each
`_bulk()` ships without `?refresh`, and `ingest_all` issues one
explicit `indices.refresh()` at the end of the full run. Saves ~1s
per batch. Switch to `true` for one-off writes that need to be
searchable immediately.

---

## Operational guide

### Routine commands

```bash
# Create the index (idempotent — leaves existing alone)
python manage.py opensearch_setup

# Recreate the index (DESTRUCTIVE — required when schema changes)
python manage.py opensearch_setup --recreate

# Full reindex
python manage.py opensearch_reindex

# Incremental reindex (suitable for crontab; the demo-signin handler also calls this)
python manage.py opensearch_reindex --since-minutes 10

# Reindex one entity type only
python manage.py opensearch_reindex --entity-types task

# Dry-run (no embeddings, no writes — just counts)
python manage.py opensearch_reindex --dry-run

# Index health + deleted-doc reclamation (see "Index maintenance" below)
python manage.py opensearch_maintain --dry-run   # stats only
python manage.py opensearch_maintain             # what the daily cron runs
```

### Index maintenance (deleted-doc reclamation)

The chunk index is **update-heavy**, not append-only: every re-ingest of
a changed chunk is a Lucene delete + re-add, and every purge (delete
hooks + the orphan sweep) is a delete. Deleted docs accumulate inside
segments until a merge reclaims them — bloating disk and slowing the
k-NN lane specifically, because deleted vectors stay in each segment's
HNSW graph, get visited during traversal, and are only filtered from
results afterwards.

`opensearch_maintain` (daily cron on Railway + GCP, 05:00 UTC) handles
this:

1. Logs primary-shard health — docs, deleted docs + ratio, segment
   count, store bytes — so every run leaves a snapshot in the cron logs.
2. When the whole-index deleted share is ≥ 5% (`--min-deleted-ratio`),
   runs `_forcemerge?only_expunge_deletes=true`. This rewrites only
   segments individually above the engine's ~10% deleted floor
   (`index.merge.policy.expunge_deletes_allowed`) and is safe on a
   live-written index. Below the threshold the run is stats-only.

Manual knobs:

```bash
# Merge regardless of the threshold
python manage.py opensearch_maintain --force

# Full compaction to 1 segment. ONLY right after a full
# `opensearch_setup --recreate` + reindex while writes are quiet —
# a maxed-out segment stops merging naturally. Never on a cron.
python manage.py opensearch_maintain --max-num-segments 1
```

Failure semantics: unreachable cluster → run fails loud (red cron);
missing alias → warning only (the reindexer cron owns recreation after
an OpenSearch restart); client-side merge timeout → warning only (the
merge continues server-side; reclaim shows in the next run's stats).

Related tuning note: at higher sustained write rates, raising
`OPENSEARCH_REFRESH_INTERVAL` (default `1s`, e.g. to `30s`) reduces
tiny-segment churn. Ingestion already defers refresh during bulk runs
(`RAG_BULK_REFRESH=false` + one refresh at end of run), so this mainly
matters for in-request writes.

### Schema migration

Bump `INDEX_SCHEMA_VERSION` in
[index_config.py](../backend_django/origin/search_engine/index_config.py)
whenever you change the mapping (added/removed fields, analyzer
changes, embedding dim changes). Then:

```bash
python manage.py opensearch_setup --recreate
python manage.py opensearch_reindex
```

The `opensearch_reindex` command samples one chunk's
`index_schema_version` and warns if it doesn't match the code's
expected value.

### Environment variables (subset — see settings.py)

| Env var | Default | Effect |
|---|---|---|
| `OPENSEARCH_HOST` / `OPENSEARCH_PORT` | `opensearch` / 9200 | Cluster endpoint |
| `OPENSEARCH_INDEX` / `OPENSEARCH_ALIAS` | `knowledge_chunks_v1` / `knowledge_chunks_current` | Physical + alias names |
| `OPENSEARCH_SHARDS` | `1` | Shard count (single-node MVP) |
| `OPENSEARCH_REPLICAS` | `0` | Replica count |
| `OPENSEARCH_REFRESH_INTERVAL` | `1s` | OS refresh cadence |
| `EMBEDDING_PROVIDER` | `openai` | `openai` or `vertex` |
| `OPENAI_EMBEDDING_MODEL` | `text-embedding-3-small` | 1536-dim |
| `OPENAI_EMBEDDING_DIMENSIONS` | `1536` | Must match mapping |
| `SEARCH_EMBEDDING_BATCH_SIZE` | `100` | Per provider request |
| `SEARCH_BULK_BATCH_SIZE` | `200` | Per `_bulk` call |
| `RAG_BULK_REFRESH` | `false` | If true, refresh per batch (vs once at end of run) |
| `RAG_CHAT_CONTEXT_WINDOW` | `2` | Preceding messages folded into chat_message search_text |
| `RAG_BM25_TITLE_BOOST` / `RAG_BM25_SNIPPET_BOOST` | `3` / `2` | Field-level BM25 boosts |
| `RAG_FRESHNESS_HALF_LIFE_DAYS` | `90` | Freshness decay half-life; 0 disables |
| `RAG_DEDUP_BY_HASH` | `true` | Drop same-text duplicates |
| `RAG_MIN_SCORE` / `RAG_MIN_SCORE_RATIO` | `0.040` / `0.5` | Relevance threshold |
| `RAG_USE_QUERY_REWRITE` | `false` | Expand query into N variants via LLM (agent path only) |
| `RAG_REWRITE_NUM_VARIANTS` / `RAG_REWRITE_ORIGINAL_WEIGHT` | `3` / `2.0` | Rewriting tuning |
| `RAG_USE_RERANKER` | `false` | Post-hoc Cohere or LLM reranker |
| `RAG_RERANKER_PROVIDER` | `llm` | `llm` or `cohere` |
| `RAG_EMBEDDING_CACHE_TTL_S` | `600` | L2 Redis embedding cache TTL |

---

## Performance levers (v2)

Free-throughput wins shipped in the v2 cycle. None require a reindex
once the schema is in place.

| Knob | Lever | Effect |
|---|---|---|
| HNSW `ef_search` | Per-query in `_run_vector` (64 typeahead / 128 ai_search / 256 eval) | Drops Lucene default of 512; halves vector-query latency |
| `track_total_hits: false` | Both lanes | Skips exact total-count aggregation |
| `_source.excludes: [embedding]` | Both lanes | Vector blob never returned over the wire |
| Refresh deferral | `RAG_BULK_REFRESH=false` + end-of-run refresh | One refresh per full reindex, not N per batch |
| Embedding L2 cache | Redis-backed, shared | Cross-worker hits + survives restart |
| Chunk-type re-weighting | Per-mode weights, applied post-RRF | Mode-appropriate ranking without schema change |

---

## File map

What lives where, in [backend_django/origin/search_engine/](../backend_django/origin/search_engine/):

```
search_engine/
├── chunkers/
│   ├── base.py                    Chunk + EntityChunks dataclasses
│   ├── chat_chunker.py            DM/GM/PM/MDM → chat_message, chat_thread_window
│   ├── task_chunker.py            TaskMaster → task_title_content, task_content_chunk, task_comment
│   ├── note_chunker.py            Personal/Task/ChatNote → note_section
│   ├── note_folder_chunker.py     PersonalNoteFolder → note_folder
│   ├── thread_summary_chunker.py  ThreadSummary → thread_summary
│   └── note_summary_chunker.py    NoteSummary → note_summary
├── embeddings/
│   ├── __init__.py                embed_one / embed_texts / hash_text / caching
│   ├── openai_embedder.py         OpenAI provider
│   └── vertex_embedder.py         Google Vertex provider
├── agent/
│   ├── acl.py                     Per-entity-type ACL helpers (shared between chunkers + tool ACL)
│   ├── controller.py              Agent loop, source-chip resolution, citation handling
│   ├── tools/
│   │   ├── search_kb.py           The ONLY agent tool that hits OpenSearch
│   │   ├── fetch_task.py / fetch_note.py / ...   DB-only tools
│   │   └── ...
│   ├── thread_summary.py          LLM thread summarization
│   ├── note_summary.py            LLM note summarization
│   ├── citation_resolver.py       Resolve unresolved [type:id] citations in final answer
│   └── evals/runner.py            agent_eval --retrieval harness (uses mode="eval")
├── management/commands/
│   ├── opensearch_setup.py        Create / recreate the index
│   └── opensearch_reindex.py      Run the ingestion pipeline
├── ingestion.py                   Orchestrator — diff/embed/upsert
├── index_config.py                Schema + index settings; INDEX_SCHEMA_VERSION lives here
├── search.py                      Hybrid retrieval pipeline
├── views.py                       /api/v2/search/ endpoint (Spotlight backend)
├── agent_views.py                 /agent/ask/, /agent/thread-summary/, /agent/note-summary/
├── models.py                      RagChunk tracking + ThreadSummary + NoteSummary + AgentSession
├── text_extraction.py             BlockNote → plain text + heading-based sections
├── friendly_titles.py             Viewer-aware chat-name resolution at query time
├── opensearch_client.py           Singleton opensearchpy client + alias helpers
└── reranker.py                    Optional Cohere/LLM reranker (flag-gated)
```

---

## Common workflows

### "I changed the schema — what now?"

1. Bump `INDEX_SCHEMA_VERSION` in `index_config.py`
2. `python manage.py opensearch_setup --recreate`
3. `python manage.py opensearch_reindex`
4. (Optional) `python manage.py agent_eval --retrieval` to confirm no regression (fast, no LLM cost)

### "Search results look stale"

Check refresh policy. With `RAG_BULK_REFRESH=false`, writes are not
visible until the end-of-run refresh (or the next `OPENSEARCH_REFRESH_INTERVAL`
tick, default 1s). Run `python manage.py opensearch_reindex` or set
`RAG_BULK_REFRESH=true` for the immediate-visibility path.

### "A user can't find a chat they're in"

Likely an ACL update that hasn't been re-ingested. Check:

```python
client.get(index=alias, id="chat:dm:5:msg:42")["_source"]["acl_user_ids"]
```

If the user's id isn't in the list, check whether the scope is still
queued (`SearchAclDirty`) and whether the last cron pass logged errors.
A pass with errors keeps its marks. ACLs that went stale before the
queue existed (MIP-722) aren't queued: a full `opensearch_reindex`
heals them without re-embedding.

### "Adding a new entity type"

1. Add a chunker in `chunkers/` that yields `EntityChunks` with a new
   `entity_type` value.
2. Add the chunker to the entity-type list in `ingestion.py`
   (`ingest_all` and `_ingest_stream`).
3. Add the new type to the `--entity-types` choices in
   `management/commands/opensearch_reindex.py`.
4. Add ACL resolution logic — usually a new helper in `agent/acl.py`
   following the existing patterns.
5. If query-side ranking should treat the new chunk type specially,
   add weights to each entry in `_MODE_CONFIG` in `search.py`.
6. Bump `INDEX_SCHEMA_VERSION` if you added new top-level fields;
   otherwise the existing mapping accepts the new chunks unchanged.

### "Debugging a missing result"

1. Confirm the chunk was indexed: `client.search(index=alias, body={"query": {"term": {"entity_id": "..."}}})`
2. Check the chunk's `acl_user_ids` includes the user
3. Check the chunk's `text_hash` matches what's in `RagChunk` (mismatch
   means the index has a different version of the chunk than the
   tracking table; usually a stale row that survived a partial
   reindex — run a full reindex to reconcile).
4. Run the same query in `mode="eval"` (flat weights, no freshness,
   wider pool) to rule out scoring/ranking issues vs presence in the
   index.

### "Working on retrieval quality"

The eval harness in
[agent/evals/](../backend_django/origin/search_engine/agent/evals/)
is the canonical regression suite. Two suites share one CLI:

- **Retrieval** (`--retrieval`) — direct `search(...)` calls, no LLM, asserts on the ranked entity list. Source: `agent/evals/retrieval_cases.yaml`. Fast.
- **Behavior** (default) — full agent loop with real Gemini/Claude calls. Source: `agent/evals/cases.yaml`. Slower + costs LLM credits.

```bash
python manage.py agent_eval --retrieval            # retrieval suite (no LLM)
python manage.py agent_eval                        # behavior suite (full loop)
python manage.py agent_eval --all                  # both
python manage.py agent_eval --case <id>            # one case
```

Acceptance for OpenSearch changes: the retrieval suite passes (recall@10 + MRR don't regress).

---

## What doesn't hit OpenSearch

- **Thread Q&A** (`/agent/thread-summary/`) — DB-only. Reads
  DM/GM/PM/MDM message tables directly.
- **Note Q&A** (`/agent/note-summary/`) — DB-only. Reads
  Personal/Task/ChatNote tables directly.
- **Most agent tools** — `fetch_task`, `fetch_note`,
  `fetch_chat_thread`, `list_tasks`, `list_projects`, write tools, etc.
  Only `search_knowledge_base` queries OpenSearch.
- **Frontend deep-links / navigation** — pure URL routing.

The summary endpoints DO write back into OpenSearch via
`thread_summary_chunker` / `note_summary_chunker` on the next ingest
cycle — so their abstracts become discoverable through Spotlight.

---

## Related docs

- [OPENSEARCH_COMMANDS.md](OPENSEARCH_COMMANDS.md) — handy command cheat sheet
- [01_agentic_ai_opensearch_mvp_roadmap.md](../mvp_roadmap/01_agentic_ai_opensearch_mvp_roadmap.md) — original roadmap
- [02_opensearch_mvp_search_engine_design.md](../mvp_roadmap/02_opensearch_mvp_search_engine_design.md) — initial design
- [03_opensearch_mvp_implementation.md](../mvp_roadmap/03_opensearch_mvp_implementation.md) — initial impl notes
- [appendix_opensearch_hybrid_search_guide.md](appendix_opensearch_hybrid_search_guide.md) — RRF + hybrid-search deep-dive
- [021_opensearch_chat_rag_chunking_summary.md](../mvp_roadmap/021_opensearch_chat_rag_chunking_summary.md) — chat chunking rationale
- [SPOTLIGHT_DEMO_VIDEO_SCRIPT.md](../spotlight/SPOTLIGHT_DEMO_VIDEO_SCRIPT.md) — the actual demo-day prompts; ground-truth use cases for retrieval quality
