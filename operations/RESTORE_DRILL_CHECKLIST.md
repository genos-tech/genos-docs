# Restore drill checklist

The step-by-step version of [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §9
(MIP-2248). Who: Ken (workspace owner). Time: **about 30 minutes**, plus
about 10 minutes of preparation. Where: the Mac, in one terminal.

## 0. What this drill proves, and what it does not

Railway restores a volume backup **only into the same project and
environment**, mounted at the live volume's path
([Railway: Volume backups](https://docs.railway.com/volumes/backups), read
2026-11-29). There is no documented way to open a backup of production's
volume in a separate instance. So:

| Proven by this drill | **Not** proven |
| --- | --- |
| A copy of production's database restores into an empty server, with the same row counts | That Railway's daily or weekly backups can be restored (they are only checked to **exist**, step 1) |
| The keyrings you hold decrypt it: sign-in by email works | A restore onto Railway itself (new services, variables, domains) |
| A known task, note and file open | The search index rebuild (not needed to prove the data) |
| A copy of the uploads matches production file for file | The sockets, collab and web client against the copy |

A real Railway restore into a separate instance needs point-in-time recovery
(§8), which is a decision of its own.

**Never, during this drill:**

- never click **Restore** on a Railway backup, and never **Deploy** a staged
  change. A restore replaces production's data;
- never run a `pg_restore` whose target is a Railway address;
- do not run it on the Ubuntu agent machine: the files hold every tenant's
  data, and agents work there.

**Rehearsed** on 2026-11-29 against a local stand-in (a seeded demo
workspace on Postgres 18 with two-factor on, `railway ssh` replaced by
`docker exec`): sections 1 (version query), 3, 4 and 6 ran as written. **Not
tried:** anything on Railway, including `railway ssh` into the Postgres
service, and the macOS-only commands (`fdesetup`, `tmutil`). The times in
this page are estimates.

## 1. Before you start (preparation, about 10 minutes)

Have these **three things open**:

1. **Railway dashboard**: the Genos project, `production` environment
   ([railway.com](https://railway.com/dashboard)).
2. **A terminal on the Mac**: Docker running, the Railway CLI logged in and
   linked to that project and environment (`railway status` says so), and a
   `genos-api` checkout.
3. **Password manager**: your Genos email and password, your authenticator
   app, and `FIELD_ENCRYPTION_KEYS` and `BLIND_INDEX_KEYS`. Use your offline
   copy of the two keyrings if you have one: that also proves the copy. If
   not, read them from backend-django → Variables, and note it in §6
   (a backup is useless if the only copy of the keys is lost with Railway).

If you sign in to Genos only with Google or GitHub, see step 4c.

Check that FileVault is on (System Settings → Privacy & Security). Then type
`bash` (the commands assume it), and:

```bash
fdesetup status
umask 077
mkdir -p ~/genos-drill/media && cd ~/genos-drill
tmutil addexclusion ~/genos-drill
step() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $*" | tee -a ~/genos-drill/times.txt; }

# The api image, from the code production runs (main). Use your checkout's path.
git -C ~/git/genos-split/genos-api fetch origin
git -C ~/git/genos-split/genos-api archive origin/main | docker build -t genos-drill-api -

# Production's Postgres major version: 180006 means 18.
railway ssh --service backend-django \
  "python manage.py shell -c \"from django.db import connection as c; print(c.pg_version)\""
export PG_IMAGE=postgres:18
docker pull "$PG_IMAGE" && docker pull redis:7-alpine
```

If the version does not start with `18`, set `PG_IMAGE` to that major
version. Write it into `BACKUP_RESTORE.md` §6 (still blank there).

Save the counting query (row counts, sequences and the collaborative
documents' hash; it reads no content):

```bash
cat > counts.sql <<'SQL'
select 'rows', table_name,
       (xpath('/row/c/text()',
              query_to_xml(format('select count(*) as c from public.%I', table_name),
                           false, true, '')))[1]::text::bigint::text
  from information_schema.tables
 where table_schema = 'public' and table_type = 'BASE TABLE'
union all
select 'seq', sequencename, coalesce(last_value, 0)::text
  from pg_sequences
 where schemaname = 'public'
order by 1, 2;
select 'yjs', count(*), md5(string_agg(document_name || ':' || md5(data), ',' order by document_name))
  from yjs_documents;
SQL
```

## 2. Look at Railway's backups (3 minutes)

Dashboard only. **Look, do not click Restore.**

| Look at | Write down |
| --- | --- |
| Postgres → **Backups** | schedules that are on; date and time of the newest backup; its size |
| backend-django → **Backups** | the same for the uploads volume. This settles the "unconfirmed" note in `BACKUP_RESTORE.md`. If no schedule is on, turn on weekly and say so |

The **age of the newest backup** is today's real data loss if production were
lost now (RPO). With a daily schedule the worst case is about 24 hours.

## 3. Take the copies from production (about 7 minutes)

These commands only read production. Do them at a quiet time and do not edit
anything in Genos until the counts are taken.

### 3a. Database

```bash
step "dump start"
railway ssh --service Postgres \
  'pg_dump "$DATABASE_URL" -Fc --no-owner --no-privileges | base64' \
  | tr -d '\r' | base64 -d > prod.dump
step "dump done"

# Counts on production, straight after the dump.
Q=$(base64 < counts.sql | tr -d '\n')
railway ssh --service Postgres \
  "echo $Q | base64 -d | psql \"\$DATABASE_URL\" -At -F' '" \
  | tr -d '\r' > src-counts.txt

ls -lh prod.dump
docker run --rm -i "$PG_IMAGE" pg_restore --list < prod.dump | grep -c 'TABLE DATA'
tail -n 1 src-counts.txt
```

Expect a number around 100 or more, and a last line starting with `yjs`.

If `railway ssh` into the Postgres service does not work, use the fallback in
`BACKUP_RESTORE.md` §2.2 (turn the TCP proxy on, dump, **turn it off
again**, and check that it is off).

### 3b. Uploads

```bash
step "uploads copy start"
railway ssh --service backend-django \
  'cd "${DJANGO_MEDIA_ROOT:-/app/uploads}" && tar -czf - . | base64' \
  | tr -d '\r' | base64 -d > media.tgz
railway ssh --service backend-django \
  'cd "${DJANGO_MEDIA_ROOT:-/app/uploads}" && find . -type f -print0 | sort -z | xargs -0 sha256sum' \
  | tr -d '\r' > media.sha256
step "uploads copy done"
ls -lh media.tgz && wc -l media.sha256
```

## 4. Restore into throwaway containers (about 5 minutes)

**The RTO clock starts here.** The network is `--internal`: nothing in the
copy can reach the internet, so it cannot send mail, push or webhooks. Give
the containers no other credential than the ones below.

```bash
step "RTO start: restore"
docker network create --internal genos-drill
docker run -d --name genos-drill-pg --network genos-drill \
  -e POSTGRES_PASSWORD=drill "$PG_IMAGE"
docker run -d --name genos-drill-redis --network genos-drill redis:7-alpine
until docker exec genos-drill-pg pg_isready -h 127.0.0.1 -U postgres; do sleep 1; done

docker exec genos-drill-pg createdb -U postgres restored
docker exec -i genos-drill-pg pg_restore -U postgres -d restored \
  --no-owner --no-privileges --exit-on-error < prod.dump && step "database restored"

tar -xzf media.tgz -C media && step "uploads unpacked"
```

### 4a. Counts (before anything else writes to the copy)

```bash
docker exec -i genos-drill-pg psql -U postgres -d restored -At -F' ' \
  < counts.sql > dst-counts.txt
diff src-counts.txt dst-counts.txt && echo "every row count, sequence and document matches"
step "counts compared"
```

Pass: no difference, or small differences on busy tables only (events,
tokens, heartbeats), where production kept writing after the dump. A table
that is missing or far lower is a **fail**.

### 4b. Start the api on the copy

Paste each keyring when asked. `read -s` shows nothing and keeps it out of
the shell history.

```bash
read -rsp 'FIELD_ENCRYPTION_KEYS: ' FIELD_ENCRYPTION_KEYS; echo
read -rsp 'BLIND_INDEX_KEYS: ' BLIND_INDEX_KEYS; echo
export FIELD_ENCRYPTION_KEYS BLIND_INDEX_KEYS

docker run -d --name genos-drill-api --network genos-drill \
  -e PORT=8000 -e DJANGO_DEBUG=true -e ALLOWED_HOSTS=localhost \
  -e DATABASE_URL='postgresql://postgres:drill@genos-drill-pg:5432/restored?sslmode=disable' \
  -e REDIS_URL=redis://genos-drill-redis:6379/1 \
  -e DJANGO_MEDIA_ROOT=/drill-media -v "$PWD/media:/drill-media:ro" \
  -e FIELD_ENCRYPTION_KEYS -e BLIND_INDEX_KEYS \
  genos-drill-api

until docker exec genos-drill-api python -c \
  "import socket; socket.create_connection(('localhost', 8000), 2)" 2>/dev/null; do sleep 2; done
step "api up"
docker exec genos-drill-api python manage.py migrate --plan | tail -n 3
```

Pass: `No planned migration operations.` If migrations are listed, `main` is
ahead of the deployed release: run
`docker exec genos-drill-api python manage.py migrate`.

### 4c. Sign in by email, open a task, a note and a file

```bash
cat > verify.py <<'PY'
import getpass, json, os, sys, urllib.error, urllib.request
from urllib.parse import quote

sys.path.insert(0, "/app")
os.environ.setdefault("DJANGO_SETTINGS_MODULE", "apis.settings")
import django

django.setup()
from django.apps import apps

TASK_ID = int(os.environ.get("TASK_ID") or 3340)  # MIP-2248 itself
NOTE_ID = int(os.environ.get("NOTE_ID") or 319)  # a task note: "Findings: security ..."


def call(path, body=None, token=None, raw=False):
    req = urllib.request.Request("http://localhost:8000" + path)
    if token:
        req.add_header("Authorization", "Bearer " + token)
    if body is not None:
        req.data = json.dumps(body).encode()
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=60) as res:
            data = res.read()
    except urllib.error.HTTPError as err:
        sys.exit(f"FAIL {path.split('?')[0]}: HTTP {err.code} {err.read()[:200]!r}")
    return data if raw else json.loads(data)


email = input("Genos email: ").strip()
signed = call("/api/v2/user/signin/", {"email": email, "password": getpass.getpass()})
if signed.get("mfa_required"):
    code = input("Two-factor code: ").strip()
    signed = call("/api/v2/user/signin/mfa/", {"mfa_token": signed["mfa_token"], "code": code})
token = signed["access"]
if signed["email"].lower() != email.lower():
    sys.exit("FAIL: signed in, but the stored email does not decrypt to the one typed")
print("OK sign-in by email (both keyrings work)")

task = apps.get_model("origin", "TaskMaster").objects.get(task_id=TASK_ID)
rows = call(
    f"/api/v2/task/getTask/?team_id={task.team_id}&project_id={task.project_id}"
    f"&task_id={TASK_ID}&attachments=meta",
    token=token,
)
if not rows:
    sys.exit("FAIL: the task is not returned")
print(f"OK task {rows[0]['displayId']}: {rows[0]['title']}")

note = apps.get_model("origin", "TaskNoteMaster").objects.get(note_id=NOTE_ID)
got = call(f"/api/v2/note/task/single/?team_id={note.team_id}&note_id={NOTE_ID}", token=token)
print(f"OK note {NOTE_ID}: {got['title']}")

# The newest uploaded file you may open, fetched through the api.
files = apps.get_model("origin", "TaskAttachments").objects.order_by("-pk")
for name in (str(row.attached_file) for row in files[:50]):
    req = urllib.request.Request("http://localhost:8000/media/" + quote(name))
    req.add_header("Authorization", "Bearer " + token)
    try:
        with urllib.request.urlopen(req, timeout=60) as res:
            size = len(res.read())
    except urllib.error.HTTPError:
        continue
    print(f"OK file {name} ({size} bytes)")
    break
else:
    sys.exit("FAIL: none of the newest 50 task attachments could be opened")
PY

docker cp verify.py genos-drill-api:/tmp/verify.py
docker exec -it genos-drill-api python /tmp/verify.py \
  && step "sign-in, task, note, file verified"
```

A `FAIL` line stops the script, and its time is not logged. `HTTP 401` on
`signin/` means a wrong password or wrong `BLIND_INDEX_KEYS`; an error on the
two-factor step with a fresh code means wrong `FIELD_ENCRYPTION_KEYS`. To
retry with other keys, `docker rm -f genos-drill-api` and repeat step 4b.

Compare the task title and note title with what production shows. To check
other items, add `-e TASK_ID=<number> -e NOTE_ID=<number>` after `-it` (the
task number is the last part of the task's URL).

**If you have no password** (Google or GitHub sign-in only), set one on the
copy first, never on production. The lookup by email still proves the
keyrings:

```bash
docker exec -it genos-drill-api python manage.py shell -c "
from getpass import getpass
from django.contrib.auth import get_user_model
u = get_user_model().objects.with_email(input('Genos email: ').strip()).first()
assert u, 'no account for that email: check BLIND_INDEX_KEYS'
u.set_password(getpass('Drill-only password: ')); u.is_email_verified = True; u.save()
"
```

### 4d. Files: every upload, and every row that names one

```bash
# The mounted copy against production's checksums.
docker exec -i genos-drill-api sh -c \
  'cd /drill-media && sha256sum --quiet -c -' < media.sha256 && step "every file matches"
# Rows whose file is missing.
docker exec genos-drill-api python manage.py media_check && step "media_check passed"
```

Pass: `every file matches`, and `Every referenced file is present.` If
`media_check` reports missing files, run it on production too
(`railway ssh --service backend-django "python manage.py media_check"`): the
same numbers mean they were already missing, which is a finding to file, not
a failed restore.

### 4e. Erasure replay (dry run)

After a real restore, erased data must be erased again
(`BACKUP_RESTORE.md` §2.6). This only checks that the command runs on a
restored copy. It writes nothing.

```bash
SINCE=$(docker exec genos-drill-api python -c \
  "from datetime import datetime, timedelta, timezone as z; print((datetime.now(z.utc)-timedelta(days=7)).strftime('%Y-%m-%dT%H:%M:%SZ'))")
docker exec genos-drill-api python manage.py replay_erasures --since "$SINCE" \
  && step "RTO stop: verified"
```

Pass: it prints `DRY RUN` and counts. Do not add `--apply`.

## 5. Record (5 minutes)

`cat times.txt`, then fill in one row of the table in
[`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §6 "Restore drill results", and add
the same figures as a comment on the task:

| Figure | How to get it |
| --- | --- |
| Date | today |
| Database / dump / uploads size | `docker exec genos-drill-pg psql -U postgres -d restored -Atc "select pg_size_pretty(pg_database_size('restored'))"`, `ls -lh prod.dump media.tgz` |
| **RTO** | `RTO stop` minus `RTO start`. It excludes noticing the problem, creating Railway services, variables, domains and the search reindex |
| **RPO** | age of the newest Railway backup in step 2, Postgres and uploads separately |
| Dump / uploads copy time | the step lines of §3 |
| Result | pass, or what failed |
| Copy taken and deleted | both times (policy 03 §6 asks for them) |
| Keyrings came from | offline copy, or the Railway dashboard |

Copy these before step 6: it deletes `times.txt`.

## 6. Clean up (3 minutes)

```bash
docker rm -f -v genos-drill-api genos-drill-pg genos-drill-redis
docker network rm genos-drill
docker image rm genos-drill-api
unset FIELD_ENCRYPTION_KEYS BLIND_INDEX_KEYS Q
cd ~ && rm -rf ~/genos-drill
tmutil removeexclusion ~/genos-drill 2>/dev/null
docker ps -a | grep -c genos-drill        # 0
ls ~/genos-drill 2>&1                     # "No such file or directory"
```

Then close the terminal, and in the dashboard check:

- no staged change is waiting on the project canvas;
- Postgres has no TCP proxy (it must be off, §5 of `BACKUP_RESTORE.md`);
- the backup schedules are still on.

## 7. Afterwards

- Set the next drill date in `BACKUP_RESTORE.md` §9 (three months on) and put
  it in your calendar.
- Anything that failed or did not match this page: file a task, and keep a
  dump as in `BACKUP_RESTORE.md` §2.2 the same day.
- Tell an agent the figures; it records them and closes MIP-2248.

## 8. Optional, and a separate decision: Railway point-in-time recovery

Railway's
[point-in-time recovery](https://docs.railway.com/volumes/point-in-time-recovery)
(read 2026-11-29) restores into a **new Postgres service** and does not touch
the source, which would allow a drill of Railway's own mechanism. It is **not
on** as far as these docs record, and this checklist does not need it. Before
turning it on, decide:

- enabling it redeploys the production Postgres (a short outage) and creates
  a storage bucket, billed by size;
- it keeps about four weekly full backups, roughly 4 weeks, counted from the
  day it is enabled. The privacy page says backups are kept up to 27 days, so
  that statement has to be checked first.
