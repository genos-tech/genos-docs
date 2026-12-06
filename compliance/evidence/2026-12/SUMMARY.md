# Evidence 2026-12

Collected 2026-12-06 by `collect_evidence.py` (MIP-2276). Counts and
settings only. A line that says **not collected** could not be read with the
login the job ran under: that is a gap, not a pass.

## Organisation

```json
{
  "members": {
    "collected": true,
    "value": {
      "count": 1,
      "owners": [
        "kentarokamiyajp"
      ]
    }
  },
  "plan_and_two_factor": {
    "collected": true,
    "value": {
      "plan": "free",
      "two_factor_required": false
    }
  },
  "two_factor_flag_note": null
}
```

## Repositories

| Repo | Visibility | Ruleset | CI on main | secret-scan on main | CodeQL | Open Dependabot | Collaborators |
| --- | --- | --- | --- | --- | --- | --- | --- |
| genos-api | public | genos-branch-rule (active) | success | success | not-configured | 0 | 1 |
| genos-frontend | public | genos-branch-rule (active) | success | success | not-configured | 0 | 1 |
| genos-sockets | private | not collected | success | success | not collected | 0 | 1 |
| genos-collab | private | not collected | success | success | not collected | 0 | 1 |
| genos-platform | private | not collected | none | success | not collected | 0 | 1 |
| genos-docs | private | not collected | none | success | not collected | 0 | 1 |
| genos-claude-plugin | public | none | none | none | not-configured | 0 | 1 |

Full detail per repository: `repos.json`.

## Policy review dates (from `compliance/README.md`)

14 policies listed, **0 overdue**.

## Sections this job cannot collect (no production access, no new token)

- **cron heartbeat health**: not collected. Needs a read of production data. See compliance/evidence/README.md.
- **counts of security events**: not collected. Needs a read of production data. See compliance/evidence/README.md.
- **backup status**: not collected. Needs the Railway console or API. See compliance/evidence/README.md.
