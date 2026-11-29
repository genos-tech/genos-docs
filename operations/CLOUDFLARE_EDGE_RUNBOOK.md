# Cloudflare in front of the app and API: runbook (MIP-2235, decision D3)

Ken decided on 2026-11-24 (D3 on MIP-2200): put the **Cloudflare free plan** in front of
`genosai.dev` and `api.genosai.dev`. Ken creates nothing new (DNS is already at Cloudflare) and
does the dashboard steps below; the repo half is shipped and safe to merge first. Sockets
(`app.genosai.dev`) and collab stay unproxied until WebSockets are tested through the edge.

This page is the exact procedure, the rule list, the checks and the rollback. The per-host
background (TLS minimum, WebSocket limits, HSTS) stays in [`EDGE_TLS_POLICY.md`](EDGE_TLS_POLICY.md).
Nothing here was run against production: every dashboard value is a recommendation to confirm on
screen, and Cloudflare's free-plan limits below are quoted from its public docs and may have changed.

## 1. What shipped in the repos

| Piece | Where | What it does |
| --- | --- | --- |
| Real client address | genos-api `origin/middleware/real_client_ip.py` | Behind Cloudflare, Railway sees a Cloudflare edge address as the peer. The middleware trusts `CF-Connecting-IP` **only when the last `X-Forwarded-For` entry (written by Railway, unforgeable by a client) is inside a published Cloudflare range**, and then rewrites `X-Forwarded-For` to that one address. `NUM_PROXIES = 1`, every throttle, `SecurityEvent.ip` and the alerts keep working with no other change. A request that bypasses Cloudflare and sends `CF-Connecting-IP` itself is ignored. |
| Kill switch | env `TRUST_CLOUDFLARE_IP=0` on `backend-django` | Turns the middleware off (default on). Only needed if the range list is wrong. |
| Range check | genos-api `scripts/check_cloudflare_ranges.py` | Compares the code's list with `cloudflare.com/ips-v4` and `ips-v6`. Run monthly. A range missing from the code makes real visitors share one address, so a mismatch is a PR, not a note. |

Without the middleware, turning the proxy on would make **every visitor behind one Cloudflare
edge share one throttle bucket** (20 sign-ins a minute for all of them) and every security event
would record a Cloudflare address. So the API PR must be deployed **before** step 3 below. It is a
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

1. **SSL/TLS → Overview → Full (strict)**. Never Flexible: the Cloudflare-to-Railway hop would be
   plaintext (the problem MIP-621 removed). Railway presents a valid certificate for both names, so
   strict works.
2. **SSL/TLS → Edge Certificates**: Minimum TLS Version **1.2**, TLS 1.3 **on**, Always Use HTTPS
   **on**. HSTS stays at the origin (Django and `serve.json` already send
   `max-age=31536000; includeSubDomains`); leave Cloudflare's HSTS setting **off** so there is one
   source.
3. **DNS** → `api.genosai.dev` → click the grey cloud to **orange (Proxied)**. Keep the record
   value unchanged.
4. Do §4 for the API. If it passes, repeat step 3 for `genosai.dev`.
5. Leave `app.genosai.dev` (sockets) and the collab host **grey**.

## 4. Checks after the flip (all read-only)

From a laptop:

```bash
curl -sI https://api.genosai.dev/ | grep -i -E 'cf-ray|server|strict-transport'
```

Wanted: a `cf-ray` header, and `strict-transport-security: max-age=31536000; includeSubDomains`.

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
answers; the Stripe webhook test event (Stripe Dashboard → Webhooks → send test) returns 200.

## 5. Rules to add (free plan)

Free-plan limits (Cloudflare docs, confirm on screen): about **5 custom WAF rules**, **1 rate
limiting rule** (counted per IP, 10 s window, 10 s block), the **free managed ruleset** (always
on), **Bot Fight Mode** (a single switch), unmetered DDoS mitigation.

**Do not turn on Bot Fight Mode while the API is proxied.** On the free plan it is zone-wide and
cannot be skipped for a path, so it would challenge or block the things that are meant to be
machines: the MCP endpoint (claude.ai and Claude Desktop), the Stripe, GitHub and Resend
webhooks, public-API keys and the OAuth token endpoint. Re-check this if the plan changes to Pro
(Super Bot Fight Mode can skip by rule).

**Do not put a Managed Challenge on `/api/v2/user/signin/` itself.** The web app calls it with a
script (`fetch`), and a script cannot solve a challenge page, so real users would be locked out.
A challenge on the API only helps a visitor who already holds a clearance cookie. The right place
for a human check on sign-in and signup is a Turnstile widget in the form (an app change, filed as
a follow-up). Until then the edge adds volume protection, not a login challenge.

Rules, in this order (WAF → Custom rules unless stated). Expressions are Cloudflare's rule
language; paste them in "Edit expression".

