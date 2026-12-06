# Evidence folder

> **DRAFT. Not approved.** Written 2026-12-06 for MIP-2276 (milestone MIP-2200).
> It describes what the evidence job collects; it does not claim that any
> control operates. Wording a customer or auditor reads needs Ken's approval
> (and counsel's) first.

One folder per month, `YYYY-MM/`, written by
[`collect_evidence.py`](collect_evidence.py) (the monthly workflow
[`.github/workflows/evidence.yml`](../../.github/workflows/evidence.yml), or run
by hand). Counts and settings only: no secret values, no file content, no emails
or names. Collaborator and owner lists are GitHub logins plus permission level.

| File | What it holds |
| --- | --- |
| `SUMMARY.md` | One screen: org plan and two-factor setting, one table row per repo, overdue policy reviews, the sections the job cannot collect |
| `repos.json` | Per repo: visibility, secret scanning and push protection, rulesets (name, enforcement, rule types, required checks), branch protection, collaborators, Dependabot and CodeQL status and open-alert counts by severity, latest result on the default branch of CI (with its audit jobs), CodeQL, SBOM and secret-scan |
| `policy-reviews.json` | Each policy's "Next review" date from `compliance/README.md` and whether it is overdue |

## Rule: "not collected" is a gap, never a pass

The job uses whatever GitHub login it runs under and **no new token**. A section
that login cannot read (for example rulesets on a private repo on the Free plan,
or collaborators without admin) is written as `"status": "not collected"` with
the HTTP status. Read `SUMMARY.md` as "what we could prove", not "what is fine".

## Two ways to run it

- **Monthly, in Actions.** The workflow's own `GITHUB_TOKEN` reads only this
  repository, so most rows say "not collected". That is the honest result without
  a new credential. *Recommendation for Ken:* either accept it, or add a
  read-only org token as the repository secret `EVIDENCE_GH_TOKEN` (the
  workflow already prefers it). That is a decision about a new credential, so it
  is not made here.
- **By hand, with the owner's login** (the full snapshot):
  `python3 -I compliance/evidence/collect_evidence.py --month YYYY-MM`
  (needs the `gh` CLI logged in). Commit the new folder in a PR.

## Not collected by this job

These need production or console reads that the job does not have. Each stays
`not collected` until someone provides the read; do not fill them in by guess.

| Evidence | Why not | How it is recorded meanwhile |
| --- | --- | --- |
| Cron heartbeat health | Heartbeats live in the production database | The operator's monthly comment on the review task (counts only) |
| Counts of security events | Same | Same |
| Backup status | Railway console or API | The quarterly restore drill record ([`REVIEW_CALENDAR.md`](../REVIEW_CALENDAR.md)) |

## Reviewing a month

Open `SUMMARY.md`, read every "not collected" and every non-success, and leave a
dated comment on the review task (the MIP-2276 task for the first month). A
finding becomes a task with its cause and a check that the fix worked.
