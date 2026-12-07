# 01. Information security policy

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index and control map: [`README.md`](README.md).

## 1. Purpose and scope

Protect the confidentiality, integrity and availability of customers' content
(messages, tasks, notes, files, AI history), their personal data, and the
credentials and systems that hold them. Scope is in the [`README`](README.md):
the four services, their Railway production environment, seven repos
(including the public `genos-claude-plugin`),
and the accounts and processors in the inventories.

## 2. Roles

| Role | Who | Does |
| --- | --- | --- |
| Owner, incident lead, engineer, approver | Ken | Holds every console login. Sets and approves policy. Decides every merge (policy 03 §1). Decides whether to tell customers. Decides money, legal and publishing questions |
| AI agents (coding, review, operations) | Run on Ken's machines | Draft code, docs and reviews inside a git worktree and open pull requests. They merge only when Ken delegates it, never write to production without Ken's explicit go, never print secrets. See policy 03 §4 |
| Legal / privacy advisor | `TBD (operator)` | Counsel reviews customer-facing wording and breach questions (policy 12 §6) |
| Backup operator | **None** | Accepted risk (2026-11-24, MIP-2280): nobody else can rotate a secret, restore the database or take Genos offline. [`BUSINESS_CONTINUITY.md`](BUSINESS_CONTINUITY.md) |

## 3. Principles

1. **Fail closed.** The API denies by default (DRF `IsAuthenticated`, JWT only;
   API keys work only under `/api/public/`), and production refuses to boot on
   development keys, a wildcard CORS entry or a wildcard `ALLOWED_HOSTS`.
2. **Least data.** Do not collect, send to a processor or keep personal data
   that is not needed (policy 08, 09). Every AI call is a data transfer and a cost.
3. **Tenant isolation is a control, not a feature.** Every routed API view must
   declare its access check (public, signed-in, self-only or a named membership
   check); CI fails an undeclared one. Whether the check is applied to the right
   id is covered by cross-tenant tests and the 2026-11-24 red-team, not by that
   guard.
4. **Secrets live in Railway variables, never in a repo, a log, a ticket or an
   agent transcript.** Names only in documents (policy 04).
5. **Changes go through a reviewed pull request with required checks** (policy 03).
6. **Say what is true.** Documents state gaps and task numbers instead of
   claiming controls that do not run.

## 4. Risk management

Risks are recorded in the risk register ([`RISK_REGISTER.md`](RISK_REGISTER.md),
MIP-2275, Draft) and the control map ([`CONTROLS.md`](CONTROLS.md)), seeded from [`../operations/THREAT_MODEL.md`](../operations/THREAT_MODEL.md)
and the findings note of 2026-11-24 on MIP-2200. The owner re-ranks open risks
at least quarterly and when an incident or a vendor disclosure changes them.
The ranked gap list is the working backlog: the milestone MIP-2200.

## 5. Segregation of duties (compensating controls)

One person cannot review their own work in the usual sense. Until a second
person exists, these stand in, and an auditor can verify each:

- Required status checks on `genos-api` and `genos-frontend` default branches
  (tests, `pip-audit` or `npm audit`, `gitleaks`, build, `migration-leaf`),
  with force-push and branch deletion forbidden
  ([`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §4).
- A merge is Ken's decision. Agents do not merge unless Ken delegates it for a
  stated occasion (policy 03 §1).
- `SecurityEvent` rows are append-only; alert emails go to the owner
  ([`../operations/ALERTS.md`](../operations/ALERTS.md)).
- Production changes through an agent need Ken's explicit go each time.

Known weaknesses, stated plainly: agents act through Ken's own GitHub and
Railway accounts, so those systems cannot tell an agent's action from Ken's;
the rules need 0 approvals and an Admin can bypass the pull-request rule; a
merged pull request carries no recorded GitHub review; and the private repos
(`genos-sockets`, `genos-collab`, `genos-platform`, `genos-docs`) have no
ruleset on the free plan (MIP-2272). A separate agent identity (a bot account or
GitHub App) would close the first.

## 6. Awareness

Ken reads the runbooks above when they change and runs the yearly incident
exercise (policy 12 §5). Every agent brief carries the standing security rules
(no secrets in output, no production writes, no merge without delegation). Customers and
members are told about their own controls in the product (Security log,
API-key notices) and in the privacy policy, which counsel approves.

## 7. Compliance and exceptions

Legal and contractual duties are tracked with counsel (the legal drafts in
[`../legal/`](../legal/)). An exception to any policy is written down: what,
why, who approved (Ken), when it ends. Exceptions are a dated comment on the
task of the affected policy.

## 8. Known gaps

| Gap | Task |
| --- | --- |
| Risk register, control map and these policies are not approved | MIP-2275, MIP-2274 |
| Evidence is not collected on a schedule | MIP-2276 |
| No second operator (accepted); offline copy of recovery codes not confirmed | MIP-2280, MIP-773 |
| MFA status of every console not recorded | MIP-771 (closed without a per-account record) |
| The GitHub organisation does not require 2FA (read 2026-11-29) and is on the free plan, so private repos have no branch rules | MIP-2272 |
| Certification: Ken decided on 2026-11-24 not to buy one now; what is said instead is in [`public-statement/`](public-statement/README.md) | MIP-2277, MIP-2284 |

## 9. Evidence

[`../operations/`](../operations/) runbooks; CI workflows in each repo's
`.github/workflows/`; `.github/dependabot.yml`; `SecurityEvent` model and
Settings → Security log; the findings note on MIP-2200.
