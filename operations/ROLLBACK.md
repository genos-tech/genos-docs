# Rollback runbook — agent / API

Exact commands for the rollback levers in
[`../spotlight/SPOTLIGHT_AGENT_CHANGE_SAFETY.md`](../spotlight/SPOTLIGHT_AGENT_CHANGE_SAFETY.md)
§6. Fastest-first:

| Situation | Fastest safe action |
| --- | --- |
| One risky agent **tool** misbehaving | §1 — `AGENT_DISABLED_TOOLS` kill-switch (no code change) |
| Bad **logic** on GCP (Cloud Run) | §2 — traffic revert to the previous revision (instant) |
| Bad **logic** on Railway | §3 — redeploy the previous deployment from the dashboard |
| Anything, durably | §4 — revert the PR (the eval gate re-runs, then auto-redeploys) |

---

## 1. Tool kill-switch — `AGENT_DISABLED_TOOLS`

Comma-separated agent tool names to hide from the model (fail-open:
unset disables nothing; unknown names log ERROR and disable nothing —
check the service logs for the `AGENT_DISABLED_TOOLS active` /
`unknown tool(s)` lines to confirm it took effect).

```bash
# GCP (Cloud Run) — creates a new revision with the var set
gcloud run services update genos-api \
  --project amplified-album-496413-t2 --region asia-northeast1 \
  --update-env-vars "AGENT_DISABLED_TOOLS=search_web,create_task"

# Railway — set the var, then redeploy so the worker re-reads env
railway variables --service backend-django \
  --set "AGENT_DISABLED_TOOLS=search_web,create_task"
railway redeploy --service backend-django --yes
```

Re-enable by clearing the var (GCP: `--remove-env-vars
AGENT_DISABLED_TOOLS`; Railway: delete the variable) and redeploying.
Scope note: this hides tools from **new** model turns; a write tool
already paused for approval when you flip the switch still resumes if
the user approves.

## 2. Cloud Run traffic revert (logic rollback)

```bash
# Find the revision to go back to
gcloud run revisions list --service genos-api \
  --project amplified-album-496413-t2 --region asia-northeast1 --limit 5

# Pin 100% of traffic to it — instant, no rebuild
gcloud run services update-traffic genos-api \
  --project amplified-album-496413-t2 --region asia-northeast1 \
  --to-revisions "<previous-revision-name>=100"
```

Notes:

- **The deploy pipeline does this automatically** when the post-deploy
  agent smoke fails (`agent-evals.yml` → `deploy` job): it records the
  pre-deploy revision and reverts traffic to it on a failed smoke.
- **The pin self-heals on the next deploy** — the deploy step routes
  `--to-latest` explicitly, so you don't need to un-pin by hand after
  shipping the fix.
- **Traffic revert does not undo DB migrations.** If the bad deploy ran
  a migration, confirm the previous code tolerates the new schema
  before (or right after) reverting — additive migrations usually do;
  destructive ones don't.

## 3. Railway (logic rollback)

Dashboard → `backend-django` → **Deployments** → ⋮ on the previous
successful deployment → **Redeploy**. (Railway's CLI redeploys the
*current* build only; picking a past deployment is a dashboard action.)
Same migrations caveat as §2.

## 4. Revert the PR (durable)

```bash
git revert <merge-commit> && git push origin HEAD -u
```

Open the revert PR; the `agent-evals` gate re-runs on it, and merging
auto-deploys the reverted build. Use this after §1–§3 stopped the
bleeding — pins and kill-switches are stopgaps, not end states.
