# File purge: the daily run on backend-django (runbook)

**Task:** [#MIP-2281](https://app.genosai.dev/workspace/tasks/project/1/task/3373). **Code:** `genos-api` `origin/services/file_purge.py`, `run_file_purge`, `scripts/trigger_file_purge.py`.

## What it does

Three commands delete uploaded files, so they must run where the media volume is mounted, which is `backend-django` only:

| Command | Takes | Per run |
| --- | --- | --- |
| `purge_deleted_tasks` | tasks with status Deleted for more than 30 days, with their files, comments and history | at most 20 tasks |
| `purge_detached_note_attachments` | files of notes that are gone | at most 100 rows |
| `purge_orphaned_task_files` | task files no row names, older than 7 days (never a live task's) | at most 100 files |

The `file-purge` cron (daily, **04:50 UTC**) runs `scripts/trigger_file_purge.py`, which only sends one call to `POST /api/v2/internal/file-purge/`. `backend-django` then starts `run_file_purge` as a **separate process**, never on a request thread. The process runs at low CPU priority and is the first one the kernel kills if the container runs out of memory. It is killed after 15 minutes. One run at a time (a database lock). The log shows **counts only**.

## The token

The call carries `FILE_PURGE_TRIGGER_TOKEN` as a bearer token, and `backend-django` compares it in constant time. It is a secret of its own: it opens this one route and nothing else. The cron is a plain script that loads no Django settings, so its service holds **two variables only**, `DJANGO_BASE_URL` and `FILE_PURGE_TRIGGER_TOKEN`, and none of `backend-django`'s keys. Never give it `DJANGO_SECRET_KEY` or `DATABASE_URL`.

- Unset, or shorter than 32 characters, on `backend-django`: every call is refused with 404 (the feature is off).
- The call carries no choices. Someone who holds the token can only start the same bounded run that `FILE_PURGE_MODE` allows, at most 10 calls a minute per address.
- Make it with `openssl rand -hex 32`. Never paste it into a chat, a task or a log.

**Rotate** (tier A, [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md)): set a new value on `backend-django`, let it redeploy, then redeploy `file-purge` (a reference variable reaches a service at its next deploy, not at runtime). A mismatch only fails the daily call.

## The switch

`FILE_PURGE_MODE` on **backend-django**:

| Value | Effect |
| --- | --- |
| unset, `off`, or anything else | nothing runs (the default) |
| `dry-run` | counts only |
| `apply` | deletes **for good** |

## Heartbeat and alerts

`backend-django` writes the `file-purge` heartbeat: from the run, or, while the switch is off, from the call itself. So a success means the work ran. A failed step, including a file that could not be deleted, raises `cron:file-purge` at once; so does a run that was killed or died, while the web worker that started it is still alive. A run that ends any other way raises it after 26 hours without a success. A run also ends itself after 16 minutes. The alert tick watches this cron **only after its first report**, so nothing pages before the service exists. A call that is refused or does not arrive marks the Railway run red and, after a first report, is missed after 26 hours.

## Switch-on (production; Ken's go for each step)

1. Merge the genos-platform PR that declares `FILE_PURGE_MODE` and `FILE_PURGE_TRIGGER_TOKEN` **before** setting either, or the next platform `railway config apply` deletes it.
2. Merge the genos-api PR and let `backend-django` deploy. Nothing runs: the switch is unset.
3. From the genos-api checkout: `railway config plan` (read it: `file-purge` is the only new service, `to destroy` is 0), then `railway config apply`.
4. Generate a token (`openssl rand -hex 32`) and set it as `FILE_PURGE_TRIGGER_TOKEN` on `backend-django`. On `file-purge` set exactly two variables: `FILE_PURGE_TRIGGER_TOKEN` as the reference `${{backend-django.FILE_PURGE_TRIGGER_TOKEN}}`, and `DJANGO_BASE_URL` = the public API base (`https://api.genosai.dev`).
5. Run the cron once by hand (switch still unset). Expect `trigger_file_purge: off (mode off)` in its log and a `file-purge` heartbeat (`answered 404` means the two tokens differ or `backend-django` has none). **Do this**: before the first heartbeat, a broken setup pages nobody.
6. Set `FILE_PURGE_MODE=dry-run` on `backend-django`, run the cron once, and read the counts in **backend-django's** log. Post them on the task.
7. Ken reads the counts. Check that a media backup exists (`BACKUP_RESTORE.md`).
8. Set `FILE_PURGE_MODE=apply`. After the first run, read the counts again. A backlog drains over the following days. Collaborative bodies of purged tasks are left to `collab-orphan-sweep`.

**Rollback:** unset `FILE_PURGE_MODE` (or set `off`); to refuse the cron's call too, unset `FILE_PURGE_TRIGGER_TOKEN`. What was deleted comes back only from a backup, and a restore replays the erasure log (`BACKUP_RESTORE.md`).

## By hand

`railway ssh --service backend-django`, then `python manage.py <command>` (a dry run) as before, or `FILE_PURGE_MODE=dry-run python manage.py run_file_purge` for all three.
