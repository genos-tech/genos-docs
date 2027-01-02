# Edge: TLS, HSTS and Cloudflare per public host

What every public Genos host sends to a browser at the edge, and the
settings behind it. Written for MIP-621 (internal traffic over TLS or
the private network). The code half of that task is in the repos; this is the
half that lives in the Cloudflare and Railway dashboards, so a PR can't change
it and can't prove it.

Production runs only on Railway ([`ENVIRONMENTS.md`](ENVIRONMENTS.md)). DNS
is at Cloudflare.

**Decision D3 (Ken, 2026-11-24, MIP-2235): the Cloudflare free plan goes in
front of `genosai.dev` and `api.genosai.dev`; a host that holds WebSockets is
proxied only after a test.** The chat host, `app.genosai.dev`, was tested and
proxied on 2026-12-25. The exact dashboard steps, rule
list, checks and rollback are in
[`CLOUDFLARE_EDGE_RUNBOOK.md`](CLOUDFLARE_EDGE_RUNBOOK.md); the api reads the
real client address through `RealClientIPMiddleware`. **The proxy is on for
those two hosts since 2026-12-11**, with TLS mode **Full** (§4).

## The hosts

From the records in [`ASSET_INVENTORY.md`](ASSET_INVENTORY.md) (last
checked 2026-08-13; re-check before relying on them; the proxy column is as of
2027-01-03):

| Host | Serves | Record | Cloudflare proxy |
| --- | --- | --- | --- |
| `genosai.dev` | frontend (`serve -s dist`) | A `69.46.46.71` | On |
| `api.genosai.dev` | backend-django | CNAME to a Railway name | On |
| `app.genosai.dev` | backend-flask (sockets), **not** the web client | CNAME to a Railway name | On (since 2026-12-25) |
| collab | backend-collab | none: still on its generated `*.up.railway.app` domain | n/a (Railway's own) |
| `www.genosai.dev` | a 301 redirect to `genosai.dev` at Cloudflare; no app service. Not in sockets' CORS list | Proxied CNAME | On (since 2026-12-13) |

## Decided in code (MIP-621)

**HSTS is `max-age=31536000; includeSubDomains`** on the api (Django's
`SecurityMiddleware`) and the frontend (`serve.json`). Sockets and collab send
none, and don't need to: the header on the apex covers every subdomain.

`includeSubDomains` on `genosai.dev` makes a browser refuse plain http to
**every** `*.genosai.dev` name for a year after one visit. Every host above
is HTTPS-only, so nothing breaks today. It does rule out ever serving a
`genosai.dev` subdomain over http, such as a mail tracker's or a vendor's
CNAME without its own certificate. Check before pointing one there.

**Not `preload`.** Being on browsers' built-in list is hard to undo (removal
takes months to ship), so it's a separate decision. If wanted later: confirm
every subdomain is HTTPS-only, add `preload` in both places, then submit at
hstspreload.org.

## Settings in the dashboards

### 1. Minimum TLS version: confirm 1.2+, prefer 1.3

Railway terminates TLS for every host whose proxy is off. A host with the
proxy on is terminated by Cloudflare, so its **SSL/TLS → Edge Certificates →
Minimum TLS Version** setting applies there. It is 1.2, with **TLS 1.3** on and
**Always Use HTTPS** on (2026-12-11). Cloudflare's own HSTS setting is off.

Checked 2026-12-11 on `genosai.dev`, `api.genosai.dev` and
`app.genosai.dev`: 1.1 refused, 1.2 and 1.3 accepted. To re-check each host from a laptop (read-only). Parse the handshake summary
line, `New, <protocol>, Cipher is <cipher>`, and check that `openssl` runs at
all. Two earlier versions of this loop were wrong: grepping for a `Protocol :`
line reports a **refused** handshake as accepted on OpenSSL 3, and an
`openssl` that can't start (an Intel build on an Apple Silicon Mac fails with
"Bad CPU type") reports every version as refused. macOS's own LibreSSL can't
test TLS 1.3. Use OpenSSL 3 (`brew install openssl@3`, then
`/opt/homebrew/opt/openssl@3/bin/openssl`).

