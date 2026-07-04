# GraphRAG in Genos — relational recall over the workspace graph

How Genos answers **relational** questions — "what's blocked by the framer-motion
spike?", "what's downstream of that decision?" — that pure text/vector retrieval
can't, by fusing the `TaskDependency` graph into search ranking.

- **Current state**: shipped and ON by default (`RAG_GRAPH_EXPANSION=true`),
  multi-hop (default 2), task↔task dependency edges.
- **Where it lives**: `origin/search_engine/search.py` — `_graph_expand` +
  `_walk_dependency_graph`, in genos-api.
- **Roadmap context**: this is item **A1** in
  [`SPOTLIGHT_FUTURE_ARCHITECTURE.md`](../spotlight/SPOTLIGHT_FUTURE_ARCHITECTURE.md);
  the measurement history is Q2.4 in
  [`SPOTLIGHT_Q0_Q2_PROGRESS.md`](../spotlight/SPOTLIGHT_Q0_Q2_PROGRESS.md).

---

## 1. The problem it solves

The workspace is already a graph — tasks block other tasks, belong to projects,
have assignees; chats have members; notes reference tasks. But at retrieval time
that structure is flattened to **text + ACL filters**. The relationship itself —
`Spike → blocks → Hero build` — lives in a foreign-key table (`TaskDependency`),
not in any chunk's text. So a query like *"which tasks are blocked by the
framer-motion spike?"* fails the normal lanes: the blocked **Hero build** task
never mentions "framer-motion", so neither BM25 nor the vector lane connects
them. No amount of better embeddings fixes a relation that isn't in the
embedding.

GraphRAG closes that gap by **walking the dependency graph out from the tasks a
query did retrieve** and injecting the graph-reachable tasks into the results.

---

## 2. Two ways the graph is used

| Path | Trigger | Mechanism | When |
|---|---|---|---|
| **Reactive tool** — `get_task_blockers` | The agent decides a query needs a task's blockers and calls the tool | Direct `TaskDependency` lookup for one task, both directions (`blocked_by` / `blocking`), per-edge ACL redaction | The model recognises a "what blocks task X" question and routes to the tool (see the `graph_blockers_of_hero_build` behavior eval) |
| **Retrieval fusion** — `_graph_expand` | Automatic, every agent search | Walks the graph from the top task hits and fuses neighbours into ranking, no tool call | Runs inside `search()` on the `ai_search` path — the subject of this doc |

The two are complementary: the reactive tool answers a *directly asked*
dependency question precisely; retrieval fusion surfaces graph-adjacent tasks
*even when the user didn't ask about dependencies*, so the agent has them in
context. This doc focuses on the retrieval-fusion path.

---

## 3. How `_graph_expand` works

### Pipeline position

Graph expansion is the **last ranking stage**, after everything else has scored
the text-reachable results:

```
hybrid retrieve (BM25 + kNN)
   → RRF fuse
   → _group_by_entity           (chunks → entities)
   → rerank + score fusion       (RAG_USE_RERANKER, the LLM reranker)
   → _graph_expand   ←──────────  injects graph neighbours here
   → friendly titles
   → trim to `limit`
```

Because it runs *after* rerank, injected neighbours are scored on the same scale
as the reranked hits but are **not themselves reranked** (a deliberate cost
choice — see Limitations).

### Step 1 — pick source tasks (the gibberish guard)

Sources are the top **task** hits the query actually retrieved. A hit qualifies
only if it is **lexically anchored** — `keyword_rank is not None`, i.e. it
showed up in the BM25 lane:

```python
if e.get("keyword_rank") is None and (vector_floor is None or score < vector_floor):
    continue          # skip: not a real topical anchor
```

This is the **gibberish guard**. A genuine topical query ("framer-motion spike")
hits the keyword lane; vague/gibberish queries match nothing lexically and only
pull vector noise. Requiring a keyword anchor stops expansion from inflating
results on a query that should return ~nothing (the
`gibberish_returns_few_or_nothing` eval case). Capped at `RAG_GRAPH_MAX_SOURCES`
(default 5). `RAG_GRAPH_VECTOR_FLOOR` can relax this for strong vector-only hits
— **off by default**; see Limitations for why it can't be tuned yet.

### Step 2 — walk the graph (`_walk_dependency_graph`)

A bounded, **multi-hop frontier walk** — pure (the DB access is injected as
`fetch_edges`, so the scoring is unit-tested without a database):

- For each hop up to `RAG_GRAPH_MAX_HOPS` (default **2**), it runs **one**
  `TaskDependency` query over the current frontier and expands both directions of
  each edge.
- **Score decay**: a node reached at hop `h` scores `source_score × weight**h`
  (`RAG_GRAPH_WEIGHT` = 0.9). So a direct neighbour scores 0.9× its source; a
  2-hop node scores 0.81×. **Best (max) score across paths wins**, so a task
  reachable both directly and via a longer path keeps the higher score.
- **Direction awareness**: traversing `blocker → blocked` is *downstream*;
  `blocked → blocker` (surfacing an upstream blocker) is *upstream* and is
  additionally multiplied by `RAG_GRAPH_REVERSE_WEIGHT` (default **1.0** =
  symmetric/undirected, the original behavior; < 1.0 would bias toward
  downstream). The direction of the last hop is recorded for provenance.
