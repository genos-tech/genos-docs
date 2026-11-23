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

Docs are grouped into topic folders (`spotlight/`, `search/`, `operations/`,
`chat/`, `design/`, `legal/`, `compliance/`, `mvp_roadmap/`, `marketing/`); `README.md` + `CLAUDE.md`
stay at the root.

- **Spotlight / Genos AI** → `spotlight/`: `SPOTLIGHT_ARCHITECTURE.md` (current
  state) → `SPOTLIGHT_QUALITY_ARCHITECTURE.md` → `SPOTLIGHT_FUTURE_ARCHITECTURE.md`
  (Tier 1–4 roadmap) → `SPOTLIGHT_Q0_Q2_PROGRESS.md` (execution log).
  `SPOTLIGHT_EVALS_CI.md` explains the evals-in-CI retrieval gate (it gated a
  deploy until 2026-11-14; see its status box) + how the eval suite is refined. `GENOS_CAPABILITY_ROADMAP.md` is the **product**
  counterpart to the (technical) future-architecture doc: what Genos should be
  able to _do_ next, and the decisions behind that ranking.
  `AGENT_TOOL_SURFACE.md` is what was measured about tool routing and the rules
  for adding a tool. `GENOS_MEMORY.md` is what Genos remembers about a person
  (conversations, the recall lane, the team-shared answer lane), how they stop
  sharing or erase it, and the API contract for that.
  `GENOS_SECRETARY.md` is Genos as each member's secretary (used from Claude and
  ChatGPT over MCP): the decisions and their reasons, what is built (the briefing, the
  member scheduler, the registry for MCP-only tools, the OAuth connection for
  claude.ai and ChatGPT; the private worklog was removed, since Genos never
  expects input from the member) against what is only planned (the activity
  ledger, learned importance, the in-app version),
  and the privacy rules.
  `AGENT_APPROVAL_EDIT_UNDO.md` is how a person edits a proposed write before
  approving it and undoes an approved one: the `/decide/` and undo contracts, a
  per-tool table of what is editable and undoable, how to add a write tool, the
  reason on reject and what the model is told about an undo (both on since
  2026-11-14), and what is not built (undo for most write tools).
- **Search engine** → `search/`: `OPENSEARCH_SYSTEM_OVERVIEW.md`,
  `OPENSEARCH_COMMANDS.md`, the hybrid-search appendix, `GRAPH_RAG.md`
  (relational recall / dependency-graph fusion). (The MVP search-engine
  design docs are in `mvp_roadmap/`.)
- **Ops** → `operations/`: `RAILWAY_DEPLOY.md`, `GCP_DEPLOY.md`,
  `GCP_MIGRATION.md`, `ENVIRONMENTS.md`, `MODEL_SWITCHING.md`,
  `HOW_TO_TEST.md`, … The integrator-facing surface is `PUBLIC_API.md`
  (REST + webhooks) and `MCP_SERVER.md` (the Genos tools published over
  MCP, so an AI coding agent reads and works tasks directly; also how to add an
  MCP-only tool, and two deploy lessons).
  `MCP_OAUTH.md` / `MCP_OAUTH_RUNBOOK.md` / `MCP_OAUTH_CLIENTS.md` are how
  claude.ai, Claude Desktop and ChatGPT connect on a member's behalf (the OAuth
  server: design, turning it on, per-client notes).
  `GITHUB_APP_MIGRATION_RUNBOOK.md` is moving GitHub access from the OAuth `repo`
  scope to the GitHub App (MIP-2057): registering the App, the phases, the legacy-hook
  and legacy-grant commands (dry run first), checks, rollback and key rotation. Every
  production step there needs Ken's go.
  `MEMBER_MANAGEMENT.md` is who may add, remove and cut off whom in a team, project and group
  chat (MIP-1371): the one removal rule, what a removal cleans up, the live socket cut-off, and what
  a team sees and ends of its members' API keys, connected AI apps and invites.
  `SCHEDULER.md` is the member scheduler (MIP-1147): a member's own schedules,
  the five-minute tick, the claim / late-grace / auto-pause rules, how to add a
  job, privacy, the Railway cron service to apply, and the limits.
  `CHATGPT_PLUGIN_REVIEW.md` is the ChatGPT plugin-directory submission: the
  checklist in order, the eight review test cases, release notes, the reviewer
  sample-data spec, what blocks submitting and what OpenAI's review is likely to
  reject (the package itself is `chatgpt-plugin/` in genos-platform).
