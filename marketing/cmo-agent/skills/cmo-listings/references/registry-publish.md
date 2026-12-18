# Official MCP Registry: what Ken ran (published 2026-12-18; kept as the record, do not propose again)

Sources, read 2026-12-18: [remote servers](https://github.com/modelcontextprotocol/registry/blob/main/docs/modelcontextprotocol-io/remote-servers.mdx), [authentication](https://github.com/modelcontextprotocol/registry/blob/main/docs/modelcontextprotocol-io/authentication.mdx), [quickstart](https://github.com/modelcontextprotocol/registry/blob/main/docs/modelcontextprotocol-io/quickstart.mdx). Registry in preview; `mcp-publisher` v1.8.36 was the latest release that day. Publishing is by the `mcp-publisher` CLI, never a pull request.

## What is published

`references/server.json` in this folder. Checked against the registry's own schema (`https://static.modelcontextprotocol.io/schemas/2025-12-11/server.schema.json`) on 2026-12-18: valid.

| Field | Value | Why |
|---|---|---|
| `name` | `dev.genosai/genos` | domain login for `genosai.dev` must start with the reversed domain `dev.genosai/` |
| `description` | 88 characters (schema limit 100) | same line as the Text block in `listings.md` |
| `version` | `1.0.0` | each publish needs a new version string; bump it when the tool list or URL changes |
| `remotes[0]` | `streamable-http`, `https://api.genosai.dev/api/public/v1/mcp/core` | the `core` endpoint is the one the Claude plugin connects to (genos-api `origin/urls/public/urls.py`, `surfaces.py`; `operations/MCP_SERVER.md` 2.2a). The registry says a remote "MUST be publicly accessible"; it does not check that you own the URL |
| auth | none in the file | the server answers 401 with `WWW-Authenticate: Bearer resource_metadata=...` (checked 2026-12-18), so clients find OAuth by themselves. API keys (`Authorization: ApiKey gnos_...`) are an option, left out so no client shows a key field |

Not in the file on purpose: `packages` (no installable package), `icons`, `repository`. Add an icon only with a file Ken gives.

## Steps (about 1 hour, one DNS record)

1. **Install the CLI.** `brew install mcp-publisher` (or the release binary from the quickstart).
2. **Make a key pair outside every repo** (OpenSSL 3 needed; the macOS default is LibreSSL: use `brew install openssl@3` and its full path):
   ```bash
   cd ~/genos-mcp-registry            # a folder that is not a git repo
   openssl genpkey -algorithm Ed25519 -out key.pem
   PUBLIC_KEY="$(openssl pkey -in key.pem -pubout -outform DER | tail -c 32 | base64)"
   echo "genosai.dev. IN TXT \"v=MCPv1; k=ed25519; p=${PUBLIC_KEY}\""
   ```
   Keep `key.pem` private (password manager or `chmod 600`); it signs every later version.
3. **Add the TXT record on the apex `genosai.dev`** (Ken, in the DNS provider's panel; the apex, not `_mcp-auth.` or any selector). Name `@`, type TXT, content `v=MCPv1; k=ed25519; p=<PUBLIC_KEY>`. Other TXT records on the apex (SPF, site verification) stay. A stale record from an older key must be removed. Wait a few minutes.
4. **Log in with the DNS proof:**
   ```bash
   MCP_PRIVATE_KEY="$(openssl pkey -in key.pem -noout -text | sed -n '/priv:/,/pub:/p' | sed '1d;$d' | tr -d ' :\n')" \
     mcp-publisher login dns --domain genosai.dev
   ```
5. **Publish** from the folder that holds a copy of `server.json`: `mcp-publisher publish`.
6. **Check.** `curl -s 'https://registry.modelcontextprotocol.io/v0/servers?search=genos'` shows `dev.genosai/genos` with `"status":"active"`. The weekly `scripts/listings.sh check` row `mcp-registry` turns `FOUND`.
7. **Then (no extra submission):** Glama copies the registry hourly. Open `https://glama.ai/mcp/connectors/dev.genosai/genos` (row `glama` turns "page exists"), sign in, claim it, and give the reviewer a Core test account (see `listings.md`, row 2).

## What can go wrong (not verified here)

- The registry may reject or later flag a remote that answers 401 to an unauthenticated probe. The docs do not say it probes. If it does, the fix is in the server's discovery answers, not in this file: file a task.
- `mcp-publisher login dns` needs the TXT record to be visible to the registry's resolver: wait and retry before changing anything.
- If DNS is not wanted, the same proof can be a file at `https://genosai.dev/.well-known/mcp-registry-auth` (HTTP login): it needs a genos-frontend change, so DNS is the recommendation.
- Unlisting later: publish a new version with `mcp-publisher` (the quickstart covers status changes); keep `key.pem`.
