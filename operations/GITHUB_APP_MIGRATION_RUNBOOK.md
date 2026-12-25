# Moving GitHub access from the OAuth `repo` scope to the GitHub App (runbook)

> **Done, kept for the record (2026-12-25).** Every hook was moved, and the per-repo webhooks are
> gone from the code: their address, `migrate_github_hooks_to_app`, `rekey_github_webhooks`, the
> "register a repository" page and `GITHUB_WEBHOOK_SECRET` no longer exist. Steps below that name
> them cannot be run any more, and there is no way back to the old hooks. The parts on registering
> the App, on installations and on `revoke_legacy_github_grants` still hold.

How to register the Genos GitHub App, switch it on, move the legacy per-repo webhooks to it,
revoke the old broad grants, check each step, and roll back. Why it is built this way: the design
note "Design: GitHub App for repository access, OAuth App kept for sign-in" on
MIP-2057 (section 6 is the migration, section 8 the security points). The code of
this part is MIP-2091 (`migrate_github_hooks_to_app`, `revoke_legacy_github_grants`,
`GITHUB_CONNECT_REPO_SCOPE_REMOVED`).

**Every step marked 🔒 changes production and runs only with Ken's go, one at a time.** Nothing
here is done by merging a PR: the code ships dark (the switch is off), and each phase is a
deliberate flip or command. Production is Railway only (`backend-django`); there is no GCP side.

## 0. What is what (read once)

| Thing | What it is | Where |
| --- | --- | --- |
| **OAuth App** (existing) | Sign-in (`read:user user:email`) and, until phase 4, "Connect GitHub" with the `repo` scope. Stays for sign-in. | `GITHUB_OAUTH_CLIENT_ID` / `_SECRET` |
| **GitHub App** (new) | Read-only, installed per organization or account on chosen repositories. Webhooks and PR data. | `GITHUB_APP_*` |
| **Legacy hook** | A per-repo webhook Genos created with a person's `repo` token (`POST /api/v2/github/webhook/`). One `GithubWebhookRegistration` row per repo. | GitHub repo settings → Webhooks |
| `GITHUB_APP_ENABLED` | **The switch. It is global, not per team.** Off: nothing of the App exists (its routes answer 404). | Railway variable |
| `GITHUB_CONNECT_REPO_SCOPE_REMOVED` | Phase 4 switch: the OAuth "connect" flow stops asking for `repo`. Off by default. | Railway variable |

Two facts that the design wording ("switch on for Ken's team") glosses over:

- **`GITHUB_APP_ENABLED` is one switch for the whole deployment.** What is per team is the
  *coverage*: a team is served by the App only after someone in it linked an installation
  (Connect GitHub → install). A team that has not keeps the legacy behaviour, hook and token.
  With the switch on, however, the Connect GitHub button gives everyone the App flow (it no longer
  asks for `repo`). Production is essentially one team, so this is the same thing in practice.
- **No event is processed twice.** While the App covers a repo for a team, the legacy endpoint
  answers `200 covered_by_app` and writes nothing for that team. So a legacy hook that is still on
  GitHub is harmless while the App is on; deleting it (phase 2) is cleanup and removes the noise.

## 1. Phase 0: register the GitHub App (Ken, on github.com)

Owner: the **genos-tech** organization. Settings → Developer settings → GitHub Apps → New.

| Field | Value |
| --- | --- |
| Visibility | **Public** (any account can install it); **not** listed on the Marketplace |
| Webhook URL | `https://<api host>/api/v2/github/app/webhook/` |
| Webhook secret | a long random value (`openssl rand -hex 32`); the same value goes in `GITHUB_APP_WEBHOOK_SECRET` |
| Callback URL | `https://<api host>/api/v2/oauth/github_app/callback/` (it is `BACKEND_BASE_URL` + that path; GitHub must match it exactly) |
| Request user authorization (OAuth) during installation | **On** |
| Expire user authorization tokens | **On** (8 hour access token, rotating refresh token) |
| Repository permissions | **Metadata** read, **Pull requests** read, **Checks** read, **Commit statuses** read, **Issues** read |
| Organization permissions | **Members** read (the org-membership check, MIP-2169) |
| **No** | Contents, Actions, Administration, Webhooks, any write permission, any other organization or account permission |
| Subscribe to events | Pull request, Pull request review, Pull request review comment, Issue comment, Check run, Status (the Installation events come to every App) |

