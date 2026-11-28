# 03. Change management and secure development

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: CI workflows in each repo's
> `.github/workflows/`, [`../operations/ROLLBACK.md`](../operations/ROLLBACK.md),
> [`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §4,
> [`../operations/RAILWAY_DEPLOY.md`](../operations/RAILWAY_DEPLOY.md).

## 1. Rule

Every change to production code, infrastructure definitions or documentation
is a pull request from a branch off `main`, passes the required checks, is
reviewed by Ken and merged by Ken. Nothing is committed to `main` directly.

## 2. How a change moves

1. A task in Genos describes the work. One branch and one pull request per fix.
2. The author works in a **separate git worktree**, never in a shared checkout.
3. Tests first for a bug: reproduce, then fix. The whole relevant suite runs
   before the PR. Lint and format run on the changed files.
4. The PR is **draft** until CI is green, then marked ready. Draft means "do
   not merge yet". The body says what was wrong, the fix, how it was verified,
   what was not verified, and merge advice.
5. Before it is marked ready, `main` is merged into the branch and CI runs on
   that result.
6. Ken merges. Production deploys from `main` on Railway. A migration is
   numbered after checking `origin/main` and the other open PRs, and a CI
   check (`migration-leaf`, `migration-guard`) refuses a second leaf.
7. Rollback: redeploy the previous Railway deployment, or revert the PR
   ([`../operations/ROLLBACK.md`](../operations/ROLLBACK.md)). An agent tool
   that misbehaves is hidden with the `AGENT_DISABLED_TOOLS` switch without a
   code change.

## 3. Required checks (what blocks a merge)

Read from the GitHub API on 2026-11-29 (earlier record:
[`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §4):

| Repo | Required |
| --- | --- |
| genos-api | backend-django tests, `pip-audit`, `gitleaks`, `migration-leaf` |
| genos-frontend | frontend-test, `npm audit`, `gitleaks`, frontend-build |

Also run, not blocking: CodeQL, frontend-quality, the agent-evals gate (billed,
cancelled unless the change can move retrieval or agent quality). Every repo
runs the `gitleaks` scan; the four services publish an SBOM per build and pin
their Docker base images by digest. Every third-party GitHub Action is pinned to
a commit SHA; there is no `pull_request_target`; cloud access uses workload
identity, not long-lived keys. Both public repos' rules forbid force-push and
branch deletion and require a pull request. **Gaps:** the four private repos
(sockets, collab, platform, docs) can have no ruleset on the free GitHub plan,
so their checks block nothing (MIP-2272); approvals required is 0 and an Admin
can bypass (compensating controls in policy 01 §5).

## 4. AI coding agents

Agents write most of the code, so their rules are part of the change policy:

- **Briefs.** An agent is started with a written brief that states the task,
  the repo, the worktree path, the tests to run, and the standing rules below.
  The brief is the unit of authorization: an agent does what the brief says.
- **Isolation.** Own worktree, own test database; no edits in the shared
  checkouts; no shared git state (no `git stash`).
- **Never merge.** An agent opens a PR and stops. It never merges, never
  pushes to `main`, never force-pushes, and never rewrites a PR's branch name.
- **No production writes** (Railway variables, dashboards, GitHub settings,
  data) without Ken's explicit go. Production reads are counts only.
- **No secrets.** An agent never prints, logs, commits or posts a secret; it
  lists variable names only and never runs a bare `railway variables`.
- **Review.** Ken reviews every agent PR. A separate review pass (an agent, a
  different model where useful) looks at the diff for correctness and for
  security (`security-review`) before the PR is marked ready. Billed review
  tiers and evaluations run only when Ken asks.
- **Model-visible surface.** A change to what the AI model sees (prompts, tool
  declarations, tool results) is flagged in the PR, kept behind a default-off
  switch when behaviour can change, and checked by the golden-declaration test.
- **Records.** Each task gets a comment with the PR link, evidence and what
  was not verified. Agent transcripts stay on Ken's machines and are treated
  as confidential ([`../operations/THREAT_MODEL.md`](../operations/THREAT_MODEL.md) §7).
- **Scope.** Findings outside the task become a new task; they are not
  smuggled into the PR.

## 5. Secure development rules

Follow the repo skill checklist `genos-security` and the built-in security
review before any PR that touches an endpoint, auth, sessions, uploads,
webhooks, OAuth, secrets or user input. In particular: a new route gets a
`scope_guard`; user-supplied URLs go through `outbound_url.fetch_public`;
secrets are read from the environment and logged never; stored text rendered
to the AI model is fenced; no `dangerouslySetInnerHTML`; the CSP has no
`unsafe-inline` or `unsafe-eval` for scripts. Dependencies are added only
with a lockfile change reviewed in the PR.

## 6. Environments and test data

Local development and CI use a throwaway database and synthetic data. Real
customer data is never copied to a laptop, a CI run or an agent prompt.
Production is Railway only ([`../operations/ENVIRONMENTS.md`](../operations/ENVIRONMENTS.md)).
A restore drill runs in a scratch copy, never over production (policy 10).

## 7. Emergency changes

For an active incident Ken may change production before a PR exists
(rotate a secret, flip a kill switch, redeploy). The change is then written
down in the incident record and, if it is code or configuration, brought
back through a PR the same day.

## 8. Known gaps

- Private repos without rulesets (MIP-2272).
- Image pinning and dependency-update follow-ups still open (MIP-2269).
- Publishing skills to the public plugin repo is a manual run by the owner;
  an approval environment needs a paid GitHub plan (MIP-2270).
- GitHub secret-scanning registration for Genos API keys waits for the partner
  form (MIP-2271).
