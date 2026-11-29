# File purge: the daily run on backend-django (runbook)

**Task:** [#MIP-2281](https://app.genosai.dev/workspace/tasks/project/1/task/3373). **Code:** `genos-api` `origin/services/file_purge.py`, `run_file_purge`, `trigger_file_purge`.

## What it does

Three commands delete uploaded files, so they must run where the media volume is mounted, which is `backend-django` only:

| Command | Takes | Per run |
| --- | --- | --- |
| `purge_deleted_tasks` | tasks with status Deleted for more than 30 days, with their files, comments and history | at most 20 tasks |
| `purge_detached_note_attachments` | files of notes that are gone | at most 100 rows |
| `purge_orphaned_task_files` | task files no row names, older than 7 days (never a live task's) | at most 100 files |

The `file-purge` cron (daily, **04:50 UTC**) runs `trigger_file_purge`, which only sends a signed call to `POST /api/v2/internal/file-purge/`. `backend-django` then starts `run_file_purge` as a **separate process**, never on a request thread. The process runs at low CPU priority and is the first one the kernel kills if the container runs out of memory. It is killed after 15 minutes. One run at a time (a database lock). The log shows **counts only**.

The signature uses `DJANGO_SECRET_KEY` (Django `signing`, valid 5 minutes), so the cron's value must equal `backend-django`'s. The call carries no choices.

## The switch

`FILE_PURGE_MODE` on **backend-django**:

| Value | Effect |
| --- | --- |
| unset, `off`, or anything else | nothing runs (the default) |
| `dry-run` | counts only |
| `apply` | deletes **for good** |

## Heartbeat and alerts

`backend-django` writes the `file-purge` heartbeat: from the run, or, while the switch is off, from the call itself. So a success means the work ran. A failed step raises `cron:file-purge` at once; a run that stops (also one that was killed) raises it after 26 hours without a success. The alert tick watches this cron **only after its first report**, so nothing pages before the service exists. A call that is refused or does not arrive marks the Railway run red and, after a first report, is missed after 26 hours.

## Switch-on (production; Ken's go for each step)

1. Merge the genos-platform PR that declares `FILE_PURGE_MODE` **before** setting the variable, or the next platform `railway config apply` deletes it.
2. Merge the genos-api PR and let `backend-django` deploy. Nothing runs: the switch is unset.
3. From the genos-api checkout: `railway config plan` (read it: `file-purge` is the only new service, `to destroy` is 0), then `railway config apply`.
4. Set on `file-purge`: the variables its block in `.railway/railway.ts` lists, with `DJANGO_SECRET_KEY` as the reference `${{backend-django.DJANGO_SECRET_KEY}}`, and `DJANGO_BASE_URL` = the public API base (`https://api.genosai.dev`).
5. Run the cron once by hand (switch still unset). Expect `trigger_file_purge: off (mode off)` in its log and a `file-purge` heartbeat. **Do this**: before the first heartbeat, a broken setup pages nobody.
6. Set `FILE_PURGE_MODE=dry-run` on `backend-django`, run the cron once, and read the counts in **backend-django's** log. Post them on the task.
7. Ken reads the counts. Check that a media backup exists (`BACKUP_RESTORE.md`).
8. Set `FILE_PURGE_MODE=apply`. After the first run, read the counts again. A backlog drains over the following days. Collaborative bodies of purged tasks are left to `collab-orphan-sweep`.

**Rollback:** unset `FILE_PURGE_MODE` (or set `off`). What was deleted comes back only from a backup, and a restore replays the erasure log (`BACKUP_RESTORE.md`).

## By hand

`railway ssh --service backend-django`, then `python manage.py <command>` (a dry run) as before, or `FILE_PURGE_MODE=dry-run python manage.py run_file_purge` for all three.