- Sources never re-inject themselves; the walk returns `{task_id: (score, direction)}`
  for every *other* reachable node.

Example on the seeded chain `framer-motion spike → Build Hero → Accessibility
audit`: a query anchored on the spike reaches Hero at hop 1 (0.9) and the
Accessibility audit at hop 2 (0.81).

### Step 3 — fetch the neighbours (ACL-inherited)

The top `RAG_GRAPH_MAX_NEIGHBORS` (default 5) reachable tasks are fetched from
OpenSearch in **one** query, through the *same* `_build_filter` (team +
`acl_user_ids`) every other search uses — so a task the user can't see is never
injected. Tasks already in the result set are skipped (no duplicates,
no double-counting).

### Step 4 — inject, score, mark provenance, re-sort

Each fetched neighbour is grouped to entity level, stamped with its **decayed
score**, and tagged so downstream consumers can tell a graph-pulled result from a
lexical/vector hit:

- `matched_terms` gains `graph:dependency` (legacy marker) **and**
  `graph:dependency:downstream` / `:upstream` (the direction).
- `graph_related = True`.

The whole result set is then re-sorted by score, so a strongly-anchored neighbour
can outrank a weak direct text hit.

### Cost & safety

Bounded and cheap: **≤ `max_hops` `TaskDependency` queries** (one per hop) + **one**
OpenSearch fetch, regardless of graph size. The entire block is wrapped
best-effort — any failure logs and returns the un-expanded results unchanged, so
graph expansion can never break a search. It is **skipped on `typeahead`** (the
sub-100 ms Cmd-K budget can't afford the extra round-trips) and only runs when
overlays are enabled — `ai_search` always, `eval` only when a case opts in with
`overlays: true` (see [`OPENSEARCH_SYSTEM_OVERVIEW.md`](OPENSEARCH_SYSTEM_OVERVIEW.md)
for the mode/overlay model).

---

## 4. The data model

`TaskDependency` (genos-api, `origin/models/task/task_models.py`) is a
**directional** `blocker_task → blocked_task` edge between two `TaskMaster` rows:

- **Task ↔ task**, and because milestones use a backing `TaskMaster`
  (`is_milestone=True`), the same table transparently covers task↔milestone and
  milestone↔milestone.
- **Cross-project allowed, cross-team disallowed** (enforced at the view layer);
  the `team` FK is denormalised so the walk can scope by team cheaply.

Tasks are indexed in OpenSearch as chunks carrying `entity_type="task"` and
`task_id`, which is what expansion reads back (`entity_id = "task:<id>"`).

---

## 5. Configuration

All in `apis/settings.py` under `SEARCH_ENGINE`:

| Flag | Default | Meaning |
|---|---|---|
| `RAG_GRAPH_EXPANSION` | `true` | Master switch for retrieval fusion |
| `RAG_GRAPH_MAX_HOPS` | `2` | Traversal depth. 1 = direct neighbours only; 2 = transitive (measured net-positive, see below) |
| `RAG_GRAPH_WEIGHT` | `0.9` | Per-hop score decay (`score × weight**hop`) |
| `RAG_GRAPH_REVERSE_WEIGHT` | `1.0` | Extra multiplier on reverse (upstream) steps; 1.0 = undirected |
| `RAG_GRAPH_MAX_SOURCES` | `5` | Cap on source tasks the walk starts from |
| `RAG_GRAPH_MAX_NEIGHBORS` | `5` | Cap on neighbours injected |
| `RAG_GRAPH_VECTOR_FLOOR` | `""` (off) | Post-fusion score above which a *vector-only* hit may seed expansion. Off — see Limitations |

---

## 6. How it's evaluated

Retrieval-native graph recall is measured directly by the eval suite
(`retrieval_cases.yaml`, run with `overlays: true` since the case exists to test
the overlay):

- **`graph_native_blocked_by_framer_spike`** — the one-hop target: "which tasks
  are blocked by the framer-motion spike?" must surface the blocked *Hero build*
  (green since Q2.4; the regression guard for one-hop fusion).
- **`graph_native_2hop_downstream_of_framer_spike`** — the multi-hop target: red
  at `RAG_GRAPH_MAX_HOPS=1` (recall 0.0), green at 2 (recall 1.0). That measured
  A/B — **recall 0 → 1.0 with no regressions and one extra bounded query** — is
  why the default is 2.
- **`graph_native_crosslingual_vector_entry`** — a deliberate **red** target for
  the unsolved vector-only-entry gap (below).

The reactive path has its own behavior cases (`graph_blockers_of_hero_build`,
`graph_downstream_of_framer_spike`) asserting the agent routes to
`get_task_blockers`.

---

## 7. Current limitations (honest)

1. **Task↔task only.** The only edge type fused is `TaskDependency`. Project
   membership, channel membership, and note→entity references are **not** walked
   at retrieval time.
2. **Membership is reactive-only.** "Who's on project X / in channel Y" is
   answered by the `list_project_members` / `list_channel_members` tools, not by
   retrieval — there is no person/member entity in the index to rank.
3. **Vector-only entry is blocked on the RRF scale.** The keyword-anchor gate
   means a purely semantic relational query that shares no token with the source
   task (e.g. a Japanese paraphrase of the animation-library decision) can't seed
   expansion. `RAG_GRAPH_VECTOR_FLOOR` was built to relax this, but **it can't be
   calibrated on the current RRF scale**: rank-based fusion flattens similarity,
   so gibberish noise at vector rank 1 scores *identically* (~0.0328 on the
   fixture) to a genuine cross-lingual rank-1 hit. Any floor that admits the
   signal admits the noise. It stays off; `graph_native_crosslingual_vector_entry`
   is the standing target.
4. **Neighbours bypass the reranker.** Injected tasks are scored by graph decay
   only, not re-scored by the LLM reranker (a deliberate cost choice — reranking
   them would re-add an LLM call).
5. **Freshness rides the index.** A neighbour is only injectable once its task
   chunk is indexed; a brand-new dependency edge is walkable immediately (it's a
   live DB query), but the *target task's text* is as fresh as the last reindex.

---

## 8. Further improvements

Roughly in leverage order. Each is eval-first — author the red relational case
before building the lever, exactly as the one-hop → two-hop step was done.

### 8.1 Vector-only relational entry (the standing red target)

Let a strong **vector-only** hit seed expansion so semantic/cross-lingual
relational queries work. The blocker is measured (§7.3): the fix is to plumb
**raw kNN cosine similarity** through fusion instead of collapsing it to a rank,
so signal separates from noise and `RAG_GRAPH_VECTOR_FLOOR` becomes tunable.
Target case: `graph_native_crosslingual_vector_entry`.

### 8.2 Membership edges, retrieval-native

Make "who's on the redesign?" a *ranking* result, not just a tool call: index a
**person/member entity** (or member-of edges) and fuse `ProjectMembers` /
`ChannelMember` the way `TaskDependency` is fused today. Prerequisite is a new
indexed entity type — a larger change than the current task-only path — so the
reactive tools (`list_project_members`, `list_channel_members`) are the interim
answer.

### 8.3 More edge types in the walk

`TaskDependency` is one relation; the workspace has more:

- **Note → task/chat references** — the index already carries
  `related_entity_ids`; walking those would surface the note that discusses a
  retrieved task (and vice-versa).
- **Project / channel membership** as traversable edges (`ProjectMembers`,
  `ChannelMember`), enabling "tasks owned by people on this project".

### 8.4 Deeper / smarter traversal

- **Beyond 2 hops** with per-query-class decay tuning (transitive blocker chains),
  gated on a `max_hops=3` eval showing net lift without noise.
- **Query-direction inference** — set `RAG_GRAPH_REVERSE_WEIGHT` per query
  ("what blocks X" vs "what does X block") instead of one global value. Today
  it's a tunable constant precisely because reliable direction inference is hard;
  a lightweight classifier could make it adaptive.

### 8.5 Rerank the injected neighbours

Fold graph-injected tasks back through the cross-encoder / score-fusion stage so
a graph neighbour competes on semantic relevance too, not just decayed graph
score. Costs one more rerank pass; measure against the latency budget.

### 8.6 GraphRAG "global mode" / community summaries

The current design is Microsoft-GraphRAG's **local mode** (entity-centric, walk
from query hits). The complementary **global mode** — offline community detection
+ pre-computed community summaries — would answer broad
"summarize what the team is working on" questions without retrieving individual
chunks. Heavy (offline extraction pipeline + incremental graph updates); see A1
in [`SPOTLIGHT_FUTURE_ARCHITECTURE.md`](../spotlight/SPOTLIGHT_FUTURE_ARCHITECTURE.md).

