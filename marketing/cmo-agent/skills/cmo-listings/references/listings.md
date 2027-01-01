# Listings: where Genos should be listed, the text, and the state

Source: the channel research (Genos findings note "where Genos's first users are and how to show up there", MIP-3336, 2026-12-18) and each rules page read on that day. **Ken edits the State table** (or a PR does, after he says so); the weekly run only reads it and proposes changes.

States: `not submitted` · `on hold` (decision or prerequisite) · `submitted by Ken` (date) · `listed` (date) · `refused` (date, why) · `skipped` (why).

## State table

| Order | Id | Listing | Own submission | Needs first | State | Date |
|---|---|---|---|---|---|---|
| 1 | `mcp-registry` | Official MCP Registry | yes | none (done) | listed ([registry entry](https://registry.modelcontextprotocol.io/v0.1/servers?search=dev.genosai/genos), `dev.genosai/genos`, status active) | 2026-12-18 |
| 2 | `glama` | Glama connector directory | no (done: copied from the registry, claimed by Ken, test connection green) | none (done) | listed ([Glama page](https://glama.ai/mcp/connectors/dev.genosai/genos); Ken claimed it, MIP-3346) | 2026-12-18 |
| 3 | `mcpservers-org` | mcpservers.org (feeds wong2/awesome-mcp-servers) | yes | none (done) | listed ([mcpservers.org page](https://mcpservers.org/servers/genosai-dev)) | 2026-12-25 |
| 4 | `awesome-remote-mcp-servers` | punkpeye/awesome-remote-mcp-servers | yes | rows 1 and 2 done (2026-12-18); a link to the Glama page on genosai.dev (site wording, Ken); a star | not submitted | 2026-12-18 |
| 5 | `awesome-claude-code` | hesreallyhim/awesome-claude-code | yes | the plugin repo must meet the list's age or stars rule; Ken files the form (the list treats a sign-up barrier as a review blocker, so the text states the free first 30 days exactly) | not submitted | 2026-12-18 |
| 6 | `anthropic-connector` | Anthropic connector directory | no (done) | none | listed | 2026-12-13 |
| 7 | `anthropic-plugin` | Anthropic plugin directory | no (done) | none | listed | 2026-12-14 |
| 8 | `chatgpt-directory` | ChatGPT plugin directory | yes | OpenAI publisher check (MIP-1111) and the review video (MIP-3220) | on hold (not submitted) | 2027-01-02 |
| 9 | `cursor-directory` | cursor.directory | yes | a person reads the submit page in a browser (it refuses automated reading) | not submitted | 2027-01-02 |

Not used (research, 2026-12-18): Smithery (no submissions since its 2026-10-31 shutdown of connection services), PulseMCP (not accepting submissions; points to the official registry), mcp.so ($69 and $99), claudemarketplaces.com ($9 and $42), LobeHub (CLI after a login), the archived appcypher list. Paid listings and the MCP Contributor Discord (no marketing allowed) stay out unless Ken asks. State of each: `skipped`.

The two Anthropic rows are manual: the weekly check does not read them. The connect steps shown to users still change with MIP-3265.

## The listing text (the only approved wording)

Every sentence has its source on the claims line. Change a word only to fit a field limit.

| Block | Text |
|---|---|
| **Name** | Genos |
| **Short** (88 characters) | Tasks, notes and decisions that you and your AI agents share, read and written over MCP. |
| **Remote-list line** (92 characters, limit 120) | Tasks, notes, decisions and chat for a team and its AI agents: read and write them over MCP. |
| **Description, 1 to 3 sentences** | Genos is a workspace where a team's tasks, notes, decisions and chat live in one record that people and AI agents both read and write. Claude, ChatGPT and other MCP clients connect to it over MCP with a sign-in (OAuth) or an API key. Connecting an AI app needs a paid Genos plan. |
| **Claude Code plugin line** (for lists that want one line) | Claude Code plugin that connects a Genos workspace: skills to catch up, file and update tasks, link pull requests and record decisions as notes. Needs a Genos plan with connected AI apps. |
| Homepage | https://genosai.dev |
| Endpoint | `https://api.genosai.dev/api/public/v1/mcp/core` (streamable HTTP; full list at `/api/public/v1/mcp`) |
| Plugin repo | https://github.com/genos-tech/genos-claude-plugin (MIT, public) |
| Auth marker | OAuth (🔐) |

**Claims and sources (checked 2026-12-18):**
- Endpoint, `core` surface: genos-api `origin/urls/public/urls.py` and `origin/views/public/mcp/surfaces.py`; genos-docs `operations/MCP_SERVER.md` section 2.2a. A POST without a token answers 401 with a `resource_metadata` challenge (probe on 2026-12-18).
- Sign-in (OAuth) and API key: `operations/MCP_SERVER.md` section 2, `operations/MCP_OAUTH_CLIENTS.md` (claude.ai verified 2026-11-07, Claude Code 2026-12-13; ChatGPT by probe only: the text says "Claude, ChatGPT and other MCP clients" because the connector is in both directories; do not write "verified with ChatGPT").
- Paid plan: `operations/MCP_SERVER.md` section 2 ("MCP needs the Core plan or above"); the Free plan has no connected AI apps (research note, quoting the Genos manual, Plans).
- Plugin skills (catch up, create a task, open a pull request link, record a decision): the plugin's skill list (`genos:catchup`, `genos:create-task`, `genos-engineering:open-pr`, `genos:record-decision`); repo created 2026-11-21, MIT (GitHub API, 2026-12-18).
- No claim of users, stars, tool counts or rankings.

## 1. `mcp-registry`: Official MCP Registry

- **Where:** https://github.com/modelcontextprotocol/registry (CLI `mcp-publisher`). Rules page: https://github.com/modelcontextprotocol/registry/blob/main/docs/modelcontextprotocol-io/remote-servers.mdx
- **How:** not a pull request: "Publishing… does not happen through a pull request… Use the mcp-publisher CLI." Domain login with a DNS TXT record on the apex. Exact steps and the file: `registry-publish.md`, `server.json`.
- **Requirements (quoted):** "A remote server MUST be publicly accessible at its specified URL." Name form with domain login: `com.example.*/*` (for `genosai.dev`: `dev.genosai/genos`). Registry is "currently in preview".
- **Text:** Short block, in `server.json` (`description` max 100 characters).
- **Needs from Ken:** the TXT record on `genosai.dev`, a machine with OpenSSL 3, about 1 hour. Decision to publish (public wording: the Short block).
- **Live check:** registry search `genos` for names starting `dev.genosai/` (2026-12-18, after publishing: `dev.genosai/genos` is there, status active).
- **State:** listed, 2026-12-18. Ken published it with `mcp-publisher` that day. Nothing left to submit: never propose this row again.

## 2. `glama`: Glama connector directory

- **Where:** https://glama.ai/mcp/connectors (the page for Genos would be https://glama.ai/mcp/connectors/dev.genosai/genos). Rules page: https://glama.ai/mcp/faq
- **How:** no separate submission: "No separate Glama submission is needed if you publish to the official MCP Registry… syncs… hourly." Ken signs in and claims the page (TXT record or `/.well-known/glama.json`).
- **Requirements (quoted, from the research note):** for OAuth servers "give Glama a test account… unhealthy connectors rank below healthy ones."
- **Needs from Ken:** a Glama sign-in; a Core test account for the reviewer (like the ChatGPT reviewer account), never posted in public.
- **Why it matters:** the awesome-remote-mcp-servers entry needs this page ("every entry carries the connector badge").
- **Live check:** the page returns 200 (2026-12-18: 404 before the registry entry, 200 the same night).
- **State:** listed, 2026-12-18. Glama copied the registry entry that night; Ken claimed the page and the test connection is green (task MIP-3346, Closed). Nothing left to submit: never propose this row again.

## 3. `mcpservers-org`: mcpservers.org

- **Where:** https://mcpservers.org/submit. Rules page: the same URL. It feeds wong2/awesome-mcp-servers, which takes no pull requests: "We do not accept PRs. Please submit… https://mcpservers.org/submit".
- **How:** web form, free plan ("Review within 2 weeks"; Premium $39 is not used). Fields read on 2026-12-18: server name, category (list incl. Productivity), short description, URL (https, max 512), registry name (optional), "has remote" switch, contact email, plan (free).
- **Fill in:**
  - Server name: Genos
  - Category: Productivity
  - Description: the **Short** block
  - URL: https://genosai.dev
  - Registry name: `dev.genosai/genos` (row 1 is published)
  - Remote: yes; if a field asks, `https://api.genosai.dev/api/public/v1/mcp/core`
  - Contact email: `<Ken's contact email>`
  - Plan: free
- **Needs from Ken:** the email; 10 minutes. Cloudflare may challenge a script: Ken fills it in a browser.
- **Live check:** the listing page answers 403 to scripts: open it in a browser, or find it by web search. The wong2 list on GitHub is a separate thing (2026-12-25: no `genos` in its README), so its absence there does not mean the listing is gone.
- **State:** listed, 2026-12-25 (Ken confirmed; web search finds the page as "Genos MCP Server"). The page text is not yet compared with the approved wording. Nothing left to submit: never propose this row again.

## 4. `awesome-remote-mcp-servers`: punkpeye/awesome-remote-mcp-servers

- **Where:** https://github.com/punkpeye/awesome-remote-mcp-servers (a pull request that edits `README.md`). Rules page: https://github.com/punkpeye/awesome-remote-mcp-servers/blob/main/CONTRIBUTING.md
- **Requirements (quoted, read 2026-12-18):**
  - "We only merge PRs that show your website links back to your Glama connector listing. Put the URL of the page with the link in the PR description. A GitHub README or the Glama page itself doesn't count."
  - "Be reachable at a public URL. The endpoint has to answer an MCP `initialize` request. CI checks this on every PR."
  - "Be usable by anyone. Public sign-up is fine."
  - "Servers that require a per-user endpoint URL, or that fail the handshake behind a paywall, are not listed."
  - "Star the repository. This is required — PRs are not merged unless the account opening them has starred the repo."
  - Alphabetical, one entry of three lines; description one sentence, up to 120 characters, ending in a period.
- **Needs first (WAIT until all are true):** row 1 published (done 2026-12-18); row 2 page exists (done 2026-12-18; CI "verifies the connector exists"); a genosai.dev page links to the Glama page (a genos-frontend change with public wording: Ken's OK); Ken stars the repo; Ken checks that the CI handshake accepts an OAuth server that answers 401 (Genos needs Core to connect, free for the first 30 days, no card, once per account, for now: say so in the PR, and ask in the PR if unsure).
- **The line** (Project Management, between FrameOn and GTD Brain, case-insensitive order):
  ```markdown
  - [Genos](https://genosai.dev) `https://api.genosai.dev/api/public/v1/mcp/core`
    [![Genos MCP connector](https://glama.ai/mcp/connectors/dev.genosai/genos/badges/score.svg)](https://glama.ai/mcp/connectors/dev.genosai/genos)
    🔐 - Tasks, notes, decisions and chat for a team and its AI agents: read and write them over MCP.
  ```
- **PR title:** `Add Genos (Project Management)`
- **PR body:**
  ```markdown
  Adds Genos to Project Management.

  - Endpoint: `https://api.genosai.dev/api/public/v1/mcp/core` (streamable HTTP)
  - Auth: OAuth (sign-in through the client; also API keys). A request without a token answers 401 with a `resource_metadata` challenge.
  - Plan: connecting an AI app needs a paid Genos plan; sign-up is public.
  - Glama connector: https://glama.ai/mcp/connectors/dev.genosai/genos
  - Page on our website that links to the Glama listing: <URL of the genosai.dev page>
  - I starred the repository.
  ```
- **Live check:** the README holds `genosai.dev` (2026-12-18: not found).
- **State:** not submitted.

## 5. `awesome-claude-code`: hesreallyhim/awesome-claude-code

- **Where:** the issue form https://github.com/hesreallyhim/awesome-claude-code/issues/new?template=recommend-resource.yml (a person must submit it; `gh` cannot). Rules page: https://github.com/hesreallyhim/awesome-claude-code/blob/main/CONTRIBUTING.md
- **Requirements (quoted, read 2026-12-18):** "Do not open a PR. Just fill out the form." "(i) Be at least 14 days old (14 days since first commit on default branch) AND show signs of active development… OR (ii) Have at least 100 stars." "You may not recommend more than one resource at a time." "if your project requires any form of signup or payment, this is a blocker for reviewing it". Style: descriptions, "not a sales pitch… Keep it formatted to one line. Don't use any emojis." The plugin repo is old enough (created 2026-11-21) and has 0 stars.
- **Free try (Ken, 2026-12-18):** Genos gives every new account the first 30 days of Core free, once per account, no card (for now). The plugin still needs an account and Core to connect, which the list may count as a blocker: the text states the offer exactly as the pricing FAQ words it and Ken files the form. Recommendation: submit the plugin repo, not the product.
- **Form fields (draft, when released):** Display Name: Genos plugin for Claude Code · Category: the closest "memory/context" or "workflow" entry, chosen by Ken on the form · Link: https://github.com/genos-tech/genos-claude-plugin · Author Name / Link: `<Ken's GitHub name and profile>` · Description: the **Claude Code plugin line** (no emoji, one line).
- **Live check:** the README holds `genos-claude-plugin` (2026-12-18: not found).
- **State:** not submitted.

## 6 and 7. Anthropic directories (done)

Connector approved 2026-12-13 (MIP-1842), plugin live 2026-12-14 (MIP-3127). Submitted through https://claude.ai/directory/manage. Not checked by the weekly run.

## 8. `chatgpt-directory`: ChatGPT plugin directory

- **Where:** OpenAI's developer portal (a reviewed submission). The submission package is a Genos note on MIP-1108.
- **Needs first:** the OpenAI publisher check (MIP-1111), then the plugin in the portal, the reviewer account and the review video (MIP-3220). MIP-1548 holds the order.
- **Live check:** none (manual). 2027-01-02: a web search of the public directory pages found no Genos entry.
- **State:** on hold, not submitted (read 2027-01-02).

## 9. `cursor-directory`: cursor.directory

- **Where:** https://cursor.directory/plugins/new. Rules page: the same URL, not read yet.
- **How:** not checked. The home page, the plugin list and the submit page all answered 429 to an automated read on 2027-01-02. Do not work around that: a person opens it in a browser.
- **Text:** the **Short** block, until the form's fields are known.
- **Live check:** none in `checks.tsv` (the site refuses scripts). 2027-01-02: a web search limited to cursor.directory found no Genos listing, which does not prove there is none.
- **State:** not submitted (by Genos's own records; nothing was sent).
