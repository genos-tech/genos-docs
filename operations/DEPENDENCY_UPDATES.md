# Dependency updates (Dependabot)

How the six repos stay patched without large manual upgrades (MIP-2662,
2026-11-29). The config is `.github/dependabot.yml` in each repo; the rule for
how fast a finding must be fixed is
[`../compliance/06-vulnerability-management.md`](../compliance/06-vulnerability-management.md) §3.

## What arrives

| Repo | Version updates | Ecosystems | Grouped PRs a month, at most |
| --- | --- | --- | --- |
| genos-api | Weekly (Monday); `.railway/` monthly | Actions, pip, Docker, npm (`.railway/`) | about 14 |
| genos-frontend | Weekly (Monday) | Actions, npm, Docker | about 13 |
| genos-sockets | Monthly | Actions, pip, Docker | 3 |
| genos-collab | Monthly | Actions, npm, Docker | 3 |
| genos-platform | Monthly | Actions, Docker (7 folders), npm (`.railway/`) | 3 |
| genos-docs | Monthly | Actions | 1 |

The four monthly repos are so because their CI used the included Actions minutes of
private repos when this was set (MIP-2655). genos-sockets and genos-collab are
still private.

- **Version updates** are patch and minor releases, one grouped PR per
  ecosystem. Major versions of pip, npm and Docker images are not proposed.
  GitHub Actions majors are: our actions are pinned to a SHA, and Dependabot
  raises no alert for a SHA-pinned action.
- **Outside the group** (seen in the first run, 2026-11-29): a change to a
  `>=` range (`requirements-dev.txt`) and a Docker digest move arrive as their
  own PR, so a month can hold more PRs than the table counts. The group has a
  limit of its own per ecosystem (`open-pull-requests-limit: 2`).
- **A `0.x` minor can break** (`katex`, `anthropic`,
  `eslint-plugin-react-refresh`) and is in the group like any minor. Read the
  list before merging.
- **Security updates** are a repo setting, not part of the file. Each arrives
  as its own PR as soon as GitHub publishes the advisory, on every repo, and
  may be a major.
- **Never proposed as a version update** (move these by hand, in step):
  `@blocknote/*` and `y-prosemirror` (genos-frontend with genos-collab),
  `prettier` (genos-frontend), and a new Python or Node major (also a new
  Python minor in the Python base images).
- **Nothing reads** `nixpacks.toml` in genos-frontend or the image tags in
  genos-platform's compose files.

## Handling a PR

1. Nothing merges by itself.
2. A grouped patch or minor PR with green CI: the master session reviews it,
   and Ken merges it or tells the session to. Read the checks before merging.
3. A major (an Actions major, or a security fix that needs one): Ken decides.
4. A merge into an app repo's `main` goes live with the next daily release.
   Read it as you would any other release.
5. A red group: find the package at fault, comment `@dependabot ignore
   <package> minor version` (or `patch version`) on the PR, and file a task.
6. The `.railway/` SDK is in genos-api and genos-platform: move both to the
   same version.
7. A pip PR in genos-api carries the `skip-evals` label, because `Pipfile` is
   on the billed `agent-evals` path. Add `run-evals` only when Ken asks (it
   also needs a push by a person: a Dependabot run gets no Actions secrets).
   Cancel any `agent-evals` run still queued on a Dependabot branch.

## Monthly review

On the first working day of the month, after the monthly PRs have opened:

1. Open alerts, every repo:

   ```bash
   for r in api frontend sockets collab platform docs; do
     echo "== genos-$r"
     gh api "repos/genos-tech/genos-$r/dependabot/alerts?state=open&per_page=100" \
       --jq '.[] | "\(.security_advisory.severity) \(.dependency.package.name) \(.created_at[0:10]) \(.html_url)"'
   done
   ```

2. For each alert, check there is a PR or a task, and that its age is inside the
   target time in policy 06 §3. An alert with no security PR needs a task:
   Dependabot could not build the fix itself.
3. Open PRs:
   `gh search prs --owner genos-tech --author "app/dependabot" --state open`.
   Merge, close with a reason, or file a task. None should be older than a month.
4. Settings still on, every repo (each call answers `204` or `"enabled":true`):
   `gh api -i repos/genos-tech/genos-api/vulnerability-alerts` and
   `gh api repos/genos-tech/genos-api/automated-security-fixes`.
5. By hand, what nothing updates: the `buildImage` in genos-frontend's
   `nixpacks.toml`, and the majors waiting (`npm outdated`,
   `pipenv update --outdated`).
6. Write the date, the counts and any task filed in a comment on the review
   task. This is the evidence for control A.8.8.