| # | Name | Expression | Action | Why |
| --- | --- | --- | --- | --- |
| 1 | `machines: skip` | `(http.host eq "api.genosai.dev" and (starts_with(http.request.uri.path, "/api/public/") or starts_with(http.request.uri.path, "/.well-known/") or starts_with(http.request.uri.path, "/api/v2/mcp/oauth/") or http.request.uri.path in {"/api/v2/billing/stripe/webhook/" "/api/v2/github/webhook/" "/api/v2/github/app/webhook/"}))` | **Skip**: all remaining custom rules and rate limiting rules | Callers with no browser: public API, MCP, OAuth metadata, vendor webhooks. They have their own auth (key hash, HMAC signature) and per-key throttles in Django. |
| 2 | `api: block obvious scanners` | `(http.host eq "api.genosai.dev" and (http.request.uri.path contains "/.env" or http.request.uri.path contains "/.git" or http.request.uri.path contains "wp-login" or http.request.uri.path contains "/phpmyadmin" or http.request.uri.path contains "/vendor/phpunit"))` | **Block** | Path probes no Genos route answers. Saves Django a 404 per probe and keeps logs readable. |

Three rules are left free; keep them for what Security → Events shows in the first weeks. Do **not**
add a challenge rule for signup or password reset for the same reason as sign-in (script callers).

Rate limiting rule (Security → WAF → Rate limiting rules, **1 rule on free**):

| Name | If | Counting | Then |
| --- | --- | --- | --- |
| `api: sign-in burst` | `http.host eq "api.genosai.dev" and http.request.uri.path eq "/api/v2/user/signin/" and http.request.method eq "POST"` | same IP, more than **15 requests per 10 seconds** | **Block for 10 seconds** |

Django already allows 20 sign-ins a minute per address and 300 an hour; this edge rule only stops a
burst before it reaches the app, and it is the only rule the free plan allows. Per-account
throttling and a spray alert are separate app work (MIP-2237).

**Managed ruleset.** Security → WAF → Managed rules → turn the **Cloudflare Free Managed Ruleset**
on and leave it on its defaults. For the first week watch Security → Events for blocks on real
traffic (look for `/api/v2/` paths with a 403 from "Managed rules") before trusting it.

**Caching.** Leave Caching at its defaults: Cloudflare does not cache `/api/*` JSON by default
(only static extensions). Do not add a "Cache Everything" rule on `api.genosai.dev`: it would serve
one person's data to another. On `genosai.dev` the default is fine (the build files are
fingerprinted).

## 6. What this does NOT cover

* **The origin is still reachable directly.** The Railway hostnames (`*.up.railway.app`) keep
  answering, so an attacker who knows one skips every rule above. The real-IP middleware makes that
  harmless for address handling (a direct caller cannot choose its address), but WAF and rate rules
  are skipped. Railway cannot restrict the origin to Cloudflare addresses. A secret header set by a
  Cloudflare Transform Rule and required by Django would close it, but it turns a rollback to
  grey cloud into an outage, so it is **not** shipped; decide separately if direct hits become real.
* Sockets and collab. They stay unproxied. Turning them on later: Cloudflare proxies WebSockets
  on every plan; re-run the CORS probes in [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.5, and sockets
  needs the same real-IP handling before its per-address limits mean anything.
* A login challenge (Turnstile, §9: built, switched off) and per-account throttling (MIP-2237,
  shipped).

## 7. Rollback (one minute, no deploy)

1. Cloudflare → DNS → click the orange cloud on `api.genosai.dev` (and `genosai.dev`) back to
   **grey (DNS only)**. Traffic goes straight to Railway again within the record's TTL (Auto = 5
   minutes at most; most clients move in under one). Keep the records as they are.
2. Nothing in the app needs changing: with no Cloudflare in front, the last `X-Forwarded-For`
   entry is not a Cloudflare address and the middleware does nothing.
3. If sign-in throttle has been counting a shared address, it clears within its window (1 minute
   for the burst throttle, 1 hour for the sustained one); there is nothing to delete.
4. If a Cloudflare rule is blocking real users but you want to stay proxied: Security → Events,
   find the rule, set it to **Log** or disable it. Do not delete it, so the history stays.
5. Only if the range list in the code is wrong and you want the middleware off without a deploy:
   set `TRUST_CLOUDFLARE_IP=0` on `backend-django` (a variable change restarts the service).
   This makes every visitor look like one address, so use it only together with step 1.

## 8. Keeping it right

* Monthly (or when Cloudflare announces a change): run `python scripts/check_cloudflare_ranges.py`
  in genos-api. Exit 1 = open a PR updating `CLOUDFLARE_RANGES`.
* Update [`EDGE_TLS_POLICY.md`](EDGE_TLS_POLICY.md) §2 and [`THREAT_MODEL.md`](THREAT_MODEL.md)
  (the "Cloudflare proxy / WAF" row) and [`ASSET_INVENTORY.md`](ASSET_INVENTORY.md) once the flip is
  done: proxied hosts, date, `cf-ray` seen.
* Cloudflare account: turn on MFA (a hijacked account redirects every host) and record it in
  `ASSET_INVENTORY.md`.

## 9. Turnstile on the password forms (MIP-2294)

A Cloudflare Turnstile check sits just above the button on sign-up, sign-in and "Forgot password?".
The web app shows it, and the API verifies it (`origin/services/turnstile.py`) before any password is
checked. **Ken switched it on on 2026-11-29.** It does not need the proxy above, and the proxy does not need it.
Google and GitHub sign-in, the demo, the code step of two-factor and the reset link's "new password"
form have no check.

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

**If Cloudflare is down.** The API lets the request through and logs `turnstile.unreachable` when it
cannot get an answer (and `turnstile.misconfigured` when the secret is wrong). A browser that cannot
load the widget at all sends no token and **is refused**: switch `TURNSTILE_ENFORCE` off. Neither log
line carries the token or an address.

