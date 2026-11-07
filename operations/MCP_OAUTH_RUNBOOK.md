# Turning on MCP OAuth (runbook)

How to ship, switch on, check, watch, cut off and roll back the OAuth server that
lets claude.ai, Claude Desktop and ChatGPT connect to a member's Genos. How it
works and why: [`MCP_OAUTH.md`](MCP_OAUTH.md). Per-client steps:
[`MCP_OAUTH_CLIENTS.md`](MCP_OAUTH_CLIENTS.md). Incident cut-offs in general:
[`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md).

Everything below is **dark until the flag is on**: merging and deploying the code
changes nothing a user can see (every OAuth route is a 404, the MCP 401 is
unchanged). The one exception is deliberate: Settings → Connected apps
(`/api/v2/mcp/connections/`) works even with OAuth off, so a member can always see
and end what they connected (the list is empty until something was). So the order
matters only at the moment you flip the flag.

## 1. Settings

All on the API service (`backend-django` on Railway). Names and defaults are the
code's (`apis/settings.py`).

| Variable | Default | Meaning |
| --- | --- | --- |
| `MCP_OAUTH_ENABLED` | off | The switch. **`1`, `true`, `yes` or `on` (any case) turns it on; anything else, a typo included, leaves it OFF** (it fails closed: the opposite of the incident switches, for the same reason). |
| `MCP_OAUTH_CIMD_ENABLED` | off | Client **metadata-document** clients (a `client_id` that is an https address). Same parsing. **Off, the metadata does not advertise them and an address as `client_id` is just an unknown client.** Why it is off: the server would fetch an address a stranger names; dynamic registration alone satisfies the MCP spec; the probe (MIP-1076) says which real clients need it. Turn it on only when MIP-1080 shows one does. When on, fetches go through a bounded fetcher (a real deadline; at most 4 fetches in flight, abandoned ones included; a fifth is refused at once) because the library's own timeout is per socket read, so a slow-dripping server could otherwise pin request threads. |
| `API_PUBLIC_BASE_URL` | empty | The API's **public origin**, no path, e.g. `https://api.genosai.dev`. It is the issuer and the base of every URL in the metadata and of the token's audience. **Empty means OAuth stays dark even with the flag on.** It must be exactly what clients reach (scheme and host), because the audience check compares strings. |
| `FRONTEND_BASE_URL` | `http://localhost:3000` | The Genos app's origin: the consent page is `<FRONTEND_BASE_URL>/oauth/consent`. Already set in production for other features; confirm it is the app's real origin. |
| `THROTTLE_MCP_OAUTH_REGISTER` | `20/hour` | `POST /oauth/register/`, per address. |
| `THROTTLE_MCP_OAUTH_TOKEN` | `120/min` | `/oauth/token/` and `/oauth/revoke_token/`, one shared budget per address. |
| `THROTTLE_MCP_OAUTH_AUTHORIZE` | `60/min` | `GET /oauth/authorize/`, per address. |
| `THROTTLE_MCP_OAUTH_CONSENT` | `30/min` | The two consent endpoints, per signed-in member. |
| `THROTTLE_MCP_CONNECTIONS` | `60/min` | Connected apps list/change/disconnect, per signed-in member. |
| `PUBLIC_API_RATE` | `120/min` | The MCP endpoint itself, **per connection** (an API key keeps its own bucket). |

The per-address limits fail **closed**: with the throttle cache (Redis) down they
refuse rather than allow, because they guard sign-in-like endpoints. The address is
read behind the one proxy hop the app already trusts.

Two existing switches also cover this surface, checked **before** authentication,
for every kind of credential: `MCP_DISABLED` (the MCP endpoint only) and
`PUBLIC_API_DISABLED` (all public API and MCP). Both answer 503.

## 2. Order of events

1. **Merge, in order**, genos-api #630 → #631 → #632 → the MCP token authenticator
   (piece 3 of MIP-1077; PR on that task). The branches are stacked. Migrations
   **0223** (connections), **0224**, **0225**, **0226** (security-event choices)
   run on deploy with the rest, as does the library's own set of tables (empty).
   Nothing is switched on. Cancel the push-to-main `agent-evals` run for any of
   these that touches `apis/settings.py` (it is billed).
2. **Merge genos-frontend #707** (the consent page and Connected apps) and let it
   deploy. **Confirm `<app>/oauth/consent` exists on the deployed frontend before the
   flag flips** (open it signed out: it should send you to sign-in, not a 404).
   Connected apps shows a load-failed message until the API side is on; harmless.
3. **Set `API_PUBLIC_BASE_URL`** (and check `FRONTEND_BASE_URL`) and redeploy. Still
   dark. Leave `MCP_OAUTH_CIMD_ENABLED` off for the first run; claude.ai and ChatGPT
   both document dynamic registration as supported.
   **Verify the consent page cannot be framed:** `curl -sI <app>/oauth/consent` should
   carry a `Content-Security-Policy` with `frame-ancestors` (the frontend's
   `serve.json`); the consent page is a click-jacking target if it can be embedded.
4. **Run the checks in §3 with the flag still off** (they must all 404), then set
   `MCP_OAUTH_ENABLED=true` and redeploy, then run §3 again.
5. Add the connector from a real client ([`MCP_OAUTH_CLIENTS.md`](MCP_OAUTH_CLIENTS.md))
   and tell Ken what it sent.

Anyone on Free can complete the consent page and is told their plan does not
include MCP (Core and above), the same as for an API key.

## 3. Checking it (curl)

`API=https://api.genosai.dev` throughout.

**Flag off: everything is dark.**

```
curl -s -o /dev/null -w '%{http_code}\n' $API/.well-known/oauth-authorization-server   # 404
curl -s -o /dev/null -w '%{http_code}\n' "$API/oauth/authorize/"                        # 404
curl -si -X POST $API/api/public/v1/mcp -H 'content-type: application/json' -d '{}' | grep -i www-authenticate
#   Bearer realm="api"    (the header MCP has always sent)
```

**Flag on: the two metadata documents.**

```
curl -s $API/.well-known/oauth-authorization-server | jq .
curl -s $API/.well-known/oauth-protected-resource/api/public/v1/mcp | jq .
```

Expect from the first: `issuer` equal to `$API`; `authorization_endpoint`
`$API/oauth/authorize/`, `token_endpoint` `$API/oauth/token/`, `revocation_endpoint`
`$API/oauth/revoke_token/`, `registration_endpoint` `$API/oauth/register/`;
`code_challenge_methods_supported` `["S256"]`; `token_endpoint_auth_methods_supported`
`["none"]`; `grant_types_supported` `["authorization_code","refresh_token"]`;
`authorization_response_iss_parameter_supported` `true`;
`client_id_metadata_document_supported` **`false`** while `MCP_OAUTH_CIMD_ENABLED` is
off (`true` once it is on); **no** `introspection_endpoint`, `jwks_uri` or `userinfo_endpoint`.
From the second: `resource` `$API/api/public/v1/mcp`, `authorization_servers` `["$API"]`.
**If any URL names another host, `API_PUBLIC_BASE_URL` is wrong.**

**The 401 now points at the metadata.**

```
curl -si -X POST $API/api/public/v1/mcp -H 'content-type: application/json' -d '{}' | grep -i www-authenticate
#   Bearer resource_metadata="https://api.genosai.dev/.well-known/oauth-protected-resource/api/public/v1/mcp"
```

**Register a throwaway client** (public, loopback redirect so you can read the code
from the browser's address bar):

```
curl -s -X POST $API/oauth/register/ -H 'content-type: application/json' -d '{
  "client_name": "manual check",
  "redirect_uris": ["http://localhost:8765/cb"],
  "grant_types": ["authorization_code","refresh_token"],
  "response_types": ["code"],
  "token_endpoint_auth_method": "none"}' | jq .
```

Expect `201` with a `client_id` and **no** `registration_access_token` or
`registration_client_uri`. A nested-bracket body is a `400`. A non-https redirect to anything but a loopback host, a
secret-using auth method, or a grant other than the two above is a `400` with an
RFC 7591 error.

**A manual PKCE exchange.**

```
CLIENT_ID=<from above>
VERIFIER=$(openssl rand -base64 48 | tr -d '=+/\n' | cut -c1-64)
CHALLENGE=$(printf %s "$VERIFIER" | openssl dgst -sha256 -binary | openssl base64 -A | tr '+/' '-_' | tr -d '=')
echo "$API/oauth/authorize/?response_type=code&client_id=$CLIENT_ID&redirect_uri=http%3A%2F%2Flocalhost%3A8765%2Fcb&state=abc&scope=mcp%3Aread%20mcp%3Awrite&code_challenge=$CHALLENGE&code_challenge_method=S256&resource=$API/api/public/v1/mcp"
```

Open the printed URL in a browser. You land on the Genos consent page (sign in if
asked), choose a team, and approve. The browser then goes to
`http://localhost:8765/cb?code=…&state=abc&iss=https://api.genosai.dev` (the page will not load; copy the
`code`). Within 60 seconds:

```
curl -s -X POST $API/oauth/token/ \
  -d grant_type=authorization_code -d client_id=$CLIENT_ID -d code=<code> \
  -d redirect_uri=http://localhost:8765/cb -d code_verifier=$VERIFIER | jq .
curl -s -X POST $API/api/public/v1/mcp \
  -H "Authorization: Bearer <access_token>" -H 'content-type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | jq '.result.tools | length'
```

Expect `access_token`, `refresh_token`, `expires_in: 3600`, `token_type: Bearer`; then a
tool list sized by the scope you granted. Refresh:
`-d grant_type=refresh_token -d client_id=$CLIENT_ID -d refresh_token=<refresh_token>`
returns a **new** access and refresh token; repeating the old refresh token is
`invalid_grant` and kills the new one too. Then open Settings → Developer →
Connected apps: "manual check" is listed; disconnect it and repeat the `tools/list`
call: `401`.

## 4. Kill switch

Set `MCP_OAUTH_ENABLED` to anything but an on value (or unset `API_PUBLIC_BASE_URL`)
and redeploy. **Every issued access token is refused on its next call** (the
authenticator goes silent; the 401 returns to `Bearer realm="api"`), every OAuth
route is a 404 again, and the two consent endpoints are 404 after sign-in (a stranger
sees 401). Settings → Connected apps keeps working so people can still disconnect.
API keys are unaffected.

**This is a pause, not a purge.** Nothing is deleted: connections, tokens and clients
stay, and **turning OAuth back on makes still-valid tokens work again**. To end an app
for good, disconnect it (§5); do not rely on the switch.

For a total stop of the MCP endpoint, whatever the caller used, turn the `MCP_DISABLED` switch on
(503). For all public access including keys, turn the `PUBLIC_API_DISABLED` switch on.

## 5. Cutting off one person's app

- **The person:** Settings → Developer → Connected apps → disconnect. Takes effect
  on the app's next call and also deletes its tokens, refresh token and pending
  codes. This works even while OAuth is switched off. If they approve the same app
  again later, the old tokens are deleted first, so nothing comes back.
- **An operator** (there is no `operator_cutoff` subcommand for connections yet;
  this writes the `mcp.disconnected` event but not an operator-sourced one, so note
  the time and the reason):

  ```
  railway ssh --service backend-django "python manage.py shell -c \"
  from origin.models.common.mcp_connection_models import McpConnection
  from origin.services.mcp_connections import revoke_connection
  for c in McpConnection.objects.filter(user_id='<user id>', revoked_at__isnull=True): print(c.id, c.application); revoke_connection(c)
  \""
  ```

  Find the connection id first from the security log (`target_id` of `mcp.connected`
  / `mcp.used`), or list a person's: `McpConnection.objects.filter(user_id='<id>')`.
  `revoke_connection` is the same function the Settings button uses.
- **All of one person's connections:** deactivate the person
  ([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5.2): the authenticator refuses
  every token of an inactive or deleted person (`account_inactive`). That does not
  stamp the connections as revoked.
- **One client everywhere** (a client turned out to be malicious): delete its
  `Application` row (`oauth2_provider.models.Application`); its connections, tokens
  and codes go with it. For a client you only want to stop *registering*, lower
  `THROTTLE_MCP_OAUTH_REGISTER` or set the flag off.

## 6. What the security log shows

Rows in `SecurityEvent` (`source` is `mcp` for calls; see
[`ALERTS.md`](ALERTS.md) and `INCIDENT_RESPONSE.md` for reading the table):

| Action | When | Notes |
| --- | --- | --- |
| `mcp.connected` | the member approves (first time or again) | metadata: `scope`, `allow_destructive`, `teams`, `reconsent` |
| `mcp.updated` | the member changes permissions or teams in Settings; **or** Genos drops a team the person left (`metadata.reason: left_team`, checked about once an hour on use) | metadata as above. Rejoining that team does not give the app it back: it needs a fresh consent. |
| `mcp.disconnected` | disconnect, in Settings or by the operator snippet | |
| `mcp.used` | a call by a connected app | **once per connection, address and hour**, not per call |
| `mcp.rejected` | a token Genos **recognises** is refused | once per connection (or address), reason and hour |
| `mcp.destructive` | a **destructive tool call** (a delete, or a change of who has access), by a connected app **or an API key** | one row per call. `done` and `failed` are never merged; a `refused` one is written once per connection or key, tool, outcome and hour. Fields below |

`mcp.rejected` carries `metadata.reason`. These are the only values the code writes:

| `reason` | Meaning | What to do |
| --- | --- | --- |
| `expired` | access token past its hour | Normal: the client should refresh. Many from one connection means it is not refreshing. |
| `scope` | token lacks `mcp:read` | A token issued with a narrower scope; not a real client's. Look at the client. |
| `audience` | token's resource is not exactly `<API>/api/public/v1/mcp` | A token meant for another service, or one minted unbound. **Investigate**: should not happen with our own consent flow. |
| `connection_revoked` | the app's connection was disconnected (or never existed for this person and app) | Expected right after a disconnect. Repeating over days is an app still trying. |
| `account_inactive` | person deactivated or deleted | Expected after an offboarding or cut-off. |

`mcp.destructive` exists so that, after a delete has removed its target row, the log
still says which connected app or API key did it (MIP-1140). It is written for the tools
that need the delete opt-in (`delete_calendar_event`, `delete_comment`, `delete_milestone`,
`delete_sprint`, `delete_todo_item`, `delete_note`, `delete_note_folder`,
`delete_worklog_entry`, `manage_project_members`, `approve_join_request`,
`manage_note_sharing`) and for `update_task` when its status is `Deleted`. A read, and a
write that deletes nothing, write no such row. Columns: actor is the member, team is the
team the call was made in, source is `mcp`, target is the credential (`mcp_connection` and
the connection id for a connected app, `api_key` and the key id for a key; the same id is
in the `api_key_id` column). The metadata holds exactly:

| Field | Value |
| --- | --- |
| `tool` | the tool's name |
| `outcome` | `done` (the tool ran and answered without an error), `failed` (it ran or was tried and answered with an error: not found, not allowed on that object, a bad argument), or `refused` (held back before it ran: no delete opt-in, or a read-only scope) |
| `credential` | `api_key` or `oauth` |
| `arguments` | identifiers only: an argument is kept when its name ends in `_id` or `_ids`, or is `action`, `status`, `note_type` or `role` (and then only a value the tool's schema lists); the tool must declare it; a value is a string (cut to 80 characters), a whole number, a true or false, or a list of at most ten of those. Everything else is dropped |

Never stored: titles, comment text, note bodies, descriptions, addresses, any argument
that is not an identifier (so the `include_contents` switch of `delete_note_folder` is
not kept), and what the tool answered. A refused call that repeats within the hour is one
row, so a planted instruction that loops cannot fill the table; two real deletes are two
rows. A failure to write the row is logged and swallowed, and never changes the answer to
the caller. The rows are in the member's own log and in the team owner's log
(`GET /api/v2/team/security-events/?team_id=...&action=mcp.destructive`), and they are
pruned with every other security event.

**Not logged:** a token Genos does not recognise (junk, a session JWT, a token that
was deleted when the member disconnected). Those get a plain `401`. Ask the
member's `mcp.used` and `mcp.disconnected` rows instead. The `api_key_id` column on
`mcp.used` rows holds the **connection id** (the column predates OAuth).

## 7. Monitoring and abuse

- **Registration flood:** `20/hour` per address. Open registration means anyone
  can create client rows; they are inert (no access without a member's approval) and
  tiny. Watch `oauth2_provider_application` growth; lower
  `THROTTLE_MCP_OAUTH_REGISTER` if it climbs.
- **Token endpoint brute force:** public clients have nothing to guess without the
  PKCE verifier, and codes live 60 s; the per-address `120/min` bounds the noise.
- **A client with a deceptive name:** the consent page shows the host the browser
  returns to and warns that names are self-chosen; names are flattened, capped at 100
  characters and stripped of invisible formatting characters. For a metadata-document
  client it shows the **whole address** (`client.url`), because a shared host such as
  `*.vercel.app` proves little. There is no allow-list: when CIMD is on, any https
  document is a client. To restrict, the library's `CIMD_ALLOWED_HOSTS` would have to be
  added to `provider_settings()` (a code change; Ken's decision).
- **A client that fails the registration policy** (not public, not authorization-code
  only, a redirect that is not https or loopback http) is shown an error at authorize
  and consent and nothing is redirected to it, however it registered.
- **Registration is bounded per address (`20/hour`) and per day.** At most 500 new
  clients a day are accepted across all addresses, and the daily `oauth-client-prune`
  cron (03:45 UTC, `python manage.py prune_oauth_clients`) deletes client rows nobody
  used for 7 days (no connection, token or pending code). **Check that the cron really
  runs:** a `oauth-client-prune` row with a recent `last_succeeded_at` in
  `CronHeartbeat`. A new Railway cron service made by `railway config apply` starts with
  **no variables** (`preserve()` in `.railway/railway.ts` keeps a value, it cannot
  create one), so it builds and shows a successful deploy but never boots: no heartbeat,
  an empty log. Give it the 8 variables a Django cron needs, as references so no secret
  is copied (`ALLOWED_HOSTS`, `BLIND_INDEX_KEYS`, `DATABASE_URL`, `DJANGO_DEBUG`,
  `DJANGO_SECRET_KEY`, `FIELD_ENCRYPTION_KEYS`, `JWT_SECRET_KEY`, `LOG_FORMAT`):
  `railway variables --service oauth-client-prune --set 'NAME=${{backend-django.NAME}}'`
  for each name. This was found on 2026-11-07, after the service had been applied
  without them; the heartbeat alert only fires after 26 hours of silence.
- **Metadata-document fetches:** with CIMD on, a fifth concurrent fetch is refused at
  once (a log line `too many client metadata fetches in flight`); a burst of those with
  no real clients means someone is probing. It stops metadata-document clients from
  signing in while it lasts and nothing else.
- **Rate-limit spikes** show as `429` with `error: temporarily_unavailable` and a
  `Retry-After` header on the OAuth routes; DRF `429`s on the consent endpoints.
- The cache (Redis) being down makes the per-address limits **refuse**; that shows
  as every OAuth request failing `429`, which is the cache, not abuse.

## 8. Rollback

- **Soft (preferred):** flip the flag off (§4). Reversible, deletes nothing; issued tokens
  work again when it is turned back on, so disconnect an app you want ended for good.
- **Code:** revert the PRs in reverse order. The migrations only add tables and
  widen choices; leave them in place (the code that wrote to them is gone, the tables
  are empty or inert). Do not drop `oauth2_provider_*` tables by hand while any
  environment still runs the new code.
- **Frontend:** reverting #707 leaves `/oauth/consent` a 404, which is only a
  problem if the flag is still on, so turn it off first.
