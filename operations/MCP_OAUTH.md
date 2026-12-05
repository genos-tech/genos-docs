# MCP OAuth server: how an AI app connects to a member's Genos

**Status (updated 2026-11-15):** built (MIP-1077, MIP-1078, MIP-1079) and reviewed by an
independent security review. genos-api #626 (the credential interface), #630 (foundation), #631
(consent API), #632 (Connected apps API), the MCP token authenticator (`McpOAuthAuthentication`,
piece 3 of MIP-1077; its PR is linked on that task) and genos-frontend #707 (consent page,
Connected apps). The server is **off by default**: it does not answer until `MCP_OAUTH_ENABLED` is
switched on and `API_PUBLIC_BASE_URL` is set (§5.10; see
[`MCP_OAUTH_RUNBOOK.md`](MCP_OAUTH_RUNBOOK.md)).

**What was verified live (MIP-1080, per [`MCP_OAUTH_CLIENTS.md`](MCP_OAUTH_CLIENTS.md)).** On
2026-11-07 a real claude.ai connection to production registered by DCR, showed the consent page,
was approved, made tool calls and refreshed; that one connector serves the web app, Cowork and
Claude Code surfaces of the same account. **Not verified against the real server:** ChatGPT (what
it sends was recorded by a probe, passes 2 and 3, 2026-11-07; the real check is MIP-1116, which
waits for the directory listing), Claude on mobile, and Claude Code's own OAuth. Whether the
switch is on in production **now** is not recorded here: it was on when claude.ai connected on
2026-11-07.

