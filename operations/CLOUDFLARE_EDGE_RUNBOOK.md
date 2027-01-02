# Cloudflare in front of the app and API: runbook (MIP-2235, decision D3)

Ken decided on 2026-11-24 (D3 on MIP-2200): put the **Cloudflare free plan** in front of
`genosai.dev` and `api.genosai.dev`, and test WebSockets through the edge before anything that
holds a socket goes behind it. The chat server (`app.genosai.dev`) was tested and proxied on
2026-12-25.

## What is live

| What | State |
| --- | --- |
| Proxy | `api.genosai.dev` since 2026-12-11 about 20:41 JST, `genosai.dev` since about 20:55 JST the same day, `app.genosai.dev` (chat) since 2026-12-25 about 20:50 JST. Collab is served on Railway's own host name ([`ASSET_INVENTORY.md`](ASSET_INVENTORY.md)) |
| CAA records | Added 2027-01-02 on `genosai.dev` (§11) |
| Edge header check | Enforcing on `api.genosai.dev` since 2026-12-14 (§10) |
| SSL/TLS mode | **Full** (not Full (strict), see §3) |
| Edge certificates | Minimum TLS 1.2, TLS 1.3 on, Always Use HTTPS on, Cloudflare HSTS off |
| Rules | Custom rules `machines: skip` and `api: block obvious scanners`; rate limiting rule `api: sign-in burst` (§5) |
| Managed ruleset | Not switched on (§5) |
| Cache rule | `api: never cache`: the API host is never cached at the edge (§5, added 2026-12-11) |
| Bot Fight Mode | Off |
| Real client address | Passed: Ken's sign-in was recorded with his usual address, and no request was recorded with a Cloudflare address |
| After the flip | `/.env` and `/.git/config` get 403 at the edge. Health, OAuth metadata, MCP (401 without a key), the Stripe webhook (400 unsigned) and the GitHub App webhook (401 unsigned) reach the app |

This page is the exact procedure, the rule list, the checks and the rollback. The per-host
background (TLS minimum, WebSocket limits, HSTS) stays in [`EDGE_TLS_POLICY.md`](EDGE_TLS_POLICY.md).
The dashboard is the record of what is set. Menu names and free-plan limits below were read in
Cloudflare's docs on 2026-12-11 and may change.

## 1. What shipped in the repos

| Piece | Where | What it does |
| --- | --- | --- |
| Real client address | genos-api `origin/middleware/real_client_ip.py` | Behind Cloudflare, Railway sees a Cloudflare edge address as the peer. The middleware trusts `CF-Connecting-IP` **only when the last `X-Forwarded-For` entry (written by Railway, unforgeable by a client) is inside a published Cloudflare range**, and then rewrites `X-Forwarded-For` to that one address. `NUM_PROXIES = 1`, every throttle, `SecurityEvent.ip` and the alerts keep working with no other change. A request that bypasses Cloudflare and sends `CF-Connecting-IP` itself is ignored. |
| Kill switch | env `TRUST_CLOUDFLARE_IP=0` on `backend-django` | Turns the middleware off (default on). Only needed if the range list is wrong. |
| Edge header check (MIP-3088) | genos-api `origin/middleware/edge_secret.py` | Does nothing until `GENOS_EDGE_SECRET` is set on `backend-django`. Set and enforcing since 2026-12-14: see §10. |
| Sockets, same rule | genos-sockets `utils/cloudflare.py` | The same check for the sockets per-address limits. On: `TRUST_CLOUDFLARE_IP=1` on `backend-flask` since 2026-12-25. |
| Collab, same rule | genos-collab `cloudflare.js` | The same check for the collab connect limit. Off unless `TRUST_CLOUDFLARE_IP=1` is set on the collab service. |
| Range check | genos-api and genos-sockets, each `scripts/check_cloudflare_ranges.py`; genos-collab `scripts/check-cloudflare-ranges.mjs` | Compares the code's list with `cloudflare.com/ips-v4` and `ips-v6`. Run monthly. A range missing from the code makes real visitors share one address, so a mismatch is a PR, not a note. |

Without the middleware, turning the proxy on would make **every visitor behind one Cloudflare
edge share one throttle bucket** (20 sign-ins a minute for all of them) and every security event
would record a Cloudflare address. So it must be deployed **before** step 3 below. It is a
no-op while Cloudflare is off.

## 2. Before you start (10 minutes, read-only)

1. The API PR with `RealClientIPMiddleware` is merged and deployed (check the Railway deploy of
   `backend-django` is Active).