```bash
O=/opt/homebrew/opt/openssl@3/bin/openssl
$O version >/dev/null || { echo "openssl does not run"; exit 1; }
for h in genosai.dev api.genosai.dev app.genosai.dev; do
  for v in tls1_1 tls1_2 tls1_3; do
    printf '%-18s %-7s ' "$h" "$v"
    out=$($O s_client -connect "$h:443" -servername "$h" "-$v" </dev/null 2>&1)
    echo "$out" | grep -qE '^New, TLSv[0-9.]+, Cipher is [A-Za-z0-9_-]' && echo accepted || echo refused
  done
done
```

Wanted: `tls1_1` refused, `tls1_2` and `tls1_3` accepted, on every host. A
host that accepts 1.1 is behind a proxy with a lower minimum; fix it there.

### 2. Cloudflare proxy (orange cloud) per host

On since 2026-12-11: `api.genosai.dev` (about 20:41 JST) and `genosai.dev`
(about 20:55 JST). On since 2026-12-25: `app.genosai.dev`. Check the current
state with `curl -sI https://<host>/ | grep -i cf-ray`. A `cf-ray` header means
the proxy is on.

| Host | State | Why |
| --- | --- | --- |
| `genosai.dev` | **Proxied** | Static files. Cloudflare's cache, DDoS absorption and WAF all fit, and nothing here holds a long connection. |
| `api.genosai.dev` | **Proxied**, with the exceptions below | The surface worth a WAF. Watch three things: (a) Cloudflare's 100 MB request-body limit on Free/Pro, which the api's absolute upload ceiling stays **below** (95 MiB, `origin/views/utils/upload_limits.py`), so a too-large file gets the api's own answer; raise a plan's file size only together with this limit; (b) the Stripe, Resend and GitHub webhook paths and (c) `/api/public/v1/mcp` are called with no browser, so they must never get a challenge page. |
| `app.genosai.dev` (sockets) | **Proxied** (since 2026-12-25, after a test) | Cloudflare proxies WebSockets on every plan. The limits that matter: an idle connection is closed after 100 s, and Socket.IO's 25 s ping keeps it alive. Every Cloudflare deploy restart drops sockets, which the client reconnects from. The steps and checks are in [`CLOUDFLARE_EDGE_RUNBOOK.md`](CLOUDFLARE_EDGE_RUNBOOK.md) §3. |
| collab | Leave on the Railway domain, or give it `collab.genosai.dev` with proxy on | Same WebSocket terms as sockets. A custom domain means a frontend rebuild (`VITE_COLLAB_URL`). |

### 3. WAF rules

The rules that are live, and the managed ruleset note, are in
[`CLOUDFLARE_EDGE_RUNBOOK.md`](CLOUDFLARE_EDGE_RUNBOOK.md) §5. The api also
rate-limits logins and exports itself ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md),
the `THROTTLE_*` table), so the edge rate limit is a second layer, not the only
one. Webhook paths and the MCP endpoint stay out of bot challenges, as above.

### 4. TLS mode to the origin

**SSL/TLS → Overview** is **Full**: Cloudflare connects to Railway over TLS.
It is not Full (strict), because Railway's
[custom domain docs](https://docs.railway.com/networking/domains/working-with-domains)
say strict "will not work as intended" behind the proxy. Flexible would send
the second hop in plaintext, which is the problem MIP-621 exists to remove.

### 5. CAA records

Added on `genosai.dev` on 2027-01-02: they limit which certificate authorities
may issue for the domain. The list and the check are in
[`CLOUDFLARE_EDGE_RUNBOOK.md`](CLOUDFLARE_EDGE_RUNBOOK.md) §11.

## Internal hops

Not an edge question, but the other half of MIP-621. See
[`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §3.1 for what each service refuses at
boot, and §4.3 for the optional private-network URLs between collab and the
api.
