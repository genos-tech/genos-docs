# Edge: TLS, HSTS and Cloudflare per public host

What every public Genos host sends to a browser at the edge, and the
decisions still open there. Written for MIP-621 (internal traffic over TLS or
the private network). The code half of that task is in the repos; this is the
half that lives in the Cloudflare and Railway dashboards, so a PR can't change
it and can't prove it.

Production runs only on Railway ([`ENVIRONMENTS.md`](ENVIRONMENTS.md)). DNS
is at Cloudflare.

**Decision D3 (Ken, 2026-11-24, MIP-2235): the Cloudflare free plan goes in
front of `genosai.dev` and `api.genosai.dev`; sockets and collab stay
unproxied until WebSockets are tested.** The exact dashboard steps, rule
list, checks and rollback are in
[`CLOUDFLARE_EDGE_RUNBOOK.md`](CLOUDFLARE_EDGE_RUNBOOK.md); the api reads the
real client address through `RealClientIPMiddleware`. The table below says
"Off" until Ken flips a host; update it then. TLS mode must be **Full
(strict)** (§4).

## The hosts

From the records in [`ENVIRONMENTS.md`](ENVIRONMENTS.md) Runbook B (last
checked 2026-08-13; re-check before relying on them):

| Host | Serves | Record | Cloudflare proxy |
| --- | --- | --- | --- |
| `genosai.dev` | frontend (`serve -s dist`) | A `69.46.46.71` | **Off** on 2026-11-01: no `cf-ray`; `server: railway-hikari` |
| `api.genosai.dev` | backend-django | CNAME `p2bwi2xb.up.railway.app` | **Off** on 2026-11-01: no `cf-ray` |
| `app.genosai.dev` | backend-flask (sockets), **not** the web client | CNAME `u5iq0vkh.up.railway.app` | **Off** (grey) on 2026-08-13: no `cf-ray` |
| collab | backend-collab | none: still on its generated `*.up.railway.app` domain | n/a (Railway's own) |
| `www.genosai.dev` | nothing the app knows about. Not in sockets' CORS list | Unknown | Unknown |

The `gcp.*` records are a GCP environment that isn't used.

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

## Open: needs a decision in the dashboards

### 1. Minimum TLS version: confirm 1.2+, prefer 1.3

Railway terminates TLS for every host whose proxy is off. A host with the
proxy on is terminated by Cloudflare, so its **SSL/TLS → Edge Certificates →
Minimum TLS Version** setting applies there. Set it to 1.2, and leave **TLS
1.3** on.

Check each host from a laptop (read-only). Parse the handshake summary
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

Check the current state with `curl -sI https://<host>/ | grep -i cf-ray`. A
`cf-ray` header means the proxy is on.

| Host | Recommendation | Why |
| --- | --- | --- |
| `genosai.dev` | **Proxy on** | Static files. Cloudflare's cache, DDoS absorption and WAF all fit, and nothing here holds a long connection. |
| `api.genosai.dev` | **Proxy on**, with the exceptions below | The surface worth a WAF. Watch three things: (a) Cloudflare's 100 MB request-body limit on Free/Pro, which is **below** the api's 200 MiB absolute upload ceiling (`origin/views/utils/upload_limits.py`), so a tier allowed more than 100 MB would get Cloudflare's 413 instead of the api's own answer; (b) the Stripe, Resend and GitHub webhook paths, which must not get a challenge page (skip the managed challenge for `/api/v2/billing/stripe/webhook/` and the other webhook URLs); (c) `/api/public/v1/mcp`, which agents call with no browser, so no bot challenge there either. |
| `app.genosai.dev` (sockets) | **Proxy on is fine; off is today's state** | Cloudflare proxies WebSockets on every plan. The limits that matter: an idle connection is closed after 100 s, and Socket.IO's 25 s ping keeps it alive. Every Cloudflare deploy restart drops sockets, which the client reconnects from. If it is turned on, re-run the CORS probes in [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.5, and expect `cf-ray` in the answers. |
| collab | Leave on the Railway domain, or give it `collab.genosai.dev` with proxy on | Same WebSocket terms as sockets. A custom domain means a frontend rebuild (`VITE_COLLAB_URL`). |

### 3. WAF rules, if a host is proxied

Start with Cloudflare's managed ruleset in **log** mode for a week before
blocking, on `api.genosai.dev` first. The api already rate-limits logins and
exports itself ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md), the `THROTTLE_*`
table), so an edge rate limit is a second layer, not the only one. Exclude the
webhook paths and the MCP endpoint from bot challenges, as above.

### 4. Origin certificate check

With the proxy on, set **SSL/TLS → Overview** to **Full (strict)**, so
Cloudflare checks Railway's certificate on the way to the origin. Flexible
would send the second hop in plaintext, which is the problem MIP-621 exists
to remove.

## Internal hops

Not an edge question, but the other half of MIP-621. See
[`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §3.1 for what each service refuses at
boot, and §4.3 for the optional private-network URLs between collab and the
api.
