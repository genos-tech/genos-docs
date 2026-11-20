# How to Test

Each repo tests with its own toolchain, and CI runs the same commands (CI uses Python 3.11,
Node 22 and `pipenv==2026.7.1`). Last checked against `main` of each repo on 2026-11-16.
Suite sizes below are from that day and drift; the commands do not.

| Repo | Run | Tests (2026-11-16) | CI workflow |
|---|---|---|---|
| `genos-api` | `dt.sh` + `manage.py test` (below) | about 17,100 | `.github/workflows/ci.yml` |
| `genos-sockets` | `pipenv run pytest` | 718 | `.github/workflows/ci.yml` |
| `genos-collab` | `npm test` | 211 (7 skipped) | `.github/workflows/ci.yml` |
| `genos-frontend` | `npm run test:run` | about 14,000 | `.github/workflows/ci.yml` |

There is no longer one command that runs everything. Run the repo you changed.

---

## Django API (`genos-api`)

About 17,100 tests in about 730 test files under `origin/tests/` (the full run in CI on `main` on
2026-11-16 reported 17,107). They need Postgres. They run on `apis.settings_test`, and they
never need a paid key.

### Run them locally: `dt.sh`

`genos-platform/docker/dt.sh` runs a command in a throwaway api container on a checkout or
git worktree, with an environment that has **no credentials** (`docker/test.env`, made from the
compose file by `make-test-env.sh`). Its own header is the reference; read it before the first run.

```bash
cd genos-platform/docker
docker compose up -d pg redis opensearch      # once; the api image must be built once (docker compose build api)

# dt.sh <worktree> <db-suffix> '<command>'
./dt.sh ~/git/genos-split/genos-api mine 'python manage.py test origin.tests.test_task_views --noinput'
```

A single test class or method uses the usual dotted path:

```bash
./dt.sh ~/git/genos-split/genos-api mine 'python manage.py test origin.tests.test_task_views.TestTaskViews.test_create_task_with_content --noinput'
```

`--keepdb` reuses the test database between runs and `-v2` lists the migrations and tests.

The whole suite is `python manage.py test origin.tests --noinput`. In CI it takes about 33
minutes in one job (2,004 s on 2026-11-16); CI splits it in three shards whose test runs take
7 to 9 minutes each.

### Rules that have each cost someone a run

- **One `manage.py test` per db-suffix at a time.** The test database is `test_origin_<db-suffix>`.
  Two runs on the same suffix destroy each other's database, and the one that is still running
  dies at teardown with `database ... does not exist`, even if it printed `OK` before. Every
  caller (every terminal, agent or worktree) picks its own suffix. The shared Postgres is
  `genos-pg`.
- **No live credentials.** `apis/settings_test.py` refuses a `manage.py test` run whose
  environment holds a real model or billing key (`CLAUDE_API_KEY`, `GEMINI_API_KEY`, ...). The
  compose `api` container has them, which is why tests run through `dt.sh` and not in that
  container. `ALLOW_LIVE_LLM_IN_TESTS=1` opts out on purpose. The evals (`manage.py agent_eval*`)
  are not tests, use real credentials, and are billed; see
  [`../spotlight/SPOTLIGHT_EVALS_CI.md`](../spotlight/SPOTLIGHT_EVALS_CI.md).
- **Settings.** Tests run on `apis.settings_test`, as CI does (`--settings=apis.settings_test`) and
  as `dt.sh` does (`DJANGO_SETTINGS_MODULE`). Production settings turn agent flags on and shut the
  schedule plan gate for Free users, so a run on them fails tests that pass in CI. Since genos-api
  #928 a bare `manage.py test` uses `apis.settings_test` by itself and prints one line to stderr
  saying so; `--settings=apis.settings` or `DJANGO_SETTINGS_MODULE` still override it. Before #928
  (an older checkout) pass `--settings=apis.settings_test` yourself.
- **A Postgres crash invalidates the run.** If `genos-pg` crashes, restarts or is stopped
  mid-run, the test runner stops at the first affected test and prints `POSTGRES CRASHED,
  RESTARTED OR WENT AWAY` (genos-api #927), and `dt.sh` says so too and exits 3 even when the
  command itself passed. Either message means: re-run, the results after that point are
  not valid. For why it happens and how to read the Postgres log, see the genos-platform README,
  [Dev Postgres: reading a crash](https://github.com/genos-tech/genos-platform#dev-postgres-reading-a-crash-genos-pg).
  The same README has a short section on `dt.sh`:
  [Run the api tests without live credentials](https://github.com/genos-tech/genos-platform#run-the-api-tests-without-live-credentials).

### What CI also runs on the api

From `.github/workflows/ci.yml`, besides the test shards (shard 1 also runs the migration leaf
check, `check` and the drift check once for all three; `ruff` is its own report-only job):

```bash
python3 scripts/check_migration_leaves.py .                 # two leaf migrations in one app fail here
python manage.py check --settings=apis.settings_test
python manage.py makemigrations --check --dry-run --settings=apis.settings_test
python scripts/ci_test_shard.py --report 3                  # the size of each shard
ruff check .                                                # report-only, whole repo (ruff.toml has the per-file ignores)
```

The shards are `manage.py test $(python scripts/ci_test_shard.py <1|2|3> 3)`: every test file
is in exactly one shard (the script's docstring explains the split).

---

## Flask / Socket.IO (`genos-sockets`)

718 tests in `tests/` (pytest). `pytest.ini` adds coverage and a 30 s timeout per test.

```bash
pipenv sync
pipenv run pip install -r requirements-dev.txt     # test tooling
pipenv run pytest
```

A single file: `pipenv run pytest tests/test_main_handler.py`.

CI sets `CORS_ORIGINS=http://localhost:3000` and runs an import smoke check first
(`pipenv run python -c "import app"`). With the dev stack's image (built by compose from
`docker/python-dev.Dockerfile`; `docker-sockets` when the stack was started from
`genos-platform/docker`) and a worktree, no pipenv is needed:

```bash
docker run --rm -v <worktree>:/app -w /app -e CORS_ORIGINS=http://localhost:3000 \
  docker-sockets:latest python -m pytest -q --no-cov
```

---

## Collab (`genos-collab`)

211 tests (Node's built-in runner, `node --test`; 7 are skipped).

```bash
npm ci
node --check server.js
npm test
```

A single file: `node --test access.test.js`. The 7 skipped tests are in `orphanSweep.pg.test.js`;
they run only when `SWEEP_TEST_PG_ADMIN_URL` points at a throwaway Postgres server (see the
top of that file), and CI does not set it. CI also checks that the Docker image ships every
module `server.js` imports; see the repo README.

---

## Frontend (`genos-frontend`)

Vitest + Testing Library, 963 test files and about 14,000 tests (14,012 in a full run on `main`
on 2026-11-16), run on the host, not in a container:

```bash
npm ci
npm run test:run                                      # one run, as CI does
npm test                                              # watch mode
npx vitest run src/__tests__/services/chat.test.ts    # one file
```

Tests live in `src/__tests__/` (`hooks/`, `services/`, `db/`, `utils/`, `components/`) and
next to some components. CI (`frontend-test`, required) runs `vitest run` in 4 shards.
The other frontend gates are `npm run build` (`tsc -b && vite build`, required: Railway
runs the same build) and, report-only, `npm run typecheck:tests`, `npx eslint .` and
`npx prettier --check .` (fix with `npm run format`).