- **Skills for AI assistants** → `skills/`: shareable **runbooks** that an assistant runs when the person calls them
  (`/genos:catchup`, `/genos:plan-project`, ...): one job each, the Genos tools every step uses, the result it
  leaves. `/genos:setup` connects, checks the plan and writes the working rules to the person's memory file
  (`skills/rules/genos.md` holds the pinned paragraph that the connector also sends to every client). Eleven packs:
  `skills/genos/` (setup + 9 general skills), `skills/genos-engineering/`, `skills/genos-product/` and the eight role packs
  of wave 2 (`genos-designer`, `genos-sales`, `genos-marketing`, `genos-support`, `genos-research`, `genos-teaching`,
  `genos-student`, `genos-founder`, MIP-2034), with shared templates in `skills/_shared/`. The rule-book skills `genos-workflow`, `genos-product-team` and `genos-setup` were retired (MIP-2035).
  They are written for any user, so they stay general (no names, ids or internal details); `skills/README.md` explains
  the layout, how to add and improve a skill, and `skills/CLAUDE_MD_SETUP.md` is the user setup guide;
  `skills/CHANGELOG.md` keeps the history. `plugins/genos-claude-plugin/` (plugin `genos`) and `plugins/genos-<pack>/`
  (one per other pack) package them as Claude plugins (MIP-1648); the first also holds the connector
  (`.mcp.json`, the production core MCP URL, no secrets) and the hooks. Their `skills/` folders are generated: run
  `python3 scripts/sync_plugin_skills.py` after any skill change, and bump the plugin `version` (the publish gate fails
  closed otherwise).
- **Chat system** → `chat/`.
- **Design system** → `design/`: `DESIGN_SYSTEM.md` is the visual rules for
  the web client (MIP-1106): the decisions, color roles, the type, radius,
  spacing and motion scales, the first components, how contrast is tested, and
  the rollout phases. The tokens live in `genos-frontend/src/theme/tokens/`.
  `P2_BEFORE_AFTER.md` is the same screens before and after the tokens reached
  the whole app (MIP-1118), with what still looks old on purpose.
- **Implementation history** → `mvp_roadmap/`: the numbered `NN_*` series
  (search-engine MVP + agent-phase build-out, in order).
- **Legal drafts** → `legal/`: wording for counsel, **not for publication** and not
  the live text (that is `genos-frontend/src/lp/PrivacyPage.tsx` and `LegalPage.tsx`).
  `TERMS_OF_SERVICE_DRAFT.md`; `COUNSEL_BRIEF_TERMS_AND_CONNECTED_APPS.md` is the cover
  brief to hand the lawyer (questions plus a proposed connected-apps article);
  `PRIVACY_CONNECTED_APPS_DRAFT.md` is a proposed
  privacy section on connected AI apps (what an app can read and do, what Genos
  records, token lifetimes, disconnecting) with the questions counsel must answer.
  `COUNSEL_REQUEST_SHEET.md` is the one complete request to counsel (Japanese, with
  our proposed answer pre-filled per item and an answer column) and
  `COUNSEL_REQUEST_COVER_MESSAGE.md` is the message that sends it.
- **Launch content drafts** → `marketing/`: platform-native founder posts
  (Reddit, Medium, note, Zenn, Show HN) + publishing tracker in its README.
  Content drafts, not system documentation — see the guardrails there before
  editing.

## Conventions

- **Delivery**: one branch + GitHub PR per change, off `main`; the maintainer
  merges.
- **Stale code links**: docs reference source with old-monorepo relative paths
  (`../backend_django/...` etc.). Map prefixes to the split repos:
  `backend_django`→api, `backend`→sockets, `backend_collab`→collab,
  `frontend`→frontend. These are historical and mostly not re-pathed.
- **Cross-doc links**: relative, so links between docs in different folders use
  `../<folder>/<file>.md`. Keep them correct when moving a doc between folders
  (there's no CI link-check).
