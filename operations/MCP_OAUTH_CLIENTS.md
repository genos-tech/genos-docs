# Connecting claude.ai, Claude Desktop and ChatGPT to Genos (per-client notes)

**Status (2026-12-14): claude.ai (2026-11-07) and Claude Code (2026-12-13) are verified against a
real Genos server; ChatGPT is verified only by probe.** What each client really sends was recorded in three runs of the OAuth probe
(MIP-1076, `tools/mcp_oauth_probe` in genos-platform, logs kept locally) and, for claude.ai,
confirmed by a real connection to production. Every statement says where it comes from:

- **Observed** — seen in a probe log or in production on 2026-11-07. "Probe pass 3" means the
  probe was run with `--like-genos`, i.e. serving metadata identical to Genos's, so it shows
  what a client asks of Genos itself.
- **Documented** — read on the vendor's or the spec's own page (desk research of 2026-11-06;
  sources in `tools/mcp_oauth_probe/RESEARCH.md` in genos-platform).
- **Not verified** — nobody has seen it.

How Genos answers each client: [`MCP_OAUTH.md`](MCP_OAUTH.md). Turning it on and checking it:
[`MCP_OAUTH_RUNBOOK.md`](MCP_OAUTH_RUNBOOK.md). The tools they get:
[`MCP_SERVER.md`](MCP_SERVER.md).

## 1. What every client needs from Genos

