# Connecting claude.ai, Claude Desktop and ChatGPT to Genos (per-client notes)

**Status: a skeleton, deliberately.** None of this has been run against a real
client yet. That is **MIP-1080** (waits on a live connector test, and on the OAuth
probe MIP-1076). Every statement is labelled:

- **Documented** — read on the vendor's or the spec's own page (desk research of
  2026-11-06; the full table with sources is `tools/mcp_oauth_probe/RESEARCH.md` in
  genos-platform, PR #59).
- **Reported** — a secondary source (a search summary of a page that could not be
  opened).
- **To confirm in MIP-1080** — not stated anywhere, or only a live run answers it.
  **Do not turn these into instructions before they are confirmed.**

Nothing here is a verified set of UI steps. Where a path is given it is the
vendor's own documented path, and it can be out of date.

How Genos answers each client: [`MCP_OAUTH.md`](MCP_OAUTH.md). Turning it on and
checking it: [`MCP_OAUTH_RUNBOOK.md`](MCP_OAUTH_RUNBOOK.md). The tools they get:
[`MCP_SERVER.md`](MCP_SERVER.md).

## 1. What every client needs from Genos

| Requirement | Genos | Verified by |
| --- | --- | --- |
| The MCP URL to paste: `https://api.genosai.dev/api/public/v1/mcp` (the API origin, not the app's). It is also the token's audience, so it is the value the client must send as `resource`. | `API_PUBLIC_BASE_URL` + `/api/public/v1/mcp` | Runbook §3 (curl) |
| A `401` to start sign-in, carrying `resource_metadata` | yes, once the flag is on | Runbook §3; **client behaviour to confirm** |
| Protected-resource metadata at the well-known path | yes | Runbook §3 |
| Authorization-server metadata with `S256`, `none` and the ISS flag | yes | Runbook §3 |
| Dynamic registration | yes, always (once OAuth is on) | tests |
| Client-ID metadata documents (CIMD) | **off by default** (`MCP_OAUTH_CIMD_ENABLED`); the metadata then does not advertise them and a client falls back to DCR | **which clients, if any, need it: to confirm; turn it on only for those** |
| `resource` on the authorize and token requests | accepted and bound; another value is `invalid_target` | tests; **whether each client sends it, and its exact string (trailing slash): to confirm** |
| Rotating refresh token, `invalid_grant` on a dead one | yes | tests |
| `iss` on every authorization response, errors included | yes | tests |
| Form-encoded token endpoint, JSON registration | yes | tests |

The person must be on **Genos Core or above** (Free cannot): otherwise consent ends with the plan
message, as for an API key.

## 2. claude.ai (web), Claude Desktop, mobile, Cowork

**Documented** (Anthropic, "Authentication for connectors" and "Add a connector that
isn't in the directory"):

- Registration: Claude supports client-ID metadata documents and dynamic
  registration. It "normally" uses CIMD only when the server's metadata advertises
  `client_id_metadata_document_supported: true` **and** `"none"` in
  `token_endpoint_auth_methods_supported`; **with CIMD off (the default) Genos does not
  advertise it, so Claude should fall back to dynamic registration**, which it supports.
  Whether Claude is satisfied with DCR alone is to confirm. The add-connector
  dialog lets the person choose between Claude's published identity (CIMD), automatic
  registration (DCR) and their own OAuth client.
- One fixed callback for web, Desktop, mobile and Cowork:
  `https://claude.ai/api/mcp/auth_callback`. Genos accepts any `https` redirect a
  client registers.
- PKCE `S256` on every authorization request.
- A `401` is **required** to start sign-in; a `WWW-Authenticate` header on a `200`
  is ignored. With `resource_metadata` Claude follows it; otherwise it probes
  `/.well-known/oauth-protected-resource/<path>` then the root.
- The metadata's `resource` must equal the MCP URL **exactly as the person typed it**
  into Claude. **Genos's `resource` is `https://api.genosai.dev/api/public/v1/mcp`**; a
  URL typed with a trailing slash, or a different host, will not match.
- Only the first entry of `authorization_servers` is used (Genos has one).
- Refresh: reactive on a `401`, and proactively up to five minutes before expiry; it
  wants `invalid_grant` for a dead refresh token and rotation for public clients
  (both true of Genos). It appends `offline_access` to the scope **only when the
  server lists it**; Genos does not list it, so Claude will not ask for it. Genos
  issues a refresh token regardless.
- Time limits: discovery, registration and token calls 10 s, refresh 30 s.
- Anthropic's traffic comes from `160.79.104.0/21`. No Genos rule depends on it; it is
  what to allow if a proxy ever restricts source addresses.
- Not supported by Claude: machine-to-machine `client_credentials`. The
  authentication settings of a custom connector cannot be edited: remove it and add it
  again.
- Who can add a connector: Free (one connector), Pro, Max, Ultra, Team and Enterprise;
  on Team and Enterprise an Owner adds it. Documented path: Customize → Connectors →
  Add custom connector (Team and Enterprise: Organization settings → Connectors →
  Add → Custom → Web).

**To confirm in MIP-1080:**

- Whether Claude sends `resource` on the authorize and token requests, and its exact
  string. The spec says it must; Anthropic's page only implies it.
- That Claude registers by DCR against Genos with CIMD off; and, if not, what it asks
  for (then consider `MCP_OAUTH_CIMD_ENABLED`).
- The `User-Agent`, `Origin` and `MCP-Protocol-Version` it sends, and whether
  **Claude Desktop** behaves like the web app.
- That consent works end to end from each surface (the consent page returns to
  `https://claude.ai/api/mcp/auth_callback`) and a `tools/list` and a write succeed.
- That a refresh happens and Genos' rotating refresh does not trip its reuse
  protection (a client that retried a refresh with the old token would lose the
  connection: see Genos's refresh-reuse rule, `MCP_OAUTH.md` §5.3).
- **Claude Code** keeps working with its API key. (Documented: it can also use OAuth
  with a loopback redirect on a changing port, declaring `http://localhost/callback`
  and `http://127.0.0.1/callback`; The server is configured to accept a registered loopback redirect on a
  different port (`ALLOW_LOCALHOST_LOOPBACK`), which no test exercises yet.)

## 3. ChatGPT

**Documented** (OpenAI, the plugins authentication page and the custom-MCP-server
guide):

- Registration: CIMD preferred (a stable document at `https://chatgpt.com/oauth/client.json`,
  or `https://chatgpt.com/oauth/{callback_id}/client.json` when issuer identification
  is not met); DCR also supported. A plugin builder can choose DCR even when CIMD is
  available.
- Redirect: the stable `https://chatgpt.com/connector_platform_oauth_redirect` **only
  when the server meets issuer identification**; otherwise
  `https://chatgpt.com/connector/oauth/{callback_id}`. Issuer identification means
  every authorization response, **errors included**, carries an `iss` exactly equal to
  the metadata `issuer`, with the same string in `authorization_servers`, and
  `authorization_response_iss_parameter_supported: true`. Genos does all three, which
  is why error redirects carry `iss` (`MCP_OAUTH.md` §5.8). With CIMD off ChatGPT is
  expected to use DCR (documented as supported, "registers once per connection"); to
  confirm.
- PKCE `S256`; unsupported if `S256` is missing from the metadata.
- `resource` sent on both the authorize and token requests; the server should copy it
  into the token's audience (Genos binds it and checks it exactly).
- Token-endpoint client authentication for CIMD clients: `none` or `private_key_jwt`;
  for others `none`, `client_secret_post`, `client_secret_basic`. **Genos advertises
  and accepts only `none`.** ChatGPT's CIMD document lists both `private_key_jwt` and
  `none`, and the research read that `none` is acceptable; to confirm.
- Scopes: it uses `scopes_supported` to describe permissions and requests OIDC scopes
  (`openid`, `email`, `profile`) by default **if advertised**. Genos advertises only
  its three `mcp:*` scopes.
- Identity: an OpenAI-managed mTLS client certificate; published egress IP ranges.
  Genos does not use either.
- A tool without a `readOnlyHint` is treated as a **write** action and asks for
  confirmation by default. Genos's tools **do** carry the annotations (`readOnlyHint`
  true on reads; `false` with `destructiveHint` on writes: `test_mcp_endpoint`), so
  reads should not ask; **what ChatGPT then shows for a write is to confirm.**
- Documented path (changes often): chatgpt.com/plugins → + → Add custom MCP server →
  name, URL, authentication → risk warning → Create as a plugin → Install.
  "Developer mode" is described as no longer a separate toggle in that flow.

**Reported** (a search tool's relay of a help-center page that could not be opened):
Business and Enterprise/Edu workspaces can use custom MCP servers with read **and
write**; Pro is read/fetch only; Plus is not addressed. The help center is said to
advise requesting `offline_access` or people may have to sign in again.

**To confirm in MIP-1080:**

- Which plan can run a Genos **write** tool from ChatGPT, and that the plan message
  from Genos (Core and above on the *Genos* side) is what someone sees if theirs is
  lower.
- Whether DCR alone works (CIMD is its documented preference; Genos has it off by
  default), the redirect it sends, and whether the stable redirect is granted (that is,
  whether our `iss` handling satisfies it). If ChatGPT needs CIMD, the fix is enabling
  `MCP_OAUTH_CIMD_ENABLED` and accepting that the server fetches its document.
- Whether `resource` arrives and with what exact string.
- Whether it falls back to the well-known paths when the `401` has no
  `resource_metadata` (Genos always sends one once the flag is on).
- Whether it requests `offline_access` or OIDC scopes and how Genos's refusal of an
  unknown scope (`invalid_scope`) affects that. **A scope list that includes a name
  Genos does not know is refused**, so a client that adds `openid` unprompted would
  fail at authorize: this is a real risk until it is observed (the same applies to
  Claude adding `offline_access`).
- Whether it validates `iss`.
- `User-Agent`, `Origin` and the MCP protocol version.

## 4. How to record the result (MIP-1080)

For each client and surface, write down, from the live connection: the registration
method used (the new `Application` row's `client_id`: a URL means CIMD), the redirect
URI, whether `resource` was sent (the `Grant.resource` on the issued code), the scopes
requested, whether refresh happened (`mcp.used` after an hour, or `expired`
rejections that stop), and the first failing step if it failed (`mcp.rejected`
reasons, the runbook §6 table, or the API log for the OAuth route). Then replace each
"to confirm" above with the observed fact and a date, and add the exact steps the
person clicks.