Then, still on that page:

1. **Generate a private key** (PEM, downloaded once). GitHub allows two keys at once (see §7).
2. Note the **App ID**, the **Client ID**, generate a **Client secret**, and the app **slug** (the
   last part of `https://github.com/apps/<slug>`).
3. Put them on Railway (below). **Never paste a value into a task, chat or log.** The names only:

| Variable | Value |
| --- | --- |
| `GITHUB_APP_ID` | App ID |
| `GITHUB_APP_CLIENT_ID` | Client ID |
| `GITHUB_APP_CLIENT_SECRET` | Client secret |
| `GITHUB_APP_PRIVATE_KEY` | the PEM, on one line with literal `\n` (or real newlines) |
| `GITHUB_APP_WEBHOOK_SECRET` | the webhook secret |
| `GITHUB_APP_SLUG` | the slug |

Set them on `backend-django` **and on every cron service that boots the api code** (the boot check
runs in every process, and `reconcile-pr-deliveries` mints installation tokens): see
[`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.22 and the note that a new Railway cron service starts
**empty** of variables. With `GITHUB_APP_ENABLED` on and one of the six missing, or the key not an
RSA PEM, the process **refuses to boot** (names only in the message): that is the check that the
registration is complete, and it fails the deploy, not each GitHub call.

Checks at registration the design could not settle (look at them now, write the answer on
MIP-2091): whether GitHub passes `state` through the install flow (the code does not
depend on it: a missing `state` shows the failure page "press Connect GitHub again"), and whether
GitHub retries App deliveries by itself (the reconcile cron redelivers failed ones either way).

## 2. Phase 1: the code is dark

Already true once PRs 1 to 6 are merged and deployed: `GITHUB_APP_ENABLED` unset, nothing changed
for a user. **Check:** `curl -s -o /dev/null -w '%{http_code}\n' -X POST https://<api host>/api/v2/github/app/webhook/`
answers **404** (the endpoint does not exist while the switch is off).

## 3. Phase 2: switch on, install on genos-tech, move Ken's hooks 🔒

### 3.1 Switch on 🔒

1. Set the six variables (§1), then `GITHUB_APP_ENABLED=1` on `backend-django` and the cron
   services. Deploy.
2. **Check:** the deploy boots (a missing variable would stop it); the same `curl` now answers
   **401** `invalid_signature` (it exists, and refuses an unsigned request). Genos' own sign-in with
   GitHub still works (the OAuth App is untouched).

### 3.2 Install on genos-tech (Ken, in the app)

1. In Genos: Settings → Integrations → **Connect GitHub** (the existing button; it now sends you to
   GitHub's "install the app" page). Choose **genos-tech**, **Only select repositories**, pick the
   repositories whose PRs Genos should follow. Accept the permissions (read only; Members: read).
2. GitHub sends you back to Genos' Integrations page. The Connections card shows GitHub connected.
   (An organization's first link needs an organization **admin**; later links need an active member,
   MIP-2178.)
3. **Check on GitHub:** the App's Advanced tab → Recent deliveries shows `installation` with
   **200**. **Check in Genos:** open a PR on a selected repo whose branch names a task: the task's
   delivery appears through the App webhook (Recent deliveries: `pull_request` 200; the response
   says the work was done, not `no_team` or `repo_not_covered`).

### 3.3 Move the legacy hooks 🔒 (the command is `migrate_github_hooks_to_app`)

Run through `railway ssh --service backend-django`. Steps 1 and 2 only read; step 3 writes (the
deletion of hooks at GitHub), so it needs Ken's go.

1. **Report (dry run, the default, reads the database only):**

   ```
   python manage.py migrate_github_hooks_to_app
   ```

   Per team it lists each legacy hook as `covered` (the App serves every team the hook writes for;
   `would delete hook`) or `not covered` with the reason: not installed on the repo, the
   installation is not linked to the team, the installation is suspended, **the hook also writes for
   a team the App does not serve** (kept, deleting it would silence that team), or the registrar is
   in no team. `--counts-only` prints no repo names. While the switch is off everything reads as
   not covered.
2. **Read-only look at GitHub (optional):** `--check-github` asks GitHub, with each registrar's own
   stored connection, whether each covered hook still exists (`present`, `already_gone`,
   `not_ours`, `no_access`). It changes nothing. Use `--team <team id>` or `--repo owner/name` to
   narrow any run.
3. **Apply 🔒, Ken's team first:**

   ```
   python manage.py migrate_github_hooks_to_app --team <team id> --apply
   ```

   For each covered hook it reads the hook, **deletes it only if its URL is this deployment's legacy
   webhook** (same host as `BACKEND_BASE_URL`, path `/api/v2/github/webhook/`), and treats "GitHub no
   longer has it" as done, **but only when the registrar's token can still see and administer the
   repo** (GitHub answers 404 both for a missing hook and for a hook it will not show that token;
   in the second case it reports `no_access` and leaves the hook). The registration row **stays**
   (the reconcile cron and the PR scans still read it), loses its own secret and stops accepting
   the shared one: that is also how `--restore` recognises the rows this command migrated. A hook
   it cannot delete (the registrar lost admin or disconnected GitHub, GitHub unreachable, a renamed
   repo that answers a redirect, a hook of another environment) stays, is listed, and the run
   exits non-zero; it keeps being ignored by the legacy endpoint. Fix and run again: **running it
   twice is safe**.

   **The deletion does not repair itself.** Whether a team is covered is decided per delivery, but
   deleting the hook is permanent: if the installation is later suspended or unlinked, the registrar
   joins another team the App does not serve, or the App is switched off, a team that relied on the
   App stops receiving events until the hook is back (a PR link save or **Register** by a
   repository admin adds it again; `--restore --apply` does it for all). So run step 3 only when the installation is settled, and
   check `migrate_github_hooks_to_app` again (it says `partly_covered` or `not_covered` for a
   changed situation) before relying on it.
4. **Check:** repo → Settings → Webhooks no longer lists the Genos hook for the covered repos
   (the App webhook is not listed there: it belongs to the App). Open (or comment on) a PR on a
   covered repo whose branch names a task: the task updates once (App webhook delivery 200), the Activity feed has one entry,
   not two. `python manage.py migrate_github_hooks_to_app --check-github` now says `already_gone`
   for the migrated hooks.

### Rollback of phase 2

- **Before step 3.3:** nothing to undo. Unset `GITHUB_APP_ENABLED` (the legacy endpoint resumes
  writing for every team, the Connect GitHub button asks for `repo` again) and redeploy. The
  installation rows stay; they do nothing while the switch is off.
- **After step 3.3** (hooks deleted): turn `GITHUB_APP_ENABLED` **off first** (while it is on, the
  legacy endpoint drops the deliveries of a covered repo), redeploy, then recreate the hooks:

  ```
  python manage.py migrate_github_hooks_to_app --restore            # report: asks GitHub, creates nothing
  python manage.py migrate_github_hooks_to_app --restore --apply 🔒
  ```

  It recreates, with a fresh secret of its own, the hooks of the rows this command migrated whose
  hook GitHub no longer has (and the registrar can administer), and updates the row. A hook that
  still exists, and a hook an admin removed by hand from a row this command never migrated, is left
  alone. Until it runs, PR state still reaches Genos
  through the `reconcile-pr-deliveries` cron (slower than an event, but it does not lose a merge).

## 4. Phase 3: switch on for everyone, 30 day window 🔒

Phase 2 already turned the switch on for the deployment (it is one switch); what phase 3 means is
that **other teams** link their own installations (Connect GitHub) and the legacy token keeps
working for them until they do.

- **The 30 days start on the day the first team other than Ken's is told to reconnect.** Write the
  date on MIP-2091.
- During the window a person with an old `repo` connection and no App connection keeps working
  through one fallback (`github_credential`): the legacy token is used for any repo the App does not
  cover for them. They see the existing "reconnect" state on the Connections card.
- **Check weekly** (read only, counts only, through `railway ssh --service backend-django` inside a
  read-only transaction): how many `github` rows still hold the `repo` scope, how many people have a
  `github_app` row, how many legacy hooks remain (`migrate_github_hooks_to_app --counts-only`). The
  work in phase 4 starts when the first number is 0 for people who still use Genos, or the 30 days
  are up and Ken accepts that the rest reconnect.

## 5. Phase 4: remove `repo`, revoke the old grants, retire secrets 🔒

Order matters. Each line is its own go.

1. **Move every remaining hook** (§3.3 for the other teams: `migrate_github_hooks_to_app --apply`
   with no `--team`). The hooks that stay (`not covered`: a repo the App was never installed on) are
   either installed now (Connect GitHub) or **unregistered** (Genos will not watch those repos any
   more), with `--unregister`:

   ```
   python manage.py migrate_github_hooks_to_app --unregister owner/name [--unregister owner/name ...]        # report (default)
   python manage.py migrate_github_hooks_to_app --unregister owner/name [--unregister owner/name ...] --apply 🔒
   ```

   Every repo is named (there is no "all"); covered or not does not matter. The report lists the
   registration row(s) and the teams each writes for, and calls nothing. `--apply` reads the hook at
   GitHub with the registrar's own stored connection, **deletes it only if it is this deployment's
   Genos hook** (same rule as step 3.3), then deletes the registration row. A hook GitHub no longer
   has counts as done (only when the registrar can still administer the repo). When the hook cannot
   be deleted from here (the registrar has no usable connection or lost admin on the repo, e.g.
   another organization's repo, or the hook points elsewhere) the row is removed anyway and the
   line says `hook_left_no_token` / `hook_left_no_access` / `hook_left_not_ours`: the hook, if it
   still exists, is for the repo's admin to delete in Settings → Webhooks (its deliveries then write
   nothing: an unregistered repo fails closed). A transient GitHub failure (5xx, redirect, timeout)
   changes nothing for that repo and the run exits non-zero: run again. Tasks and PR links already
   stored for the repo stay. **Run it before step 3 below (the registrar's token is needed), and
   revoke the grants after**: until then a member with admin on the repo who links one of its PRs
   registers it again. The first use (Ken, 2026-11-23): `kentarokamiyajp/equity-investment` and
   `weikiy-tech/chat-app-prototype`, which no installation covers and Ken chose to stop tracking.
   **Do not revoke a registrar's grant before this**:
   `revoke_legacy_github_grants` holds such people back by default for exactly that reason (the
   reconcile cron and `rekey_github_webhooks` use the registrar's token).
2. **Stop asking for `repo` 🔒:** set `GITHUB_CONNECT_REPO_SCOPE_REMOVED=1` and redeploy. **Check:**
   the OAuth "connect" URL (a non-production click on Connect GitHub with the App switch off) asks
   only `read:user user:email`. Nothing in Genos can mint a new `repo` token from here on.
3. **Revoke the legacy grants 🔒** (the command is `revoke_legacy_github_grants`; counts only in its
   output):

   ```
   python manage.py revoke_legacy_github_grants                      # report (default)
   python manage.py revoke_legacy_github_grants --limit 1 --apply    # one person first
   python manage.py revoke_legacy_github_grants --apply              # the rest
   ```

   It takes the `github` rows whose stored token holds `repo` and whose owner has a `github_app`
   connection, asks GitHub to delete the OAuth App's grant for each (this also removes the app from
   the person's "Authorized OAuth Apps"), then clears the stored token and the `repo` scope. **The
   row stays: it is the sign-in identity.** A grant GitHub no longer knows counts as done, so it is
   safe to repeat. Not touched unless asked: people with no App connection (`--include-unmoved`),
   people who still administer a live hook (`--include-registrars`).
   **Effect a person sees:** at their next "Sign in with GitHub" GitHub shows the consent screen
   again (for `read:user user:email` only). Expected, harmless; say so in the announcement.
4. **Retire the shared webhook secret 🔒:** `python manage.py rekey_github_webhooks --dry-run`
   must say `0 hook(s) still on the shared secret` (migrated rows already count as done), then unset
   `GITHUB_WEBHOOK_SECRET` ([`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md)).
5. **Later cleanup, not done by these commands:** deleting the `GithubWebhookRegistration` rows and
   the legacy endpoint and fallback code. They stay until the reconcile cron and the PR scans read
   the repos from the installations instead of from those rows (MIP-2194, filed under
   the MIP-2057 tree). Until then the rows are only a list of repos Genos watches.
6. **Privacy text:** counsel approved the wording as drafted (Ken, 2026-11-23: "Draft for counsel:
   GitHub App privacy wording" on MIP-2091). It is the "GitHub" row of the processors list
   (`genos-frontend/src/lp/privacyProcessors.ts`, Japanese and English, shown on `/privacy`), and
   `THIRD_PARTY_REVIEW.md` §3.10 describes the same facts. Both changed in the last PR of MIP-2091;
   the wording ships to production with the frontend deploy, so merge that PR when the App is on
   for the deployment (§3.1), not before: until then the page would describe a connection people
   do not have yet. No other wording changed.

### Rollback of phase 4

- Step 2 (the scope switch): unset `GITHUB_CONNECT_REPO_SCOPE_REMOVED`; Connect GitHub asks for
  `repo` again. (Unset it **also** when rolling back `GITHUB_APP_ENABLED`: with the App off and this
  on, Connect GitHub would give a token that cannot read private repositories.)
- Step 3 (revoked grants) **cannot be undone**: a revoked grant is gone at GitHub. The person
  connects again (the App, or, with the switch off, the OAuth flow). That is why it starts with one
  person (`--limit 1`) and why the default holds back anyone who is still needed.

## 6. Checks and what they mean

| Symptom | Cause | Fix |
| --- | --- | --- |
| App webhook answers 404 | `GITHUB_APP_ENABLED` is off | Intended while dark |
| App webhook delivery `401 invalid_signature` | `GITHUB_APP_WEBHOOK_SECRET` differs from the App's webhook secret | Set both to the same value |
| Delivery `200 unknown_installation` / `no_team` / `repo_not_covered` | Installation not linked to a team / repo not selected for the installation | Connect GitHub again (links it); add the repo to the installation on GitHub |
| Deploy refuses to boot | `GITHUB_APP_ENABLED` on with a variable missing or a bad PEM | The message lists the **names**; fix them |
| `migrate_github_hooks_to_app` lists a hook `not covered` that you expected covered | The App is not installed on that repo, the installation is not linked to **every** team the registrar is in, or it is suspended | Link it, or accept it stays |
| `no_access` on a hook | The registrar lost admin on the repo or disconnected GitHub | Delete the hook on GitHub by hand, or reconnect the registrar |
| `not_ours` on a hook | The hook points somewhere other than the legacy webhook path | Leave it; it is not Genos' |
| Merges not reaching a task after phase 2 | App delivery failed | App → Advanced → Recent deliveries; the cron redelivers failures; `--restore` if needed |

All commands log with the prefixes `[github-hooks-migrate]` and `[github-grant-revoke]`: counts,
row ids and outcome words, never a token, a secret or GitHub's answer.

## 7. Rotating the App's private key

GitHub allows two private keys at once, so a rotation has no gap:

1. App settings → Private keys → **Generate a private key** (now two exist).
2. Put the new PEM in `GITHUB_APP_PRIVATE_KEY` on every service that has it; deploy.
3. **Check:** a PR event is processed (an installation token is minted with the new key), and the
   boot check passed.
4. **Delete the old key** on GitHub.

If the key leaks: do 1 to 4 at once, and look at the App's "Advanced → Recent deliveries" and the
installations list for anything unexpected. The App webhook secret rotates the same way, except it
has no overlap: change it on GitHub and in `GITHUB_APP_WEBHOOK_SECRET` in the same minute (GitHub
redelivers a failed delivery; the cron does it for the ones it can). The client secret likewise
(in-flight connects fail until both match).

## 8. Where the code is

genos-api: `origin/services/github_app_migration.py`, `origin/management/commands/migrate_github_hooks_to_app.py`,
`origin/management/commands/revoke_legacy_github_grants.py`, the switch in `apis/settings.py`
(`GITHUB_CONNECT_REPO_SCOPE_REMOVED`) and `origin/services/oauth/github.py`; the App itself in
`origin/services/github_app*.py`. Tests: `origin/tests/test_github_app_migration.py`.
