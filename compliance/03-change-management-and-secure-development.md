# 03. Change management and secure development

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: CI workflows in each repo's
> `.github/workflows/`, [`../operations/ROLLBACK.md`](../operations/ROLLBACK.md),
> [`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §4,
> [`../operations/RAILWAY_DEPLOY.md`](../operations/RAILWAY_DEPLOY.md).

## 1. Rule

Every change to production code, infrastructure definitions or documentation
is a pull request from a branch off `main` that passes the checks, and is merged
on Ken's decision. Nothing is committed to `main` directly, except the release
sync to the public `genos-claude-plugin` repo, which publishes content already
merged in genos-docs (MIP-2270).

**Delegated merges.** On dated occasions Ken has delegated merging of green
pull requests to the master agent session (for example the decision note of
2026-11-24 on MIP-2200). Each delegation should be a decision note naming its
scope and end. Because agents use Ken's account, GitHub does not record who
pressed merge.

## 2. How a change moves

1. A task in Genos describes the work. One branch and one pull request per fix.
2. The author works in a **separate git worktree**, never in a shared checkout.
3. Tests first for a bug: reproduce, then fix. The whole relevant suite runs
   before the PR. Lint and format run on the changed files.
4. The PR is **draft** until CI is green, then marked ready. Draft means "do
   not merge yet". The body says what was wrong, the fix, how it was verified,
   what was not verified, and merge advice. In the four private repos (sockets,
   collab, platform, docs) a draft starts no CI job, to stay inside the
   included Actions minutes: finish and test locally, mark ready to start CI,
   and merge only when it is green; a red PR goes back to draft.
5. Before it is marked ready, `main` is merged into the branch and CI runs on
   that result.
6. Ken merges (or a delegated agent, §1). Production deploys from `main` on Railway. A migration is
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
runs the `gitleaks` scan; the four services' CI publishes a dependency SBOM and
their Dockerfiles pin base images by digest (production uses the Dockerfile for
the API only, §8). Every third-party GitHub Action is pinned to
a commit SHA; there is no `pull_request_target`; cloud access uses workload
identity, not long-lived keys. The rules on genos-api and genos-frontend forbid force-push and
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
- **No merge without delegation.** An agent opens a PR and stops, unless Ken has
  delegated merging for that occasion (§1). It never pushes to `main`, never force-pushes, and never rewrites a PR's branch name.
- **No production writes** (Railway variables, dashboards, GitHub settings,
  data) without Ken's explicit go. Production reads are counts only.
- **No secrets.** An agent never prints, logs, commits or posts a secret; it
  lists variable names only and never runs a bare `railway variables`.
- **Review.** Ken reviews agent work; the record is the PR body and the task
  comment, not a GitHub approval. A separate review pass (an agent, a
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
to the AI model is fenced; `dangerouslySetInnerHTML` only for a sanitising renderer's output (diagrams,
math) or a constant; the CSP has no
`unsafe-inline` or `unsafe-eval` for scripts. Dependencies are added only
with a lockfile change reviewed in the PR.

## 6. Environments and test data

Local development and CI use a throwaway database and synthetic data. Real
customer data never goes into a CI run or an agent prompt. It leaves Railway
only as a database dump or media copy for a named task (migration, password
rotation, restore drill; policy 10), taken by the owner, encrypted, deleted when
the task ends, with both dates in the task comment.
Production is Railway only ([`../operations/ENVIRONMENTS.md`](../operations/ENVIRONMENTS.md)).
A restore drill runs in a scratch copy, never over production (policy 10).

## 7. Emergency changes

For an active incident Ken may change production before a PR exists
(rotate a secret, flip a kill switch, redeploy). The change is then written
down in the incident record and, if it is code or configuration, brought
back through a PR the same day.

## 8. Known gaps

- The public `genos-claude-plugin` repo, which customers install from, has no
  branch protection or ruleset (read 2026-11-29).
- Railway deploys `main` without waiting for CI (`checkSuites: false`).
- Only the API's production image is built from its pinned Dockerfile; sockets,
  collab and frontend are built by Railway's Nixpacks, whose base is not pinned
  (MIP-2635).
- Private repos without rulesets (MIP-2272).
- Publishing skills to the public plugin repo is a manual run by the owner;
  an approval environment needs a paid GitHub plan (MIP-2270).
- GitHub secret-scanning registration for Genos API keys waits for the partner
  form (MIP-2271).
