# Evidence 2027-01

Collected 2027-01-01 by `collect_evidence.py` (MIP-2276). Counts and
settings only. A line that says **not collected** could not be read with the
login the job ran under: that is a gap, not a pass.

## Organisation

```json
{
  "members": {
    "collected": true,
    "value": {
      "count": 0,
      "owners": []
    }
  },
  "plan_and_two_factor": {
    "collected": true,
    "value": {
      "plan": null,
      "two_factor_required": null
    }
  },
  "two_factor_flag_note": "two_factor_required is null when the login is not an org owner"
}
```

## Repositories

| Repo | Visibility | Ruleset | CI on main | secret-scan on main | CodeQL | Open Dependabot | Collaborators |
| --- | --- | --- | --- | --- | --- | --- | --- |
| genos-api | public | genos-branch-rule (active) | success | success | not collected | not collected | not collected |
| genos-frontend | public | genos-branch-rule (active) | success | success | not collected | not collected | not collected |
| genos-sockets | public | genos-branch-rule (active) | success | success | not collected | not collected | not collected |
| genos-collab | public | genos-branch-rule (active) | success | success | not collected | not collected | not collected |
| genos-platform | public | genos-branch-rule (active) | none | success | not collected | not collected | not collected |
| genos-docs | public | genos-branch-rule (active) | none | success | not collected | not collected | 0 |
| genos-claude-plugin | public | main: no force push, no deletion (active) | none | none | not collected | not collected | not collected |

Full detail per repository: `repos.json`.

## Policy review dates (from `compliance/README.md`)

14 policies listed, **0 overdue**.

## Sections this job cannot collect (no production access, no new token)

- **cron heartbeat health**: not collected. Needs a read of production data. See compliance/evidence/README.md.
- **counts of security events**: not collected. Needs a read of production data. See compliance/evidence/README.md.
- **backup status**: not collected. Needs the Railway console or API. See compliance/evidence/README.md.
