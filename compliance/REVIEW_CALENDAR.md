# Review calendar

> **DRAFT. Not approved.** Written 2026-12-06 for MIP-2276 (milestone MIP-2200).
> Ken approves which cadences to keep: the ISMS framework (`00`, section 4) says
> a missed run is an audit exception, so keep only the cadences that will really
> be run. The "first due" dates are **proposals**, not commitments. Nothing here
> says a review has happened.

Each run ends the same way: **a dated comment on the review's Genos task** (what
was checked, what was found, who did it) and the "Next review" date in the
relevant document moves. A finding becomes a task with its cause and a check that
the fix worked. The monthly evidence snapshot
([`evidence/README.md`](evidence/README.md)) reports overdue policy reviews.

| Review | Cadence | Source policy | First due (proposed) | Evidence of the run |
| --- | --- | --- | --- | --- |
| Evidence snapshot read | Monthly | 05 section 4, this folder | 2027-01-05 | Comment on the review task |
| Access review | Quarterly | 02 section 3 | 2026-12-31 | Comment listing what was removed |
| Restore drill | Quarterly | 10, 11 | 2027-02-22 (set by policy 10; the first drill, MIP-2248, passed 2026-12-11) | Drill record from `operations/RESTORE_DRILL_CHECKLIST.md` |
| Alert test | Quarterly | 05 section 4 | 2027-01-15 | Comment with the alert's time |
| Break-glass check | Quarterly | `BUSINESS_CONTINUITY.md` section 4 | 2027-03-07 | Comment on the review task, no code or place in it |
| Risk register review | Quarterly while items are open, then yearly | `RISK_REGISTER.md` | 2027-02-28 (set in its header) | Dated comment on the risk-register task |
| Policy review | Yearly, and after an incident or a new vendor | `README.md` | 2027-11-24 (set in the table) | Comment per policy |
| Incident-response drill | Yearly | 12 section 5 | 2027-11-29 | Written review attached to a task |
| Vendor review | Yearly, and at each new vendor | 07 | 2027-11-29 | Updated `operations/SUBPROCESSORS.md` plus a comment |
| Management review and risk review | Yearly | 00 section 4 | 2027-11-24 | Genos note |

## Checklists

### Monthly: read the evidence snapshot

1. Open `evidence/YYYY-MM/SUMMARY.md` (run the job by hand with the owner's login if the Action's copy says "not collected" for most rows).
2. Read every "not collected" and every non-success. A gap is not a pass.
3. Check: rulesets active on the repos that should have them; secret scanning and push protection on; open Dependabot and CodeQL alerts by severity; latest CI, audit and secret-scan runs on main green; collaborator and owner lists as expected; org two-factor setting; overdue policy reviews.
4. Read the Security log and the alert history for the month (policy 05 section 4), counts only.
5. Comment on the review task; file a task for each finding.

### Quarterly: access review (policy 02)

1. List the members of Railway, the GitHub org (`evidence/.../repos.json` lists GitHub), Cloudflare, Stripe, Resend and each model vendor.
2. List the active `gnos_` API keys and OAuth app grants of the owner's account.
3. Remove what is not needed; rotate any secret a removed person could read (policy 04 section 5).
4. Confirm the Railway member list is exactly the people who may read every secret.
5. Check console MFA is on for each account that has it available.
6. Comment: what was listed, what was removed.

### Quarterly: restore drill (policies 10 and 11)

1. Follow `operations/RESTORE_DRILL_CHECKLIST.md` and `operations/BACKUP_RESTORE.md` section 9: restore a fresh dump into a scratch copy, never over production.
2. Time each step and the total; compare with the recovery targets in policy 10.
3. Replay the erasures since the dump and check that none survives (policy 09).
4. Record the times, the result and what failed; set the next due date three months out.

### Quarterly: alert test (policy 05 section 4)

1. Trigger one alert on purpose, as described in `operations/ALERTS.md`.
2. Confirm it reaches the owner on the phone within the stated time.
3. Comment with the times; file a task if it did not arrive.

### Quarterly: break-glass check (policy 11)

Follow [`BUSINESS_CONTINUITY.md`](BUSINESS_CONTINUITY.md) section 4.

### Quarterly, then yearly: risk register review

1. Re-read each open risk in `RISK_REGISTER.md`: score still right? treatment progress? new risks (new vendor, service, data kind)?
2. Check every accepted risk's reason and "reviewed again" date.
3. Move the header's "Next review" date; comment on the task.

### Yearly: policy review (`README.md`)

1. For each policy 01 to 13: does it still match what is true? Are the known gaps current? Is the owner right?
2. Update the text, the status line and the "Next review" date in `README.md`.
3. Comment per policy on its task. The evidence snapshot flags any policy past its date.

### Yearly: incident-response drill (policy 12 section 5)

1. Pick one scenario (a tabletop or a live drill) that also tests the backup and the alert pipeline.
2. Run it with the runbook (`operations/INCIDENT_RESPONSE.md`) open; note where it was unclear or wrong.
3. Write the review: what happened, timeline, cause, what worked, what changes. Attach it to a task; each change becomes a task.
4. Update the runbook and policies.

### Yearly: vendor review (policy 07)

1. For each vendor in `operations/SUBPROCESSORS.md`: still used? terms, DPA, region, retention and training terms unchanged? any security notice since?
2. Update the register; remove unused vendors and their keys.

### Yearly: management review and risk review (`00`, section 4)

Write a Genos note covering: earlier actions, changes in context and requirements, incidents and findings, objective results (the twelve evidence snapshots), audit results, risk register changes, improvements.
