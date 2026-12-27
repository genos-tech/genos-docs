# When a release is bad: hotfix and rollback

For the server (genos-api), live messages (genos-sockets), note editing (genos-collab) and the web app
(genos-frontend). Production runs on Railway only. Updated 2026-12-27 (MIP-4090).

**Which way does production deploy?** Ask, do not guess:

```bash
genos-platform/tools/release/release mode    # OFF = every merge goes live. ON = only a release does
```

It is **OFF** today. The commands below are from
[the release command](https://github.com/genos-tech/genos-platform/blob/main/tools/release/README.md).
Each one is a dry run until you add `--apply --yes`. An apply changes production: it needs Ken's go, unless
Ken has given it before.

| What is wrong | Do this | Time |
| --- | --- | --- |
| One AI tool misbehaves | §1: hide the tool | one deploy |
| The new version is broken, people notice | §3: roll back **now**, then §4 | about a minute |
| A small fault, the fix is known | §5: hotfix | checks + one deploy |
| Data was damaged | A rollback does not help: §2 | |

---

## 1. Hide an AI tool: `AGENT_DISABLED_TOOLS`

Tool names, separated by commas, that the model no longer sees. Unset hides nothing. An unknown name
writes an ERROR and hides nothing: look in the logs for `AGENT_DISABLED_TOOLS active` or `unknown tool(s)`.

```bash
railway variable set --service backend-django "AGENT_DISABLED_TOOLS=search_web,create_task"
```

Setting it starts a deploy. To end it: `railway variable delete --service backend-django AGENT_DISABLED_TOOLS`.

- It covers **new** turns. A write that already waits for approval still runs if the person approves it.
- It is set on one service. A scheduled job that runs the agent has its own variables.
- It is not in genos-platform `.railway/railway.ts`, so the next `railway config apply` would delete it (the
  plan guard says so). Add it there if it stays longer than a day.

## 2. What does not go back

A rollback changes the running code. These stay as the new version left them:

| Stays | What to do |
| --- | --- |
| **The database.** Its migrations stay, and so does every row the new version wrote | Before you roll back the server, ask: can the older code work with these tables? An added table or column: yes. A removed or renamed one: no, so fix forward (§5). `release rollback api` names the migrations |
| Notes edited meanwhile, uploaded files, the search index, sent emails and notifications | Nothing. Damaged data: [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) |
| The web page people have open | They keep the version they loaded until they reload |
| The other services | Each is rolled back alone. Did the web app start to use something new in the server? Roll back the web app first |

**One thing does go back that you may not want: the variables.** Railway restores the values of that older
version ([docs](https://docs.railway.com/deployments/deployment-actions#rollback)). If a secret was rotated
since then ([`SECRET_ROTATION.md`](SECRET_ROTATION.md)), a rollback brings the old, dead key back: use §4 or §5.

## 3. Roll back

```bash
release rollback api                    # read it: what leaves production, which migrations stay
release rollback api --apply --yes      # api, sockets, collab or web
```

It takes Railway's stored image of the version before, waits until it is healthy and asks the public address.
A second rollback goes one version further back. `--to <commit>` picks one.

| | Service | How long (§6) | Good to know |
| --- | --- | --- | --- |
| `api` | `backend-django` | 1 to 1½ min | No answers for about 30 s: the uploads disk can be used by one container only. The 26 scheduled jobs stay on the new version; `--jobs` takes them back too, and each then runs once |
| `sockets` | `backend-flask` | ½ to 1 min | Open connections drop and connect again |
| `collab` | `backend-collab` | ½ to 1 min | The same. `--jobs` takes `collab-orphan-sweep` back too |
| `web` | `frontend` | about 1 min or less | |

**By hand,** without the command: Railway dashboard → the service → **Deployments** → ⋮ on the version
before → **Rollback**.

**Then, today (releases OFF):** `main` still holds the fault, and **the next merge puts it back live.** Revert
it on `main` at once (§4), and merge nothing else in that repository before.

**Then, after the switch (releases ON):** nothing comes back by itself. The daily release refuses that
repository. When the fault is fixed or reverted on `main`: `release go --after-rollback --apply --yes`.

**After 120 hours** Railway no longer promises to have the image
([Pro plan](https://docs.railway.com/pricing/plans#image-retention-policy)), and the command says so. Then:

1. Revert the pull request (§4): the same result, one build later. This is the better way.
2. Or, in the dashboard, ⋮ → **Redeploy** on the old version: Railway builds it again from its commit, with its
   old variables.

## 4. Take it out for good: revert the pull request

```bash
git switch -c revert-<number> origin/main
git revert -m 1 <merge commit>     # without -m 1 when the pull request was squashed
git push -u origin revert-<number>
```

Open the pull request, wait for green checks, merge.

- **OFF:** the merge is live after one deploy.
- **ON:** the merge waits for 13:00, or send it alone: `release hotfix <repo> --commit <merge commit>`.
- **With a migration in it:** do not revert the migration file. Keep the file, revert the rest, and remove the
  table or column in a later release.
- genos-api: the pull request can start the billed job `agent-evals`. Cancel it unless it is needed.

## 5. Hotfix: one fix, alone and at once

**OFF (today):** a normal small pull request. Its merge is live after one deploy. Nothing waits behind it,
because everything that was merged is live already.

**ON:** other merges wait, and must not go out with the fix.

| The fix is on `main` already | The fix is not on `main` |
| --- | --- |
| `release hotfix web --commit <its merge commit>` | `git switch -c my-fix origin/release`, fix, push, then `release hotfix web --branch my-fix` |

Read the dry run, then add `--apply --yes`. The command:

1. puts the fix on top of what is live (it stops if the fix needs something that still waits);
2. opens the pull request that brings it back to `main`, and waits for its checks;
3. releases it, waits until it is healthy, and writes the "live" comment for the Genos task;
4. **leaves you one step: merge that pull request with a merge commit, not a squash.** Until then the next
   release refuses to start, because it would undo the fix.

`--skip-checks` does not wait for the checks. Use it only when Genos is down.

## 6. The times, and what was tried

**Tried 2026-12-27** with the release command on made-up repositories with a made-up Railway, for all four
services (`python3 -B -m tests.rehearse` in genos-platform `tools/release`). Hotfix and rollback both ended on
the right version. The command itself takes under a second; the wait is GitHub and Railway:

| | api | sockets | collab | web |
| --- | --- | --- | --- | --- |
| The command: rollback, releases OFF | 0.1 s | 0.2 s | 0.1 s | 0.2 s |
| The command: rollback, releases ON | 0.2 s | 0.1 s | 0.1 s | 0.1 s |
| The command: hotfix | 0.3 s | 0.3 s | 0.3 s | 0.3 s |
| Railway: a new version, with its build (middle / longest usual) | 106 / 187 s | 39 s | 27 s | 133 / 217 s |
| Railway: a redeploy (two of each seen) | 55 and 80 s | 32 and 68 s | 17 and 56 s | none seen |

The Railway rows are its own record of the last 90 to 98 deploys of each service, read on 2026-12-27, from the
start of the deploy to the end of the old version. Add about 10 seconds: the command asks the public address
three times.

**Not tried:** a rollback on production. The times in §3 come from the redeploys, because a rollback builds
nothing either. Also not known: whether the server's old container comes back when a new one fails its health
check after the swap has begun (the uploads disk forces the old one to stop first). A failed migration is safe:
it stops the deploy before the swap.