**Where a member connects:** Settings, Developer, Connected apps has a "Connect an AI app" panel
(genos-frontend #960) and the public Developers page leads with it (#961); a new account's "Start
here" note and the two MCP guide notes lead with it too (genos-api #844, #848).

Companion to [`MCP_SERVER.md`](MCP_SERVER.md) (the tools) and
[`PUBLIC_API.md`](PUBLIC_API.md) (the API key). Plan:
[`../spotlight/GENOS_SECRETARY.md`](../spotlight/GENOS_SECRETARY.md), Phase 2.

## 1. Why this exists

An API key is right for Claude Code and scripts: a developer makes it, pastes it
once, and it is theirs. claude.ai, Claude Desktop and ChatGPT cannot ask a person
to paste a secret. They add a **connector** by URL and sign the person in. The MCP
authorization spec says how: the server is an OAuth 2.1 resource, the client finds
the authorization server from metadata, registers itself, and the person approves
on a page the server owns. So Genos needs an authorization server **for MCP only**.

Everything else stays as it was: the REST API still takes API keys only, the app
still signs in with its own JWT, and an API key still works on MCP exactly as
before.

## 2. What runs where

| Piece | Where | What it does |
| --- | --- | --- |
| Protocol (codes, tokens, metadata, registration, revocation) | **genos-api**, `django-oauth-toolkit` 3.4.1 (pinned, with `oauthlib` 3.3.1) | The library does the OAuth. Every security-relevant setting is stated on purpose in `apis/mcp_oauth_settings.py`, because the library's defaults are the permissive ones. |
| Genos's own rules | genos-api: `origin/services/mcp_oauth.py`, `origin/views/public/oauth_views.py` | The dark switch, rate limits, what a stranger may register, S256-only and resource checks up front. |
| Consent decision | genos-api: `origin/views/common/mcp_consent_views.py` | Two endpoints the consent page calls **as the member** (JWT). |
| Connections | genos-api: `McpConnection`, `mcp_connection_views.py`, `services/mcp_connections.py` | What each member allowed each app; list, change, disconnect. |
| MCP authentication | genos-api: `origin/views/common/mcp_oauth_auth.py`, `services/mcp_credential.py` | Turns a Bearer token into the credential MCP already understands. |
| Consent page, Settings → Connected apps | **genos-frontend**: route `/oauth/consent`, `ConnectedAppsSection` (Settings → Developer) | The person's side. |

Why DOT and not hand-rolled or Authlib: it is the one library that ships PKCE,
both metadata documents, dynamic registration, client-ID metadata documents with
an SSRF-guarded fetcher, RFC 8707 audience binding, rotating refresh with reuse
detection, revocation and RFC 9207 `iss` together. Authlib has no client-ID
metadata documents and no RFC 8707; hand-rolling means owning the SSRF guard and
the audience check. The cost is that much of what it does is **opt-in**
(`provider_settings()` turns each on), and that its authorization view assumes a
Django login, which Genos does not have (the app holds a JWT in memory), hence
the custom consent step in §3.

The routes live under the library's own URL namespace (`oauth2_provider`) because
its metadata view finds the endpoints to advertise by reversing those names.
**Only four are mounted** (authorize, token, revoke_token, register), plus the two
`.well-known` documents. Its application pages, device flow, introspection,
userinfo, logout and OIDC discovery are not mounted at all; a test pins that they
answer 404.

## 3. The flow

1. **Discovery.** The client calls `POST /api/public/v1/mcp` with no credential
   and gets `401` with `WWW-Authenticate: Bearer resource_metadata="<API>/.well-known/oauth-protected-resource/api/public/v1/mcp"`.
   (A client that ignores the header probes the well-known path itself; both work.)
2. `GET /.well-known/oauth-protected-resource/api/public/v1/mcp` (also served at the
   unsuffixed path): `resource` = `<API>/api/public/v1/mcp`, `authorization_servers`
   = `[<API>]`, scopes, `bearer_methods_supported: ["header"]`.
3. `GET /.well-known/oauth-authorization-server`: `issuer`, the four endpoints,
   `code_challenge_methods_supported: ["S256"]`, `token_endpoint_auth_methods_supported: ["none"]`,
   `authorization_response_iss_parameter_supported: true`, and
   `client_id_metadata_document_supported` **true only when
   `MCP_OAUTH_CIMD_ENABLED` is on** (it is off by default, §5.6).
4. **The client identifies itself**, one of two ways (the MCP spec's order is
   client-ID metadata document first, registration second):
   - **Dynamic registration:** `POST /oauth/register/` (JSON). Through Genos's own
     wrapper only, see §5.7. This is the way that is always available.
   - **Client-ID metadata document (CIMD), only if `MCP_OAUTH_CIMD_ENABLED`:** the
     `client_id` is an https URL of a JSON document the client hosts. The library
     fetches it, only from public https addresses, with an 8 KiB cap, through a
     bounded fetcher (§5.6). With it off, an address given as `client_id` is simply an
     unknown client.
5. `GET /oauth/authorize/?response_type=code&client_id=…&redirect_uri=…&state=…&scope=…&code_challenge=…&code_challenge_method=S256&resource=<API>/api/public/v1/mcp`
   in the person's browser. The server validates it as the library would, requires
   S256, refuses another `resource` (`invalid_target`), then **redirects the browser
   to the Genos app's `/oauth/consent`** with the same query. The client itself is
   held to the registration policy here too (§5.5): a client that fails it gets an
   error and **nothing is redirected to its address**. The consent page URL
   is fixed by setting (`FRONTEND_BASE_URL`), never taken from the request, so this
   endpoint cannot be used as an open redirect.
6. The page signs the person in (the app's normal sign-in, returning to the same
   URL) and calls, with their JWT:
   - `POST /api/v2/mcp/oauth/consent/context/` with `{params}`: who is asking (name,
     and for a CIMD client the host that published it, and the host the browser will
     return to), the scopes asked for, the teams the person is in, whether their plan
     allows MCP, and any existing connection.
   - `POST /api/v2/mcp/oauth/consent/decision/` with `{params, allow, scopes, team_ids,
     default_team_id}`: answers `{redirect_to}`.
   Both **validate the authorization request again from scratch**; the page is not
   trusted.
7. An **approval** creates or updates the member's `McpConnection` and issues the
   authorization code, in one transaction; the browser goes to the client's
   `redirect_uri` with `code`, `state` and `iss`. A **denial** redirects with
   `access_denied` and writes nothing (it does not end an existing connection).
8. `POST /oauth/token/` (form-encoded) with `grant_type=authorization_code`, the
   code, `client_id`, `redirect_uri` and `code_verifier` returns an access token
   (1 hour), a refresh token (60 days) and the granted `scope`.
9. The client calls MCP with `Authorization: Bearer <access token>`. The
   authenticator checks the token and the connection (§5.4); the existing MCP
   endpoint then applies scope, team and plan exactly as for a key.
10. **Refresh:** `POST /oauth/token/` with `grant_type=refresh_token`. Each refresh
    returns a new access **and** a new refresh token.
11. **Disconnect:** the member, in Settings → Connected apps
    (`DELETE /api/v2/mcp/connections/<id>/`); or the client, `POST /oauth/revoke_token/`.

Member-facing management, all JWT-only, own connections only (someone else's, a
revoked one and an unknown one are the same 404). **These are not dark**: a member
can list, change and disconnect while OAuth is switched off (the list is simply empty
if nothing was ever connected), because someone must always be able to end what they
connected:
`GET /api/v2/mcp/connections/` (the list, plus `availableTeams`),
`PATCH /api/v2/mcp/connections/<id>/` (`scopes`, `team_ids`, `default_team_id`, any
subset, checked as strictly as at consent), `DELETE` (disconnect).

## 4. The data model

One row per (member, app): **`McpConnection`**
(`origin/models/common/mcp_connection_models.py`, migration 0223): `user`,
`application` (the library's `Application`, swappable model), `scope` (`read` or
`write`), `allow_destructive`, `default_team`, `team_ids` (JSON list of team id
strings), `last_used_at`, `revoked_at`. Unique on (user, application): consenting
again updates the row and clears `revoked_at`, and **if the connection had been
disconnected, the old tokens are deleted first**, so nothing the old connection left
is woken up by the new one.

The **tokens, codes and applications are the library's** (`Application`, `Grant`,
`AccessToken`, `RefreshToken`). A token says only **which person and which app**.
What it may do is **read from the connection on every request** and never copied
into the token (`services/mcp_credential.py`). So revoking the connection,
turning off deleting, narrowing the teams or switching to read-only applies on the
app's very next call, with nothing to expire.