### 8.7 Near-real-time graph freshness

Today the walk is a live DB query (edges are always current) but the neighbour
*text* is as fresh as the last reindex. An event-driven index (CDC — item G7 in
the future-architecture Tier 4) would keep injected neighbours current within
seconds of an edit.

---

## References

- Code: `origin/search_engine/search.py` (`_graph_expand`, `_walk_dependency_graph`),
  `origin/models/task/task_models.py` (`TaskDependency`),
  `origin/search_engine/agent/tools/get_task_blockers.py` (reactive path).
- Roadmap: A1 in [`SPOTLIGHT_FUTURE_ARCHITECTURE.md`](../spotlight/SPOTLIGHT_FUTURE_ARCHITECTURE.md).
- Measurement history: Q2.4 + A1-ext in [`SPOTLIGHT_Q0_Q2_PROGRESS.md`](../spotlight/SPOTLIGHT_Q0_Q2_PROGRESS.md).
- Retrieval mechanics this builds on: [`appendix_opensearch_hybrid_search_guide.md`](appendix_opensearch_hybrid_search_guide.md),
  [`OPENSEARCH_SYSTEM_OVERVIEW.md`](OPENSEARCH_SYSTEM_OVERVIEW.md).
- Microsoft GraphRAG (local vs global mode): <https://github.com/microsoft/graphrag>.
