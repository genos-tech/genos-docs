# Genos on the official MCP Registry and Glama

Prepared 2026-12-18 (MIP-3346). **Nothing here has been published.** The steps are for the maintainer; every command below was run locally against a throwaway key, except `login`, `publish` and the DNS record.

Sources (read 2026-12-18): [remote servers](https://github.com/modelcontextprotocol/registry/blob/main/docs/modelcontextprotocol-io/remote-servers.mdx), [authentication](https://github.com/modelcontextprotocol/registry/blob/main/docs/modelcontextprotocol-io/authentication.mdx), [quickstart](https://github.com/modelcontextprotocol/registry/blob/main/docs/modelcontextprotocol-io/quickstart.mdx), [Glama FAQ](https://glama.ai/mcp/faq). The registry is in preview; `mcp-publisher` v1.8.36 (2026-12-17) was the latest release.

## The file

`server.json` in this folder. `mcp-publisher validate server.json` answers "server.json is valid" (schema `2025-12-11`).

| Field | Value | Why |
|---|---|---|
| `name` | `dev.genosai/genos` | domain login for `genosai.dev` requires the reversed domain as namespace |
| `title`, `description` | Genos; 88 characters (limit 100) | factual, no comparison; the schema has no field for the free trial, so it is not in the file |
| `version` | `1.0.0` | each publish needs a new version string |
| `remotes[0]` | `streamable-http`, `https://api.genosai.dev/api/public/v1/mcp/core` | the curated `core` endpoint that the Claude plugin uses. The full endpoint is `/api/public/v1/mcp`; it is left out so the listing shows one small tool set |
| auth | none in the file | an anonymous call answers 401 with `WWW-Authenticate: Bearer resource_metadata=...`; the metadata names the authorization server, which offers dynamic client registration and PKCE (S256). Clients find the sign-in themselves |

The registry does not check that the remote URL is on your domain, and it does not say it probes the URL. Not in the file on purpose: `packages`, `icons`, `repository`.

## Steps for Ken (about 1 hour, one DNS record)

1. **Install the publisher.** `brew install mcp-publisher`, or the release binary from the quickstart.
2. **Make a key pair outside every repo** (OpenSSL 3 needed; the macOS default is LibreSSL, so `brew install openssl@3` and use its full path):
   ```bash
   mkdir -p ~/genos-mcp-registry && cd ~/genos-mcp-registry
   openssl genpkey -algorithm Ed25519 -out key.pem && chmod 600 key.pem
   PUBLIC_KEY="$(openssl pkey -in key.pem -pubout -outform DER | tail -c 32 | base64)"
   echo "genosai.dev. IN TXT \"v=MCPv1; k=ed25519; p=${PUBLIC_KEY}\""
   ```
   Keep `key.pem` (password manager): it signs every later version. Copy `server.json` into this folder too.
3. **Add the TXT record on the apex `genosai.dev`** in the DNS panel: type `TXT`, name `@`, content `v=MCPv1; k=ed25519; p=<PUBLIC_KEY>` (the value between the quotes). Not under `_mcp-auth.` or any selector. Keep the existing TXT records (SPF, site verification). Wait a few minutes.
4. **Log in with the DNS proof:**
   ```bash
   MCP_PRIVATE_KEY="$(openssl pkey -in key.pem -noout -text | sed -n '/priv:/,/pub:/p' | sed '1d;$d' | tr -d ' :\n')" \
     mcp-publisher login dns --domain genosai.dev
   ```
5. **Publish:** `mcp-publisher publish` (reads `./server.json`).
6. **Check:** `curl -s 'https://registry.modelcontextprotocol.io/v0.1/servers?search=dev.genosai/genos' | jq '.servers[].server.name'` shows `dev.genosai/genos`.
7. **Later changes:** new `version`, `mcp-publisher publish` again. Retire it with `mcp-publisher status`.

Alternative without DNS: the GitHub login gives only `io.github.<org>/...`, a name that does not show the domain, so DNS is the recommendation.

## Glama (no separate submission)

Glama copies Streamable HTTP servers from the official registry every hour, without review. So after step 5, `https://glama.ai/mcp/connectors/dev.genosai/genos` should exist within about an hour (404 on 2026-12-18). Then:

1. **Claim it** (free): open the page, choose Claim ownership, sign in to Glama. Because the registry name is a domain namespace, verifying the domain `genosai.dev` covers it: add the TXT record Glama shows at `_glama-claim.genosai.dev`, or publish the JSON Glama shows at `https://genosai.dev/.well-known/glama.json` (needs a site change; TXT is simpler). Choose Check.
2. **Give a test account.** The endpoint needs OAuth, so Glama health-checks it through a test profile, and an unhealthy connector ranks lower. Admin, Test Profile, Authentication Type OAuth 2.0, Authenticate with OAuth, sign in as a dedicated test account. It needs the **Core** plan, which the free first 30 days of Core provide (once per account, no card), so a fresh account works for 30 days; renew it when the trial ends. Glama's checks only list tools; they never call one. Keep the account empty of real data and enter its password only in that form. This also sets the `auth: oauth2` badge.
3. **Check:** Test Connection shows green; the page lists the tools.

Glama text to use if a field asks (the same words as `description`): "Tasks, notes and decisions that you and your AI agents share, read and written over MCP."

## Risks (not verified)

- The registry may later reject or flag a remote that answers 401 to an anonymous probe; the docs do not say it probes. Glama states that a 401 does not keep a server off its list.
- `login dns` fails with a signature error if the record is not on the apex or is not visible yet; wait and retry before changing anything.
- Do the registry first: the awesome-remote-mcp-servers entry in the channel plan needs the Glama page.