Ken's decision (2026-11-06): **one connection per person**, covering the teams
they pick at consent, with a default team. A call works in one team (the default,
or one it names with `?team_id=`), only inside the granted list, and only while the
person is still in that team (checked each call). A team the person **leaves is
dropped from the connection for good**, about once an hour on use (`prune_left_teams`,
audited as `mcp.updated` with reason `left_team`); the default moves to a team still
granted. **Rejoining that team does not give the app it back**: consent was for the
team as it was, so it needs a fresh consent.

Scopes: `mcp:read` (always on), `mcp:write`, `mcp:destructive` (deleting; needs
write; off unless the member ticks it). They map onto the two words an API key
already uses (`read` / `write`) plus its destructive opt-in, so the MCP layer
enforces them exactly as for a key (per tool, see `MCP_SERVER.md` §5.2). Plan rule
is the key's: **Core and above** (Free is refused), refused at consent (403 `plan_required`) and again
at the MCP endpoint on every call.

`offline_access` (MIP-2786) is also listed in `scopes_supported` and accepted, because ChatGPT asks
servers to advertise it. It is **not a permission**: it opens no tool, is not a line on the consent
page, and the member cannot add or remove it. When a client asks for it, the token's `scope` carries it
(so a refresh that repeats it works). A refresh token is issued whether or not it is asked for, and
lifetime, rotation and revocation are the same.

## 5. Security properties, and why each exists

### 5.1 PKCE with S256 only, checked before the person is asked

The library treats a missing `code_challenge_method` as `plain` and refuses it
only when the code is issued, after consent. `authorize_problem()` refuses it
first (and a challenge that is not 43 to 128 unreserved characters). Public clients
cannot keep a secret, so PKCE is what proves the client that finishes the exchange
is the one that started it.

### 5.2 A token is for one resource, and an unbound token is refused

RFC 8707: the token is issued for `<API>/api/public/v1/mcp` and nothing else. The
library treats a token **with no resource as valid anywhere**, so (a) the consent
decision **always** binds our resource to the code even if the client named none,
and (b) the authenticator accepts a token only if its resource list is **exactly**
`[<API>/api/public/v1/mcp]`: empty, another resource, or ours plus another is
refused (`audience`). A token minted for another service must not work here, and
ours must not work elsewhere.

### 5.3 Tokens at rest, lifetimes, refresh

