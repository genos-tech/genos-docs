# Railway Deploy

End-to-end instructions for deploying every service in this repo to Railway.

---

## Topology

> ⚠️ **Config as Code is deprecated (MIP-857).** Railway no longer lets a
> service created after 2026-08-28 use a `railway-<name>.toml`, and existing
> files **stop being read on 2027-01-01** (Railway moved the date from
> 2026-12-01). The cron services' schedule, start
> command and restart policy now live in genos-api's
> [`.railway/railway.ts`](https://github.com/genos-tech/genos-api/blob/main/.railway/railway.ts)
> (Railway's Infrastructure as Code), applied on 2026-11-01. The *Config Path*
> column and the *Config-as-code Path* lines below describe the old mechanism.
> On 2026-12-06 all ten crons were cut over off their config files and the
> `railway-*.toml` files were deleted from genos-api (MIP-2714), so for the crons
> those lines are history; the four web services no longer have a root
> `railway.toml` either. **Do not set a Config Path on a new
> service**: it falls back to the root `railway.toml` (a web server with a
> healthcheck), boots gunicorn and crash-loops. To add or change a cron, edit
> `railway.ts`, run `railway config plan`, review it, then `railway config apply`
> (see `.railway/README.md` in genos-api). The file is a *named partial*, so an
> apply can't delete the databases or web services. Every variable is
> `preserve()`d, so secrets are still set and rotated in Railway as described
> here. **A variable set by hand with `railway variables --set` must also be declared in
> `railway.ts`, or the next apply deletes it** (MIP-2958).

One Railway project, 23 services (builders as read from the deployment records
on 2026-11-29; only the frontend uses Nixpacks, on a base pinned in its
`nixpacks.toml`):

| Service                     | Root Directory   | Config Path                                 | Builder           |
| --------------------------- | ---------------- | ------------------------------------------- | ----------------- |
| `frontend`                  | `genos-frontend` | _(auto-detected)_                           | Nixpacks (Node)   |
| `backend-flask`             | `/`              | `backend/railway.toml`                      | Dockerfile       |
| `backend-django`            | `/`              | `backend_django/railway.toml`               | Dockerfile       |
| `backend-collab`            | `backend_collab` | _(auto-detected)_                           | Dockerfile       |
| `opensearch`                | `/` (genos-platform) | `docker/opensearch/Dockerfile` (§4.4)   | Dockerfile        |
| `opensearch-reindexer`      | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile       |
| `demo-user-cleanup`         | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `agent-judge-sampler`       | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `opensearch-maintenance`    | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `ai-cost-dashboard-daily`   | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `ai-cost-dashboard-weekly`  | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `ai-cost-dashboard-monthly` | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `email-notify`              | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `webhook-deliver`           | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `reminder-tick`             | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `ops-alert-tick`            | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `security-event-prune`      | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ | Dockerfile        |
| `collab-orphan-sweep`       | `/` (genos-collab) | _none: genos-api `.railway/railway.ts` only_ | Dockerfile       |
| `reconcile-pr-deliveries`   | `/`              | _none: `.railway/railway.ts` only (§4.22)_  | Dockerfile        |
| `Postgres`                  | n/a              | n/a                                         | Railway plugin    |
| `Redis`                     | n/a              | n/a                                         | Railway plugin    |

> **Path note (repo split).** The `backend_django/…` config paths above are
> monorepo-era values. A cron's Config Path is now empty (MIP-2714). Setting a
> prefixed path together with a split-repo source triggers the path-doubling
> error in Troubleshooting.

> **`collab-orphan-sweep`** (MIP-1823) runs genos-collab's orphan sweep daily, dry run until `COLLAB_SWEEP_DELETE=1`. Apply, variables, reading the counts and rollback: [`COLLAB_ORPHAN_SWEEP.md`](COLLAB_ORPHAN_SWEEP.md).

> **`file-purge`** (MIP-2281) asks `backend-django` to run the three file-deleting purges daily; off until `FILE_PURGE_MODE` is set on `backend-django`. The service is not created yet. Switch-on and rollback: [`FILE_PURGE.md`](FILE_PURGE.md).

> ⚠️ **Cron floor: five minutes, and asking for less gets you nothing.**
> Sixteen of the services above are crons. Railway will not schedule a job
> more often than every five minutes — *"the shortest time between
> successive executions of a cron job cannot be less than 5 minutes"* — and
> a `cronSchedule` below that floor does **not** degrade to five-minutely.
> **It never fires.** The service deploys green, logs nothing, and sits dead.
>
> Its signature is unmistakable once you know it, and baffling until then:
> pressing **Trigger** in the Railway UI runs the job, and then the schedule
> appears to work — because a manual run bypasses the scheduler and seeds a
> last-run timestamp. So one poke "arms" the service until the next deploy,
> which re-creates the dead schedule. `reminder-tick` and `webhook-deliver`
> both shipped with `* * * * *` and behaved exactly this way in production.
>
> Where per-minute resolution is genuinely the product, put it in the
> **command**, not the schedule: `CronCommand.drain_passes` (genos-api) runs
> repeated passes inside one container with `--drain-seconds N`. Both
> services above now use `*/5 * * * *` with `--drain-seconds 240` — four
> one-minute passes per run. **240, not 300:** Railway does not terminate a
> running deployment and **skips** a scheduled run whose predecessor is
> still alive, so a drain that overran its window would cancel the next tick
> and halve the rate. Leave the minute of slack.

The two Python services (`backend-django`, `backend-flask`) share the root `Pipfile` / `Pipfile.lock`, so both build from the repo root and use "Config-as-code Path" to select the right `railway.toml`.

> **Note on `railway run`:** `railway run --service X -- <cmd>` injects Railway's environment variables into a process running **on your local machine**, not inside the Railway container. Every data store is on a `*.railway.internal` hostname (`DATABASE_URL` is `postgres.railway.internal`, plus Redis and OpenSearch), and those only resolve inside Railway's private network. So `railway run python manage.py …` fails for anything that touches the database. Use `railway ssh --service backend-django "python manage.py …"`, which runs inside the container, or the dashboard shell (§7). Backups and the public TCP proxies: [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md).

---

## 0. One-time CLI setup

```bash
# macOS
brew install railway

# or via npm / curl
npm i -g @railway/cli
curl -fsSL https://railway.com/install.sh | sh

railway login      # opens browser
railway whoami     # verify
```

---

## 1. Create the project and link the repo

```bash
cd /path/to/chat-app-prototype

railway init -n chat-app-prototype
railway link   # pick: project=chat-app-prototype, environment=production
```

---

## 2. Add Postgres + Redis

```bash
railway add --database postgres
railway add --database redis
```

Confirm:

```bash
railway variables --service Postgres
railway variables --service Redis
```

> **Redis is required.** Django uses Redis as its cache backend for the
> read-mostly endpoints hit on every chat event (`team/getMyTeams/`,
> `team/getTeamMemberInfo/`, `mdm/members/`, `dm/ids/`, `gm/ids/`,
> `mdm/ids/`, `project/projects/`). The view layer is wrapped with
> `django_redis` and configured with `IGNORE_EXCEPTIONS=True`, so a Redis
> outage degrades to "cold reads" instead of 500-ing — but production
> latency and Django CPU both balloon without it. Use the Railway-managed
> Redis plugin (above) so the URL is auto-wired into the service canvas.

---

## 3. Generate shared secrets

```bash
export JWT_SECRET=$(openssl rand -base64 48 | tr -d '\n')
export FLASK_SECRET=$(openssl rand -base64 48 | tr -d '\n')
export DJANGO_SECRET=$(openssl rand -base64 48 | tr -d '\n')
# Signs only the api's body push to collab (§4.3, MIP-621). Its own value,
# never JWT_SECRET: both services refuse to boot if the two are equal.
export COLLAB_SECRET=$(openssl rand -base64 48 | tr -d '\n')
# Fernet key for PII, OAuth tokens and webhook signing secrets at rest
# (§3.2, §4.18).
export FIELD_KEY=$(python3 -c 'import base64,os; print(base64.urlsafe_b64encode(os.urandom(32)).decode())')
# HMAC key for the email blind index (§3.2, MIP-619). Its own value,
# never FIELD_KEY: the api refuses to boot if the two rings share a key.
export INDEX_KEY=$(python3 -c 'import base64,os; print(base64.urlsafe_b64encode(os.urandom(32)).decode())')
```

> `JWT_SECRET` must be identical on `backend-django` (as `JWT_SECRET_KEY`) and
> `backend-collab` (as `JWT_SECRET`). Rotating it requires redeploying both.
> `backend-flask` doesn't take it: it never verifies a token itself, it forwards
> each one to the api (MIP-621). `COLLAB_SECRET` goes on `backend-django` and
> `backend-collab`, as `COLLAB_INTERNAL_SECRET` on both.
>
> Every production secret is listed by name in
> [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md), with what rotating it breaks.
> Record a rotation there.
>
> `FIELD_KEY` is generated **once per project**. On a project that already has
> one, copy backend-django's `FIELD_ENCRYPTION_KEYS` (or, on an older project,
> `OAUTH_TOKEN_ENCRYPTION_KEY`) instead: a new key cannot decrypt the OAuth
> tokens, webhook secrets, push keys and PII already stored. To rotate it, see
> `FIELD_ENCRYPTION_KEYS` in [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).
> `INDEX_KEY` is the same: copy backend-django's `BLIND_INDEX_KEYS`, because
> a new key can't find any account by its email.

### 3.1 What refuses to boot (MIP-719)

Every service now **fails closed**: a missing variable stops the process
instead of letting it come up on a dev fallback. On Railway that is a deploy
that never passes its healthcheck, so the previous deployment keeps serving.
Nothing goes down; the new deploy just doesn't go live until the variable is
set.

`DJANGO_DEBUG` is **off unless it is exactly `true`** (it used to default to
on, which meant open credentialed CORS, no Secure cookies and no HSTS on any
service that lost the variable). Set `DJANGO_DEBUG=false` anyway: it is what
every block below does, and it makes the intent visible in the dashboard.

| Service | Refuses to start without |
| --- | --- |
| `backend-django` (web) | `DJANGO_SECRET_KEY`, `JWT_SECRET_KEY`, `DATABASE_URL`; plus `ALLOWED_HOSTS` (not `*`, not just `localhost`), `CORS_ALLOWED_ORIGINS` (not only the localhost defaults, no `*`), a valid Fernet keyring in `FIELD_ENCRYPTION_KEYS` (or the old single-key name `OAUTH_TOKEN_ENCRYPTION_KEY`), and a valid `BLIND_INDEX_KEYS` that shares no key with it (§3.2) |
| every genos-api cron (§4.7–§4.21) | `DJANGO_SECRET_KEY`, `JWT_SECRET_KEY`, `DATABASE_URL`. The crons share the settings but never load `apis/wsgi.py`, so `ALLOWED_HOSTS=*` and no CORS variables are fine there. **Every one also needs `FIELD_ENCRYPTION_KEYS` and `BLIND_INDEX_KEYS`** (§3.2): since MIP-619 a user row can't be read without the first. The boot doesn't check them, but a cron without them fails its run. Same values as backend-django's |
| `backend-collab` | `JWT_SECRET`, `PG_PASSWORD` (it no longer falls back to `postgres`) |
| `backend-flask` | `CORS_ORIGINS` (§4.5): unset or blank, or any entry containing `*`. It also refuses to start without gevent |

**Transport (MIP-621).** Also refused, outside debug:

| Service | Refuses |
| --- | --- |
| `backend-django` (web and crons) | A `DATABASE_URL` with `sslmode=disable`/`allow`/`prefer` (no `sslmode` now means `require`). A plain `redis://` `REDIS_URL` to a public host: use `${{Redis.REDIS_URL}}` (private) or `rediss://`. A plain `http://` `COLLAB_INTERNAL_URL` to a public host, one set without `COLLAB_INTERNAL_SECRET`, or that secret equal to `JWT_SECRET_KEY` |
| `backend-collab` | `PG_SSLMODE=disable` to anything but loopback or a compose name (the default is `require`), `prefer`/`allow` or a typo. A plain `http://` `DJANGO_BASE_URL` to a public host. `COLLAB_INTERNAL_SECRET` equal to `JWT_SECRET` |

Unset `COLLAB_INTERNAL_SECRET` doesn't stop `backend-collab`: its body-push
endpoint answers `503`, and the api logs `collab body push skipped` instead of
sending. The body still saves; an open editor just keeps its old copy.

`backend-collab` now has a healthcheck (`/`, answered only once Postgres is
reachable), so a collab deploy that can't reach Postgres over TLS is held back
like the api's.

`DJANGO_DEBUG=true` turns off every check in the first two rows, and the
api's transport checks. `FLASK_DEBUG=true` turns off `backend-flask`'s. Both
are for local development only.

### 3.2 PII keyrings: every genos-api service needs both (MIP-619)

PII is encrypted at rest. That covers the user's email,
location and bio, plus the connected-account, team, invite and
suppressed-address emails. The keys are two separate rings:

- **`FIELD_ENCRYPTION_KEYS`** (Fernet) encrypts those columns, as it already
  did OAuth tokens, webhook secrets and push keys.
- **`BLIND_INDEX_KEYS`** (HMAC-SHA256) keys the hash every lookup by email
  goes through. That includes sign-in, password reset, invites and
  suppression. Uniqueness is enforced on the hash, ignoring case.

Both are comma-separated lists, newest first. Each key is 32 url-safe
base64-encoded bytes (`$FIELD_KEY` and `$INDEX_KEY` in §3). The two rings
must not share a key.

**Set both, with backend-django's values, on every genos-api service:**

- `backend-django`;
- `opensearch-reindexer`, `demo-user-cleanup`, `agent-judge-sampler`,
  `opensearch-maintenance`;
- the three `ai-cost-dashboard-*` services;
- `email-notify`, `webhook-deliver`,
  `reminder-tick`;
- `ops-alert-tick` (§4.20), `security-event-prune` (§4.21) and
  `reconcile-pr-deliveries` (§4.22).

Every one of them reads user rows, and an encrypted email can't be read
without the keyring. A cron missing a key fails its run (red in Railway).
It isn't silently skipped. A service set up before MIP-618 may hold the
encryption key as `OAUTH_TOKEN_ENCRYPTION_KEY`, which is still read while
`FIELD_ENCRYPTION_KEYS` is unset.

```bash
for s in backend-django opensearch-reindexer demo-user-cleanup \
  agent-judge-sampler opensearch-maintenance ai-cost-dashboard-daily \
  ai-cost-dashboard-weekly ai-cost-dashboard-monthly \
  email-notify webhook-deliver reminder-tick \
  ops-alert-tick security-event-prune reconcile-pr-deliveries; do
  railway variables --service "$s" \
    --set "FIELD_ENCRYPTION_KEYS=$FIELD_KEY" \
    --set "BLIND_INDEX_KEYS=$INDEX_KEY"
done
```

**Rotating either ring:** use `rotate run FIELD_ENCRYPTION_KEYS BLIND_INDEX_KEYS`
([`SECRET_ROTATION.md`](SECRET_ROTATION.md)). It adds a round before step 1 below (the new key *second*
everywhere), because a service still on the old list cannot read what a redeployed one already wrote
with the new key. By hand:

1. Put the new key **first**, keep the old one second, and set that list on
   every service above. Redeploy them.
2. Run `python manage.py rotate_field_keys` on backend-django. It
   re-encrypts and rehashes every row with the newest keys. Values are never
   printed, only row ids.
3. Drop the old key and redeploy again.

Dropping a key before step 2 reports nothing left makes what it protects
unreadable or, for the index, unfindable. Nobody can sign in with an email
hashed under a dropped key.

#### Rolling it out on an existing project (two releases)

Railway runs `migrate` in the new container while the old release still
serves, so this ships as two genos-api releases.

**Release A** (blind index) adds hash columns. Every lookup and uniqueness
check moves onto them, but the columns stay plaintext.

1. Check for accounts whose emails differ only in case. Migration 0201
   stops the deploy if any exist, and reports row ids, never addresses.
   Resolve them by hand first:

   ```sql
   SELECT lower(trim(email)), array_agg(id) FROM origin_customuser
   GROUP BY 1 HAVING count(*) > 1;
   ```

2. Set `BLIND_INDEX_KEYS` on every service above. Check that
   `FIELD_ENCRYPTION_KEYS` is there too.
3. Deploy. Then run `python manage.py rotate_field_keys` once: it hashes
   any account the old release created during the deploy.

**Release B** (encryption) changes the columns to ciphertext. Merge it only
after release A is live and step 3 has run.

1. Migration 0202 fills any missing hashes, drops the plaintext unique
   constraints, and alters the columns to `text`. That's a catalog change,
   not a table rewrite.
2. Migration 0203 encrypts the existing rows. It runs in committed batches
   of 500, so the user table isn't locked for the run. A write the old
   release makes meanwhile wins, and a rerun after a failure is safe.
3. After the deploy, run `rotate_field_keys` once more. It encrypts what
   the old release wrote during the window.

To roll release B back, run `python manage.py migrate origin 0201`: it
decrypts every row before restoring the old columns. It needs every key the
rows were encrypted with.

---

## 4. Create each service

### 4.1 backend-django

```bash
railway add --service backend-django

railway variables --service backend-django \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "REDIS_URL=\${{Redis.REDIS_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=$FIELD_KEY" \
  --set "BLIND_INDEX_KEYS=$INDEX_KEY" \
  --set "ALLOWED_HOSTS=\${{RAILWAY_PUBLIC_DOMAIN}}"

railway domain --service backend-django
```

> **The first deploy is held until §4.5 sets `CORS_ALLOWED_ORIGINS`.** The
> web boot check (§3.1) refuses the localhost default, and the frontend's
> domain doesn't exist yet. Expected, and harmless on a new project: there is
> no earlier deployment to keep serving.

> `DATABASE_URL`: `${{Postgres.DATABASE_URL}}` has no `sslmode`, and the api
> now defaults that to `require` (MIP-621). If Postgres doesn't offer TLS the
> deploy fails its healthcheck and the previous one keeps serving. Don't add
> `?sslmode=disable` to get past that: it's refused.
>
> `REDIS_URL` is read by `apis/settings.py:CACHES`. Use the
> `\${{Redis.REDIS_URL}}` reference (not a hardcoded string) so the
> connection arrow appears in the canvas and Railway resolves it via the
> private network. It's plain `redis://`, which the api allows only to a
> private host such as `redis.railway.internal` (MIP-621). `REDIS_PUBLIC_URL`
> is a public TCP proxy, and is refused. `django_redis` is configured with `IGNORE_EXCEPTIONS=True`
> — if Redis is paused or briefly unreachable the API stays up; only cache
> hits stop working.

### 4.2 backend-flask

```bash
railway add --service backend-flask

railway variables --service backend-flask \
  --set "FLASK_SECRET_KEY=$FLASK_SECRET" \
  --set "DJANGO_BASEURL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/api/v2"

railway domain --service backend-flask
```

> **The first deploy is held until §4.5 sets `CORS_ORIGINS`** (§3.1), as with
> backend-django.
>
> `DJANGO_BASEURL` stays on the **public** domain. It's not a gap. The api
> builds absolute media URLs from the request's `Host`, and sockets passes
> those through to browsers, so through the private domain every avatar and
> attachment link would point at `*.railway.internal`.
>
> On a project that set `JWT_SECRET_KEY` here before MIP-621, remove it
> (`railway variables --service backend-flask --remove JWT_SECRET_KEY`).
> Nothing reads it any more.

#### 4.2.1 Flood limits on sockets and collab (MIP-2233)

Both realtime services limit a single client on the server, because a
client-side debounce is only a request. All values are optional environment
variables; the defaults sit far above what the real client does, so nothing
needs setting at deploy time. A refused connection or message is logged with its
reason (never a token, an address or content). Set a value to `0` to switch that
one limit off. Addresses and the failed-token cache live in memory only, so a
restart clears them.

**`backend-flask` (genos-sockets)**

| Variable | Default | Limit |
| --- | --- | --- |
| `SOCKETS_RATE_TYPING` | `6:1` | Token bucket per socket, `burst:per_second`; `typing` over it is dropped |
| `SOCKETS_RATE_PRESENCE_PING` | `3:0.1` | Same, `presence.ping` (about one per 30 s from a real client) |
| `SOCKETS_RATE_HEARTBEAT` | `5:0.2` | Same, the legacy `heartbeat` |
| `SOCKETS_MAX_CONNECTIONS_PER_USER` | `20` | Open sockets per verified user, both namespaces together |
| `SOCKETS_MAX_CONNECTIONS_PER_IP` | `100` | Open sockets per client address |
| `SOCKETS_BAD_TOKEN_TTL_SECONDS` | `30` | A token genos-api answered 401/403 for is refused for this long without asking again (a 5xx or timeout is never cached) |
| `SOCKETS_TRUSTED_PROXY_HOPS` | `1` | Proxies in front of the service |

**`backend-collab` (genos-collab)**

| Variable | Default | Limit |
| --- | --- | --- |
| `COLLAB_MAX_UPDATE_BYTES` | `5242880` | Largest single client message; a bigger one closes that connection (code 1009) |
| `COLLAB_MAX_DOCUMENT_BYTES` | `26214400` | Stored size of one document; at the cap, writes are refused and reads still work |
| `COLLAB_CONNECTS_PER_MINUTE` | `120` | Connection attempts per address per minute, then a ban |
| `COLLAB_CONNECT_BAN_SECONDS` | `120` | Length of that ban |
| `COLLAB_TRUSTED_PROXY_HOPS` | `1` | Proxies in front of the service |

The client address is the `X-Forwarded-For` entry the **last** trusted proxy
appended, counted from the right (Railway's edge is one hop). If a custom
domain or CDN is ever put in front, raise `*_TRUSTED_PROXY_HOPS` to match, or
every client behind it shares one address and one limit. A document that hits
`COLLAB_MAX_DOCUMENT_BYTES` can still be read and exported; raise the limit
(and restart) if a real note needs more.

### 4.3 backend-collab

```bash
railway add --service backend-collab

railway variables --service backend-collab \
  --set "JWT_SECRET=$JWT_SECRET" \
  --set "COLLAB_INTERNAL_SECRET=$COLLAB_SECRET" \
  --set "DJANGO_BASE_URL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/api/v2" \
  --set "PG_HOST=\${{Postgres.PGHOST}}" \
  --set "PG_PORT=\${{Postgres.PGPORT}}" \
  --set "PG_DATABASE=\${{Postgres.PGDATABASE}}" \
  --set "PG_USER=\${{Postgres.PGUSER}}" \
  --set "PG_PASSWORD=\${{Postgres.PGPASSWORD}}"

railway domain --service backend-collab
```

Then point backend-django at collab, so an agent / MCP `update_task` body
rewrite reaches the editor (MIP-694). Use **https** (it is a plain HTTP
POST, not the browser's `wss://`). Without it the body still saves, but a
task that was already opened keeps showing its old body. The push is signed
with `COLLAB_INTERNAL_SECRET`, the same value as collab's (MIP-621):

```bash
railway variables --service backend-django \
  --set "COLLAB_INTERNAL_URL=https://\${{backend-collab.RAILWAY_PUBLIC_DOMAIN}}" \
  --set "COLLAB_INTERNAL_SECRET=$COLLAB_SECRET"
```

> **Postgres TLS (MIP-621).** collab asks Postgres for TLS by default
> (`PG_SSLMODE` unset means `require`, as in libpq). `verify-full` with
> `PG_SSLROOTCERT` (a path to the CA) also checks the certificate. `disable` is refused here; it is for the compose stack.
>
> **Private network, optional.** Both collab ↔ api hops may skip the public
> internet. Plain `http://` is allowed to a `*.railway.internal` host, and
> traffic there is encrypted between services by Railway. Both services listen
> on `::` for it. The URL needs the target's listen port: set `PORT` as a
> service variable on each target first, so `${{<service>.PORT}}` resolves to
> the port it actually listens on. Then:
>
> ```bash
> railway variables --service backend-collab \
>   --set "DJANGO_BASE_URL=http://\${{backend-django.RAILWAY_PRIVATE_DOMAIN}}:\${{backend-django.PORT}}/api/v2"
> railway variables --service backend-django \
>   --set "COLLAB_INTERNAL_URL=http://\${{backend-collab.RAILWAY_PRIVATE_DOMAIN}}:\${{backend-collab.PORT}}"
> ```
>
> The api adds its own `RAILWAY_PRIVATE_DOMAIN` to `ALLOWED_HOSTS`, so the
> private host is accepted. Check a note opens and an `update_task` body
> reaches an open editor afterwards. Keep the public forms above on a project
> that hasn't done this.
>
> **Upgrading a project from before MIP-621:** set `COLLAB_INTERNAL_SECRET` on
> **both** services before merging. The api then refuses to boot with
> `COLLAB_INTERNAL_URL` set and no secret, and a mismatch only shows up as
> `collab body push failed ... 401` in the api log.

**Live task comments from the agent / MCP (MIP-1336).** A comment typed in the
app is announced to the project's other members by the sockets server, so it
shows on their open task at once. A comment written any other way (the agent's
and MCP's `add_comment` / `update_comment` / `delete_comment`, undo, a plain REST
client) never went through sockets, so it showed only after the task was
reopened. Once the genos-sockets change (MIP-1347) and the genos-api change
(MIP-1348) are deployed, the api tells sockets after such a write commits, and
sockets announces it. The same channel carries the **activities** such a write files
(MIP-1660): a comment by the agent or over MCP, an @mention added by `update_comment`,
and an @mention in a task body or a note written by those tools each reach the
recipient's open app as `activity.created` (toast and Activity row), as the app's own
writes always did. It is inert until configured. The push is signed with its
own `SOCKETS_INTERNAL_SECRET` (HMAC-SHA256, over a timestamp and the body; the
same value on both services, **different from `JWT_SECRET_KEY` and
`COLLAB_INTERNAL_SECRET`**). Use **https** on the public domain, like the collab
push above:

```bash
SOCKETS_SECRET=$(openssl rand -hex 32)
railway variables --service backend-flask \
  --set "SOCKETS_INTERNAL_SECRET=$SOCKETS_SECRET"
railway variables --service backend-django \
  --set "SOCKETS_INTERNAL_SECRET=$SOCKETS_SECRET" \
  --set "SOCKETS_INTERNAL_URL=https://\${{backend-flask.RAILWAY_PUBLIC_DOMAIN}}"
```

> **Not the private network yet.** `app.py` binds `0.0.0.0` (IPv4 only), and
> Railway's private network is IPv6-only on legacy environments, so
> `http://backend-flask.railway.internal:<PORT>` may be refused. The public
> `https` form needs no change: the route is signed, answers `401` to anything
> unsigned or older than a minute, and `503` while no secret is set. Moving the
> hop to the private network means binding sockets on `::` first (not done).

Check it: with a task open in a browser, leave a comment on it through MCP; it
should appear within a second, without a reload. The api refuses to boot with the
URL set and no secret, or a secret equal to the JWT or collab one; a secret that
differs between the two services shows up as `sockets task-comment push refused
... status=401` in the api log. The sockets server keeps no message queue, so
the broadcast only reaches sockets held by the instance that received it: run
`backend-flask` as a **single instance** (as today).

> `DJANGO_BASE_URL` is read by `backend_collab/server.js` for the note
> role-check gate in `onLoadDocument` (it fetches `<DJANGO_BASE_URL>/note/role/check/`).
> If it is unset the server falls back to the compose-only host
> `http://python:8890/api/v2`, which fails with `ENOTFOUND python` on Railway —
> and because the role check is fail-closed, every `my-note:` / `task-note:` /
> `chat-note:` document load is rejected. Mind the underscore: collab reads
> `DJANGO_BASE_URL`, whereas backend-flask (§4.2) reads `DJANGO_BASEURL`.

### 4.4 opensearch

The node runs with the security plugin **on** (MIP-721): HTTPS only, one
login (`genos_app`) whose role covers the `knowledge_chunks*` indices and
nothing else, and a certificate signed by our own CA. Its index holds every
tenant's searchable text, so it gets the same care as the database.

The service builds from the **genos-platform** repo: source repo
`genos-tech/genos-platform`, Root Directory `/`, Dockerfile path
`docker/opensearch/Dockerfile` (dashboard → `opensearch` → **Settings →
Build**). Don't point it at the stock `opensearchproject/opensearch` image:
the stock image ships demo users whose password hashes are public.

**1. Make the certificates, once, on your own machine** (needs `openssl`):

```bash
cd genos-platform/docker/opensearch
./make-certs.sh ~/opensearch-certs      # refuses a directory that exists
```

It writes three one-line base64 files (`ca.b64`, `node.b64`,
`node-key.b64`), prints the certificate's expiry, and throws away the CA's
private key. Record the expiry in
[`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md#opensearch-the-opensearch-service-and-its-clients).
Delete the directory once the variables below are set.

**2. Set the variables.** Paste the file contents in the dashboard's
**Variables → Raw Editor** rather than on a command line, so they stay out of
your shell history:

| Variable | Value |
| --- | --- |
| `OPENSEARCH_APP_PASSWORD` | `openssl rand -base64 32`. 16 characters minimum, 72 bytes maximum (bcrypt). |
| `OPENSEARCH_TLS_CA` | contents of `ca.b64` |
| `OPENSEARCH_TLS_CERT` | contents of `node.b64` |
| `OPENSEARCH_TLS_KEY` | contents of `node-key.b64` |

```bash
railway variables --service opensearch \
  --set "cluster.name=semantic-search-cluster" \
  --set "node.name=opensearch" \
  --set "discovery.type=single-node" \
  --set "bootstrap.memory_lock=true" \
  --set "OPENSEARCH_JAVA_OPTS=-Xms512m -Xmx512m -Dperformance_analyzer.enabled=false -Dperformance_analyzer.rca.enabled=false"
```

**Don't set** `DISABLE_SECURITY_PLUGIN`, `UID` or `GID`. On Railway the
image refuses to start with the security plugin disabled. It starts as root
only to `chown` the data dir and write the certificates, then runs OpenSearch
as the `opensearch` user, so `UID=0`/`GID=0` does nothing.

> **The boot refuses, rather than starts unsafe.** The node exits with a
> `genos-opensearch:` line when the password is missing or out of range, a
> TLS variable is missing or isn't base64 of the right PEM block, or the
> service has a public domain or TCP proxy (`RAILWAY_PUBLIC_DOMAIN` /
> `RAILWAY_TCP_PROXY_DOMAIN`). It also exits if it can't load its security
> config within five minutes of booting (securityadmin's own error follows).
> Each boot reloads the security config from the image, so a changed
> `OPENSEARCH_APP_PASSWORD` takes effect on the next deploy even with a volume.
>
> **Failed logins and refused requests** are logged as audit lines
> (`FAILED_LOGIN`, `MISSING_PRIVILEGES`) in the service's own logs. The
> `Authorization` header is never logged.
>
> The `-Dperformance_analyzer.*=false` flags disable the PerformanceAnalyzer plugin, which also tries to write to the data directory and floods the logs with `AccessDeniedException` errors on startup.
>
> **Heap is the bare minimum.** `-Xms512m -Xmx512m` is tight for OpenSearch 3.x under indexing load. If the reindexer logs `Connection refused` only _some_ ticks, the node is likely OOM-restarting — raise to `-Xms1g -Xmx1g` and give the service ≥2 GB RAM.
>
> **Private-network binding (IPv6).** Railway's private network is IPv6-only on legacy environments (and dual-stack on newer ones), but the stock OpenSearch image binds `network.host: 0.0.0.0` (IPv4 only). If `opensearch.railway.internal:9200` is refused/unreachable from `backend-django` or the reindexer, add `--set "network.host=::"` to the variables above and redeploy. See [Railway private networking](https://docs.railway.com/private-networking) and the Troubleshooting section.

**3. Clients.** Every service that talks to OpenSearch (`backend-django`
§4.6, `opensearch-reindexer` §4.7, `demo-user-cleanup` §4.8,
`opensearch-maintenance` §4.11) sets these four next to
`OPENSEARCH_HOST`/`OPENSEARCH_PORT`, as reference variables so each value
lives only on `opensearch`:

```bash
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_USERNAME=genos_app" \
  --set "OPENSEARCH_PASSWORD=\${{opensearch.OPENSEARCH_APP_PASSWORD}}" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}"
```

With `DJANGO_DEBUG=false` the api refuses to connect without TLS and the
login: the web server won't boot (`ImproperlyConfigured: OpenSearch
needs …`), and a cron fails on its first search call. `OPENSEARCH_CA_CERT`
is the only CA it trusts, and it checks that the certificate names the host
it dialled. `${{opensearch.RAILWAY_PRIVATE_DOMAIN}}` is
`opensearch.railway.internal` as long as the service is called `opensearch`,
which is the name `make-certs.sh` puts in the certificate. If you rename the
service, pass its new private domain as an extra argument to `make-certs.sh`
and rotate the three TLS variables.

**One-time dashboard step** (not scriptable via CLI):

`railway open` → `opensearch` → **Networking** — no public domain and no TCP
proxy. OpenSearch must only be reachable on the private Railway network
(`opensearch.railway.internal:9200`); the image refuses to boot if either is
attached. **No OpenSearch Dashboards in production:** it's for local
development only (docker-compose).

#### Cutover from the unsecured node (one-time, MIP-721)

The api change refuses to talk to an unsecured node, so the order matters:

1. Merge the genos-platform PR. Set step 1–2's variables on `opensearch`,
   remove `DISABLE_SECURITY_PLUGIN`, `DISABLE_INSTALL_DEMO_CONFIG`, `UID` and
   `GID`, switch its source to the Dockerfile above, and redeploy. Search is
   down from here until step 3.
2. Set the four client variables (step 3) on every client service. The code
   still deployed ignores the login and the CA, so its searches and cron runs
   fail until step 3. That's expected, and nothing is lost: the reindex in
   step 3 rebuilds everything from Postgres.
3. Merge the genos-api PR. Its deploy redeploys `backend-django`, and its
   pre-deploy `opensearch_setup` (§6) creates the index on the new node. Then run
   one full pass from the `backend-django` shell, as in §7:
   ```bash
   python manage.py opensearch_reindex
   ```
   A volume (below) doesn't carry anything across: the old node's data was
   readable without a login, so start the secured node empty.
4. Check one search from the app, and that the `opensearch` logs show no
   `FAILED_LOGIN` from our own services.

#### The persistent volume

**Production has one:** `opensearch-volume`, mounted at
`/usr/share/opensearch/data` (checked 2026-11-27 with `railway volume list`).
Add one to any new environment too.

OpenSearch data is a derived cache of Postgres, but **nothing rebuilds a wiped
index by itself.** Without a volume, a restart or redeploy of `opensearch`
loses the index. The next `opensearch-reindexer` run creates an empty one (its
entrypoint runs `opensearch_setup` first), and its incremental pass
(`--since-minutes 11 --catch-up`) brings back only recent changes. Older
content comes back only with a manual full reindex (§7).

**How to add it:**

1. Nothing to ship: the `opensearch` service already builds from genos-platform's `docker/opensearch/Dockerfile` (§4.4), whose entrypoint starts as root, `chown`s the data dir to the `opensearch` user (uid 1000), then drops privileges. That's what makes a volume usable — Railway mounts volumes owned by `root`, but the OpenSearch process runs as 1000, so without the chown the node dies on boot with `AccessDeniedException: /usr/share/opensearch/data/nodes`. (The old `UID=0`/`GID=0` + `chmod` recipe does **not** work: this image's process still runs as 1000.) The volume also keeps the security index, so each boot reloads users and roles from the image; a rotated password still takes effect.

2. `railway open` → `opensearch` → **Settings → Volumes → New Volume**
   - Mount path: `/usr/share/opensearch/data`
   - Size: start at 5 GB, resize later if needed

3. Redeploy `opensearch`. On boot the image's entrypoint chowns the freshly-mounted (root-owned) volume, so the node starts cleanly — confirm the logs reach cluster health `GREEN` with zero `AccessDenied`.

4. The new volume mounts **empty** over the previous ephemeral data, so the index starts empty. Repopulate once from the `backend-django` dashboard shell:
   ```bash
   python manage.py opensearch_setup     # creates index + alias, clears stale RagChunk
   python manage.py opensearch_reindex    # full pass
   ```
   (`opensearch_setup` clearing `RagChunk` on a fresh index is what lets the reindex re-push everything.)

With the volume attached, restarts and redeploys don't wipe the index — an OOM-restart or deploy comes back with its data intact, and the incremental cron only picks up what changed.

### 4.5 frontend

```bash
railway add --service frontend

railway variables --service frontend \
  --set "VITE_API_BASE_URL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/api/v2" \
  --set "VITE_API_DJANGO_BASE_URL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/api/v2" \
  --set "VITE_DJANGO_URL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}" \
  --set "VITE_MEDIA_ROOT_DJANGO=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/media" \
  --set "VITE_WS_BASE_URL=wss://\${{backend-flask.RAILWAY_PUBLIC_DOMAIN}}" \
  --set "VITE_COLLAB_URL=wss://\${{backend-collab.RAILWAY_PUBLIC_DOMAIN}}" \
  --set "VITE_VAPID_PUBLIC_KEY=BAw9moJxvztZmoIil3wuNr-q52xaUcwOlKfKc3F1WMvfjF_bi_Xf7HCIT3w2Td7BOTSw3zJvyUplp-coule3vAM" \
  --set "VITE_POSTHOG_KEY=phc_..." \
  --set "VITE_POSTHOG_HOST=https://us.i.posthog.com"

railway domain --service frontend

# Once the frontend domain exists, back-fill CORS on django + flask
railway variables --service backend-django \
  --set "CSRF_TRUSTED_ORIGINS=https://\${{frontend.RAILWAY_PUBLIC_DOMAIN}}" \
  --set "CORS_ALLOWED_ORIGINS=https://\${{frontend.RAILWAY_PUBLIC_DOMAIN}}"

railway variables --service backend-flask \
  --set "CORS_ORIGINS=https://\${{frontend.RAILWAY_PUBLIC_DOMAIN}}"
```

> `VITE_*` variables are baked into the bundle **at build time**. After changing any of them, you must redeploy the frontend. See §4.9 for which of these the v3 chat depends on.

**The command above is the first-provisioning form.** `${{frontend.RAILWAY_PUBLIC_DOMAIN}}` resolves to a `*.up.railway.app` name, which is the right value only until a custom domain exists. Once the frontend is served from `genosai.dev`, that origin is what `CORS_ORIGINS` must contain — re-running the command verbatim **replaces** the value (it does not append), so every browser at the apex is refused. Note the direction, because it is the opposite of a self-healing failure: by trap 2 below the value is read once at import, so the break lands **at** the next restart and then persists until someone sets the variable correctly *and* restarts again. Whether the `railway variables --set` itself triggers that restart is **not measured here** — assume it might, i.e. assume the break can be immediate. The custom-domain cutover therefore includes re-setting this variable.

**The live value on `backend-flask` is exactly one entry, the apex `https://genosai.dev` — not `www`, and not the sockets host itself.** Three probes against `app.genosai.dev`, all measured 2026-08-13/14:

1. The apex preflight returns `200` with `access-control-allow-origin: https://genosai.dev`, `access-control-allow-credentials: true` and `access-control-allow-methods: OPTIONS, GET, POST`.
2. `https://www.genosai.dev` and `https://app.genosai.dev` are both rejected `400` with **no** `access-control-*` headers — so neither is in the list.
3. `GET /health` with **no** `Origin` header returns `200`, `access-control-allow-origin: https://genosai.dev`, and `vary: Cookie` — **no `Vary: Origin`**.

Probe 3 is what pins the list to a single entry, and the reasoning matters because it is easy to get wrong. flask-cors 6.0.5 given an Origin-less request does **not** echo the whole list; it emits exactly one origin, the sorted-first one. Measured in the sockets image: `['https://genosai.dev']` → that origin with **no** `Vary`; `['https://genosai.dev','https://app.genosai.dev']` → `https://app.genosai.dev` **plus `Vary: Origin`**; `['https://zzz.example','https://aaa.example']` → `https://aaa.example` **plus `Vary: Origin`**. So the sizing signal is not the emitted value — it is the *presence* of `Vary: Origin`, which appears once more than one value is possible. Production emits no `Vary: Origin` and independently refuses `www.` and `app.`, so the list has one entry. (The three measurements are facts; "`Vary: Origin` ⇒ more than one possible value" is inference from flask-cors' behaviour, not something the probe proves directly. Re-derive it rather than trusting this snapshot.)

So "just add `www`" / "add the app host" is a deliberate edit, not a given — and every added origin costs a restart (below).

Four traps in how that value is parsed and matched, all invisible from the outside:

- **Exact string, no normalization.** `python-engineio` tests `origin not in allowed_origins`, so `https://genosai.dev/` (trailing slash, either in the config or in the request) and `https://Genosai.dev` (case) fail to match — reproduced against the pinned `python-engineio` 4.13.3 in the sockets image, 2026-08-13. A cosmetic typo is a total outage for that origin.
- **Import-time evaluation.** `Config.CORS_ORIGINS` is a class-body assignment in `genos-sockets/config/config.py`, evaluated once when the module is imported, so a `CORS_ORIGINS` change only takes effect on a **process restart**, which drops every live socket. Batch the change.
- **A whitespace-only value used to fail OPEN at the engine.io layer; it now fails closed (MIP-719).** `"  "` and `","` used to parse to `[]`, and `[]` is engineio's "CORS handling disabled" value: the origin guard was skipped and any origin was served (`200`, no `access-control-*` header, so browsers still blocked but non-browser clients were unrestricted; measured against `python-engineio` 4.13.3, 2026-08-13). The parser now treats them like unset, `["http://localhost:3000"]`, and since MIP-621 that stops the boot (§3.1), as does a list containing `*`.
- **`/health` is more permissive than `/socket.io/`.** The plain HTTP routes are handled by flask-cors, which matches the host case-**insensitively** (`https://Genosai.dev` → `200` + echoed header, verified against flask-cors 6.0.5 in the image, 2026-08-13), while engineio rejects it. A green `/health` CORS check does not prove sockets will connect.

> **Neither a callable nor a regex works as the *shared* value — the two consumers do not agree on matching.** `genos-sockets/app.py` passes the one `Config.CORS_ORIGINS` to **both** — `SocketIO(..., cors_allowed_origins=Config.CORS_ORIGINS, …)` and `CORS(app, resources={r"/*": {"origins": Config.CORS_ORIGINS}})` — so any clever value has to satisfy both. All measured in the sockets image (`python-engineio` 4.13.3, `flask-cors` 6.0.5), 2026-08-13/14:
>
> - **A callable** is supported natively by engineio, but flask-cors given a callable emits **no** `Access-Control-Allow-Origin` at all, with no error and a `200` status. Sockets keep connecting while every plain HTTP route silently stops sending the header.
> - **A regex string is the mirror-image failure, and it is worse.** flask-cors honours it, but engineio has **no regex branch** — `isinstance(str)` means one *literal* origin — so as the shared value a pattern like `https://.*\.genosai\.dev` makes `/socket.io/` answer a header-less `400` to **every** origin while `/health` still returns `200` + a correct header. That is a total, invisible socket outage that a browser can only report as a missing `Access-Control-Allow-Origin`.
> - Worse still, flask-cors compiles a `*`-containing entry as an **unanchored** regex: with `https://*.genosai.dev` configured, `/health` returns `200` + `Access-Control-Allow-Origin` + `allow-credentials` for `https://xgenosai.dev.evil.example`. A pattern that looks like a wildcard host is an origin bypass on the HTTP routes.
> - Case is also inconsistent: an entry `https://GENOSAI.dev` is matched case-**insensitively** by flask-cors (`/health` → `200` + a header for `https://genosai.dev`) and refused by engineio (`400`, header-less). A trailing slash or missing scheme is refused by both.
>
> **If a pattern is ever genuinely needed, the two consumers must be given separate values** — a pattern for flask-cors, an explicit literal list for `cors_allowed_origins`. Never one shared regex or callable.

### 4.6 backend-django — AI / search variables

#### 4.6.1 OpenSearch connection

Use a Railway reference variable so the service connection arrow appears in the canvas and the hostname resolves correctly inside the private network:

```bash
railway variables --service backend-django \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}" \
  --set "OPENSEARCH_PORT=9200" \
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_USERNAME=genos_app" \
  --set "OPENSEARCH_PASSWORD=\${{opensearch.OPENSEARCH_APP_PASSWORD}}" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}"
```

#### 4.6.2 OpenAI embeddings

Required for vector search (the chunker and the query embedding lane both call OpenAI). Without it, search falls back to keyword-only.

```bash
railway variables --service backend-django \
  --set "OPENAI_API_KEY=sk-..."
```

#### 4.6.3 Gemini (LLM for the agent loop)

**Option A — Gemini AI Studio API key (simpler)**

```bash
railway variables --service backend-django \
  --set "GEMINI_API_KEY=AIza..."
```

Get a key at <https://aistudio.google.com/apikey>. No GCP project or service account needed.

**Option B — Vertex AI (enterprise / GCP billing)**

```bash
# Encode your GCP service-account JSON (never commit the file itself)
SA_B64=$(base64 -i /path/to/gemini-sa.json | tr -d '\n')

railway variables --service backend-django \
  --set "GEMINI_USE_VERTEX=true" \
  --set "GEMINI_PROJECT=your-gcp-project-id" \
  --set "GEMINI_LOCATION=us-central1" \
  --set "GEMINI_MODEL=gemini-2.5-flash" \
  --set "GEMINI_SERVICE_ACCOUNT_FILE=/tmp/gemini-sa.json" \
  --set "GEMINI_SA_BASE64=$SA_B64"
```

The SA needs `roles/aiplatform.user`. The Dockerfile CMD decodes `GEMINI_SA_BASE64` to `/tmp/gemini-sa.json` at container start.

#### 4.6.4 Claude (optional alternate provider)

```bash
railway variables --service backend-django \
  --set "CLAUDE_API_KEY=sk-ant-..." \
  --set "CLAUDE_MODEL=claude-sonnet-5-5"
```

Leave `LLM_PROVIDER` unset to default to Gemini; set `LLM_PROVIDER=claude` to switch.

#### 4.6.5 Subscription tiers (AI quotas + resource limits)

Four tiers — `free` / `pro` / `max` / `enterprise` — control the
daily AI quotas AND the resource limits (monthly task/note creation
caps, message-history retention, per-file upload size) in one config
table. Full model, current numbers, team plans, and the ops runbook:
**[SUBSCRIPTION_TIERS.md](./SUBSCRIPTION_TIERS.md)** (canonical — the
table below is a summary of the live daily AI quotas only).

| Tier         | LLM asks / day | Web searches / day | Per-model / day     |
| ------------ | -------------- | ------------------ | ------------------- |
| `free`       | 20             | 10                 | 0–20 (Opus blocked) |
| `pro`        | 100            | 50                 | 20–100              |
| `max`        | 1000           | 500                | 200–1000            |
| `enterprise` | unlimited      | unlimited          | unlimited           |

Exact numbers live in `SEARCH_ENGINE["TIER_QUOTAS"]` in
`backend_django/apis/settings.py` (overridable per environment via the
`TIER_QUOTAS_JSON` env var). New users land on `free` automatically.

Set a user's PERSONAL tier with one command — this replaces the old
`grant` recipes for `unlimited_agent`, `paid_tier`, and `web_search`:

```bash
railway ssh --service backend-django \
  "python manage.py feature_access set-tier \
     --email user@example.com --tier pro"   # free | pro | max | enterprise
```

Set a TEAM's plan (one payer, every member inherits the plan as their
effective tier — see SUBSCRIPTION_TIERS.md for the resolution rules):

```bash
railway ssh --service backend-django \
  "python manage.py feature_access set-team-plan \
     --team-id <team-uuid> --plan pro"
```

Both commands are idempotent. Demoting is the same shape with a lower
tier/plan.

> `railway ssh`, not `railway run`: `DATABASE_URL` points at
> `postgres.railway.internal`, which a laptop can't resolve (see the note
> under Topology).

For the Tavily API key (required for the web search tool to work at all,
regardless of tier):

```bash
railway variables --service backend-django \
  --set "TAVILY_API_KEY=tvly-..."
```

#### 4.6.6 Optional tuning knobs

All have safe defaults. Only set if you want to override.

| Variable                       | Default   | Notes                                                                                                                                                                                                                                                                                                                                     |
| ------------------------------ | --------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `AGENT_MAX_STEPS`              | `5`       | Max tool calls per agent run                                                                                                                                                                                                                                                                                                              |
| `SESSION_MAX_PRIOR_TURNS`      | `3`       | Prior Q&A turns injected into multi-turn Spotlight context                                                                                                                                                                                                                                                                                |
| `SESSION_TTL_MINUTES`          | `30`      | Idle minutes before a Spotlight session expires                                                                                                                                                                                                                                                                                           |
| `RAG_USE_QUERY_REWRITE`        | `false`   | Expand queries into LLM-generated variants before retrieval                                                                                                                                                                                                                                                                               |
| `RAG_USE_RERANKER`             | `false`   | Enable LLM-as-judge reranking (~500 ms overhead per search)                                                                                                                                                                                                                                                                               |
| `RAG_FRESHNESS_HALF_LIFE_DAYS` | `90`      | Recency boost half-life in days (`0` = disabled)                                                                                                                                                                                                                                                                                          |
| `RAG_CHAT_CONTEXT_WINDOW`      | `2`       | Preceding messages folded into each chat chunk (requires reindex on change)                                                                                                                                                                                                                                                               |
| `AGENT_DISABLED_TOOLS`         | _(unset)_ | Comma-separated agent tool names to hide from the model (e.g. `search_web,create_task`) — the fail-open per-tool kill-switch. Unset disables nothing; unknown names are logged and ignored. See [`../spotlight/SPOTLIGHT_AGENT_CHANGE_SAFETY.md`](../spotlight/SPOTLIGHT_AGENT_CHANGE_SAFETY.md) §4.4 and [`ROLLBACK.md`](ROLLBACK.md) §1 |

#### 4.6.7 Rate limits (MIP-724)

Every authenticated endpoint has a per-user limit, and the expensive ones
have a tighter limit of their own. The defaults are sized to stop scripts,
not people. If real users start getting 429s, raise the rate with a
variable. Railway redeploys the service with it, and no code change is
needed. Rates are `N/s`, `N/min`, `N/hour` or `N/day`.

| Variable                  | Default      | What it limits                                                                              |
| ------------------------- | ------------ | ------------------------------------------------------------------------------------------- |
| `THROTTLE_USER_BURST`     | `1500/min`   | Every authenticated endpoint, per user. Sized above a sockets reconnect resync (~400 calls) |
| `THROTTLE_USER_SUSTAINED` | `20000/hour` | Every authenticated endpoint, per user                                                      |
| `THROTTLE_SEARCH`         | `120/min`    | `POST /api/v2/search/`                                                                      |
| `THROTTLE_AGENT`          | `30/min`     | Spotlight ask/decide (POST only)                                                            |
| `THROTTLE_AGENT_SUMMARY`  | `60/min`     | Note and thread summary panels                                                              |
| `THROTTLE_EXPORT`         | `5/hour`     | Account export                                                                              |
| `THROTTLE_INVITE`         | `200/hour`   | Team invites, counted **in addresses**, not requests (one request carries at most 50)       |
| `THROTTLE_BATCH_READ`     | `120/min`    | The task-dependency batch read                                                              |
| `PUBLIC_API_RATE`         | `120/min`    | Public API and MCP, per API key                                                             |

The sign-in, sign-up and password-reset limits are per IP and fixed in
`auth_views.py`. **They refuse (429, `Retry-After: 60`) while Redis is
unreachable**, so a Redis outage shows up as "try again shortly" on
sign-in. The other limits log `throttle.cache_unavailable` with the action
taken.

To see what is being refused, each 429 logs a `throttle.denied scope=…`
line. The per-scope counts are in the private-network Redis, so read
them from inside the container (`railway run` from a laptop can't reach
it):

```bash
railway ssh --service backend-django "python manage.py throttle_denials"              # last 24 h
railway ssh --service backend-django "python manage.py throttle_denials --hours 48"   # as far back as kept
```

#### 4.6.8 Internal and test accounts (MIP-2653)

Accounts the team made for itself (testing, demos of the real product, the fresh-user test) are
marked so they do not count as customers. The mark changes nothing the account can do. It is not
`is_demo`, which does.

```bash
railway ssh --service backend-django "python manage.py mark_internal_account <user_id> --reason '<why>'"          # dry run
railway ssh --service backend-django "python manage.py mark_internal_account <user_id> --reason '<why>' --apply"
# --unmark (with --apply) takes it off. The reason must not contain an email address.
```

| Where | A marked account |
| --- | --- |
| `agent_run_metrics` | left out; its LLM calls and estimated cost on one line |
| `ai_credit_report` | left out; its real cost and credits on one line |
| `ai_cost_report`, `ai_cost_dashboard` | **kept in every total** (the money is on the invoices and the budget alarm counts it); its share on its own line |
| `first_month_trial status` | not counted; its trials on one line |
| Web analytics (PostHog) | nothing sent, from the account's next sign-in or page load |

The run writes a `SecurityEvent` (`operator.internal_mark_changed`) and raises no
unlisted-command alert. The account sees that row in its own security log.

#### 4.6.9 The lowest supported app version (MIP-3562)

The Genos apps ask `GET /api/v2/app/versions/` (no sign-in) for the lowest version that still works,
and show **Update Genos** when they are older. One variable per app on `backend-django`, all empty
by default, which limits nobody.

| Variable                  | App     | Reads the list                                                                  |
| ------------------------- | ------- | ------------------------------------------------------------------------------- |
| `MIN_APP_VERSION_DESKTOP` | Desktop | Yes: at start, every 6 hours, and from the button on its Update Genos screen    |
| `MIN_APP_VERSION_IPHONE`  | iPhone  | Not yet (MIP-3485): setting it changes nothing until a build that asks is out   |
| `MIN_APP_VERSION_ANDROID` | Android | Not yet (MIP-3485)                                                              |

**Before raising one, check that the newer version can really be downloaded** by the people who
have the old one: released, at the place they get it from, and installable (for a phone app, live
in the store, not in review). An app below the limit cannot be used until it is updated.

1. Download the newer version the way a user would, and read its version number.
2. In the Railway dashboard, set the variable on `backend-django` to that number or an older one:
   `major.minor.patch`, 1 to 4 digits each, such as `0.2.0`. An app **below** it has to update; the
   same version or a newer one carries on. Railway redeploys the service.
3. Check the answer:

   ```bash
   curl -s https://api.genosai.dev/api/v2/app/versions/
   # {"desktop":{"minimum":"0.2.0"}}      nothing set: {}
   ```

An app with no limit is missing from the answer. A value in any other form (`v0.2.0`, `0.2`) sets
no limit, so a typing mistake stops nobody; the service logs one warning per process that names the
variable (`MIN_APP_VERSION_DESKTOP is not major.minor.patch`). The answer in step 3 is how to tell
that a value was taken.

**To undo,** empty the variable (or set the earlier number) and let the service redeploy. The answer
may be cached for a minute. An open desktop app sees the change at its next check: at once from the
button on the Update Genos screen (after that minute), otherwise within 6 hours or at the next start.
If a request fails, the app goes on as it was, so an outage never stops one that was working.

### 4.7 opensearch-reindexer (cron service)

The `backend-django` web service writes to Postgres only — it does not push to OpenSearch synchronously. A separate cron service handles incremental indexing every 10 minutes.

```bash
railway add --service opensearch-reindexer

railway variables --service opensearch-reindexer \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "ALLOWED_HOSTS=*" \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}" \
  --set "OPENSEARCH_PORT=9200" \
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_USERNAME=genos_app" \
  --set "OPENSEARCH_PASSWORD=\${{opensearch.OPENSEARCH_APP_PASSWORD}}" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}"
```

**Embedding provider — must match `backend-django`.** The reindexer writes _document_ vectors; `backend-django` embeds the _query_ at search time. If the two services use different embedding providers (or different models / dimensions), document and query vectors land in **different embedding spaces** and the semantic / k-NN lane returns noise — only the BM25 keyword lane keeps working. Env vars are **not** shared between services, so you must set the embedding config here too, identical to §4.6. Pick the variant matching `backend-django`:

```bash
# Vertex (gemini-embedding-001, 1536-dim — drops into the existing index, no recreate)
railway variables --service opensearch-reindexer \
  --set "EMBEDDING_PROVIDER=vertex" \
  --set "GEMINI_USE_VERTEX=true" \
  --set "GEMINI_PROJECT=your-gcp-project-id" \
  --set "GEMINI_LOCATION=us-central1" \
  --set "GEMINI_SERVICE_ACCOUNT_FILE=/tmp/gemini-sa.json" \
  --set "GEMINI_SA_BASE64=$SA_B64" \
  --set "SEARCH_EMBEDDING_BATCH_SIZE=1"   # gemini-embedding-001 accepts 1 input/request

# …or OpenAI
railway variables --service opensearch-reindexer \
  --set "EMBEDDING_PROVIDER=openai" \
  --set "OPENAI_API_KEY=sk-..."
```

> `$SA_B64` is the base64-encoded service-account JSON from §4.6.3 Option B (reuse the same shell session, or re-run the `base64` line). The SA needs `roles/aiplatform.user`. **`EMBEDDING_PROVIDER` defaults to `openai` when unset** — a reindexer with only `OPENAI_API_KEY` set keeps embedding via OpenAI even after `backend-django` is switched to Vertex, which is the most common cause of "the reindexer logs show OpenAI after I moved off it" (see Troubleshooting). After changing the provider, run a full reindex so every chunk is re-embedded under the new model.

**One-time dashboard step:** `railway open` → `opensearch-reindexer` → **Settings → Source**:

- Root Directory: `/`
- Config-as-code Path: `backend_django/railway-reindexer.toml`

The cron schedule (`*/10 * * * *`) and start command are defined in that toml file.

> **Railway does not run a cron on deploy.** The first run is the next
> schedule boundary — up to ten minutes here, and *never* if the schedule is
> below the five-minute floor (see Topology). So an empty log right after
> saving is not yet evidence of anything; an empty log twenty minutes later
> is. Use **Trigger** in the UI if you want a run now, but note that a manual
> run also masks a dead schedule — see the cron-floor warning.

### 4.8 demo-user-cleanup (cron service)

The sign-in page exposes a "Try with Demo User" button that provisions an isolated, fully-seeded throwaway account. `LogoutView` deletes the demo account when the user explicitly signs out, but users who close the tab without signing out leak rows. This cron sweeps any `is_demo=True` user older than 24 hours along with their team, bot peer users, all team-scoped data, and the matching OpenSearch chunks + `RagChunk` tracking rows.

```bash
railway add --service demo-user-cleanup

railway variables --service demo-user-cleanup \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "REDIS_URL=\${{Redis.REDIS_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "ALLOWED_HOSTS=*" \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}" \
  --set "OPENSEARCH_PORT=9200" \
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_USERNAME=genos_app" \
  --set "OPENSEARCH_PASSWORD=\${{opensearch.OPENSEARCH_APP_PASSWORD}}" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}"
```

> `REDIS_URL` must point at the **same** Redis instance backend-django uses.
> When this cron deletes a demo user it triggers `post_delete` signals on
> TeamMembers / MDMMembers / GMMembers / ProjectMembers in
> `origin/signals/cache_invalidation.py`, which `cache.delete(...)` the
> matching keys. Without a shared Redis connection here, backend-django
> would keep serving stale `team:my_teams:*` etc. for up to 60s after a
> sweep.

**One-time dashboard step:** `railway open` → `demo-user-cleanup` → **Settings → Source**:

- Root Directory: `/`
- Config-as-code Path: `backend_django/railway-demo-cleanup.toml`

The cron schedule (`0 3 * * *` — daily at 03:00 UTC) and start command are defined in that toml file. 03:00 UTC was chosen as a low-traffic window because the delete sweep enumerates every team-scoped table explicitly (most FKs use `SET_NULL`, several chat tables reference rows via bare `UUIDField` with no FK at all), so you don't want it competing with peak-hour queries.

To dry-run from a Railway shell first (no DB or OpenSearch changes):

```bash
python manage.py cleanup_demo_users --dry-run
```

To force an immediate purge of stale demos (e.g. before a planned demo session, or after an abandoned-tab spike):

```bash
python manage.py cleanup_demo_users --hours 1
```

> `OPENAI_API_KEY` is intentionally omitted — the cleanup command only deletes rows and OpenSearch chunks; it never embeds. If OpenSearch is unreachable when the cron fires, the Postgres side still cleans up; the leftover chunks will be filtered out at retrieval (Spotlight filters by `team_id`, so deleted-team chunks are never returned to a different demo).

### 4.9 V3 chat (unified messaging) variables

The unified-messaging chat — `/api/v3/...` REST on `backend-django` plus the
`/v3` socket namespace on `backend-flask` — is the **default production chat
surface**. There is no feature flag to turn it on; it reuses variables already
set in the sections above. This section just calls out which ones it depends on
and the two it does **not** need.

**Already set above — V3 relies on these being correct:**

| Variable           | Service                                 | V3 role                                                                                                                                                                                                                                                                               |
| ------------------ | --------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `VITE_DJANGO_URL`  | `frontend` (§4.5)                       | Django host root (**no `/api` suffix**) for every `/api/v3/...` call — channels, messages, attachment/inline upload, GM profile image. If unset, the client falls back to `VITE_API_BASE_URL` with its `/api/vN` suffix stripped, so keep `VITE_API_BASE_URL` correctly suffixed too. |
| `VITE_WS_BASE_URL` | `frontend` (§4.5)                       | The v3 socket connects to the **`/v3` namespace** on `backend-flask` (`io(VITE_WS_BASE_URL + "/v3")`). Point it at the Flask service (`wss://…`), same value the legacy socket uses.                                                                                                  |
| `DJANGO_BASEURL`   | `backend-flask` (§4.2)                  | The Flask `/v3` handlers call Django through this (`…/api/v2`) — e.g. GM-join approval (`POST /api/v2/gm/join/fromInbox/`) and activity emits.                                                                                                                                        |
| `JWT_SECRET_KEY`   | `backend-django` (§3)                   | Signs the token the `/v3` socket connection forwards; the api verifies it (backend-flask doesn't need it).                                                                                                                                                                            |

**Do NOT set these for the cutover:**

- **`VITE_USE_V3_CHAT`** (`frontend`) — _optional, leave unset._ It only
  registers the standalone `/v3` and `/v3/:channelId` **proof-of-life** demo
  routes (`V3ChatShell`); the production chat at `chat/*` already runs on the
  v3 backend regardless. Set it only if you want that separate demo surface.
- **`UNIFIED_MESSAGING_DUAL_WRITE`** (`backend-django`) — _leave unset
  (defaults `false`)._ It mirrored legacy chat writes into the unified schema
  **during** the migration. After the cutover the legacy chat write paths are
  gone, and the task-comment → PM-thread mirror runs on its own internal flag
  regardless, so enabling it does nothing useful.

> **Chat attachments depend on the media volume (§8).** The v3 inline-upload
> endpoint (`POST /api/v3/channels/{id}/uploads/`, used by the message editors
> for drag/paste/insert) and message attachments both write through Django's
> default storage to `MEDIA_ROOT`. Without the persistent volume from §8,
> uploaded images and files are wiped on every redeploy.

### 4.10 agent-judge-sampler (cron service)

F2 online judge sampling (SPOTLIGHT_QUALITY_ARCHITECTURE.md §F2). Every hour it
samples a deterministic fraction (`RAG_JUDGE_SAMPLE_RATE`, default 0.1) of
recently-completed, grounded `AgentRun`s that haven't been judged yet, scores
each with the LLM judge, and stores faithfulness / citation_precision /
completeness in `AgentRunJudgement` — the production quality trend the fixed
offline eval suite can't see. Idempotent (a run is judged at most once), bounded
by `--limit` per pass and by the sample rate; runs **off** the request path.

```bash
railway add --service agent-judge-sampler

railway variables --service agent-judge-sampler \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "ALLOWED_HOSTS=*" \
  --set "GEMINI_API_KEY=AIza..."
  # …or the Vertex set (GEMINI_USE_VERTEX / GEMINI_PROJECT / GEMINI_LOCATION /
  #    GEMINI_MODEL / GEMINI_SERVICE_ACCOUNT_FILE / GEMINI_SA_BASE64), matching
  #    whatever backend-django uses. Set CLAUDE_API_KEY + LLM_PROVIDER=claude
  #    instead to judge with Claude (a stricter grader).
```

> The judge calls `get_model_client()`, so this service needs the **same
> LLM-provider creds as `backend-django`** (and the same `GEMINI_MODEL` — the
> bare `gemini-3.1-pro` 404s; use `gemini-3.1-pro-preview` or `gemini-2.5-flash`).
> It does **NOT** need `OPENSEARCH_*` (sources are reconstructed from persisted
> `AgentStep` rows, not the index) or `OPENAI_API_KEY` (it never embeds).
> `RAG_JUDGE_SAMPLE_RATE` defaults to 0.1 in settings; override here to tune the
> sample rate (or set 0.0 to pause sampling without removing the service).

**One-time dashboard step:** `railway open` → `agent-judge-sampler` → **Settings → Source**:

- Root Directory: `/`
- Config-as-code Path: `backend_django/railway-judge-sampler.toml`

The cron schedule (`0 * * * *` — hourly) and start command are defined in that
toml file. To read the trend or page on drift (from a Railway shell, or wire a
second daily tick with `--alert` to fail and notify):

```bash
python manage.py agent_judge_sample --report          # day-by-day trend
python manage.py agent_judge_sample --report --alert   # exit 1 if recent half regressed vs prior
```

### 4.11 opensearch-maintenance (cron service)

Daily index maintenance. The chunk index is **update-heavy** — every
re-ingest of a changed chunk is a Lucene delete + re-add, and every purge
is a delete — so deleted docs accumulate inside segments, bloating disk
and slowing the k-NN lane (deleted vectors stay in each segment's HNSW
graph until a merge). This cron logs index health (docs / deleted ratio /
segments / disk) every run and issues
`_forcemerge?only_expunge_deletes=true` when the deleted share is ≥ 5%.
Full rationale + knobs: genos-docs
[`../search/OPENSEARCH_SYSTEM_OVERVIEW.md`](../search/OPENSEARCH_SYSTEM_OVERVIEW.md)
§Index maintenance.

```bash
railway add --service opensearch-maintenance

railway variables --service opensearch-maintenance \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "ALLOWED_HOSTS=*" \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}" \
  --set "OPENSEARCH_PORT=9200" \
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_USERNAME=genos_app" \
  --set "OPENSEARCH_PASSWORD=\${{opensearch.OPENSEARCH_APP_PASSWORD}}" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}"
```

> Like `demo-user-cleanup`, this job needs **no embedding or LLM keys** —
> it only reads index stats and triggers merges (`DATABASE_URL` is still
> required for Django to boot). It deliberately does **not** run
> `opensearch_setup`: when the index/alias is missing after an OpenSearch
> restart it logs a warning and exits 0 — recreation is the reindexer's
> job (§4.7).

**One-time dashboard step:** `railway open` → `opensearch-maintenance` →
**Settings → Source**:

- Root Directory: `/` (the `genos-api` repo)
- Config-as-code Path: `railway-opensearch-maintenance.toml` (repo root —
  see the Path note under Topology)

The cron schedule (`0 5 * * *` — daily 05:00 UTC, staggered after
demo-user-cleanup at 03:00 and agent-judge-sampler at 04:00) and start
command live in that toml. The start command runs through
`railway-opensearch-maintenance-entrypoint.sh` (a cron's `startCommand`
replaces the Dockerfile CMD — same pattern as §4.7/§4.10).

Manual runs (dashboard shell on `backend-django` — `railway run` can't
reach OpenSearch, §7):

```bash
python manage.py opensearch_maintain --dry-run   # health stats only, no merge
python manage.py opensearch_maintain --force     # merge even below the 5% threshold
```

---

### 4.12 AI cost meter + dashboards (env, then three cron services)

The cost meter (`AiSpendEvent` / `AiRequestCost`) writes one row per paid
provider call. Full design: [`AI_COST_METER.md`](AI_COST_METER.md).

#### Step 1 — turn the meter on (env only)

It ships **off** and collects nothing while off.

```bash
railway variables --service backend-django      --set "AI_COST_METER=true"
railway variables --service agent-judge-sampler --set "AI_COST_METER=true"
railway redeploy --service backend-django --yes
```

Those two are the services that make **priced** calls — the ask path and
the nightly judge. `opensearch-reindexer` makes only embedding calls,
which record as `unpriced` (exact units, zero yen), so turning it on adds
nothing to the total and a lot of noise to the Coverage section. Add it
later, when you want the embeddings billing line for reconciliation.

Leave `AI_MONTHLY_BUDGET_JPY`, `AI_REQUEST_MAX_JPY_MILLI` and
`AI_USER_DAILY_ALERT_JPY` at their `0` defaults until a week of real data
exists. A threshold guessed before measurement either cries wolf on day
one or never fires.

`AI_MONTHLY_BUDGET_JPY` and `AI_TEAM_MONTHLY_CEILING_USD` are not only alarms:
reaching either one **stops AI features softly** for the rest of the month (see
[the monthly soft stop](ai_usage_metering/AI_CREDIT_ENGINE.md)). Set the same
values on `backend-django` and `schedule-tick`.

**Look at it immediately, without any of the setup below:**

```bash
railway ssh --service backend-django \
  "python manage.py ai_cost_dashboard --days 7 --by-user --stdout" > ai_cost.html   # --by-user only with --stdout, never with --archive-dir
```

(`railway run` will not work — `DATABASE_URL` points at
`postgres.railway.internal`, unreachable from a laptop.)

> **`unattributed` should read clean.** Every paid surface binds a
> `spend_context()` since genos-api #173 — plain `/search/`, both summary
> endpoints, the judge cron, the `/decide/` resume leg and the post-run
> conversation embed included. A line appearing there now means a
> genuinely new entry point is missing a bind, and its `purpose` names
> the caller. (Before #173 a non-zero count was expected and meaningless,
> which is exactly why it had to be fixed before credits could charge
> anything.)

#### Step 2 — the GCS bucket (one-time)

Railway has no GCS FUSE volume, so the cron uploads over the API. It
authenticates with the **same service account Vertex already uses**
(`GEMINI_SA_BASE64` → `/tmp/gemini-sa.json`), which needs write access to
the bucket:

```bash
VARS=$(railway variables --service backend-django --kv)
PROJECT=$(printf '%s\n' "$VARS" | sed -n 's/^GEMINI_PROJECT=//p')
BUCKET="${PROJECT}-ai-cost-reports"

# The SA the cron will authenticate as — the same one Vertex uses.
GEMINI_SA_BASE64=$(printf '%s\n' "$VARS" | sed -n 's/^GEMINI_SA_BASE64=//p')
SA=$(printf '%s' "$GEMINI_SA_BASE64" | base64 -d \
      | python3 -c "import json,sys; print(json.load(sys.stdin)['client_email'])")

gcloud storage buckets create "gs://${BUCKET}" \
  --project "$PROJECT" --location asia-northeast1 \
  --uniform-bucket-level-access --public-access-prevention

gcloud storage buckets add-iam-policy-binding "gs://${BUCKET}" \
  --member "serviceAccount:${SA}" --role roles/storage.objectAdmin
```

**Retention and personal data (MIP-1791).** The archive is totals only: the
entrypoint does not pass `--by-user`, and the command refuses `--by-user` with
`--archive-dir`, because this bucket is outside Railway and account deletion
(which sweeps `AiSpendEvent`) never reaches old pages. Give the bucket a
lifecycle rule (delete after 400 days, plus a one-time purge of pages created
before the day after the api deploy that dropped `--by-user`); the file and the
exact command are in `genos-platform/infra/gcp/README.md` ("AI cost
dashboards"). Google Cloud Storage is a processor for these totals pages and for
Vertex; keep the privacy page's "Railway only" wording under counsel review.

**Keep that exact bucket name.** `genos-platform/infra/gcp/ai-cost-reports.tf`
already declares `${project_id}-ai-cost-reports`, so when GCP terraform is
resumed the bucket must be adopted rather than recreated:

```bash
terraform import google_storage_bucket.ai_cost_reports "$BUCKET"
```

Skip that and the next `apply` fails with _"bucket already exists"_.

The IAM grant needs no such care. Railway authenticates as
`gemini-api-service@…` while Cloud Run jobs use `genos-run@…`, and the
terraform uses `google_storage_bucket_iam_member`, which is **additive**
— it will not remove the binding you add here.

> Private on purpose: `--public-access-prevention` and uniform access.
> Pages written before MIP-1791 carried user ids and per-user spend; now they
> are totals only. Still never put them in the
> media volume — `serve_media` would expose them at a guessable URL.

#### Step 3 — the three cron services

Same image, one entrypoint, three windows. Each writes into its **own**
directory, because all three produce a `latest.html`:

| Service                     | Config path                              | Schedule (UTC) | Window                               |
| --------------------------- | ---------------------------------------- | -------------- | ------------------------------------ |
| `ai-cost-dashboard-daily`   | `railway-ai-cost-dashboard-daily.toml`   | `15 6 * * *`   | last 1 day                           |
| `ai-cost-dashboard-weekly`  | `railway-ai-cost-dashboard-weekly.toml`  | `30 6 * * 1`   | last 7 days                          |
| `ai-cost-dashboard-monthly` | `railway-ai-cost-dashboard-monthly.toml` | `45 6 1 * *`   | previous **complete calendar month** |

Monthly is `--last-month`, not "last 31 days": provider invoices are
calendar months, and reconciling against them is the ledger's purpose.

> 🚫 **Do not paste `GEMINI_SA_BASE64`.** It is a ~3,200-character single
> line, and hand-copying it into three services is how _both_ failures on
> the first deploy of these jobs happened: once a stray quote landed in
> `GEMINI_SERVICE_ACCOUNT_FILE`, and once the key arrived **1,024
> characters short**. The short one is the nasty case — the remaining
> length was still a multiple of 4, so `base64 -d` succeeded and wrote a
> fragment of the private key, and nothing complained until `json.load`.
> Pipe it instead, as below. Never retype it.

```bash
for CADENCE in daily weekly monthly; do
  railway add --service "ai-cost-dashboard-${CADENCE}"

  railway variables --service "ai-cost-dashboard-${CADENCE}" --skip-deploys \
    --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
    --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
    --set "DJANGO_DEBUG=false" \
    --set "JWT_SECRET_KEY=$JWT_SECRET" \
    --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
    --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
    --set "ALLOWED_HOSTS=*" \
    --set "AI_COST_METER=true" \
    --set "AI_COST_ARCHIVE_URI=gs://${BUCKET}/${CADENCE}" \
    --set "GEMINI_SERVICE_ACCOUNT_FILE=/tmp/gemini-sa.json"

  # The key itself, copied from the service where it already works —
  # never through the clipboard, never through the command line.
  railway variables --service backend-django --kv \
    | sed -n 's/^GEMINI_SA_BASE64=//p' | tr -d '\n' \
    | railway variable set --stdin GEMINI_SA_BASE64 \
        --service "ai-cost-dashboard-${CADENCE}" --skip-deploys
done
```

`tr -d '\n'` matters: `sed` emits a trailing newline, and `--stdin` takes
stdin verbatim.

**Verify before deploying anything** — one command, and it never prints
the secret:

```bash
for S in backend-django ai-cost-dashboard-daily ai-cost-dashboard-weekly ai-cost-dashboard-monthly; do
  V=$(railway variables --service "$S" --kv | sed -n 's/^GEMINI_SA_BASE64=//p')
  printf '%s len=%s sha=%s %s\n' "$S" "${#V}" "$(printf %s "$V" | shasum | cut -c1-8)" \
    "$(printf %s "$V" | base64 -d 2>/dev/null | python3 -c \
       "import json,sys; print('OK', json.load(sys.stdin)['client_email'])" 2>/dev/null || echo BROKEN)"
done
```

All four lines must show the **same length and the same hash**. A
differing hash is a corrupt copy, whatever it decodes to.

> **Better still, when you next touch this:** define `GEMINI_SA_BASE64`,
> `DJANGO_SECRET_KEY` and `JWT_SECRET_KEY` as Railway **shared variables**
> (dashboard → project **Settings → Shared Variables**) and reference them
> from each service. One copy to keep correct instead of four. The CLI
> cannot create shared variables, so it is a dashboard step; the pipe
> above is the CLI-only equivalent.

`AI_COST_METER=true` on these services matters even though they make no
LLM calls: the flag also gates **reading** the ledger, and a job with it
off renders the "meter is off" empty page instead of your data.

Since **genos-api #171** the entrypoint checks both of these before
Django starts — it decodes the key, parses it, prints the resolved
`client_email`, and refuses to run with a one-line message naming the
offending variable instead of a traceback from inside `google-auth`.

The destination is an env var rather than a value in the toml because the
bucket differs per environment and config-as-code is committed to the
repo. The entrypoint **refuses to run** when `AI_COST_ARCHIVE_URI` is
unset — a cron that silently writes its only output somewhere unexpected
is worse than one that does not run.

**One-time dashboard step**, per service: `railway open` → the service →
**Settings → Source** → Root Directory `/`, Config-as-code Path = the
toml from the table above.

#### Step 4 — verify without waiting for 06:15

```bash
railway redeploy --service ai-cost-dashboard-daily --yes   # a cron redeploy runs it once
gcloud storage cat "gs://${BUCKET}/daily/latest.html" | head -5
gcloud storage ls "gs://${BUCKET}/daily/"
```

Each run leaves two objects: `ai-cost-YYYY-MM-DD.html` (immutable) and
`latest.html`. **The date is the last day the report covers, not the day
it ran** — so the monthly job, firing on the 1st, produces a file stamped
with the last day of the month it describes.

Common first failures:

- `403` on upload → the service account is missing `objectAdmin` on the
  bucket (Step 2's second command).
- `404 The specified bucket does not exist` → `AI_COST_ARCHIVE_URI`
  points at a bucket that was never created, or at the wrong project.
- An empty page that says _"the meter is off"_ → `AI_COST_METER` is not
  set **on that cron service**.

### 4.13 Shadow credits (env only)

Phase 1 of the metering strategy. Computes what a customer _would_ be
charged and posts it to an immutable ledger, while the daily ask limits
stay authoritative and **nothing is shown to any user**. Full design:
[`ai_usage_metering/AI_CREDIT_ENGINE.md`](ai_usage_metering/AI_CREDIT_ENGINE.md).

Requires the meter — without `AI_COST_METER` there is no rollup to
derive a charge from, and the flag does nothing.

```bash
railway variables --service backend-django      --set "AI_CREDITS_SHADOW=true"
railway variables --service agent-judge-sampler --set "AI_CREDITS_SHADOW=true"
railway redeploy --service backend-django --yes
```

Same lockstep rule as the meter, and the same reason: a service posting
charges while the crons do not produces a ledger that disagrees with
itself about which spend was billable.

Read it after a few days:

```bash
railway ssh --service backend-django "python manage.py ai_credit_report"
```

The **Plans** section is the whole point — who would have crossed
50/80/100% of their allowance, and the day it ran out.

Leave the escalation levers alone at first. Over a monthly ceiling
always logs a WARNING; these two act on it and both default off:

```bash
# only after reading `ai_cost_report --by-user`
railway variables --service backend-django --set "AI_CEILING_ROUTE_CHEAPEST=true"
railway variables --service backend-django --set "AI_CEILING_PAUSE=true"       # strongest
```

`AI_CEILING_PAUSE` 429s new asks. The strategy is explicit that blocking
a genuine early user costs more than their spend does — the intended
response to someone hitting a ceiling is a manual grant
(`ai_credit_grant --user … --reason … --actor …`) and a conversation.

> ⚠️ The per-account ceiling VALUES (¥150/600/1,500/3,000) are **not**
> env vars — they live in `genos-api/apis/credit_policy.yaml`, versioned
> and fingerprinted with the rest of the commercial numbers. Changing a
> customer's limit is a code review, deliberately.

### 4.14 Making credits the customer's limit (Phase 2)

This is a **commercial act**: it changes what a customer is allowed to
do. Everything below §4.13 is measurement; this is enforcement.

```bash
railway variables --service backend-django      --set "AI_CREDITS_AUTHORITATIVE=true"
railway variables --service agent-judge-sampler --set "AI_CREDITS_AUTHORITATIVE=true"
railway redeploy --service backend-django --yes
```

Requires `AI_CREDITS_SHADOW` (§4.13) — the code refuses to enforce
without it, because with no ledger being written every balance reads
full forever.

**No frontend deploy is needed.** The UI switches on the payload: the
API starts returning a `credits` block and the client renders a balance
instead of ask counts. That also means it reverts cleanly — unset the
variable and the daily rows come back.

What changes for users the moment you flip it:

- the limit becomes their monthly credit balance (Free 10 / Core 40 /
  Pro 100 / Max 200);
- per-model daily caps and the web-search daily cap stop applying;
- Free keeps a quiet daily circuit breaker as abuse protection only.

Before flipping, read the shadow evidence you have been collecting:

```bash
railway ssh --service backend-django "python manage.py ai_credit_report"
```

The **Plans** section answers the question that matters — how many
users would already have hit 100% of their allowance, and on what day
of the month. If that number is uncomfortable, change the allowances
in `credit_policy.yaml` _before_ the flip, not after: entitlements are
fingerprinted, so a change afterwards splits your data into two
regimes.

> ⚠️ Rolling back is `AI_CREDITS_AUTHORITATIVE=false`, and it is
> immediate — but **posted charges are never unwound** (the ledger is
> append-only by design). A user charged during an authoritative window
> keeps that history. Use `ai_credit_grant --user … --credits … --reason
…` to make someone whole rather than trying to erase it.

### 4.15 agent-digest — RETIRED (MIP-1968, 2026-11-22)

The proactive Genos digest was decommissioned (Ken's decision, 2026-11-22: every AI
operation uses credits, and the digest was 64% of AI spend while charging none). The
code (`manage.py agent_digest`), `railway-agent-digest.toml`, the entrypoint and the
`agent-digest` entry in `.railway/railway.ts` are gone. Digest Inbox items (type 6)
already delivered stay readable; the columns `digest_enabled` / `digest_last_sent_at`
stay unused.

**Production steps (need an operator's go; the config file is a `partial = "crons"`
plan, which does NOT delete a service that has been removed from it):**

1. Stop the schedule first, before the API deploy that removes the command (an hourly run
   of a missing command fails silently once its heartbeat is no longer watched):
   `railway open` → `agent-digest` → Settings → remove the cron schedule.
2. Deploy genos-api (this change). Then delete the `agent-digest` service in Railway
   (dashboard, or `railway config plan` / `apply` after adding an explicit delete), and its
   `AGENT_DIGEST_TWO_TIER` variable if it was set on `backend-django`.
3. Check: `railway service list` shows no `agent-digest`; `CronHeartbeat` row
   `agent-digest` is ignored by the stale check (it only reads names in `CRON_SCHEDULES`).

### 4.16 email-notify (cron service) — the notification email coalescer

The email notification channel's sender
([`EMAIL_NOTIFICATIONS.md`](./EMAIL_NOTIFICATIONS.md); genos-api
#239–#244). Every 5 minutes it drains the `EmailNotificationEvent`
outbox: at most **one batched email per user per pass**, and only when
the user has been away ≥10 min, has no visible tab, the source items are
still unread, no email went out inside the 30-min cooldown, and the
address isn't on the bounce/complaint suppression list.

**The whole channel is dark until `EMAIL_NOTIFICATIONS_ENABLED=true`** —
on backend-django (gates the outbox _enqueue_) AND on this service
(gates the _send_). Flip prod only after the Resend webhook (§4.16b) is
configured; the notification channel shares the transactional mails'
domain reputation, and mailing bounced addresses burns it.

```bash
railway add --service email-notify

railway variables --service email-notify \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "REDIS_URL=\${{Redis.REDIS_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "DJANGO_DEBUG=false" \
  --set "ALLOWED_HOSTS=*" \
  --set "EMAIL_BACKEND=anymail.backends.resend.EmailBackend" \
  --set "RESEND_API_KEY=re_..." \
  --set "DEFAULT_FROM_EMAIL=Genos <noreply@yourdomain>" \
  --set "FRONTEND_BASE_URL=https://<frontend-host>" \
  --set "API_PUBLIC_BASE_URL=https://<API host, e.g. api.example.com>" \
  --set "EMAIL_NOTIFICATIONS_ENABLED=true"
```

> ⚠️ **Redis is load-bearing here**, not optional: presence lives in it.
> Without Redis every user looks "away" and gets emailed **while
> actively using the app**. (Read-state suppression softens it, but do
> not run this cron Redis-less.)
>
> ⚠️ **`DJANGO_SECRET_KEY` must be byte-identical to backend-django's.**
> Unsubscribe links are `django.core.signing` tokens minted by this
> service and verified by backend-django — a drifted key means every
> footer link 400s. Smoke-test by clicking a real footer link from a
> staging email.
>
> ⚠️ **`API_PUBLIC_BASE_URL` is the API host, NOT the frontend host.**
> This one bit us in production: set to the frontend origin, every
> notification email shipped an unsubscribe link that returned
> `200 + index.html` — the SPA answers _every_ path — so the link opened
> the app instead of the unsubscribe page, and the RFC 8058 one-click
> POST that Gmail/Apple send never reached Django. Nothing errors; only
> deliverability suffers. Use the host that serves
> `/api/v2/email/unsubscribe/` (e.g. `https://api.example.com`), and
> verify with a bad token — the API host must answer **400 with the
> bilingual unsubscribe page**, not 200 with the SPA shell:
>
> ```bash
> curl -s -o /dev/null -w "%{http_code}\n" \
>   "https://api.example.com/api/v2/email/unsubscribe/badtoken/"   # want 400
> ```
>
> `manage.py check` now warns (`origin.W001` unset / `origin.W002`
> same-as-frontend) whenever the channel is enabled, so a wrong value
> shows up in the deploy and cron logs.
>
> Unset is silent-degrade by design: emails go out **without**
> unsubscribe links/headers rather than with broken ones.

**One-time dashboard step:** Settings → Source → Root Directory `/`
(the split `genos-api` repo), Config-as-code Path
`railway-email-notify.toml`. Schedule (`*/5 * * * *`) and start command
live in the toml.

Verify from backend-django (which has every variable):

```bash
railway ssh --service backend-django \
  "python manage.py email_notify_tick --dry-run"
```

Expected: `email tick — sent=N skipped_presence=… skipped_cooldown=…
failed=0 (of K due users)`, or `email tick — nobody due.` (normal on a
quiet system — enqueue only starts once the flag is on for
backend-django too).

#### 4.16b Resend webhook (bounce/complaint suppression) — REQUIRED before prod

At resend.com → Webhooks → Add: endpoint
`https://<backend-django-host>/api/v2/email/anymail/resend/tracking/`,
events **email.bounced** + **email.complained**. Copy the signing secret
and set it on **backend-django** (the webhook receiver):

```bash
railway variables --service backend-django \
  --set "ANYMAIL_RESEND_SIGNING_SECRET=whsec_..."
```

Bounces suppress the address for notification email; complaints also
flip the user's `email_enabled` off. Transactional mails (password
reset etc.) deliberately ignore the suppression list.

### 4.17 email-digest — RETIRED (MIP-1979, 2026-11-22)

The daily unread-summary email was decommissioned (Ken's decision, 2026-11-22: "I don't
need the daily email summary at all"). `manage.py email_digest`, `railway-email-digest.toml`,
its entrypoint, the digest email templates (en, ja), the `/user/preferences/digest/`
endpoint, the Settings toggle and the `email-digest` entry in `.railway/railway.ts` are gone.
Per-event notification email (§4.16), verification, reset and invitation mail are unchanged.
The columns `email_digest_enabled` / `email_digest_last_sent_at` stay unused (no migration);
an old "digest"-scope unsubscribe link in a mail already sent still works.

**Production steps (need an operator's go; the config file is a `partial = "crons"`
plan, which does NOT delete a service that has been removed from it):**

1. Stop the schedule first, before the API deploy that removes the command (an hourly run
   of a missing command fails silently once its heartbeat is no longer watched):
   `railway open` → `email-digest` → Settings → remove the cron schedule (or delete the service).
2. Deploy genos-api (this change). Then delete the `email-digest` service in Railway if it
   is still there.
3. Check: `railway service list` shows no `email-digest`; the `CronHeartbeat` row
   `email-digest` is ignored by the stale check (it only reads names in `CRON_SCHEDULES`).

### 4.18 webhook-deliver (cron service) — outbound webhook delivery

The public API's outbound half
([`PUBLIC_API.md`](./PUBLIC_API.md); genos-api #263/#264). Every minute
it drains the `WebhookDelivery` outbox: claims due rows atomically,
POSTs each to its customer endpoint with an HMAC signature, and either
marks it sent or schedules an exponentially backed-off retry (1m, 2m,
4m, 8m, 16m, then FAILED). An endpoint that fails 10 times in a row is
disabled so a dead URL stops consuming cron budget.

Every minute rather than every five: a webhook landing a minute after
the event is useful, five minutes after is a batch job. Retries carry
their own backoff, so the tick rate never hammers a failing endpoint.

Unlike §4.16 this service needs **no Redis** (it never consults
presence), **no email variables**, and **no LLM/Vertex variables** — it
signs and POSTs, nothing else.

```bash
railway add --service webhook-deliver

railway variables --service webhook-deliver \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "ALLOWED_HOSTS=*" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>"
```

> ⚠️ **`FIELD_ENCRYPTION_KEYS` is load-bearing here.** (A service set up
> before MIP-618 holds it as `OAUTH_TOKEN_ENCRYPTION_KEY`, still read when
> the new name is unset; check whichever one it has.) It is not only for
> OAuth: webhook signing secrets are Fernet-encrypted at rest with the same key (`services/crypto.py`), so
> this cron must be able to _decrypt_ them to sign anything. It must be
> **byte-identical to backend-django's** — backend-django encrypts the
> secret when the endpoint is created, this service decrypts it on every
> delivery.
>
> Get the failure mode right in your head, because it is not the obvious
> one. **Unset** → since MIP-618 the run fails at start, before claiming a
> row, so every tick is a red cron run and the outbox simply waits.
> **Drifted** (a different valid Fernet key, or one key dropped from the ring
> before `rotate_field_keys` finished) → the run claims rows, and a decrypt
> that raises `InvalidToken` is handled **per endpoint**. That endpoint's
> rows go back to `PENDING`, held for 15 minutes, and the run logs one
> `ERROR` naming the endpoint id (never the secret), so the cron run is red.
> The hold does not spend an attempt or count against the endpoint's
> consecutive failures, so a key mistake never lands rows in `FAILED` or
> disables a customer's endpoint; once the key is right the rows are
> delivered. Other endpoints in the same pass are unaffected (MIP-761). If
> the whole ring has drifted, every endpoint is held and nothing is
> delivered, which is the same outage as before, now visible as one ERROR
> per endpoint instead of a crash. Either way nothing is silently
> mis-signed: deliveries just wait until the keys match.
>
> **Verify by comparing key FINGERPRINTS across the two services.**
> Two earlier versions of this section suggested
> `railway ssh --service webhook-deliver "… --dry-run"`. Neither works,
> and it is worth knowing why, because both failure modes are silent:
>
> 1. **You cannot `railway ssh` into a cron service.** It only has a
>    container while it is running, so the command errors with
>    `Connection … closed by remote host` regardless of configuration.
> 2. **`--dry-run` never touches the key.** It counts due rows and
>    returns _before_ the send loop, which holds the only
>    `endpoint.secret` decrypt — so it prints `0 delivery(ies) due` just
>    as happily with the key missing or wrong.
>
> This check works on a stopped cron and actually compares the thing
> that matters, without printing the secret:
>
> ```bash
> FP='import hashlib,os; k=os.environ.get("FIELD_ENCRYPTION_KEYS") or os.environ.get("OAUTH_TOKEN_ENCRYPTION_KEY",""); \
> print("SET" if k else "UNSET", hashlib.sha256(k.encode()).hexdigest()[:12] if k else "-")'
>
> railway ssh --service backend-django "python -c '$FP'"
>
> railway variables --service webhook-deliver --kv | grep -E '^(FIELD_ENCRYPTION_KEYS|OAUTH_TOKEN_ENCRYPTION_KEY)=' | head -1 \
>   | cut -d= -f2- | tr -d '\n' | shasum -a 256 | cut -c1-12
> ```
>
> The two 12-character digests must be identical. `UNSET`, or two
> different digests, is the misconfiguration above.
>
> To confirm the crypto path itself end to end — run on backend-django,
> which shares the key and the image, and saves nothing:
>
> ```bash
> railway ssh --service backend-django "python manage.py shell -c \
>   \"from origin.models.common.webhook_models import WebhookEndpoint, generate_secret
> e = WebhookEndpoint(url='https://example.com/x', events=[]); raw = generate_secret()
> e.set_secret(raw); print('round-trip:', 'OK' if e.secret == raw else 'MISMATCH')\""
> ```

**One-time dashboard step:** Settings → Source → Root Directory `/`
(the split `genos-api` repo), Config-as-code Path
`railway-webhook-deliver.toml`. Schedule (`*/5 * * * *`) and start command
(with `--drain-seconds 240`, four one-minute passes per run) live in the
toml. This service also shipped with `* * * * *` and so never ran on its own
either — see the cron-floor warning under Topology.

**Nothing is queued until somebody creates an endpoint**, so a brand-new
deployment correctly reports `0 delivery(ies) due` forever until a team
adds one through Settings → Developer. That is not a misconfiguration —
distinguish it from the failure above by whether the command _raises_.

Health check once endpoints exist, from backend-django (which has every
variable):

```bash
railway ssh --service backend-django "python manage.py shell -c \"
from origin.models.common.webhook_models import WebhookDelivery as D
from django.db.models import Count
print(dict(D.objects.values_list('status').annotate(n=Count('id'))))
print('disabled endpoints:',
      __import__('origin.models.common.webhook_models', fromlist=['x'])
      .WebhookEndpoint.objects.filter(is_active=False).count())
\""
```

Status codes are `0 PENDING / 1 SENDING / 2 SENT / 3 FAILED`. A growing
`3` with disabled endpoints means customer URLs are down — which is
their problem, not ours, and deliberately does **not** red this cron
(see below). A growing `3` with _no_ disabled endpoints, or a `1` that
never drains, is ours.

> **Why a customer's broken endpoint does not fail the cron run.**
> `CronCommand` exits non-zero if anything logs at ERROR — that is its
> whole purpose (§4.7). A 500 from someone else's server logged at ERROR
> would turn every flaky integration into a red cron and train everyone
> to ignore the alert, so delivery failures log at **WARNING**. Same
> precedent as email-notify's transient-mail branch. ERROR stays
> reserved for _our_ failures.

### 4.19 reminder-tick (cron service) — message + to-do reminders

Fires the reminder rows whose time has come — `MessageReminder` ("remind me
about this message in 3 hours" — genos-api #308,
[`../chat/message-reminders.md`](../chat/message-reminders.md)) and
`ToDoItemReminder` ("remind me about this to-do at 3pm" —
[`../chat/todo-reminders.md`](../chat/todo-reminders.md)). Each pass takes
the due rows of **both** kinds, files an Inbox item in the **Activities** tab
for each, and web-pushes the person who asked for it.

The to-do kind needed **no new service**: it was deliberately added to this
command rather than given a cron of its own, precisely because of the silent
failure described next — one service to exist is one service to notice. If
this service is already deployed, there is nothing to do here for it.

> ⚠️ **Until this service exists, setting a reminder appears to work and
> then nothing whatsoever happens.** This is the one cron whose absence is
> completely silent, and it shipped that way: the feature reached
> production before the service existed, and the first report was a user
> who got no push _and_ no inbox card. Both halves of the delivery are
> this cron's work, so there is nothing left to half-succeed — the
> `MessageReminder` row just sits there, pending, for as long as the
> service is missing. (`GET /api/v3/reminders/` now logs a WARNING when it
> sees rows more than 10 minutes past their time, which is the only signal
> that exists when the tick is not running at all.)

**Every minute is the product — but the schedule can't say so.** The
shortest preset is 20 minutes, so a genuinely five-minutely tick would make
"remind me in 20 minutes" up to 25% late. Railway's floor is five minutes
regardless (see the cron-floor warning under Topology), so the resolution
comes from the command instead: `cronSchedule = "*/5 * * * *"` with
`--drain-seconds 240`, which runs four one-minute passes inside one
container. The query is one indexed lookup over a partial index that is
empty on most passes, so this is cheap to run either way.

> ⚠️ **This service shipped with `* * * * *` and therefore never ran on its
> own.** It is the reference case for the cron-floor warning above: the
> deploy was green, the logs were empty, and one manual **Trigger** made it
> appear to work until the next deploy. Symptom from the user's side is
> identical to the service not existing at all — reminders set fine and then
> nothing happens. If you are debugging that, check the schedule in the toml
> *before* the VAPID triple below.

Needs **no Redis** (it deliberately ignores presence — a reminder reaches
you even at your desk) and **no LLM/Vertex or email variables**. It does
need the VAPID triple, for the reason in the warning below.

```bash
railway add --service reminder-tick

railway variables --service reminder-tick \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "DJANGO_DEBUG=false" \
  --set "ALLOWED_HOSTS=*" \
  --set "WEBPUSH_VAPID_PUBLIC_KEY=<same value as backend-django>" \
  --set "WEBPUSH_VAPID_PRIVATE_KEY=<same value as backend-django>" \
  --set "WEBPUSH_VAPID_ADMIN_EMAIL=<same value as backend-django>" \
  --set "WEBPUSH_MEDIA_BASE_URL=<same value as backend-django>" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>"
```

> `FIELD_ENCRYPTION_KEYS` and `BLIND_INDEX_KEYS` as in §4.15: required
> (§3.2), and with VAPID set the run checks the keyring at start.
>
> ⚠️ **Same silent VAPID triple as §4.15**, with a sharper edge here: a
> reminder without a push is a reminder that arrives only if the user
> happens to open their Inbox, which defeats the point. The service runs
> green either way. Check it:
> `railway variables --service reminder-tick --kv | grep WEBPUSH`.
>
> `WEBPUSH_MEDIA_BASE_URL` is cosmetic (the sender's avatar on the push
> card; the app icon is used without it), but copy it anyway so the card
> matches every other notification.

**One-time dashboard step:** `railway open` → `reminder-tick` →
**Settings → Source**:

- Root Directory: `/` (the split `genos-api` repo)
- Config-as-code Path: `railway-reminder-tick.toml` (repo root — no
  `backend_django/` prefix; see the Topology path note)

The schedule (`*/5 * * * *`) and start command (with `--drain-seconds 240`)
live in that toml.

#### Verify without waiting a minute (and flush a backlog)

`backend-django` shares the image and the variables, so it can run the
same command by hand. This is also the recovery lever: reminders that came
due while the service was missing are still pending, and one manual pass
delivers all of them, oldest first.

```bash
# 1. What is due right now? Delivers nothing.
railway ssh --service backend-django \
  "python manage.py message_reminder_tick --dry-run"

# 2. Deliver it for real (identical to what the cron runs).
railway ssh --service backend-django \
  "python manage.py message_reminder_tick"

# 3. Then let the cron take over.
railway redeploy --service reminder-tick --yes    # optional: one real tick
```

Expected output — **one line per reminder kind**, since this single command
drains both (that is deliberate: a second cron service would be a second way
for a whole feature to fail silently):

```
message_reminder: N fired, M skipped (of K due, oldest Ss late)
todo_reminder:    N fired, M skipped (of K due, oldest Ss late)
```

Reading the result:

- `0 fired (of 0 due)` → **normal**. Most passes have nothing to do; that
  is what a per-minute drain over an empty index looks like. A scheduled run
  repeats the pair four times with a ` [pass 1]`…` [pass 4]` suffix on each
  line, one pass per minute of its window. A hand-run prints no suffix
  (`--drain-seconds` defaults to 0), so it looks exactly like the block
  above — deliberately, since that is the output this runbook tells you to
  read.
- `oldest` growing into the hundreds of seconds, tick after tick → the
  cron is not keeping up (or is not running). Past 10 minutes the command
  logs a WARNING of its own.
- `skipped` counts reminders that were retired at the last moment rather
  than failing: the message was deleted, or the user had already unflagged
  or completed it (for a to-do: the row was deleted or ticked off). Not an
  error — see the three invariants in
  [`../chat/message-reminders.md`](../chat/message-reminders.md) and
  [`../chat/todo-reminders.md`](../chat/todo-reminders.md).
- Inbox card appears but no push → the VAPID triple above.
- Push arrives but the Inbox list does not update until a reload → **was
  expected, and is now a bug.** This cron still has no socket connection to
  announce anything (same as the retired digest, §4.15) — that part is unchanged and
  unfixable from here, because genos-sockets has no HTTP ingress and the
  `wsType: "inbox"` event is relayed by the client whose request created the
  item. What changed is that the *client* now closes the gap: the reminder
  sweep timer and an arriving push each trigger a delta sync
  (`useInboxResync`). See
  [`../chat/message-reminders.md`](../chat/message-reminders.md) §Live
  delivery.
- No push AND no card, on one device only, while another device on the same
  account gets both → that device's push subscription, not this cron. A
  subscription can be silently dead (server-pruned on 404/410, or 403-ing
  since a VAPID rotation) and the browser still reports a healthy one. Since
  the fix above, the page raises its own notification regardless and
  re-asserts the subscription on tab-visible, so this should self-heal within
  one sitting — if it doesn't, check `WEBPUSH_VAPID_PUBLIC_KEY` here against
  the frontend's `VITE_VAPID_PUBLIC_KEY`.

Health check, from backend-django:

```bash
railway ssh --service backend-django "python manage.py shell -c \"
from origin.services.message_reminders import due_reminders
from origin.models.chat.unified_models import MessageReminder as R
print('pending:', R.objects.filter(fired_at=None, cancelled_at=None).count())
print('due now:', len(due_reminders()))
print('fired  :', R.objects.exclude(fired_at=None).count())
\""
```

A `due now` that stays above zero across two checks a minute apart is the
signal that nothing is firing them.

To pause the feature without deleting anything, remove the cron schedule
in the dashboard. Reminders keep accruing and will all fire when it comes
back, so pause it for minutes, not days.

### 4.20 ops-alert-tick (cron service) — alerts to Ken (MIP-772)

Every five minutes it mails whatever needs a person to `OPS_ALERT_EMAIL`,
through Resend, all waiting alerts in one message:

- `alert.*` security events (data exports, bursts of refused requests);
- a cron that failed, or hasn't succeeded for longer than its schedule
  allows (every cron records a heartbeat through `--heartbeat <service>` in
  its toml);
- a burst of 5xx from backend-django;
- an OpenSearch certificate within 30 days of expiry.

Each incident is mailed once, with a link to its section of
[`ALERTS.md`](ALERTS.md), which also says what to do about each one.

It can't report its own death, so genos-frontend's `uptime` GitHub workflow
checks on it from outside Railway (below), along with the four public hosts.
That workflow's failed runs are the other half of the alert channel.

> ⚠️ **Until this service exists, nothing is mailed, and nothing says so.**
> The rows pile up in `OpsAlert`. Once it runs, the first tick mails the
> whole backlog in one email.

Needs **no Redis** and **no LLM/Vertex variables**. For the certificate
check it makes one TLS handshake with `opensearch` and logs in to nothing,
so it takes the OpenSearch host and CA but no username or password.

```bash
railway add --service ops-alert-tick

railway variables --service ops-alert-tick \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "DJANGO_DEBUG=false" \
  --set "ALLOWED_HOSTS=*" \
  --set "OPS_ALERT_EMAIL=<Ken's address>" \
  --set "EMAIL_BACKEND=anymail.backends.resend.EmailBackend" \
  --set "RESEND_API_KEY=<same value as backend-django>" \
  --set "DEFAULT_FROM_EMAIL=<same value as backend-django>" \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}" \
  --set "OPENSEARCH_PORT=9200" \
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}" \
  --set "LOG_FORMAT=json"
```

> ⚠️ **`OPS_ALERT_EMAIL` unset fails the run** while alerts wait
> (`N alert(s) waiting and OPS_ALERT_EMAIL is not set on this service`), and
> the outside probe then sees the tick fail. That's on purpose: alerts
> nobody receives are worse than a red cron.
>
> Without the OpenSearch variables, the run passes but prints
> `Not checked: OpenSearch certificates: …`, and the certificates go
> unwatched.

Tuning (optional; the defaults are what ALERTS.md describes):

| Variable | Default | Set on | Means |
| --- | --- | --- | --- |
| `OPS_CERT_WARN_DAYS` | `30` | `ops-alert-tick` | Days before an OpenSearch certificate's expiry to alert. |
| `OPS_5XX_BURST` | `10` | `backend-django` | 5xx responses in one minute that make a burst. 501 and 503 aren't counted. |
| `SECURITY_FORBIDDEN_BURST` | `20` | `backend-django` | 403s in one minute from one caller that make a burst. |
| `OPS_RUNBOOK_URL` | genos-docs `operations/ALERTS.md` on `main` | `ops-alert-tick` | The page each alert links to. |

**No dashboard step for the schedule.** The schedule (`*/5 * * * *`), start
command (`sh /app/railway-ops-alert-tick-entrypoint.sh --heartbeat ops-alert-tick`)
and restart policy (never) are defined in genos-api `.railway/railway.ts`
(MIP-857; see the note under *Topology*). A new service cannot be given a
Config Path, so do not try: without a schedule and start command it runs as a
web server and dies on `ALLOWED_HOSTS contains '*' on the web server`. That
error is not a variable problem, so don't change `ALLOWED_HOSTS` or add
OpenSearch credentials to silence it. Create the service (`railway add` and the
variables above), add its block to `railway.ts`, then `railway config plan` and
`railway config apply`.

**Every other cron must be redeployed once** with genos-api #406 or later,
because that's what puts `--heartbeat <service>` into its start command.
A cron still on an older deployment has no heartbeat, so it isn't watched.
Each one gets a row on its first run after that (the state query in
[`ALERTS.md`](ALERTS.md)). The weekly and monthly dashboards take up to a
week or a month; trigger them once to see them sooner.

#### The outside check: `OPS_HEALTH_TOKEN` and the uptime workflow

genos-frontend's `.github/workflows/uptime.yml` runs every 10 minutes. It
calls `https://api.genosai.dev/api/v2/health/alerting/`, which answers 503
when the tick hasn't succeeded for 15 minutes or an alert has waited that
long to be sent. Without the right bearer token the endpoint answers 404, as
if it didn't exist. Set the same random value on both sides:

```bash
export OPS_TOKEN=$(openssl rand -hex 32)
railway variables --service backend-django --set "OPS_HEALTH_TOKEN=$OPS_TOKEN"
printf %s "$OPS_TOKEN" | gh secret set OPS_HEALTH_TOKEN --repo genos-tech/genos-frontend
unset OPS_TOKEN
```

The token only guards the endpoint, which reveals no ids or names. It
signs nothing, so rotating it means setting both values again; until they
match, the probe fails once with `answered 404`.

GitHub mails the failed run, not the probe. For a scheduled run the email
goes to whoever last changed the workflow's `cron:` line, which is Ken once
genos-frontend #518 is merged; a manual run mails whoever started it. Check
that GitHub → **Settings → Notifications → Actions** has email on (failed
workflows only is enough). Drill 6 in [`ALERTS.md`](ALERTS.md) proves those
settings deliver. If whoever edits `cron:` next isn't Ken, the scheduled
emails move to them.

> ⚠️ **GitHub disables a public repo's schedules after 60 days without a
> commit.** The tick notices (`The outside uptime probe hasn't checked in`,
> two hours after the last call) and ALERTS.md says how to re-enable it.

#### Verify

```bash
# 1. What the tick would send right now. Records new alerts but sends
#    nothing, so OPS_ALERT_EMAIL isn't needed here.
railway ssh --service backend-django "python manage.py ops_alert_tick --dry-run"

# 2. One real tick on the service itself.
railway redeploy --service ops-alert-tick --yes
railway logs --service ops-alert-tick

# 3. The endpoint the probe reads (with the token: 200 once the tick ran;
#    without it: 404).
curl -s -H "Authorization: Bearer <OPS_HEALTH_TOKEN>" \
  https://api.genosai.dev/api/v2/health/alerting/
```

Then genos-frontend → **Actions → uptime → Run workflow**; its summary
should say `All checks passed.`

Reading the tick's output:

- `No alerts to send.` → **normal.** Most ticks have nothing to do.
- `Sent N alert(s).` → that many alerts went out in one email.
- `Would send: [Genos alert] …` and one `  - <summary>` line per alert →
  a dry run with alerts waiting.
- `Overdue crons: <names>` → those crons haven't succeeded within their
  schedule; each is an alert in this run.
- `Resolved N quiet alert(s).` → security and 5xx alerts with no
  recurrence for an hour. No email is sent for these.
- `Not checked: …` → the OpenSearch variables above are missing or wrong.
- The run fails with `Could not send N alert(s): <error type>. They stay
  unsent; the next run tries again.` → Resend refused. Check
  `RESEND_API_KEY` and the Resend dashboard. The probe reports the same
  thing as `alerting: N alert(s) unsent for over 15 minutes`.

How to trigger each alert once, to prove the whole path: the drills in
[`ALERTS.md`](ALERTS.md#triggering-each-alert-once-in-production).

### 4.21 security-event-prune (cron service) — audit-log retention (MIP-725)

Once a day at 03:30 UTC it deletes security events older than
`SECURITY_EVENT_RETENTION_DAYS` (default 365, never under 90). Without it
the audit log keeps everything forever, longer than the retention period it
promises. Shipped with MIP-725 but never written up here. If the service
already exists, check only that it has redeployed with `--heartbeat` (§4.20).

```bash
railway add --service security-event-prune

railway variables --service security-event-prune \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "DJANGO_DEBUG=false" \
  --set "ALLOWED_HOSTS=*" \
  --set "LOG_FORMAT=json"
```

Also set `SECURITY_EVENT_RETENTION_DAYS` here if backend-django overrides it.
Otherwise the cron prunes at 365 days whatever backend-django says.

**No dashboard step for the schedule.** Its schedule (`30 3 * * *`), start
command and restart policy (never) are in genos-api `.railway/railway.ts`
(MIP-857). See *Topology* and §4.20 for why a Config Path can't be used.

Verify:

```bash
railway ssh --service backend-django \
  "python manage.py prune_security_events --dry-run"
```

Expected: `[dry-run] would delete N security events older than 365 days
(before YYYY-MM-DD).` A real run prints `Deleted N security events older
than 365 days.`

### 4.22 reconcile-pr-deliveries (cron service) — recover PR events a deploy swallowed (MIP-861)

GitHub sends a `pull_request` event once and does **not** retry a failed
delivery. One that lands while `backend-django` is redeploying gets the
platform's 500 and is gone. Merging two PRs in a row makes it likely: the
first merge starts a deploy and the second merge's event lands in it. The
task then never auto-closes, and because its delivery row stays `open` the
rule that waits for every linked PR holds the task's *later* merges open too.
(Seen 2026-11-01: 3 of 55 deliveries on genos-api's hook, 2 of 31 on
genos-frontend, 1 of 19 on genos-docs, all answered 500.)

> **Correction, 2026-11-16 (MIP-1661).** Deploys were **not** the main cause.
> Over three days GitHub's delivery log for genos-api's hook shows 87 of 691
> deliveries failing (12.6 %: 56 × 502, 31 × 500), and the rate is the same
> inside a Railway deploy window (13.4 %) as outside it (12.4 %). Every one of
> the 31 500s took exactly 10 s: GitHub's own timeout, so the receiver was too
> slow. It was slow because each `opened` / `edited` / `closed` event and each
> PR comment read every task of the repo's tenant to find the one the branch
> names (a `200` took 4-6 s at the median; `synchronize`, which skips that,
> 0.3 s), and events that land together (a PR open fires several) each did it
> at once on one gunicorn worker (43 % failed when 2-3 landed in the same
> second). genos-api now finds the task by its number in the branch and stays
> at a few milliseconds however many tasks the tenant has. A delivery that
> lands in the real swap window (the old container stops before the new one
> serves, MIP-933) is still lost, which is what the cron below is for.
>
> Re-measure with `scripts/github_webhook_delivery_stats.py` in genos-api
> (`--since <deploy time> --deployments`); it needs only `gh auth login`.
> Reading a delivery's response body needs an `admin:repo_hook` token
> (`gh auth refresh -h github.com -s admin:repo_hook`); it was not needed.

Every 15 minutes this asks GitHub about each PR that Genos still holds as
`open` and, for one that has closed, does what the webhook would have done:
the delivery rows take the PR's state and a merge closes the tasks it
finished. It goes through the same `apply_pull_request` as the webhook, so the
tenant scope, the assignee's `auto_close_on_pr_merge` opt-in and the wait for
every linked PR are the same. A missed close is therefore recovered within
about 15 minutes.

What it does **not** do, on purpose:

- It reads `open` rows only, so it acts on a transition. A "close whatever is
  merged" sweep would re-close, every run, a task somebody reopened.
- `unknown` rows (backfilled, or linked by a user with no GitHub connection)
  are left alone, or old tasks would be closed in bulk.
- A PR closed *without* merging updates its delivery row but closes nothing. A
  closed-unmerged PR doesn't mean the work is done, so that stays a human call.

It calls GitHub with the **registrar's** token (the user who connected the
repo's hook), the one `hook_admin_headers` uses; it needs no admin scope. A
repo whose registrar has to reconnect GitHub is skipped with a `WARNING` (not
an `ERROR`, or one revoked token would red the cron every run), and its tasks
stay open until someone reconnects. A 401, 403 or 429 from GitHub, or GitHub
being unreachable, stops that repo for the run and the next run tries again.

```bash
railway add --service reconcile-pr-deliveries

railway variables --service reconcile-pr-deliveries \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "REDIS_URL=\${{Redis.REDIS_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "GITHUB_OAUTH_CLIENT_ID=<same value as backend-django>" \
  --set "GITHUB_OAUTH_CLIENT_SECRET=<same value as backend-django>" \
  --set "GOOGLE_OAUTH_CLIENT_ID=<same value as backend-django>" \
  --set "GOOGLE_OAUTH_CLIENT_SECRET=<same value as backend-django>" \
  --set "DJANGO_DEBUG=false" \
  --set "ALLOWED_HOSTS=*" \
  --set "LOG_FORMAT=json"
```

`FIELD_ENCRYPTION_KEYS` is required: the registrar's GitHub token is stored
encrypted with it (§3.2). The GitHub OAuth pair is what refreshes an expired
token. `Redis` is for dropping the cached PR lookups after a recovered close.

**Create it from `railway.ts`, not by hand.** This is a new service, so it
can't have a `railway-<name>.toml` (see *Topology*). Its schedule
(`*/15 * * * *`), start command and restart policy (never) are in genos-api
`.railway/railway.ts`. After the genos-api change that adds the command is
merged and deployed (the cron would otherwise run a command that doesn't
exist yet), run `railway config plan` and then `railway config apply`; the
plan should say `1 to add, 0 to change, 0 to destroy`. Then set the variables
above on the new service.

It reports with `--heartbeat reconcile-pr-deliveries`; `CRON_SCHEDULES` in
`origin/services/ops_alerts.py` allows 50 minutes without a success before
`ops-alert-tick` counts it as missed (§4.20).

Verify (reads GitHub, changes nothing):

```bash
railway ssh --service backend-django \
  "python manage.py reconcile_pr_deliveries --dry-run"
```

Expected: one summary line, `[dry-run] reconcile_pr_deliveries: repos=N
checked=N still_open=N closed_on_github=N tasks_closed=0`, plus a
`[dry-run] owner/repo#N is merged on GitHub` line for each PR it would apply.
A real run prints the same without the prefix, with `tasks_closed` filled in.

### 4.23 backend-django — task progress backfill (one-off, MIP-1351)

genos-api #692 adds `TaskMaster.last_progress_at` and the `TaskProgressFact` table
(migration `0238_task_progress`: a nullable column and a new table, so the migration
itself is cheap). The new writer only sees changes made after it ships, so existing
tasks have no value until this runs once. Design, rules and costs:
[`TASK_PROGRESS.md`](TASK_PROGRESS.md).

After the deploy, on the container (never `railway run`, §Topology):

```bash
# 1. What it would do. Writes nothing; safe to repeat.
railway ssh --service backend-django \
  "python manage.py backfill_task_progress --dry-run"

# 2. The real run. Idempotent, so a rerun after a failure is safe.
railway ssh --service backend-django \
  "python manage.py backfill_task_progress"

# Or one team first:
railway ssh --service backend-django \
  "python manage.py backfill_task_progress --team <team_id>"
```

Expected: one summary line, `added N progress fact(s); moved last_progress_at on N
task(s).` (`would add` / `would move` with `--dry-run`). A second real run prints
`added 0 ... moved ... on 0 task(s)`, which is how to tell it finished.

- It reads the tree **as it is today**, so history from before the release is
  attributed to a task's current ancestors. It is approximate wherever a task has
  moved; everything after is exact.
- It only raises `last_progress_at`, never lowers it, and never writes
  `ts_updated_at` (no browser is told to refetch every task).
- Until it has run, the Last Progress column shows "-" and the milestone card shows
  nothing, for tasks nobody has changed since the release. That is expected, not a bug.
- No rollback is needed for the data: the column and table are additive. To roll the
  release back, `python manage.py migrate origin 0237` drops both.

---

### 4.24 backend-django — huddles (calls in a chat)

Off until `HUDDLES_ENABLED`. The names are declared in genos-platform
`.railway/railway.ts`; the values are set by hand. The full list and what each one
does is in the genos-api README.

| Variable | Service | What |
| --- | --- | --- |
| `HUDDLES_ONLY_TEAMS` | `backend-django` | A pilot (MIP-3703): team ids (UUIDs), comma separated. Set, only those teams have huddles, and only their members and owners; everyone else is answered as if huddles were off. Empty or unset: **every team**. Any other value refuses the start, so the old deployment keeps serving |
| `HUDDLES_ENABLED`, `LIVEKIT_URL`, `LIVEKIT_API_KEY`, `LIVEKIT_API_SECRET` | `backend-django`; `reminder-tick` refers to them | All four or none: with the switch on and one missing, no Django process starts. `LIVEKIT_URL` is the `wss://` address |
| `HUDDLES_TOTAL_MONTHLY_MINUTES`, `HUDDLES_WARN_AT_PERCENT`, `HUDDLES_END_CALLS_AT_PERCENT`, `HUDDLES_MAX_CALL_HOURS` | `backend-django`; `reminder-tick` refers to them | The limits of all huddles together, and when a call ends. Empty is the default. The minutes of each plan are in the code ([SUBSCRIPTION_TIERS.md](./SUBSCRIPTION_TIERS.md)); if `TIER_QUOTAS_JSON` is ever set, `reminder-tick` needs it too. `HUDDLES_TEAM_MONTHLY_MINUTES` and `HUDDLES_TEAM_MONTHLY_MINUTES_BY_PLAN` are not read any more (MIP-4074) |
| `VITE_LIVEKIT_URL` | `frontend` | The same address as `LIVEKIT_URL`. Read at **build** time, for the page's Content-Security-Policy: rebuild the web app after setting it |

In LiveKit, set the webhook address to
`https://api.genosai.dev/api/v3/huddles/webhook/`, signed with the same API key.

**Switching on for a pilot.** Set `HUDDLES_ONLY_TEAMS` first, or in the same change
as `HUDDLES_ENABLED`, and only on a deployment that has the setting. Then redeploy
`reminder-tick` and check that it records a successful run.

**Switching off.** End every call first (everyone leaves, or close the rooms in
LiveKit and wait a minute or two for them to close in Genos). Only then set
`HUDDLES_ENABLED=false` on `backend-django` and redeploy it and `reminder-tick`:
while it is off, LiveKit's events are not read and no call is ended by Genos.

## 5. Point each service at its Root Directory (one-time, dashboard)

`railway open` → each service → **Settings → Source**:

| Service                                    | Root Directory   | Config-as-code Path                                                                     |
| ------------------------------------------ | ---------------- | --------------------------------------------------------------------------------------- |
| `frontend`                                 | `genos-frontend` | _(leave blank — auto-detected)_                                                         |
| `backend-collab`                           | `backend_collab` | _(leave blank — auto-detected)_                                                         |
| `backend-flask`                            | `/`              | `backend/railway.toml`                                                                  |
| `backend-django`                           | `/`              | `backend_django/railway.toml`                                                           |
| `opensearch-reindexer`                     | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ |
| `demo-user-cleanup`                        | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ |
| `agent-judge-sampler`                      | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ |
| `opensearch-maintenance`                   | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ |
| `ai-cost-dashboard-{daily,weekly,monthly}` | `/`              | `railway-ai-cost-dashboard-<cadence>.toml` (split repo)                                 |
| `email-notify`                             | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ |
| `webhook-deliver`                          | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ |
| `reminder-tick`                            | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ |
| `ops-alert-tick`                           | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ |
| `security-event-prune`                     | `/`              | _none: genos-api `.railway/railway.ts` (MIP-2714)_ |

> Config-as-code Path is relative to Root Directory. If Root Directory already points at the folder containing `railway.toml`, leave Config Path **blank** — setting both causes Railway to look for a doubled path.

Also connect each service to the GitHub repo (**Settings → Source → Connect Repo**).

---

## 6. First deploy

Push to your default branch. Railway deploys automatically when GitHub integration is connected.

To trigger a deploy without pushing:

```bash
railway redeploy --service backend-django  --yes
railway redeploy --service backend-flask   --yes
railway redeploy --service backend-collab  --yes
railway redeploy --service frontend        --yes
```

Every `backend-django` deploy runs in two steps (since MIP-938).

**1. Pre-deploy command** (`preDeployCommand` of `backend-django` in genos-platform [`.railway/railway.ts`](https://github.com/genos-tech/genos-platform/blob/main/.railway/railway.ts)). It runs in its own container, with no volume, while the previous deployment is still serving, with a 600 s timeout:

1. `manage.py migrate` — if it fails, the deploy stops and the previous deployment keeps serving
2. `manage.py opensearch_setup` — creates the physical index and alias if they don't exist; idempotent; a failure is logged and does not block the deploy

Because the old code is still live at this point, a migration that drops or renames a column in use breaks the old container until the swap.

**Add first, remove in a later release.** A migration only adds: a new column is nullable or has `db_default` (Django's `default` is not in the database), and what the code uses is removed or renamed only after a release in which it stopped using it (released, not only merged). genos-api's `migration-leaf` check fails a pull request that does otherwise ([`scripts/check_migration_compat.py`](https://github.com/genos-tech/genos-api/blob/main/scripts/check_migration_compat.py)); once the live code has stopped, a line `# unused-since: #1987` (that pull request, or the release date) in the migration file passes it. It only notes `RunSQL` and `RunPython`: read those yourself.

**2. Container start** (the `CMD` of genos-api [`Dockerfile`](https://github.com/genos-tech/genos-api/blob/main/Dockerfile)):

1. Decode Vertex AI service-account (if `GEMINI_SA_BASE64` is set)
2. `manage.py collectstatic`
3. Start gunicorn

The pre-deploy command is **not** in `railway.toml`, and the `CMD` no longer runs `migrate`. A `backend-django` service configured from the toml alone (§5) applies no migrations: set the command above on it, through `.railway/railway.ts` (read genos-platform [`.railway/README.md`](https://github.com/genos-tech/genos-platform/blob/main/.railway/README.md) before any apply).

Tail logs:

```bash
railway logs --service backend-django --lines 200
railway logs --service frontend       --lines 100
```

---

## 7. First reindex (one-time, after initial deploy)

`opensearch_setup` creates the empty index automatically in the pre-deploy step (§6). You still need to populate it from Postgres once.

`railway run` executes commands **on your local machine** and cannot reach `*.railway.internal` hostnames. Run the reindex from inside the Railway container instead:

**Option A — Railway dashboard shell**

`railway open` → `backend-django` → latest deployment → **Shell** (or **Execute Command** depending on your Railway plan) → run:

```bash
python manage.py opensearch_reindex
```

Waiting for the `opensearch-reindexer` cron is not an option: its pass is
incremental, so it never picks up rows older than its window.

**Option B — One-off commands from the CLI**

`railway ssh` runs a command inside the container, so it reaches Postgres, Redis and OpenSearch alike:

```bash
railway ssh --service backend-django "python manage.py opensearch_reindex"
```

A command that prompts (`createsuperuser`) may get no terminal through
`railway ssh "…"`. Run it non-interactively, without a password, so none
ends up in shell history. Then set the password through the sign-in page's
"Forgot password" link, which works for an account with no password yet:

```bash
railway ssh --service backend-django \
  "python manage.py createsuperuser --noinput --email you@example.com --username you"
```

After the initial full index is built, the reindexer cron handles all incremental updates automatically.

---

## 8. Persistent media (user uploads) — REQUIRED, or avatars 404 after every deploy

User-uploaded files (avatars, etc.) are served by Django off `MEDIA_ROOT`. In
`genos-api`, `MEDIA_ROOT` defaults to `BASE_DIR/uploads` and `BASE_DIR` is the
repo root (`settings.py` is at `apis/settings.py`, and the image `WORKDIR` is
`/app`), so the default is **`/app/uploads`** — on the container's **ephemeral**
disk. **Every redeploy/restart wipes it**, while the DB rows keep pointing at the
now-missing files. Symptom: a user's avatar 404s in a freshly-loaded browser
even though it still shows in another browser that cached it before the wipe.

> ⚠️ The mount path is **`/app/uploads`**, NOT `/app/backend_django/uploads` —
> that older path is a leftover from the monorepo layout and does **not** match
> this split repo's `MEDIA_ROOT`. A volume mounted there does nothing; Django
> keeps writing to the ephemeral `/app/uploads` and the files still vanish.

**Already have a volume mounted at the wrong path?** (e.g. an existing
`/app/backend_django/uploads` mount.) Don't create a new one and don't edit the
mount path — just point Django at the mount you already have and redeploy:

```bash
railway variables --service backend-django \
  --set "DJANGO_MEDIA_ROOT=/app/backend_django/uploads"   # = your volume's Mount Path
railway redeploy --service backend-django --yes
```

`MEDIA_ROOT = os.environ.get("DJANGO_MEDIA_ROOT", BASE_DIR/uploads)`, so this
forces `MEDIA_ROOT` onto the existing volume regardless of what `BASE_DIR`
resolves to. Verify with:

```bash
railway ssh --service backend-django \
  "python manage.py shell -c \"from django.conf import settings; print(settings.MEDIA_ROOT)\""
```

**Fresh setup — pin the path explicitly, then mount the volume at it.** Setting
`DJANGO_MEDIA_ROOT` removes any ambiguity about where `MEDIA_ROOT` resolves:

```bash
railway variables --service backend-django \
  --set "DJANGO_MEDIA_ROOT=/data/media"
```

Then attach the volume at that same path (one-time, dashboard):

`railway open` → `backend-django` → **Settings → Volumes → New Volume**

- Mount path: `/data/media` ← must equal `DJANGO_MEDIA_ROOT`
- Size: 1 GB

```bash
railway redeploy --service backend-django --yes
```

(If you skip `DJANGO_MEDIA_ROOT`, the volume's mount path must be exactly
`/app/uploads` instead.)

**Note:** files already lost to a previous wipe are unrecoverable — affected
users must re-upload. The volume only prevents _future_ loss. It is not a
backup either: back it up and restore it with
[`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §3, and run `python manage.py
media_check` to find rows whose file is missing. When the app outgrows a
single replica or wants CDN delivery, move media to private object storage
with signed URLs and drop the volume. The decision and what the move must
keep (the per-file access check) are in [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §8.

---

## 9. Structured logs — `LOG_FORMAT=json` (so Railway classifies errors as errors)

Railway's Log Explorer colours and filters lines **by level**, but it does not
read the level out of a plain-text line. It classifies by stream and shape:

- **stdout → `info`, stderr → `error`** — the default when a line is not JSON.
  So a Python `log.error(...)` printed as text lands as **`info`** (stdout), and
  anything a service writes to **stderr** is force-stamped **`error`** even when
  it's a harmless warning.
- **single-line JSON with a recognised `level` field → that level.** This is the
  only way to make Railway agree with the app about severity. Accepted values are
  `debug` / `info` / `warn` / `error` (note **`warn`**, not `warning`); other keys
  become queryable attributes (`@logger:origin*`). The JSON **must be one physical
  line** — a pretty-printed or multi-line object is not parsed.

Every Genos backend service therefore supports a `LOG_FORMAT` env var
(default `text` = the human-readable local format; `json` = one JSON line per
record with `{level, message, logger, timestamp}` + the Railway
`service`/`deployment`/`replica` context). **Set `LOG_FORMAT=json` on each
backend service** so real errors are filterable instead of buried as `info`.

### Which services get it

`LOG_FORMAT=json` only does something on services that run **our code**. Every
service built from the `genos-api` image loads the same Django `LOGGING` config,
so the web service **and all of its cron siblings** honour it, plus the two
non-Django app services:

| Set `LOG_FORMAT=json` | Why |
| --- | --- |
| `backend-django` | Web API — app logs via Django `LOGGING`. |
| `backend-flask` | Sockets — `utils/custom_logger.py`. Also fixes framework loggers (werkzeug/engineio/socketio) that otherwise hit stderr → `error`. |
| `backend-collab` | Hocuspocus — `logger.js`. In JSON mode **all** levels go to stdout, so `warn`/`error` are no longer force-stamped `error` via stderr. |
| `opensearch-reindexer`, `opensearch-maintenance`, `demo-user-cleanup`, `agent-judge-sampler`, `ai-cost-dashboard-{daily,weekly,monthly}`, `email-notify`, `webhook-deliver`, `reminder-tick`, `ops-alert-tick`, `security-event-prune` | All build from the `genos-api` image and run `manage.py …`, so they load the same Django `LOGGING`. They also extend `CronCommand`, whose ERROR-on-`origin` tripwire is exactly what you want queryable (see below). |

> **Env vars are not shared between Railway services** (§4.7) — you must set
> `LOG_FORMAT=json` on **each** service above individually. A convenience loop:
>
> ```bash
> for svc in backend-django backend-flask backend-collab \
>            opensearch-reindexer opensearch-maintenance demo-user-cleanup \
>            agent-judge-sampler ai-cost-dashboard-daily ai-cost-dashboard-weekly \
>            ai-cost-dashboard-monthly email-notify \
>            webhook-deliver reminder-tick ops-alert-tick security-event-prune; do
>   railway variables --service "$svc" --set "LOG_FORMAT=json"
> done
> # cron services pick it up on their next scheduled run; redeploy the
> # long-running ones now:
> for svc in backend-django backend-flask backend-collab; do
>   railway redeploy --service "$svc" --yes
> done
> ```

### Which services do NOT (and why)

| Skip | Why |
| --- | --- |
| **`opensearch`** | `opensearchproject/opensearch:3.6.0` plus our plugins and security config (§4.4), but OpenSearch itself is **not our code**. It logs through its own log4j2 config, so `LOG_FORMAT` is meaningless here. Structuring its logs is a separate log4j2 task, and low value: it's a derived cache of Postgres, not where app errors surface. |
| `opensearch-dashboards`¹, `Postgres`, `Redis` | Third-party images / managed plugins — same reason. |
| `frontend` | Static assets served to the browser; no server-side log stream to classify. |

¹ Only present if you added Dashboards; the core topology (§Topology) doesn't.

### Why this matters most for the crons

The cron services subclass `CronCommand` (`genos-api`'s
`origin/management/cron_command.py`), which raises (non-zero exit → Railway
marks the run **failed**) if anything logs at `ERROR` on the `origin` logger,
and keeps expected/benign degradation at `WARNING`. With `LOG_FORMAT=json` that
intent survives into the dashboard: a real incident is queryable as

```
@level:error AND @logger:origin*
```

and you can alert on it. Without it, that same ERROR is just another `info` line.

### Verify

After redeploy, confirm the lines are actually JSON with real levels:

```bash
railway logs --service backend-django --lines 50
```

You should see one JSON object per line, e.g.
`{"level":"error","message":"…","logger":"origin.webhooks","timestamp":"…Z","service":"backend-django"}`.
Then in the **Log Explorer**, `@level:error` should surface only genuine errors.
Roll out one service at a time and eyeball the Explorer before the next — it's
env-gated, so backing out is just unsetting the var (no code change, no rebuild).

> **Two honest caveats.**
>
> 1. **Gunicorn's own lines stay text.** `backend-django`'s gunicorn runs without
>    `--capture-output`/`--log-config` (see the Dockerfile `CMD`), so gunicorn's
>    startup/access lines use gunicorn's format, not Django's `LOGGING` — they'll
>    still read as `info`. Only application logging is structured. That's fine:
>    the errors you care about come through the app loggers.
> 2. **Cron progress lines stay text.** The management commands print progress
>    (e.g. "reindexed N chunks") via `self.stdout.write`, which bypasses the
>    logging system by design — that's status, not errors, and correctly stays
>    `info`. Real failures go through the `origin` logger and get proper JSON
>    levels.

---

## Stopping and restarting services

### Pause everything (recommended for full-day breaks)

Dashboard → **Project Settings → Danger Zone → Pause Project**

All services stop. Env vars, deployments, domains, and Postgres data are retained. Resume from the same screen — no rebuild required.

### Stop only the app services (keep Postgres running)

```bash
railway down --service frontend         --yes
railway down --service backend-flask    --yes
railway down --service backend-django   --yes
railway down --service backend-collab   --yes
```

Restart:

```bash
railway redeploy --service backend-django  --yes
railway redeploy --service backend-flask   --yes
railway redeploy --service backend-collab  --yes
railway redeploy --service frontend        --yes
```

### Convenience aliases

```bash
chat_stop() {
  for svc in frontend backend-flask backend-django backend-collab; do
    railway down --service "$svc" --yes
  done
}

chat_start() {
  for svc in backend-django backend-flask backend-collab frontend; do
    railway redeploy --service "$svc" --yes
  done
}
```

---

## Common operations

```bash
railway status                                   # project + service overview
railway logs --service <name> --lines 200        # recent logs
railway logs --service <name> --deployment       # build/deploy logs
railway variables --service <name>               # show all variables
railway domain --service <name>                  # show public domain
railway redeploy --service <name> --yes          # redeploy current build

# Run a one-off command inside the container (railway run can't reach
# *.railway.internal, see the note under Topology). Prompting commands: §7.
railway ssh --service backend-django "python manage.py opensearch_reindex"

# Manage AI feature access
railway ssh --service backend-django \
  "python manage.py feature_access list --feature unlimited_agent"

# Connect to Postgres / Redis from a laptop. These go through the public
# TCP proxy, which should be off (BACKUP_RESTORE.md §5): turn it on, connect,
# turn it off again.
railway connect Postgres
railway connect Redis

# Open project canvas in browser
railway open
```

---

## Troubleshooting

### Deploy fails with `Conflicting migrations detected; multiple leaf nodes`

Two PRs added a migration off the same parent and both merged. `manage.py migrate`
refuses to run, the deploy fails loudly, and production stays on the last good build.
Fix it with a merge migration, not a rename; the steps, and why a rename is wrong, are
in [`MCP_SERVER.md` §6.3](MCP_SERVER.md). Since MIP-1098 the second PR is flagged
red (`migration-leaf` status) before it can merge; `migration-leaf` is one of the api
branch ruleset's required checks, and that ruleset is active (checked 2026-11-15). To see where the graph stands without Django:
`python3 scripts/check_migration_leaves.py .` in a genos-api checkout.

### `ModuleNotFoundError: No module named 'opensearchpy'` (or similar AI packages)

The root `Pipfile.lock` is stale and missing the AI/search packages. The `backend_django/Dockerfile` installs them directly with `pip install` after `pipenv sync`. If you see this error, verify the Dockerfile contains:

```dockerfile
RUN pip install opensearch-py==3.0.0 openai==2.5.0 google-genai==2.3.0 anthropic==0.102.0 PyYAML==6.0.2 tavily-python
```

Long-term fix: run `pipenv install opensearch-py==3.0.0 openai==2.5.0 ...` locally to regenerate `Pipfile.lock`, commit both files, then the explicit `pip install` line can be removed.

### No arrow between `backend-django` and `opensearch` in the canvas

The arrow only appears when you use a Railway reference variable. Set:

```bash
railway variables --service backend-django \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}"
```

A hardcoded string like `opensearch.railway.internal` works at runtime but does not create the visual connection.

### `Failed to resolve '….railway.internal'` when running `railway run`

`railway run` executes locally — it cannot resolve `*.railway.internal` hostnames, and Postgres, Redis and OpenSearch are all on one. Use `railway ssh --service backend-django "…"` or the dashboard shell (see §7).

### "No start command detected" on all services

Services are not pointing at their `railway.toml`. Fix in the dashboard: **Settings → Source → Root Directory + Config-as-code Path** per the table in §5, then redeploy.

### `Error: config file genos-frontend/railway.toml does not exist`

Path-doubling. Config-as-code Path is relative to Root Directory. If Root Directory is already `genos-frontend`, leave Config Path blank. Only services with Root Directory `/` need a Config Path that includes a subdirectory.

### CORS / WebSocket blocked (`No 'Access-Control-Allow-Origin' header`)

Several unrelated failures produce that one browser message, so read the response bytes before touching any variable (the sockets service is `backend-flask`, served at `app.genosai.dev` — see [ENVIRONMENTS.md](ENVIRONMENTS.md)):

```bash
ORIGIN="https://genosai.dev"     # ← your frontend origin, exactly as the browser sends it
URL="https://app.genosai.dev/socket.io/?EIO=4&transport=polling"

curl -i -X OPTIONS "$URL" -H "Origin: $ORIGIN"   # preflight
curl -i "$URL" -H "Origin: $ORIGIN"              # the actual handshake poll
```

**Run both.** The origin guard sits above method dispatch, so a refused origin fails identically on either — but a *passing* OPTIONS is answered by engineio's preflight branch with a fixed `200`, `content-type: text/plain`, body `OK` (verified in 4.13.3: `elif method == 'OPTIONS': r = self._ok()`), so the handshake-body and `Invalid session` shapes below are unreachable with OPTIONS alone. The GET is the request the browser actually makes.

**This is a point-in-time probe, not a diagnosis.** It tells you what the process is doing *right now*; it cannot tell you what happened during an earlier failure. The shapes below are the ones we have actually observed — treat them as a starting set, not a closed one.

- `400`, `content-type: text/plain`, body `"Not an accepted origin."`, **no `access-control-*` headers at all** → the service is up and python-engineio rejected the Origin. This is the CORS case; fix `CORS_ORIGINS` on `backend-flask` (§4.5).
- `404`, `content-type: application/json`, `x-railway-fallback: true`, body like `{"status":"error","code":404,"message":"Application not found","request_id":"…"}` → the Railway edge answered instead of the container. Nothing to do with CORS; read the deploy/crash logs. The reliable tell is **`x-railway-fallback: true` plus a JSON body**, not the status code — treat any edge-shaped status that way. **Provenance caveat:** this shape was reproduced against a `*.up.railway.app` hostname with no service behind it — it has *not* been observed on `app.genosai.dev` itself, so treat the exact body/status as indicative rather than exact.
- `200` with a handshake body but **no `access-control-*` header at all** → `CORS_ORIGINS` parsed to an empty list, which disables engineio's origin guard entirely (§4.5, trap 3). Browsers still block, non-browser clients are unrestricted. Fix the variable; do not read the `200` as healthy.
- `200` with `access-control-allow-origin` echoed back → **CORS is fine at this instant.** Do not keep tuning `CORS_ORIGINS`. Two directions from here:
  - If the failure is reproducing, look further along the session: a poll with an unknown `sid` answers `400 "Invalid session <sid>"` and *does* carry CORS headers — see [BACKEND_SCALING.md](BACKEND_SCALING.md) §2.2.
  - If the failure is **not** reproducing, this branch is the expected result and no curl shape will prove anything. Go to the Railway deploy/restart history and the container logs for the incident window: a process restart, crash or deploy during the request is enough to produce a header-less browser error with the allow-list measurably correct.

(The engineio-rejection, `Invalid session` and Origin-echo shapes were measured against `app.genosai.dev` on 2026-08-13/14; the empty-list shape was reproduced against the same image locally.)

> **The production incident that motivated this section is not root-caused.** What measurement refutes is narrower than it first looks, so be precise about which claim died. **Refuted:** that the *standing* allow-list is missing the frontend origin — the apex is allowed today (§4.5), and the request that failed carried a `sid`, which means a handshake from that same origin succeeded against the process that was running seconds earlier. (The `sid` really does prove that much: engine.io-client sets `extraHeaders` on *every* XHR poll including the first, so an origin the server refuses cannot produce a `sid` at all.) **Not refuted:** a *wrong value in force at that moment*. engineio's origin guard runs **above** the `sid` lookup, so a process that restarted mid-session with a different `CORS_ORIGINS` would answer a poll carrying a still-valid `sid` with exactly the reported symptom — the `sid` was issued by the *earlier* process and says nothing about the new one's config. Same for a variable edited and later reverted. The other live hypothesis is that a non-engineio responder — the Railway edge — answered that one poll while the single process was briefly unreachable. Both leave no trace once the container is healthy, which is why the recipe above cannot close the case. To separate them, check two things for the incident window, neither of which the curl probe can reach: the Railway **variable-change and deploy/restart history** for `backend-flask`, and the container logs for the single `<origin> is not an accepted origin.` ERROR line — engineio logs that at ERROR only for the **first** refused origin per process and at INFO for every one after (including a *different* origin — they share one message key), so its absence at `LOG_LEVEL=WARNING` proves nothing, and its presence dates the bad value to that process's lifetime. Once [genos-sockets#24](https://github.com/genos-tech/genos-sockets/pull/24) is merged and deployed, each boot also names the allow-list the process actually parsed, which timestamps the value per process instead of leaving it to be inferred. Do not treat this section as a solved postmortem.

**Inspect the effective allow-list read-only.** `railway variables` shows the stored string, not what the process actually parsed at import. A request with **no `Origin` header** makes the service name one of its configured origins in the response instead: `curl -i https://app.genosai.dev/health` returns `200` with `access-control-allow-origin: https://genosai.dev` (measured 2026-08-13). Mechanism: flask-cors 6.0.5 defaults `always_send=True`, so with no request Origin it emits **one** configured origin — the sorted-first one, never the whole list — and adds `Vary: Origin` only when more than one value is possible, which is what §4.5 uses to size the list. Preflight each candidate origin as above to test for the rest. Readings that are *not* breakage: **no** `access-control-allow-origin` on this Origin-less probe means the list is `*` with credentials enabled, or empty — configuration problems, not a dead service. (A third cause needs a code change rather than a variable change: if `Config.CORS_ORIGINS` is ever made a **callable**, engineio accepts it but flask-cors emits no ACAO at all, so this probe goes quiet while sockets are fine. Measured against flask-cors 6.0.5 in the image.) Either way: no restart, no dropped sockets.

Note also that anything you read this way is the value of the **current** process, captured at its import (§4.5, trap 2). It is not necessarily the value that was live during an earlier failure — a deploy or restart in between replaces it silently.

**Why a bad origin looks like a missing header rather than a 403.** python-engineio's origin guard is header-less: `handle_request` has three early `400` returns — bad origin, `Invalid transport`, unsupported Engine.IO version — each carrying only `Content-Type: text/plain` and **no `access-control-*` header of any kind**, because they return before CORS headers are attached. The origin check also sits *above* the method dispatch, so a rejected Origin kills plain GET/POST polls and the WebSocket upgrade too, not just preflights (read from the pinned `python-engineio` 4.13.3 in the sockets image and reproduced against it, 2026-08-13). Two corollaries: "it's only the preflight" and "WebSockets aren't subject to CORS so the upgrade still works" are both wrong here.

**And the logs under-report it.** engineio's `_log_error_once` de-duplicates on a single key — `'bad-origin'` — for *all* origins, so only the **first** refused origin in the process's lifetime logs at `ERROR`; every later rejection drops to `INFO`, **including a different origin** (verified against `python-engineio` 4.13.3). So an empty `ERROR` log is not evidence that origins are being accepted, and log volume tells you nothing about how many clients are affected. Grep at `INFO` for the incident window.

**Fixing the engineio-rejection branch** (the `400 "Not an accepted origin."` shape above) — and **only** if `railway variables` shows `CORS_ORIGINS` still holding a literal, unresolved `${{…}}` string: the reference variable didn't resolve (service-name mismatch or domain not yet generated). Bake in the literal domain. **`--set` replaces the whole variable, it does not append**, so write out every origin that must keep working, comma-separated:

```bash
# Every origin the app is served from, comma-separated. Do NOT drop the apex.
railway variables --service backend-flask \
  --set "CORS_ORIGINS=https://genosai.dev,https://your-frontend.up.railway.app"
railway variables --service backend-django \
  --set "CSRF_TRUSTED_ORIGINS=https://genosai.dev,https://your-frontend.up.railway.app"
```

> **Two hazards here, and the second is the one that bites.**
>
> 1. The change needs a **process restart** to take effect, which drops every live socket — `Config.CORS_ORIGINS` is evaluated at import (`genos-sockets/config/config.py`). Batch the edit; don't iterate on it live.
> 2. `--set` **overwrites**. The live value today is the single entry `https://genosai.dev` (§4.5), so running either command with only a `*.up.railway.app` origin removes the apex and refuses every real browser on the next restart. Comma is the separator (that is also why a bare `","` parses to `[]` — §4.5, trap 3), and matching is exact-string with no normalization, so no trailing slashes and no uppercase.
>
> Matching rules and how the deployed value was measured: §4.5.

### Frontend build fails: `EBUSY: resource busy or locked` on `node_modules/.vite`

This happened when the frontend was built with **Railpack**, which caches `node_modules` as a build-kit mount while `npm ci` deletes that directory. The frontend is pinned to **Nixpacks** (`builder = "NIXPACKS"`), and there the install phase already runs `npm ci` (cached on `~/.npm`) and the cache mount for the build phase is `node_modules/.cache`, so there is no EBUSY. The build command is therefore just:

```toml
[build]
buildCommand = "npm run build"
```

Do **not** add `npm install` back to it (MIP-752): it can resolve versions the lock does not name, so production could ship a dependency tree CI never tested. Rehearsed 2026-11-02 in a clean `linux/amd64` Node 22 + npm 9 container: after `npm ci`, `npm install` reports "up to date" and changes neither `package-lock.json` nor `node_modules`. If the builder is ever switched to Railpack and EBUSY returns, that is a builder problem to fix there (cache only `~/.npm`), not a reason to drop the lock. The same value lives in `genos-platform/.railway/railway.ts` (the one that matters after 2026-12-01).

### Django responses are slow but no errors (Redis unreachable)

`django_redis` is configured with `IGNORE_EXCEPTIONS=True`, so a paused or
misconfigured Redis silently degrades to "cache miss everything" instead
of 500-ing. Symptoms: heartbeat-driven endpoints (`team/getMyTeams/`,
`team/getTeamMemberInfo/`) get slow under load, Postgres CPU climbs,
cache-hit logging disappears.

Verify from the backend-django shell:

```bash
python manage.py shell -c "from django.core.cache import cache; cache.set('ping', 1); print(cache.get('ping'))"
```

If this prints `None` (instead of `1`), Redis isn't reachable. Check:

1. `railway variables --service backend-django | grep REDIS_URL` — must be set and use `\${{Redis.REDIS_URL}}`.
2. `railway status` — confirm the `Redis` service is running, not paused.
3. The two services share a project (Railway Redis plugins are project-private).

### `opensearch-reindexer` logs show OpenAI calls after you moved embeddings off OpenAI

`EMBEDDING_PROVIDER` defaults to `openai` and is configured **per-service** — switching `backend-django` to Vertex does not change the reindexer. A reindexer with only `OPENAI_API_KEY` set keeps embedding via OpenAI (and starts _failing_ if that key was disabled, so recently-edited content silently stops being indexed). It also means document vectors (written by the reindexer) and query vectors (computed by `backend-django`) land in different embedding spaces, so semantic search returns noise even when indexing "succeeds".

Fix: set the **same** embedding provider on both services (§4.6 and §4.7), then run a full reindex from the dashboard shell so every chunk is re-embedded under the new model:

```bash
python /app/backend_django/manage.py opensearch_reindex
```

Confirm the active provider/model from a `backend-django` shell (and again on the reindexer — they must match):

```bash
python manage.py shell -c "from origin.search_engine.embeddings import get_active_embedding_model_name as m; print(m())"
```

### `Connection refused` to `opensearch.railway.internal:9200` (reindexer fails, search empty/stale)

`Bulk index reported N errors (success=0)` in the reindexer logs means the cron ran but couldn't write to OpenSearch. The hostname resolved (so it's not DNS) — the `opensearch` service is either down or not listening on the private network. Decide persistent-vs-transient from the **dashboard shell** on `backend-django` (not `railway run`, which can't reach `*.railway.internal`):

```bash
python manage.py shell -c "from origin.search_engine.opensearch_client import get_client as c, get_index_alias as a; print(c().cluster.health()['status'], c().count(index=a())['count'])"
```

This goes through the app's own client, so it also checks the TLS and login
variables (§4.4 step 3). The image has no `curl`. It prints health and the
document count, e.g. `green 1234`. An `SSLError` means `OPENSEARCH_CA_CERT`
doesn't match the node's `OPENSEARCH_TLS_CA`, or the host isn't one the
certificate names. `AuthenticationException(401)` means `OPENSEARCH_PASSWORD`
isn't the node's current `OPENSEARCH_APP_PASSWORD`; the node's logs show it as
`FAILED_LOGIN`.

- **Transient** — health responds, count > 0, only some ticks error: OpenSearch restarted mid-reindex. The 512 MB heap (§4.4) is tight for OpenSearch 3.x; an OOM-restart drops connections mid-`_bulk`. Raise the heap (`-Xms1g -Xmx1g`, ≥2 GB RAM). On a node with no volume, each restart also loses the index (see the next entry).
- **Persistent** — the check itself gets `ConnectionError ... Connection refused`, count is 0 / every tick errors: the node isn't reachable on the private network at all. Railway private networking is IPv6-only (legacy) / dual-stack (new), but the stock image binds `network.host: 0.0.0.0` (IPv4 only), so connections over the IPv6 `*.railway.internal` address are refused. Bind IPv6 and redeploy:

```bash
railway variables --service opensearch --set "network.host=::"
```

Then re-run the check and read the `opensearch` service logs for OOM / `bind` / bootstrap errors, and for a `genos-opensearch:` line saying why the node refused to start (§4.4). Ref: [Railway private networking](https://docs.railway.com/private-networking).

### `index_not_found_exception` / `no such index [knowledge_chunks_current]` (404)

OpenSearch is reachable but the index is gone. On a node with no volume, an OpenSearch restart/redeploy wipes the index (production has a volume, §4.4). An _independent_ OpenSearch restart does not run `backend-django`'s pre-deploy `opensearch_setup` (§6). The next `opensearch-reindexer` run does (its entrypoint runs `opensearch_setup` first), which recreates an empty index, but its incremental pass (`--since-minutes`) does not bring back older content: that needs a full reindex.

Recover from the dashboard shell on `backend-django` (after confirming the embedding provider matches §4.7):

```bash
python manage.py opensearch_setup     # recreates index + alias, clears stale RagChunk rows
python manage.py opensearch_reindex   # FULL pass (no --since) — repopulates the whole corpus
```

`opensearch_setup` clearing the `RagChunk` table is essential here: those rows track "already indexed" by content hash, so a reindex against a freshly-wiped index would otherwise see every chunk as "unchanged" and skip it, leaving search empty.

**Durable fix:** keep a persistent volume on the `opensearch` service (§4.4) so the index survives restarts. Without one, every OpenSearch restart needs a manual full reindex (the second command above; the first only if the index is still missing).

### `FileNotFoundError: [Errno 2] No such file or directory: '/tmp/gemini-sa.json'` (reindexer, Vertex)

`EMBEDDING_PROVIDER=vertex` reads its service-account key from a file decoded out of `$GEMINI_SA_BASE64` at container start. That decode lives in the **Dockerfile CMD**, but the `opensearch-reindexer` cron's `startCommand` _replaces_ the CMD — so the key file is never written there and Vertex auth dies with this error. The cron's start command therefore runs through `backend_django/railway-reindexer-entrypoint.sh`, which repeats the decode before the reindex (wired up in `railway-reindexer.toml`). If you still hit this:

1. Confirm `$GEMINI_SA_BASE64` is set **on the `opensearch-reindexer` service** — env vars are not shared between services (§4.7). Without it the wrapper no-ops and the file stays missing.
2. Confirm the cron's `startCommand` points at the wrapper (`sh /app/railway-reindexer-entrypoint.sh --since-minutes 11 --catch-up --heartbeat opensearch-reindexer`), not `manage.py` directly.

To repopulate immediately without waiting on the cron, run a full reindex from the **`backend-django`** dashboard shell — that container _does_ have `/tmp/gemini-sa.json` (its Dockerfile CMD decoded it at boot):

```bash
python manage.py opensearch_reindex
```

### Search returns nothing / wrong mapping (`knowledge_chunks_current` is a concrete index)

Symptom: OpenSearch is up and `_count` shows docs, but Spotlight returns nothing (or search 500s). Cause: a write reached the alias name before `opensearch_setup` created the real index, so `action.auto_create_index` made `knowledge_chunks_current` a **concrete index with a dynamic mapping** — `embedding` becomes `float` (not `knn_vector`), and `team_id` / `acl_user_ids` / `search_text` become `text` (not `keyword`, no `.icu/.ja/.en` analyzers). The hybrid query's kNN clause then errors and the ACL term-filters match nothing, while the real index (`knowledge_chunks_v3`) sits empty because the alias name is taken.

Diagnose from the `backend-django` shell:

```bash
python manage.py shell -c "from origin.search_engine.opensearch_client import get_client, get_index_alias as A; c=get_client(); a=A(); p=list(c.indices.get_mapping(index=a).values())[0]['mappings']['properties']; print('is_concrete_index:', c.indices.exists(index=a), '| embedding:', p.get('embedding',{}).get('type'), '| team_id:', p.get('team_id',{}).get('type'))"
```

Healthy is `embedding: knn_vector | team_id: keyword`. If you see `embedding: float | team_id: text`, delete the rogue index and rebuild from the schema:

```bash
python manage.py shell -c "from origin.search_engine.opensearch_client import get_client; get_client().indices.delete(index='knowledge_chunks_current')"
python manage.py opensearch_setup --recreate     # builds the v3 index + alias + clears RagChunk
SEARCH_EMBEDDING_BATCH_SIZE=1 python manage.py opensearch_reindex   # full repopulate (Vertex: 1 input/request)
```

**Prevention:** the `opensearch-reindexer` now runs `opensearch_setup` before its first write (`railway-reindexer-entrypoint.sh`), so a wiped OpenSearch gets the correct index + alias before any bulk can auto-create a broken one. Belt-and-suspenders: set `action.auto_create_index=false` on the `opensearch` service.

### Frontend shows blank page / API calls go to `https://api/v2/...`

A `VITE_*` reference variable resolved to empty (service-name mismatch, or domain wasn't generated when the build ran). Bake in the literal domain and redeploy:

```bash
DJANGO_DOMAIN="your-django-service.up.railway.app"

railway variables --service frontend \
  --set "VITE_API_BASE_URL=https://$DJANGO_DOMAIN/api/v2" \
  --set "VITE_API_DJANGO_BASE_URL=https://$DJANGO_DOMAIN/api/v2" \
  --set "VITE_DJANGO_URL=https://$DJANGO_DOMAIN" \
  --set "VITE_MEDIA_ROOT_DJANGO=https://$DJANGO_DOMAIN/media"

railway redeploy --service frontend --yes
```

---

## Cheat sheet (full setup in ~20 commands)

```bash
brew install railway && railway login
cd /path/to/chat-app-prototype
railway init -n chat-app-prototype && railway link

railway add --database postgres
railway add --database redis

export JWT_SECRET=$(openssl rand -base64 48 | tr -d '\n')
export FLASK_SECRET=$(openssl rand -base64 48 | tr -d '\n')
export DJANGO_SECRET=$(openssl rand -base64 48 | tr -d '\n')
export COLLAB_SECRET=$(openssl rand -base64 48 | tr -d '\n')
export FIELD_KEY=$(python3 -c 'import base64,os; print(base64.urlsafe_b64encode(os.urandom(32)).decode())')
export INDEX_KEY=$(python3 -c 'import base64,os; print(base64.urlsafe_b64encode(os.urandom(32)).decode())')

# backend-django
railway add --service backend-django
railway variables --service backend-django \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "REDIS_URL=\${{Redis.REDIS_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=$FIELD_KEY" \
  --set "BLIND_INDEX_KEYS=$INDEX_KEY" \
  --set "ALLOWED_HOSTS=\${{RAILWAY_PUBLIC_DOMAIN}}" \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}" \
  --set "OPENSEARCH_PORT=9200" \
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_USERNAME=genos_app" \
  --set "OPENSEARCH_PASSWORD=\${{opensearch.OPENSEARCH_APP_PASSWORD}}" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}" \
  --set "OPENAI_API_KEY=sk-..." \
  --set "GEMINI_API_KEY=AIza..."
railway domain --service backend-django

# backend-flask
railway add --service backend-flask
railway variables --service backend-flask \
  --set "FLASK_SECRET_KEY=$FLASK_SECRET" \
  --set "DJANGO_BASEURL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/api/v2"
railway domain --service backend-flask

# backend-collab
railway add --service backend-collab
railway variables --service backend-collab \
  --set "JWT_SECRET=$JWT_SECRET" \
  --set "COLLAB_INTERNAL_SECRET=$COLLAB_SECRET" \
  --set "DJANGO_BASE_URL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/api/v2" \
  --set "PG_HOST=\${{Postgres.PGHOST}}" \
  --set "PG_PORT=\${{Postgres.PGPORT}}" \
  --set "PG_DATABASE=\${{Postgres.PGDATABASE}}" \
  --set "PG_USER=\${{Postgres.PGUSER}}" \
  --set "PG_PASSWORD=\${{Postgres.PGPASSWORD}}"
railway domain --service backend-collab

# opensearch: source genos-platform, Dockerfile docker/opensearch/Dockerfile;
# no public domain; attach a volume (§4.4). Run make-certs.sh first and paste
# OPENSEARCH_APP_PASSWORD + OPENSEARCH_TLS_{CA,CERT,KEY} in the Raw Editor (§4.4).
railway add --service opensearch
railway variables --service opensearch \
  --set "cluster.name=semantic-search-cluster" \
  --set "node.name=opensearch" \
  --set "discovery.type=single-node" \
  --set "bootstrap.memory_lock=true" \
  --set "OPENSEARCH_JAVA_OPTS=-Xms512m -Xmx512m -Dperformance_analyzer.enabled=false -Dperformance_analyzer.rca.enabled=false"

# opensearch-reindexer (set Source config in dashboard after this)
railway add --service opensearch-reindexer
railway variables --service opensearch-reindexer \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "ALLOWED_HOSTS=*" \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}" \
  --set "OPENSEARCH_PORT=9200" \
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_USERNAME=genos_app" \
  --set "OPENSEARCH_PASSWORD=\${{opensearch.OPENSEARCH_APP_PASSWORD}}" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}" \
  --set "OPENAI_API_KEY=sk-..."

# demo-user-cleanup (set Source config in dashboard after this)
# Cron: 0 3 * * *  — sweeps is_demo=True users older than 24h.
# REDIS_URL is required so post_delete signals can invalidate the cache
# keys backend-django serves (otherwise users see stale team/DM lists
# for up to 60s after a sweep).
railway add --service demo-user-cleanup
railway variables --service demo-user-cleanup \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "REDIS_URL=\${{Redis.REDIS_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "ALLOWED_HOSTS=*" \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}" \
  --set "OPENSEARCH_PORT=9200" \
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_USERNAME=genos_app" \
  --set "OPENSEARCH_PASSWORD=\${{opensearch.OPENSEARCH_APP_PASSWORD}}" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}"

# agent-judge-sampler (set Source config in dashboard after this)
# Cron: 0 * * * *  — F2: judges ~10% of grounded done-runs → AgentRunJudgement.
# Needs the SAME LLM creds as backend-django (GEMINI_API_KEY / Vertex set +
# GEMINI_MODEL); NOT OpenSearch (sources rebuilt from AgentStep rows) and NOT
# OPENAI (never embeds). RAG_JUDGE_SAMPLE_RATE defaults to 0.1.
railway add --service agent-judge-sampler
railway variables --service agent-judge-sampler \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "ALLOWED_HOSTS=*" \
  --set "GEMINI_API_KEY=AIza..."

# opensearch-maintenance (set Source config in dashboard after this)
# Cron: 0 5 * * *  — logs index health + expunges deleted docs at >= 5% share.
# No embedding/LLM keys needed (stats + merge only, never embeds).
railway add --service opensearch-maintenance
railway variables --service opensearch-maintenance \
  --set "DATABASE_URL=\${{Postgres.DATABASE_URL}}" \
  --set "DJANGO_SECRET_KEY=$DJANGO_SECRET" \
  --set "DJANGO_DEBUG=false" \
  --set "JWT_SECRET_KEY=$JWT_SECRET" \
  --set "FIELD_ENCRYPTION_KEYS=<same value as backend-django>" \
  --set "BLIND_INDEX_KEYS=<same value as backend-django>" \
  --set "ALLOWED_HOSTS=*" \
  --set "OPENSEARCH_HOST=\${{opensearch.RAILWAY_PRIVATE_DOMAIN}}" \
  --set "OPENSEARCH_PORT=9200" \
  --set "OPENSEARCH_USE_SSL=true" \
  --set "OPENSEARCH_USERNAME=genos_app" \
  --set "OPENSEARCH_PASSWORD=\${{opensearch.OPENSEARCH_APP_PASSWORD}}" \
  --set "OPENSEARCH_CA_CERT=\${{opensearch.OPENSEARCH_TLS_CA}}"

# frontend
railway add --service frontend
railway variables --service frontend \
  --set "VITE_API_BASE_URL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/api/v2" \
  --set "VITE_API_DJANGO_BASE_URL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/api/v2" \
  --set "VITE_DJANGO_URL=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}" \
  --set "VITE_MEDIA_ROOT_DJANGO=https://\${{backend-django.RAILWAY_PUBLIC_DOMAIN}}/media" \
  --set "VITE_WS_BASE_URL=wss://\${{backend-flask.RAILWAY_PUBLIC_DOMAIN}}" \
  --set "VITE_COLLAB_URL=wss://\${{backend-collab.RAILWAY_PUBLIC_DOMAIN}}" \
  --set "VITE_VAPID_PUBLIC_KEY=BAw9moJxvztZmoIil3wuNr-q52xaUcwOlKfKc3F1WMvfjF_bi_Xf7HCIT3w2Td7BOTSw3zJvyUplp-coule3vAM" \
  --set "VITE_POSTHOG_KEY=phc_..." \
  --set "VITE_POSTHOG_HOST=https://us.i.posthog.com"
railway domain --service frontend

# CORS / CSRF (after frontend domain exists)
# First provisioning only — these are *.up.railway.app values, and --set
# overwrites. Once a custom domain is live, that origin must be in the value
# too (comma-separated) or every real browser is refused. See §4.5.
railway variables --service backend-django \
  --set "CSRF_TRUSTED_ORIGINS=https://\${{frontend.RAILWAY_PUBLIC_DOMAIN}}" \
  --set "CORS_ALLOWED_ORIGINS=https://\${{frontend.RAILWAY_PUBLIC_DOMAIN}}"
railway variables --service backend-flask \
  --set "CORS_ORIGINS=https://\${{frontend.RAILWAY_PUBLIC_DOMAIN}}"

# Dashboard one-time steps (§5):
#   - Set Root Directory + Config Path per service
#   - opensearch: disable public domain; attach a volume at /usr/share/opensearch/data (§4.4)
#   - opensearch-reindexer: set Root Directory=/ and Config Path=backend_django/railway-reindexer.toml
#   - demo-user-cleanup: set Root Directory=/ and Config Path=backend_django/railway-demo-cleanup.toml
#   - agent-judge-sampler: set Root Directory=/ and Config Path=backend_django/railway-judge-sampler.toml
#   - opensearch-maintenance: set Root Directory=/ and Config Path=railway-opensearch-maintenance.toml
railway open

# Deploy again what is live. A new version goes live with genos-platform tools/release
# (Railway deploys the branch `release`, not `main`)
for svc in backend-django backend-flask backend-collab frontend; do
  railway redeploy --service "$svc" --yes
done

# Initial reindex — run from the Railway dashboard shell on backend-django
# (railway run cannot reach opensearch.railway.internal from your laptop)
# Dashboard: backend-django → latest deployment → Shell → run:
#   python manage.py opensearch_reindex
```