| Requirement | Genos | Evidence |
| --- | --- | --- |
| The MCP URL to paste: `https://api.genosai.dev/api/public/v1/mcp` (the API origin, not the app's), **typed exactly, with no trailing slash and no query string**. It is also the token's audience, so it is the `resource` the client sends. | `API_PUBLIC_BASE_URL` + the MCP path | Observed: both clients send `resource` equal to the URL as typed |
| A `401` to start sign-in, carrying `resource_metadata` and **no `scope` hint** | yes | Observed (probe pass 3): the clients fetch the metadata and ask for the scopes it lists |
| Protected-resource metadata at the well-known path | yes | Observed: both clients fetch the path form named in the `401` |
| Authorization-server metadata with `S256`, `none`, the three `mcp:*` scopes and the ISS flag | yes | Observed: Claude fetches `/.well-known/oauth-authorization-server`; ChatGPT fetches that and `openid-configuration` (Genos answers 404 to the second; ChatGPT carried on) |
| Dynamic registration (DCR) | yes | Observed: both register by DCR as a **public client** (`none`) when CIMD is not advertised |
| Client-ID metadata documents (CIMD) | **off**, and **would be refused today** | Observed: both clients prefer CIMD when it is offered. Claude's document lists the `jwt-bearer` grant and ChatGPT's uses `private_key_jwt`; both fail Genos's registration policy (public clients, authorization code and refresh only). DCR is the supported path |
| `resource` on the authorize and token requests | accepted and bound; another value is `invalid_target` | Observed: both send it on authorize, token **and every refresh** |
| Rotating refresh token, `invalid_grant` on a dead one | yes | Observed: 2 to 8 refreshes per run, each with the newest token, no reuse |
| `iss` on every authorization response | yes | Observed: both clients completed the flow |
| Form-encoded token endpoint, JSON registration | yes | Observed |

The person must be on **Genos Core or above** (Free cannot): otherwise consent ends with the
plan message, as for an API key.

**The mistake to avoid:** leaving the path off the URL (`https://api.genosai.dev`). Claude then
posts to `/`, gets the wrong answer, and reports "signed in, but it then refused Claude's
request". Observed once with the probe on 2026-11-07.

## 2. claude.ai (web), Claude Desktop, mobile, Cowork

**Observed in production (2026-11-07):** a real claude.ai connection to
`https://api.genosai.dev/api/public/v1/mcp` registered by DCR (the new `Application` row is
named "Claude", source `dcr`), showed the consent page, was approved with changes and deleting,
and then made tool calls: the security log holds `mcp.connected`, `mcp.used`, and, for a
comment deleted through it, one `mcp.destructive` event with the tool and ids only.

**Observed in the probe (three runs):**

- **Registration.** When CIMD is advertised Claude uses it (`client_id` is
  `https://claude.ai/oauth/mcp-oauth-client-metadata`, name "Claude", auth method `none`).
  When it is not (Genos), Claude registers by DCR with: `token_endpoint_auth_method: "none"`
  (it picked `client_secret_post` only when the probe offered it), `grant_types`
  `["authorization_code", "refresh_token"]`, `response_types: ["code"]`, `scope` = the scopes
  listed, `client_name: "Claude"`, `application_type: "web"`.
- **Redirect.** One fixed callback for every surface: `https://claude.ai/api/mcp/auth_callback`.
- **Scopes.** Claude uses a `scope` hint in the `401` if there is one, otherwise the metadata's
  `scopes_supported`. Genos sends no hint, so Claude asks for **all three** (`mcp:read`,
  `mcp:write`, `mcp:destructive`); the consent page shows what was asked and **deleting starts
  unticked**. It appended `offline_access` **only** in the runs where the metadata listed it,
  and since MIP-2786 Genos lists it (not yet re-tried with a real client).
- **PKCE** `S256`, `prompt=consent` on authorize. No `Origin` header on any request.
- **First contact.** An unauthenticated `initialize` (protocol `2025-11-25`, user agent
  `python-httpx`), then the metadata, then the sign-in. After sign-in it speaks protocol
  `2026-07-28`: `server/discover`, `tools/list`, `tools/call`, with no `initialize` (Genos
  answers these).
- **Where the calls come from.** From Anthropic's cloud (addresses `160.79.106.x`), user agent
  `Claude-User`, not from the person's device. The `x-anthropic-client` header showed
  `ClaudeAI`, `Cowork` and `ClaudeCode`: **one connector, added once on claude.ai, serves the
  web app, Cowork and Claude Code surfaces of the same account.** Claude Desktop did not get a
  separate probe run for that reason.
- **Refresh.** Happens, with `resource`, no client secret, and the newest refresh token each
  time (never a reused one, so Genos's reuse protection is not tripped).

**Documented** (Anthropic): the add-connector dialog offers Claude's published identity (CIMD),
automatic registration (DCR) and a custom client; the authentication settings of a custom
connector cannot be edited (remove it and add it again); Free allows one custom connector, Team
and Enterprise need an Owner. Documented path: Customize → Connectors → Add custom connector
(Team and Enterprise: Organization settings → Connectors → Add → Custom → Web). Seen on 2026-12-13
(claude.ai web, Max): no Customize in the sidebar; Plugins → Add → Add custom connector → paste the
address → Continue → Add. Some accounts still show Customize, so user-facing steps name both. Anthropic's
traffic comes from `160.79.104.0/21`; no Genos rule depends on it.

**Not verified:** Claude on mobile.

### Claude Code's own sign-in

This is the sign-in from the terminal, with the `genos` plugin or `claude mcp add`. It is separate
from the claude.ai connector above, and an API key still works.

**Observed (2026-12-13, Claude Code 2.1.346, plugin `genos`, a local Genos running `main`):** a
recorded session went through `/plugin install genos@genos`, `/mcp`, Authenticate, Allow on the
consent page and the password step, and ended with "Signed in and connected to
plugin:genos:genos." The steps are in genos-platform `video/terminal/shoot.mjs` (`connect`).

- **Name.** The consent page shows "Claude Code (plugin:genos:genos)".
- **Redirect.** `http://localhost:<port>/callback`; the port was 51050 in that run.
- **Scopes.** `mcp:read`, `mcp:write`, `mcp:destructive` **and `offline_access`**. Genos accepted
  them, and deleting started unticked on the consent page.
- **PKCE** `S256`, `prompt=consent`, and `resource` equal to the plugin's address (`.../mcp/core`).

**Observed in production (2026-12-14):** the plugin's connection to
`https://api.genosai.dev/api/public/v1/mcp/core`, configured with an address and no API key, is
connected and its tools answer.

**Not verified:** a second sign-in from the same registration on another port
(`ALLOW_LOCALHOST_LOOPBACK`, pinned by tests in `test_mcp_oauth_foundation.py`), and the refresh
request itself, which was not recorded.

## 3. ChatGPT

**Not verified against the real server:** custom connectors in ChatGPT need a paid plan, which
nobody has used for this. What follows was observed in probe pass 2 (`--no-cimd`) and pass 3
(`--like-genos`), where the probe served Genos-identical metadata and approved everything.

- **Registration.** When CIMD is advertised ChatGPT uses it (`client_id`
  `https://chatgpt.com/oauth/client.json`, auth method **`private_key_jwt`** with a signed
  `client_assertion`): Genos would refuse that. When it is not (Genos), it registers by DCR:
  `client_name: "ChatGPT"`, `redirect_uris` `["https://chatgpt.com/connector_platform_oauth_redirect"]`,
  `grant_types` `["authorization_code", "refresh_token"]`, `response_types: ["code"]`,
  `token_endpoint_auth_method: "none"`, and no `scope`.
- **Redirect.** The stable `https://chatgpt.com/connector_platform_oauth_redirect`; the
  authorization response carried `iss` and ChatGPT accepted it.
- **Scopes.** All of `scopes_supported`, in alphabetical order, plus `ui_locales=en-US` on
  authorize. `offline_access` only when the metadata listed it.
- **`resource`** on authorize, token and every refresh, exactly the URL as typed.
- **First contact.** A POST with an **empty body** and `application/octet-stream` and no
  credential (user agent `Python/aiohttp`): Genos answers `401` with `resource_metadata`, and
  a test pins it. Then the protected-resource metadata (path form) and both
  `oauth-authorization-server` and `openid-configuration` (the second is a 404 on Genos; it
  carried on).
- **After sign-in.** Protocol `2026-07-28`: `server/discover`, `tools/list`, `tools/call`,
  user agent `openai-mcp/1.0.0` (the token endpoint sees `openai-connectors-oauth/1.0`), plus
  `x-openai-subject` and `x-openai-session` headers and `openai/...` entries in `_meta`.
- **Refresh.** Roughly one per call against the probe's two-minute tokens, always with the
  newest refresh token, never reused (Genos's tokens last an hour).
- **Writes.** The probe's non-read-only tool ran on the account used (plan unknown). **Which
  ChatGPT plans can run a write tool: not verified.**

**Documented** (OpenAI): a tool without a `readOnlyHint` is treated as a write and asks for
confirmation by default; Genos sends all three hints on every tool (api #637). Documented path
(changes often): chatgpt.com/plugins → + → Add custom MCP server → name, URL,
authentication → risk warning → Create as a plugin → Install. Business and Enterprise/Edu
workspaces are reported to allow custom MCP servers with write; Pro read-only; Plus not
addressed (a search summary, not read on the page).

**Not verified:** what ChatGPT shows for a write, a `401`, or the plan refusal; whether it
validates `iss`; any real connection to Genos. The published-directory route (MIP-1108) is the
way for someone without a paid plan.

## 4. Open risks after the probes

- **Scope names.** Genos refuses a request naming a scope it does not know (`invalid_scope`).
  Neither client has added `openid` or `offline_access` on its own in any run; both ask for
  whatever `scopes_supported` lists, which is what Genos advertises. Since MIP-2786 that includes
  `offline_access` (accepted, no permission; pinned in `test_mcp_oauth_real_clients.py`), so both
  clients will start asking for it. Connect each once after the deploy to confirm.
- **CIMD.** Not a switch to flip: both clients' documents fail Genos's registration policy.
  Enabling it would need code (accepting `jwt-bearer` or `private_key_jwt` clients), and a
  decision on fetching documents from addresses a stranger names.
- **The client-registration quota** (500 a day) and the daily prune (`prune_oauth_clients`)
  bound what open registration can add.

## 5. How to record a new client or a change

Write down, from the live connection: the registration method (the new `Application` row's
`client_id`: a URL means CIMD), the redirect URI, whether `resource` was sent (the `Grant.resource`
on the issued code), the scopes requested, whether refresh happened (`mcp.used` after an hour),
and the first failing step if it failed (`mcp.rejected` reasons, the runbook §6 table, or the API
log for the OAuth route). The probe (`tools/mcp_oauth_probe`, `--like-genos`) answers "what will
this client ask of Genos" without exposing anything.
