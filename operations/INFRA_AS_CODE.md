# Infrastructure as code: plan, apply and import (Railway and Stripe)

Written 2026-12-23 (MIP-3457). **A plan reads; an apply changes production.**
Plan whenever you like. **Every apply needs Ken's go, each time**: show Ken the
plan output and wait for a yes to that plan. A merge applies nothing.

| Code | Where | Holds |
| --- | --- | --- |
| Railway `web` | genos-platform [`.railway/railway.ts`](https://github.com/genos-tech/genos-platform/blob/main/.railway/README.md) | the four web services |
| Railway `crons` | genos-api [`.railway/railway.ts`](https://github.com/genos-tech/genos-api/blob/main/.railway/README.md) | the cron services |
| Railway `data` | genos-platform `.railway/data.ts` | Postgres, Redis, OpenSearch. **Plan only, never apply** |
| Stripe | genos-platform [`infra/stripe`](https://github.com/genos-tech/genos-platform/blob/main/infra/stripe/README.md) | products, prices, portal, webhook, tax registrations |

## Once

Clone genos-platform and genos-api side by side; work on an up-to-date `main`
(`git pull`), or your branch when you are changing something.

- Railway: `npm install -g @railway/cli@5.91.2` (an older CLI cannot read
  `data.ts`; `railway --version` tells you), then `railway login`, and
  `railway link` (project `genos`, environment `production`) once **in the folder
  that holds both clones**: without a link every plan says `failed`. Login and
  link were not tried for this page.
- Stripe: Terraform 1.11 or later, `gcloud` signed in to an account that can use
  the state bucket, and a **test** key: `STRIPE_SECRET_KEY` in
  `genos-platform/docker/.env` (the local stack's file, not in git, so a fresh
  clone has none). Without that file, make a restricted read-only key in the
  [Stripe dashboard, test mode](https://dashboard.stripe.com/test/apikeys), with
  the same read rights as [the live key](https://github.com/genos-tech/genos-platform/blob/main/infra/stripe/README.md#the-live-key).

## Plan Railway

Start in the folder that holds both clones.

```bash
cd genos-platform
(cd .railway && npm ci --ignore-scripts)
(cd ../genos-api/.railway && npm ci --ignore-scripts)
node tools/railway-plan-guard/ci.mjs genos-platform=. genos-platform-data=.:.railway/data.ts genos-api=../genos-api
```

Good output is exactly:

```text
RESULT genos-platform: clean
RESULT genos-platform-data: clean
RESULT genos-api: clean
```

`failed` means that plan did not run: check the link and the CLI version.
`changes` or `destructive` lists what differs ([what each means](https://github.com/genos-tech/genos-platform/blob/main/tools/railway-plan-guard/README.md)).
For the full plan of one file, run `railway config plan` in that repo's root
(add `--file .railway/data.ts` for the databases). Good:
`✓ Your Railway configuration is already up to date.` Do not wrap `railway` in
`timeout`.

## Apply Railway (not tried for this page)

1. Change the file in a pull request and plan it. genos-platform pull requests
   are planned by CI; genos-api ones are not, so paste your own plan into it.
2. Merge, pull `main`, plan again, and get Ken's go for that output. Do it the
   same day: the daily check compares `main` with production. **Does the change
   need code that is merged but not live** (a new start command, a new job)?
   Release first, or apply it right after the 13:00 release.
3. In **genos-platform** (web services):

   ```bash
   node tools/railway-plan-guard/check.mjs   # "DO NOT APPLY" = stop
   railway config apply                      # shows the plan again, then asks
   ```

   In **genos-api** (crons):

   ```bash
   node ../genos-platform/tools/railway-plan-guard/check.mjs "$PWD/.railway/railway.ts"
   railway config apply
   ```

4. Plan again: it should say up to date.

Never apply `data.ts`, never apply a trimmed copy of a file, and do not use
`--yes --confirm-destructive`.

## Plan Stripe (test mode)

```bash
cd infra/stripe/envs/test   # from the genos-platform folder, where Plan Railway leaves you
export STRIPE_API_KEY="$(grep '^STRIPE_SECRET_KEY=' ../../../../docker/.env | cut -d= -f2- | tr -d '"\r')"
case "$STRIPE_API_KEY" in sk_test_*|rk_test_*) echo "test key";; *) unset STRIPE_API_KEY; echo "STOP: not a test key";; esac
export GOOGLE_OAUTH_ACCESS_TOKEN="$(gcloud auth print-access-token)"
terraform init -backend-config=backend.gcs.tfbackend
terraform plan
```

Good output ends with `No changes. Your infrastructure matches the
configuration.` Never print the key. The Google token lasts about an hour.
Without `docker/.env`, run `read -rs STRIPE_API_KEY && export STRIPE_API_KEY` on
its own line, paste the test key, and leave out the `export STRIPE_API_KEY=` line.

**Live** (`envs/live`): the same, but the key does not come from `docker/.env`.
Ken provides a
[restricted, read-only key](https://github.com/genos-tech/genos-platform/blob/main/infra/stripe/README.md#the-live-key);
enter it with `read -rs STRIPE_API_KEY && export STRIPE_API_KEY` (run on its own
line), so it stays out of your shell history. With only read access to the state bucket, plan with
`terraform plan -lock=false`. A live apply needs a new restricted key that can
write and write access to the live state bucket, both Ken's steps, taken back
afterwards.

## Apply Stripe (not tried for this page)

In the env folder, test before live. Save the plan and show Ken its output:

```bash
terraform plan -out=change.tfplan
```

**Stop here and wait for Ken's yes.** Applying a saved plan asks no question.
Without a yes, delete `change.tfplan`. With it:

```bash
terraform apply change.tfplan
rm change.tfplan            # plan files hold values; git ignores *.tfplan
terraform plan              # No changes
```

## Something was changed by hand

"Importing" it means making the code say what is live, until the plan is clean.

**Railway.** Copy the live setting into the file by pull request, or undo it with
an approved apply.

| Changed in the dashboard | What the plan shows | What to do |
| --- | --- | --- |
| Limit, replicas, schedule, command | an `Update` line | edit the file to match, or apply to undo |
| Value of a `preserve()` variable | nothing | nothing: the file keeps the live value |
| New variable | do not count on the plan; `apply` can delete it | the same day add `NAME: preserve(),` to that service (never the value) |
| Volume backup schedule | a `backupSchedules` line | copy it onto the volume's mount line |
| Custom domain added | **nothing** | add it to the `domains:` line |
| Custom domain removed, still in the file | the plan **fails**: `Custom-domain registration is not supported` (read in the CLI's source, not tried) | take it off the `domains:` line |
| Database setting | `genos-platform-data: changes`, [for some settings only](https://github.com/genos-tech/genos-platform/blob/main/.railway/README.md#datats-postgres-redis-and-opensearch-plan-only-mip-3451) | copy it into `data.ts`; never apply |

Deleting a `domains:` line removes nothing in Railway: remove the domain in the
dashboard first.

A new variable on a web service may also need an entry in
`tools/railway-env-allowlist`, and a new secret in
[`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).

**Stripe.** The plan shows the object `will be updated in-place`, back to what the
code says. Either write the live value into the code (`envs/<mode>/values.tf`;
most portal settings are in `modules/billing/main.tf`, shared by both modes), or
apply to undo it. An object made by hand: add an entry with its `id`, the plan
says `1 to import`, and an approved apply records it. A setting the code leaves
out is [not checked at all](https://github.com/genos-tech/genos-platform/blob/main/infra/stripe/README.md#what-the-plan-does-not-see).

## A new service or cron (not tried)

1. Add a `service(...)` block and put it in the `resources` list: a web service in
   genos-platform, a cron in genos-api
   ([Adding a cron](https://github.com/genos-tech/genos-api/blob/main/.railway/README.md#adding-a-cron)).
   No `railway.toml`.
2. Write values that come from another service as references
   (`"${{backend-django.DATABASE_URL}}"`). **`preserve()` keeps a value, it cannot
   create one.**
3. Plan, pull request, Ken's go, apply.
4. Set the other variables in the dashboard (Ken's go), and redeploy a cron so
   its next run has them. A green deploy does not show a cron works: check its
   logs or heartbeat after a run.

## A new price (apply not tried)

A price amount never changes: a new amount is a new price.

1. In `envs/test/values.tf` add an entry under a new key, without an `id`:

   ```hcl
   pro_jpy_next = { product = "pro", currency = "jpy", unit_amount = 2600, interval = "month" }
   ```

2. Plan: `1 to add, 0 to change, 0 to destroy`. Ken's go, apply.
3. Read the id with
   `terraform state show 'module.billing.stripe_price.this["pro_jpy_next"]'`,
   add it to the entry as `id`, plan (`No changes`), commit.
4. Repeat in `envs/live`.
5. Switch the app to it: [Repricing and grandfathering](SUBSCRIPTION_TIERS.md#82-repricing--grandfathering-how-the-priceplan-map-works).
   The portal's plan list is `portal.plans` in `values.tf`, so change it there
   instead of the dashboard; retire the old price with `active = false`. The
   price variables on `backend-django` are a production change (Ken's go).

## A plan shows a delete or a replace

**Stop. Do not apply.** Find out why, fix the file, plan again.

- Railway: a `Delete` line, or `backupSchedules (... → null)` even under
  `0 to destroy`. Usual causes: your checkout is behind `main`, or the file lost
  or never had something that is live. If the removal is really wanted, tell Ken
  what data goes with it; the go has to name that line.
- Stripe: `to destroy`, `must be replaced`, or `Instance cannot be destroyed`.
  Put the entry back (retire a price with `active = false`). Do not remove
  `prevent_destroy`, and do not delete a whole `resource` block: that is not
  protected. A webhook deleted by hand gives a 404:
  [Other traps](https://github.com/genos-tech/genos-platform/blob/main/infra/stripe/README.md#other-traps).
  `terraform state rm` needs Ken's go too.

## What checks by itself

genos-platform pull requests that touch `infra/stripe/` are planned; those that
touch `.railway/` are not (the token is for `main` only), so plan them on your
machine. Every day at 07:40 Japan time a Claude cloud scheduled task also runs
the `railway-plan` and `stripe-plan` workflows on `main`, and files a task if a
result is not `clean`. A genos-api pull request is not planned: the daily run
checks its crons after the merge. To run them yourself:

```bash
gh workflow run railway-plan.yml -R genos-tech/genos-platform --ref main
gh workflow run stripe-plan.yml -R genos-tech/genos-platform --ref main
```

Read the `RESULT` lines in the log: a green pull request check does not mean
"no drift". Setup and what each result means:
[Railway](https://github.com/genos-tech/genos-platform/blob/main/tools/railway-plan-guard/README.md),
[Stripe](https://github.com/genos-tech/genos-platform/blob/main/tools/stripe-plan-guard/README.md).

## Not in code, and why

- **Variable values and secrets**: kept in Railway, so none is in git.
- **Removing a custom domain**: the Railway CLI does not compare domains.
- **The address Railway gave `backend-collab`** (`*.up.railway.app`): other
  services refer to it, but no file declares it. If the service is ever
  recreated, check its address by hand.
- **Applying the databases, and the data in them**: a file that owns a database
  can delete it by leaving it out. For the data see [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md).
- **Some Stripe settings** (the provider cannot or does not manage them), and
  customers, subscriptions and invoices (live data):
  [full list](https://github.com/genos-tech/genos-platform/blob/main/infra/stripe/README.md#not-in-code).
- Anything outside Railway and Stripe is not covered here.
