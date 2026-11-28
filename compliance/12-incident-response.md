# 12. Incident response

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> The runbook [`../operations/INCIDENT_RESPONSE.md`](../operations/INCIDENT_RESPONSE.md)
> holds the steps; this policy states the rules and links it. Do not copy the
> steps here. Index: [`README.md`](README.md).

## 1. Rule

Any suspected loss of confidentiality, integrity or availability of customer
data or Genos systems is handled as an incident: contain first, scope with
evidence, rotate what may be exposed, tell the people who must be told,
restore, and learn. Ken leads; an AI agent may read code and logs and draft,
but every production action needs Ken's go.

## 2. What counts and how it is reported

An incident is any of: a leaked or misused secret, key or token; an unexplained
account-data export or burst of refused requests; a console or vendor
compromise or a vendor disclosure (like Railway's 2026-10-21 notice);
suspicious sign-ins; data seen by someone who may not see it; a failed restore
or lost data; an outage not caused by a known deploy. Signals: the alert
emails, the GitHub uptime failure, vendor mail, a customer or researcher
writing in, or Ken noticing (runbook §2). Anyone, including an agent, who sees
a possible incident tells Ken at once and does not try to hide or tidy it.

## 3. Severity

| Level | Meaning | Response |
| --- | --- | --- |
| 1 | Confirmed exposure of secrets, personal data or customer content; active attacker; data loss | Start now. First-hour checklist, contain, rotate, assess notification (runbook §3, §4, §7) |
| 2 | Credible but unconfirmed exposure; a single account takeover; a vendor incident touching our data | Same day: scope, cut off the account or key (runbook §5) |
| 3 | A control failed with no sign of misuse (an alert did not fire, a purge did not run) | Fix as a normal task; note in the register |

## 4. Procedure (links)

1. First hour: [`../operations/INCIDENT_RESPONSE.md`](../operations/INCIDENT_RESPONSE.md) §3.
2. Rotate secrets: that file's §4 and [`../operations/SECRETS_INVENTORY.md`](../operations/SECRETS_INVENTORY.md) (policy 04 §5).
3. Cut off a key, a user, a tenant or the AI agent: §5; take Genos offline: §6.
4. Preserve evidence before changing state: `SecurityEvent` rows (append-only),
   Railway logs, GitHub audit and Actions logs, the alert emails. Do not wipe a
   volume or redeploy over the only copy of evidence. Keep notes with
   timestamps in a task.
5. Restore and reopen: §8, then policy 10 for data.

## 5. Exercises and learning

A yearly incident exercise (a tabletop or a live drill of one scenario),
which also tests the backup and the alert pipeline. The first paper run, two
AI-agent scenarios, was recorded on 2026-11-29
([`../operations/IR_DRILL_2026-11-29.md`](../operations/IR_DRILL_2026-11-29.md));
the owner's walk-through is still to do (MIP-2262, MIP-775). After every incident or exercise, a short written
review (what happened, timeline, cause, what worked, what changes) is
attached to a task, each change becomes a task, and the policies and runbooks
are updated. Nothing in the runbook has yet been run as a live exercise.

## 6. Notification and communication

Whether personal data was involved is decided in runbook §7.1. Authorities
that may need notice include Japan's Personal Information Protection
Commission (APPI) and, where an affected customer is established in the EU or
UK, that supervisory authority; counsel confirms duties and deadlines.
**Breach notification duties and deadlines have not been verified with
counsel** (runbook §7: "not decided"); naming and instructing a legal advisor
before an incident is an open item. Customers, regulators and vendors are contacted only
after Ken decides, with counsel for wording. The contact for outside reporters is the support mailbox,
published in `security.txt` and on the `/security` page; there is no separate
security address.

## 7. Known gaps

No legal advisor named in the runbook; breach-notification duties and deadlines
not decided; no owner walk-through yet (MIP-2262); of the gaps the paper run
found, most have merged since (deployment not checked) and these are left: email
only alerts (MIP-2637), no breach notice path (MIP-2641), public skills published
before the scan change not rescanned (MIP-2647); no second operator; no tenant
suspend switch (deliberately not built, runbook §9); no status page or broadcast
path yet (MIP-2296); what is typed in an operator shell is not recorded (MIP-2260).