Hashed at rest (the library's `COMPLIANT_BCP_RFC9700_TOKEN_STORAGE`, as API keys
are): a database dump yields no usable credential. Authorization codes live 60 s,
access tokens 1 hour, refresh tokens 60 days. **Refresh tokens rotate and a
replayed one ends the whole chain** (`REFRESH_TOKEN_REUSE_PROTECTION`, with no grace
period: the library refuses to start with hashed storage and a grace period
together). Presenting an old refresh token again means it was copied. Every
RFC 9700 gate in the library is on, pinned by `test_mcp_oauth_foundation`, so a
library upgrade or an edit cannot loosen one unnoticed.

### 5.4 The authenticator checks everything, every request

Nothing about "valid" transfers from the library: it would call a token valid
after the person was deactivated or the app disconnected. `McpOAuthAuthentication`
checks, in order, for a token it recognises (looked up by its hash):

| Check | Refusal reason in the log |
| --- | --- |
| not expired | `expired` |
| carries `mcp:read` | `scope` |
| resource is exactly ours | `audience` |
| the member's connection for this app exists and is live | `connection_revoked` |
| the person is active and not deleted | `account_inactive` |

Any of them raises `401` with the single message "Invalid or expired access
token."; the log keeps the reason. A value that is **not one of its tokens** (a
session JWT, junk) is passed on, so MCP still answers a session JWT with the
permission's own 403, and API keys are untouched. While OAuth is off the
authenticator is silent, so **switching the flag off ends every issued token on its
next call**.

### 5.5 Consent is the member's, and JWT-only

The two consent endpoints and the Connected apps endpoints accept the member's
JWT only, never an API key: a key that could grant or widen an app's access would
let one app mint another. They re-validate the whole authorization request, so a
forged page gets the same refusal as a forged client; asking for a scope the
client did not request is a 400 (not quietly trimmed); teams must be ones the
member owns or belongs to. **The client itself is held to the registration policy**
at `/oauth/authorize/` and at both consent calls, whichever way it registered: a
public client, the authorization-code grant only, and every redirect address `https`
or loopback `http` (`client_problem`). Dynamic registration was already held to this
when it registered; a metadata-document client is published by a stranger and was
not, so the same limits are applied to the client as stored. A failing client is
shown an error and nothing is redirected to its address. A refusal is only ever redirected to the client's own
**registered** address; an unknown client or a mismatched redirect gets the
person a page error and nothing is sent anywhere.

### 5.6 Client metadata documents are off until enabled, and bounded when on

A CIMD client makes the **server fetch an address a stranger names**. Dynamic
registration alone satisfies the MCP spec, so `MCP_OAUTH_CIMD_ENABLED` (default
**off**, same parsing as the main flag) keeps that fetch switched off: the metadata
does not advertise CIMD, and an address as `client_id` is an unknown client. The OAuth
probe (MIP-1076) is what says which real clients need it; turn it on only for those.

When on, the library's fetcher already refuses non-public addresses and caps the
document at 8 KiB, but its "3 second timeout" applies **per socket read, not to the
whole exchange**: a server that sends one byte every 2.9 s could keep a fetch alive
for hours, inside the authorize request, and pin the API's request threads. So
`origin/services/cimd_fetcher.py` (`BoundedFetcher`) runs each fetch in its own
thread with a real deadline (the timeout plus one second), abandons an overrunning
one, and allows **at most four fetches in flight, abandoned ones included**: a fifth is
refused at once. The worst an attacker can then do is stop metadata-document clients
from signing in for a while; registered clients are untouched.

### 5.7 Registration is open but narrow

The spec needs a stranger to be able to register, so `POST /oauth/register/` is
open, rate limited (20 per hour per address), capped at 8 KiB, and passes the
library **only a whitelisted document**: a public client (`token_endpoint_auth_method: none`,
no secret), the authorization-code grant with optional refresh, `response_types: ["code"]`,
at most five redirect URIs that are `https`, or `http` only to `localhost`, `127.0.0.1`
or `::1` (no fragment, wildcard, credentials or custom scheme), a name of at most 100
characters, flattened to one line and **stripped of control characters and invisible
formatting characters** (the right-to-left override that reorders what follows it).
The same cleaning is applied to every name shown to a member. A body nested deeper
than the parser allows (a few KB of `[`) is a 400, not a server error. Anything else is refused with the RFC 7591
error. **The RFC 7592 management token is stripped and deleted**: the library hands
every new client a token to edit its own registration later, which would let it
swap in any redirect address after the checks; the management route is a 404.

### 5.8 `iss` on every response