2. Pick a quiet hour: if the real-IP check in step 4 fails, the first minutes behind the proxy
   would make sign-in throttle for everyone sharing an edge. Rolling back takes one click (§7).
3. Note today's records (Cloudflare → DNS) for `genosai.dev` and `api.genosai.dev` (type, value,
   grey cloud). A screenshot is enough; it is the rollback.
4. Be signed in to Genos in a browser on a network you know (your own address is the proof in §4).

## 3. Turn it on, in this order

Do the API host first, check, then the apex.

1. **SSL/TLS → Overview → Full**. Railway's
   [custom domain docs](https://docs.railway.com/networking/domains/working-with-domains) say that
   behind the Cloudflare proxy the mode must be Full, and that Full (strict) "will not work as
   intended". Never Flexible: the Cloudflare-to-Railway hop would be plaintext (the problem MIP-621
   removed).
2. **SSL/TLS → Edge Certificates**: Minimum TLS Version **1.2**, TLS 1.3 **on**, Always Use HTTPS
   **on**. HSTS stays at the origin (Django and `serve.json` already send
   `max-age=31536000; includeSubDomains`); leave Cloudflare's HSTS setting **off** so there is one
   source.
3. Check that the cache rule `api: never cache` (§5) is deployed **before** the API host is
   proxied. Then **DNS** → `api.genosai.dev` → click the grey cloud to **orange (Proxied)**. Keep the record
   value unchanged.
4. Do §4 for the API. If it passes, repeat step 3 for `genosai.dev`.
5. The chat host, `app.genosai.dev`, came later, with its own steps below.

### The chat host (`app.genosai.dev`), 2026-12-25

For a host that holds WebSockets, in this order:

1. Give the service the visitor-address rule first: `TRUST_CLOUDFLARE_IP=1` on `backend-flask`, and
   wait for the deploy. It changes nothing while the record is grey.
