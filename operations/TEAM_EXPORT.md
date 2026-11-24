# Team data export for a departing customer

Operator runbook for `manage.py export_team` (genos-api, MIP-2257). The DPA
draft (`legal/DATA_PROCESSING_ADDENDUM_DRAFT.md`) promises an export window
when the service stops for a customer. There is no UI: the customer asks,
the owner runs this. A per-member export (`account_export`) is a different
thing and never contains the team's data.

## What it writes

One directory, JSON Lines (one object per line, read and written as a
stream, so memory stays small):

| File                                                   | Holds                                                                                                            |
| ------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------- |
| `manifest.json`                                        | format version, team id, options, counts                                                                         |
| `members.jsonl`                                        | username and role per member. Emails only with `--include-emails`                                                |
| `projects.jsonl`, `tasks.jsonl`, `task_comments.jsonl` | projects with members, tasks (JSON body and `content_markdown`), comments                                        |
| `notes.jsonl`                                          | personal, task and chat notes: BlockNote JSON `body` and `body_markdown`                                         |
| `channels.jsonl`, `messages.jsonl`                     | chats with members, every message (JSON body and plain text)                                                     |
| `files/<kind>/<id>/<name>`                             | task and message attachment files. A missing stored file is counted in the manifest (`files missing`), not fatal |

Never exported: passwords, tokens, key hashes, OAuth or webhook secrets, AI
history, other teams' data.

## Guards

- Refuses without `--yes`.
- Refuses when `RAILWAY_SERVICE_NAME` is `backend-django` (the production web
  container): a big export would starve requests.
- Refuses a non-empty `--out`.
- Writes a security event (`data.exported`, source `operator`, target team,
  with your OS user and `--reason`) **before** writing data. No audit row, no
  export. That event also raises the usual "data exported" alert: expected.

## Steps

The uploads volume is attached to `backend-django` only, so a worker cannot
see the files. Run it where both the database and the files are:

1. Restore a copy of production on a trusted machine
   ([`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §2.3 for Postgres, §3.2 for the
   media volume). Do not run it against production from the web container.
2. Dry check: confirm the team id (Settings, or a count in the restored DB).
3. Run, on the restored copy (no secrets in the command line):

   ```
   python manage.py export_team <team_id> --out /secure/export-<team_id> \
       --reason "customer request <date>" --yes
   ```

   Add `--include-emails` only if the customer asked for member emails.

4. Check the counts printed (they match the customer's expectations: tasks,
   messages, files) and open `manifest.json`.

## Sending it securely, then deleting

1. Compress and encrypt: `tar -C /secure -cf - export-<team_id> | age -p -o export-<team_id>.tar.age`
   (or `gpg -c`). Use a long passphrase.
2. Upload to a short-lived, access-controlled link (expires in 7 days, one
   recipient). Never email the archive.
3. Send the passphrase **through another channel** (phone or a different
   messenger), never with the link.
4. When the customer confirms receipt, or after 14 days at the latest, delete
   the archive, the encrypted file, the upload and the restored database copy
   (`shred -u` the files, drop the database). Note the date in the task.
5. Record on the customer's task: date, `--reason`, who ran it, counts, the
   deletion date. The security event is the audit trail.

## Limits

Streaming keeps memory bounded, but a team with many large files needs disk
for the whole archive. Export is a point-in-time copy of the restored backup:
later changes are not in it.