RFC 9207: every authorization response, errors included, carries `iss` equal to
the metadata `issuer`, and the metadata says so. ChatGPT's stable redirect depends
on it. The library adds it only to a success; Genos adds it to the error redirects
it builds (`describe_error`). The issuer and every endpoint URL are anchored to
`API_PUBLIC_BASE_URL` (`OIDC_ISS_ENDPOINT`), **never the `Host` header**: left to
the request, a hostile `Host` could be given metadata pointing at a token endpoint
it controls.

### 5.9 Account deletion purges it

Deleting an account is a soft delete, so no foreign key cascades. The deletion
service explicitly deletes the person's connections, grants, access tokens and
refresh tokens (`_delete_personal_data`). A deactivated or deleted person is also
refused at the authenticator.

### 5.10 Dark, with a hard switch

`MCP_OAUTH_ENABLED` accepts `1`, `true`, `yes` or `on` (any case) and **nothing
else**: a typo leaves it OFF (it fails closed, the reverse of the incident switches,
for the same reason). Until it is on **and** `API_PUBLIC_BASE_URL` is set, every OAuth
route answers 404, the two consent endpoints answer 404 after sign-in and the body
checks (a stranger sees 401), the MCP 401 header is exactly what it was, and no issued
token is accepted. Deploying the code changes nothing a user can see. **The
Connected apps endpoints are the exception** (§3): they stay available so a member
can always disconnect.

It was on in production on 2026-11-07, when claude.ai connected (MIP-1080); the current setting
is not recorded in these docs.

Switching it off is a pause, not a purge: issued tokens and connections are kept, so
**switching it back on makes still-valid tokens work again**. That is what a kill
switch means. To end an app for good, **disconnect it** (§3, runbook §5).

### 5.11 Left in the library's hands

Codes are single use and expire in 60 s; redirect URIs match exactly; `plain`,
implicit and password grants are off; a token never travels in a URL.

## 6. Known limitations

- **A replayed authorization code is just "no such code".** The library deletes a
  code when it is used, so it cannot tell a replay from a made-up code and does
  **not** revoke the tokens the first exchange made (RFC 6749 §4.1.2 says it
  SHOULD). The replayer gets nothing, and could not have finished without the PKCE
  verifier anyway.
- **The redirect URI may be left out at the token step.** OAuth 2.1 no longer asks
  for it there (PKCE binds the exchange) and the library accepts its absence; a
  wrong one is refused. A missing verifier is never accepted.
- **A registered client's name proves nothing.** Anyone can register as "Claude".
  The consent page therefore shows the host the browser will return to, with a plain
  warning, and for a CIMD client the full address of its document (`client.url`).
- **CIMD is off by default** (§5.6). When enabled it fetches only public https
  addresses (private, loopback and link-local ranges are refused before any request),
  8 KiB at most, through the bounded fetcher, and the library backs off after a
  failure. The set of CIMD clients is then **open** (any https document); restricting it
  needs the library's `CIMD_ALLOWED_HOSTS` (not wired into `provider_settings()` today),
  at the cost of a new client being unable to connect until it is added. That choice
  is Ken's.
- **Two refreshes at once:** the loser gets `invalid_grant` (the library would
  otherwise fail on the blank value it cannot hand back for a hashed token), as for any
  replayed refresh token; a client should keep the newer token.
- **Authorization codes are stored in plaintext** in the library's `Grant` table
  (60 s, single use); **access and refresh tokens are hashed** (looked up by checksum).