2. **Network → WebSockets** is on. No rule or cache rule matches the host by accident.
3. Save the answers of the CORS probes in [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.5, and note
   `pingInterval` and `pingTimeout` from
   `curl -s "https://app.genosai.dev/socket.io/?EIO=4&transport=polling"`.
4. **DNS** → `app` → **Proxied**. Keep the record value.
5. Check: `curl -sI https://app.genosai.dev/health` answers 200 with `cf-ray`; the CORS probes
   answer as before; the browser's socket upgrades (101); a message arrives live between two
   clients, phone app included; a connection left idle for 150 s stays open (the pings keep it
   inside Cloudflare's 100 s idle limit); the chat log shows no refused connects and the API log
   no failed push.

Way back: set the record to **DNS only**. Open clients reconnect by themselves.

## 4. Checks after the flip (all read-only)

From a laptop:

```bash
curl -sI https://api.genosai.dev/ | grep -i -E 'cf-ray|server|strict-transport'
```

`/` on the API answers 404; the headers are what matter. Wanted: a `cf-ray` header, and `strict-transport-security: max-age=31536000; includeSubDomains`.

Real client address (the one that matters; do it right after the flip):

1. In the Genos web app, sign out and sign in again from your own network.
2. Open your own security activity (Settings → Security) and read the address on the new sign-in
   row. It must be **your public address** (check it at any "what is my IP" page), **not** a
   Cloudflare address. A Cloudflare address looks like `104.x`, `172.64-71.x`, `162.158-159.x`,
   `188.114.x`, or `2606:4700:…`.
3. If it is a Cloudflare address: roll back now (§7) and tell the master. It means Railway did not
   pass `CF-Connecting-IP` through, or the range list is out of date (run
   `scripts/check_cloudflare_ranges.py`).

Functional checks (a minute each): web app loads and signs in; a file upload; a Spotlight
(AI) answer streams to the end (long responses must not be cut: Cloudflare's 100 s proxy timeout
applies to a response that sends no byte for 100 s); the MCP connection from claude.ai still
answers; the Stripe webhook test event (Stripe Dashboard → Webhooks → send test) returns 200;
a chat message arrives live in a second window.

## 5. Rules (free plan)

Free-plan limits (Cloudflare docs, read 2026-12-11): **5 custom rules**, **1 rate limiting rule**
(counted per IP, 10 s period, 10 s block; the expression offers only the Path and Verified Bot
fields), **Bot Fight Mode** (a single switch), DDoS mitigation.

**Do not turn on Bot Fight Mode while the API is proxied** (**Security → Settings**, filter by
**Bot traffic**). On the free plan it is zone-wide and
cannot be skipped for a path, so it would challenge or block the things that are meant to be
machines: the MCP endpoint (claude.ai and Claude Desktop), the Stripe, GitHub and Resend
webhooks, public-API keys and the OAuth token endpoint. Re-check this if the plan changes to Pro
(Super Bot Fight Mode can skip by rule).

**Do not put a Managed Challenge on `/api/v2/user/signin/` itself.** The web app calls it with a
script (`fetch`), and a script cannot solve a challenge page, so real users would be locked out.
A challenge on the API only helps a visitor who already holds a clearance cookie. The human check
on sign-in and signup is the Turnstile widget in the form (§9).

Custom rules, in this order (**Security → Security rules → Create rule → Custom rules**).
Expressions are Cloudflare's rule language; paste them in "Edit expression".

| # | Name | Expression | Action | Why |
| --- | --- | --- | --- | --- |
| 1 | `machines: skip` | `(http.host eq "api.genosai.dev" and (starts_with(http.request.uri.path, "/api/public/") or starts_with(http.request.uri.path, "/.well-known/") or starts_with(http.request.uri.path, "/api/v2/mcp/oauth/") or http.request.uri.path in {"/api/v2/billing/stripe/webhook/" "/api/v2/github/webhook/" "/api/v2/github/app/webhook/"}))` | **Skip**: all remaining custom rules and rate limiting rules | Callers with no browser: public API, MCP, OAuth metadata, vendor webhooks. They have their own auth (key hash, HMAC signature) and per-key throttles in Django. |
| 2 | `api: block obvious scanners` | `(http.host eq "api.genosai.dev" and (http.request.uri.path contains "/.env" or http.request.uri.path contains "/.git" or http.request.uri.path contains "wp-login" or http.request.uri.path contains "/phpmyadmin" or http.request.uri.path contains "/vendor/phpunit"))` | **Block** | Path probes no Genos route answers. Saves Django a 404 per probe and keeps logs readable. |

Three rules are left free; keep them for what Security → Analytics → Events shows in the first weeks. Do **not**
add a challenge rule for signup or password reset for the same reason as sign-in (script callers).

Rate limiting rule (**Security → Security rules → Create rule → Rate limiting rules**, **1 rule
on free**). On free the expression offers path fields only:

| Name | If | Counting | Then |
| --- | --- | --- | --- |
| `api: sign-in burst` | `http.request.uri.path eq "/api/v2/user/signin/"` | same IP, more than **15 requests per 10 seconds** | **Block for 10 seconds** |

Django already allows 20 sign-ins a minute per address and 300 an hour; this edge rule only stops a
burst before it reaches the app, and it is the only rule the free plan allows. Per-account
throttling and a spray alert are separate app work (MIP-2237).

**Managed ruleset.** Not switched on: on this account the dashboard showed managed rules as a Pro
feature (2026-12-11). If one is switched on later, watch **Security → Analytics → Events** for a
week for blocks on real `/api/v2/` traffic.

**Caching: the API host is never cached at the edge.** Ken added this Cache Rule on 2026-12-11
(**Caching → Cache Rules**) and purged the cache (**Caching → Configuration → Purge Everything**):

| Name | If | Then |
| --- | --- | --- |
| `api: never cache` | Hostname equals `api.genosai.dev` | **Bypass cache** |

Why: the API host serves per-user files (`/media/`) and per-user answers. Django decides on each
request who may have them, so every request has to reach it. Cloudflare's defaults are not enough:
they cache by file extension, and `/media/` paths end in one.

The app says the same itself: private media responses (including 401 and 404) carry
`Cache-Control: private, no-cache`
([genos-api #1662](https://github.com/genos-tech/genos-api/pull/1662)). Public files such as
avatars keep their own headers. Keep both the rule and the header. Do not add a "Cache Everything"
rule on `api.genosai.dev`.

Check: `cf-cache-status` on an `api.genosai.dev` response is `BYPASS` or `DYNAMIC`, never `HIT`.

On `genosai.dev` the default is fine (the build files are fingerprinted).

## 6. What this does NOT cover

* Requests that do not come through Cloudflare. The real-IP middleware ignores `CF-Connecting-IP`
  on them. Further edge items are tracked in Genos.
* The Turnstile check (§9, on since 2026-12-06, first switched on 2026-11-29) and per-account
  throttling (MIP-2237, shipped) are separate from the proxy.

## 7. Rollback (one minute, no deploy)

**First, if the edge header check is enforcing (§10): unset `GENOS_EDGE_ENFORCE` on `backend-django`
and wait until that deploy is live.** Only then change the proxy or the header rule: until it is
live, a request without the header is still refused. This needs a deploy, so while deploys cannot
go out, leave the proxy and the header rule as they are.

**Keep the cache rule `api: never cache` (§5) whatever else is rolled back**, whether that is the
proxy, another rule or the app. Do not disable or delete it: it has to be in place whenever
`api.genosai.dev` is proxied.

1. Cloudflare → DNS → click the orange cloud on `api.genosai.dev` (and `genosai.dev`) back to
   **grey (DNS only)**. `app.genosai.dev` can go back on its own, the same way. Traffic goes straight to Railway again within the record's TTL (Auto = 5
   minutes at most; most clients move in under one). Keep the records as they are.
2. Nothing in the app needs changing: with no Cloudflare in front, the last `X-Forwarded-For`
   entry is not a Cloudflare address and the middleware does nothing.
3. If sign-in throttle has been counting a shared address, it clears within its window (1 minute
   for the burst throttle, 1 hour for the sustained one); there is nothing to delete.
4. If a Cloudflare rule is blocking real users but you want to stay proxied: Security → Analytics → Events,
   find the rule and disable it (free has no Log action). Do not delete it, so the history stays.
   This never applies to the cache rule `api: never cache`.
5. Only if the range list in the code is wrong and you want the middleware off without a deploy:
   set `TRUST_CLOUDFLARE_IP=0` on `backend-django` (a variable change restarts the service).
   This makes every visitor look like one address, so use it only together with step 1.

## 8. Keeping it right

* Monthly (or when Cloudflare announces a change): run `python scripts/check_cloudflare_ranges.py`
  in genos-api and in genos-sockets, and `node scripts/check-cloudflare-ranges.mjs` in genos-collab
  (each repo keeps its own copy of the list). Exit 1 = open a PR in that repo updating
  `CLOUDFLARE_RANGES`.
* Railway may flag a proxied record on a custom domain. Before a Railway certificate ends, check
  in Railway that it renewed: visitors get Cloudflare's certificate while the proxy is on, and
  Railway's again if it is turned off.
* A change to the proxied hosts, the TLS settings, the rules or the cache rule updates this page,
  [`EDGE_TLS_POLICY.md`](EDGE_TLS_POLICY.md) §2, [`THREAT_MODEL.md`](THREAT_MODEL.md)
  (the "Cloudflare proxy / WAF" row) and [`ASSET_INVENTORY.md`](ASSET_INVENTORY.md).
* Cloudflare account: turn on MFA (a hijacked account redirects every host) and record it in
  `ASSET_INVENTORY.md`.

## 9. Turnstile on the password forms (MIP-2294)

A Cloudflare Turnstile check sits just above the button on sign-up, sign-in and "Forgot password?".
The web app shows it, and the API verifies it (`origin/services/turnstile.py`) before any password is
checked. **On since 2026-12-06 (first switched on 2026-11-29).** It does not need the proxy above, and the proxy does not need it.
The check covers those three forms.

| Variable | Service | What it does |
| --- | --- | --- |
| `VITE_TURNSTILE_SITE_KEY` | `frontend` | Public site key, built into the bundle. Set: the widget shows, its token is sent, and the CSP allows `challenges.cloudflare.com`. Unset: none of that |
| `TURNSTILE_SECRET_KEY` | `backend-django` | The secret half. Never in a repo or a chat |
| `TURNSTILE_ENFORCE` | `backend-django` | `1` makes the API require a valid token. Needs the secret too |

All three are listed as `preserve()` in genos-platform `.railway/railway.ts`.

**Privacy:** the visitor's browser talks to Cloudflare, which sees their address and browser
signals; the API sends Cloudflare only the one-use token, not the address. The privacy and
subprocessor pages carry the sentence Ken approved on 2026-11-29 (MIP-2698), and the register row
is in [`SUBPROCESSORS.md`](SUBPROCESSORS.md).

**Switch on, in this order** (the other order locks every password sign-in out):

1. Cloudflare dashboard → Turnstile → Add widget: hostname `genosai.dev`, mode **Managed**. Note
   the site key and the secret key.
2. Set `VITE_TURNSTILE_SITE_KEY` on `frontend` and let it **rebuild** (a restart is not enough).
   Check on `genosai.dev/signin` that the widget shows and sign-in still works.
3. Set `TURNSTILE_SECRET_KEY`, then `TURNSTILE_ENFORCE=1`, on `backend-django`.
4. Check: sign in once; then `curl -s -X POST https://api.genosai.dev/api/v2/user/password-reset/request/
   -H 'Content-Type: application/json' -d '{"email":"nobody@example.com"}'` answers 400
   `human_check_failed`. Scripts that sign in with a password stop working from here.

**Switch off:** unset `TURNSTILE_ENFORCE` (the API stops asking at once). Remove the site key and
rebuild the frontend only if the widget itself is the problem.

**If Cloudflare is down.** Watch the log for `turnstile.unreachable` and
`turnstile.misconfigured` (residual risk accepted; detail in Genos). A browser that cannot
load the widget at all sends no token and **is refused**: switch `TURNSTILE_ENFORCE` off. Neither log
line carries the token or an address.

## 10. Edge header check on the API (MIP-3088, off until switched on)

A hardening switch: Cloudflare adds a header to each request it forwards to `api.genosai.dev`,
and the API requires it.

| Variable on `backend-django` | What it does |
| --- | --- |
| `GENOS_EDGE_SECRET` | The expected value (header `X-Genos-Edge`). Unset: the check is off. A comma-separated list accepts any of its values |
| `GENOS_EDGE_ENFORCE` | `1` refuses requests without the value (403, `edge_required`). Off: nothing is refused, and every answer carries `X-Genos-Edge-Check: ok` or `missing` |

Both are listed as `preserve()` in genos-platform `.railway/railway.ts`. Never needed by: the
liveness probe `/api/v2/health/`, and calls over Railway's private network. On 2026-12-14 sockets,
collab, the orphan sweep and the file purge all called `https://api.genosai.dev`, so Cloudflare
adds the header for them. Step 5 confirms it for every caller.

**State:** on and enforcing since 2026-12-14. Ken added the rule, for all incoming requests, and
the variables are set on `backend-django`. The steps below are for setting it up again.

**Switch on, in this order:**

1. Make a long random value (a password manager, or `openssl rand -hex 32`). Never put it in a
   repo, task or chat.
2. Cloudflare → the `genosai.dev` zone → **Rules → Overview → Create rule → Request Header
   Transform Rule** ([docs](https://developers.cloudflare.com/rules/transform/request-header-modification/create-dashboard/);
   the free plan allows 10 Transform Rules). **All incoming requests** (or the filter
   `(http.host eq "api.genosai.dev")`). **Set static**, header name `X-Genos-Edge`, value the one
   from step 1. **Deploy**.
3. Set `GENOS_EDGE_SECRET` to the same value on `backend-django` and wait for the deploy. Leave
   `GENOS_EDGE_ENFORCE` unset.
4. Check: `curl -sI https://api.genosai.dev/api/v2/health/ | grep -i x-genos-edge-check` must say
   `ok`. If it says `missing`, the rule or the value is wrong: fix it before going on.
5. Search (ideally after a day of normal use) the `backend-django` log for `edge.missing`. Each line is a request
   that would be refused (method, route and host name). Use the app, sign in, and send a Stripe
   test webhook first. Move any caller of yours that shows up to
   `https://api.genosai.dev` first; lines from unknown callers are expected.
6. Set `GENOS_EDGE_ENFORCE=1` on `backend-django`.
7. Check: the web app loads and signs in, a note opens and saves, a chat message arrives, and the
   next `uptime` run is green.

**Switch off:** unset `GENOS_EDGE_ENFORCE` and wait for the deploy to be live (nothing is refused
from then on). Do this first if the site stops answering. **Before** turning the Cloudflare
proxy off (§7) or deleting the rule, do the same: without the header every request is refused.

**Change the value:** set `GENOS_EDGE_SECRET` to `new,old` and **wait for the deploy to be
live** (Cloudflare applies a rule change at once). Then change the rule to `new`, and then set
the variable to `new`.

This check covers the API only.

## 11. CAA records (added 2027-01-02)

CAA records say which certificate authorities may issue for `genosai.dev` and its subdomains. Ken
added them in Cloudflare → DNS: name `@`, flags `0`, one record per line below.

| Tag | CA domain name |
| --- | --- |
| `issue` and `issuewild` | `letsencrypt.org` |
| `issue` and `issuewild` | `pki.goog; cansignhttpexchanges=yes` |
| `issue` and `issuewild` | `ssl.com` |

Let's Encrypt issues what visitors get today and what Railway holds; the other two are issuers
Cloudflare may switch to. Cloudflare adds records for its other issuers by itself (`comodoca.com`,
`digicert.com`); they show in `dig` and not in the dashboard.

* Check: `dig +short CAA genosai.dev`.
* **Before** pointing a `genosai.dev` name at a new vendor (a status page, a mail tracker), ask
  which authority issues its certificate. If it is not listed, add its record first, or the
  certificate is not issued.
* If a certificate stops renewing after a CAA change, delete the CAA records (all of them), wait a
  few minutes and let the issuer retry.