- **A password reset ends every connection and every API key** of the member (Ken,
  2026-11-14; genos-api #823; before that it ended neither). `PasswordResetConfirmView`
  calls `end_all_credentials(user, by="password_reset")`
  (`origin/services/credential_revocation.py`) in the same transaction as the new password:
  each live connection goes through `revoke_connection` (the `mcp.disconnected` row, with
  `by = password_reset`), all of the member's tokens and pending codes are deleted, and each
  live API key is revoked (`api_key.revoked`, `by = password_reset`). The `password.reset`
  row carries `connections_ended` and `api_keys_revoked`; the response is those two counts.
  Only confirming a reset does this (requesting one ends nothing; a refused reset changes
  nothing), and the email with the reset link warns about it. Open: no notice in the web
  app after the reset yet, and no "change password while signed in" endpoint exists (when one
  is added it should call the same function).
- **The consent page must not be framed.** Genos relies on the frontend's `serve.json`
  (`frame-ancestors`) to stop the SPA being embedded; the runbook asks to verify it
  after the deploy.
- **A shared host proves little.** A metadata-document client on `*.vercel.app` or
  `*.pages.dev` says almost nothing about who published it, so consent shows the whole
  address (`client.url`), not only the host.
- **Open follow-ups:** MIP-1104 (prune client rows nobody used, both registered and
  metadata-document, plus a global daily registration cap; today only the per-address
  `20/hour` limit bounds registration); scope names other than the three `mcp:*` ones are
  refused (a client that adds `openid`, `email` or `profile` on its own would fail at
  authorize). `offline_access` is accepted since MIP-2786. MIP-1080 watched for it: neither claude.ai
  nor ChatGPT added one in any probe run, and a real claude.ai connection (2026-11-07) worked
  ([`MCP_OAUTH_CLIENTS.md`](MCP_OAUTH_CLIENTS.md) §4).
- **A refresh after a bare revoke still issues a token**; the MCP endpoint refuses
  it (`connection_revoked`), so it is useless, not harmful.
- **Not in the log:** an unknown token, junk and a session JWT presented to MCP.
  Only a token Genos recognises and refuses is written (`mcp.rejected`).
- The `securityevent.api_key_id` column holds the **connection id** on `mcp.used`
  rows (the column predates this and is a plain UUID, not a foreign key).
- History shows a connected app's writes as an API key to the in-app model until
  the December eval group (`get_task_history` maps `via` kind `oauth` to the nearest
  kind it already knew; the row itself stores `oauth` with the client's name).

## 7. The credential interface (MIP-1078), for the next kind of credential

Until MIP-1078 every public-API and MCP code path asked `isinstance(auth, ApiKey)`.
`origin/views/public/credentials.py` defines the `Credential` protocol they ask
instead:

| Member | Meaning |
| --- | --- |
| `kind` | `"api_key"`, `"oauth"`, … |
| `id`, `user` | the credential and the person it acts as (it inherits their access and no more) |
| `scope`, `allow_destructive` | `"read"`/`"write"`, and the destroying-tools opt-in |
| `pinned_team_id` | a team key is bound to one team |
| `allowed_team_ids` | the granted list, or `None` for "any of the person's teams" |
| `default_team_id` | used when a request names no team |
| `label` | a name for an audit line, never the secret |
| `throttle_ident()` | its rate-limit bucket (`oauth:<id>`; a key's is its id, unchanged) |
| `audit_ref()` | how a refusal is counted against it |
| `via()` | how its writes are recorded in a task's history |

`team_for()` is the one team rule (pinned, else named or default, inside the granted
list, and the person must still be IN the team every call); `reaches_team()` is its
sibling for routes that name an object. `HasCredential` guards MCP; **`HasApiKey`
still guards REST**, so an OAuth token can never reach a REST view. To add a kind:
implement these members, write an authenticator that raises (never returns `None`)
for a credential of its own that is refused, and add it to `McpView.authentication_classes`.
MCP lists the OAuth authenticator **before** SimpleJWT because both read `Bearer`;
it returns `None` for anything that is not its token, so a session JWT still falls
through.

## 8. Where to read the code

| What | Where (genos-api) |
| --- | --- |
| Library settings, scopes, lifetimes | `apis/mcp_oauth_settings.py` |
| Flag, registration policy, authorize and consent checks | `origin/services/mcp_oauth.py` |
| Endpoints and wrappers (authorize, register, token, revoke) | `origin/views/public/oauth_views.py` |
| Routes | `origin/urls/public/oauth_urls.py`, `origin/urls/common/urls.py` |
| Consent decision | `origin/views/common/mcp_consent_views.py` |
| Connected apps API, revoke | `origin/views/common/mcp_connection_views.py`, `origin/services/mcp_connections.py` |
| Token authenticator, credential | `origin/views/common/mcp_oauth_auth.py`, `origin/services/mcp_credential.py` |
| Credential interface | `origin/views/public/credentials.py` |
| Tests | `test_mcp_oauth_foundation.py`, `test_mcp_oauth_consent.py`, `test_mcp_connections.py`, `test_mcp_oauth_flow.py` (the whole protocol end to end), `test_mcp_credentials.py` |
