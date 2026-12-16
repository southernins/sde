# Infrastructure spec

Services, versions, runtime behavior, commands, and compliance for the SDE Docker Compose environment. Repo organization, placement conventions, and "how to add X" recipes are in [architecture.md](architecture.md).

Expected behavior of the SDE Docker Compose environment. Every rule below was written from what the repo does today and is **DRAFT - needs human confirmation**: a human must confirm each is intended before it becomes APPROVED.

Checks for these rules live in `scripts/smoke-check.sh`, each tagged with its rule ID.

## Compliance

This environment is subject to HIPAA and SOC 2. No PHI, bank data, real credentials, or production data may be in this repo or visible to Claude; seed data is synthetic only. The rules that enforce this are ENV-001 (no real credentials or production data), ENV-002 (`.env` untracked), and ENV-014 (synthetic seed).

## Commands

Run from the repo root with Docker Compose v2. The test commands below exercise the end user's Laravel app in `./${PROJECT_DIR}`, not this repo. Tests for this repo are `scripts/smoke-check.sh`.

```bash
docker compose build
docker compose up -d
docker compose run --rm artisan test
docker exec -it <project>.app ./vendor/bin/phpunit ./tests/
./scripts/smoke-check.sh
```

Lint: no lint command is defined for this repo yet.

## EB parity

TBD - needs owner input. This section has no rule ID yet. It should state which AWS Elastic Beanstalk platform and which PHP, Node, and database versions this environment mirrors. No parity rule is written because none has been confirmed.

---

## ENV-001: No real credentials or production data in the repo

**Status:** DRAFT - needs human confirmation

**Statement:** The repo must not contain real credentials, PHI, bank data, or production data. Seed and example data must be synthetic. Placeholder values must look like placeholders.

**Scenarios:**

- Scenario: Tracked files hold only synthetic values
  - Given a clean checkout
  - When tracked files are inspected
  - Then no real secret, PHI, bank data, or production data is present
  - And credential-like values (for example the local DB user in `containers/app-data/init/01_test_db.sql`, or a Sonar token in docs) are documented placeholders or local-only synthetic values
- Scenario: `.env.example` carries no secrets
  - Given `.env.example`
  - When its values are read
  - Then every value is blank, a port or flag example, or a documented local-dev default

**Check:** static pattern scan in smoke check (catches obvious secret shapes only); human review for the rest.

---

## ENV-002: `.env` is local-only and untracked

**Status:** DRAFT - needs human confirmation

**Statement:** `.env` must be gitignored and never committed. `.env.example` must be tracked and list the variables a project sets.

**Scenarios:**

- Scenario: `.env` ignored
  - Given a developer creates `.env` from `.env.example`
  - When they run `git status`
  - Then `.env` is not listed as untracked or modified
- Scenario: Template present
  - Given a fresh clone
  - When the root directory is listed
  - Then `.env.example` exists

**Check:** `.gitignore` contains `.env`; `.env.example` is tracked.

---

## ENV-003: Service set

**Status:** DRAFT - needs human confirmation

**Statement:** `docker-compose.yml` must define these services: `app`, `app-data`, `dataflow`, `nginx`, `redis`, `mailhog`, `meilisearch`, `artisan`, `npm`, `composer`, `build`.

**Scenarios:**

- Scenario: All services defined
  - Given `docker-compose.yml`
  - When its service names are listed
  - Then all eleven services above are present

**Check:** compose file parse.

**Notes:** selenium, cypress and infection services exist only as comments and are not part of this rule.

---

## ENV-004: Pinned runtime versions

**Status:** DRAFT - needs human confirmation

**Statement:** The environment must use PHP 8.3 (fpm), Composer 2, Node 26.7.0, MySQL 8.4, PostgreSQL 16, Meilisearch v1.12, nginx (alpine), and redis (alpine).

**Scenarios:**

- Scenario: App image versions
  - Given `containers/app/Dockerfile`
  - When it is read
  - Then the base is `php:8.3-fpm`, Composer is from `composer:2`, and `NODE_VERSION` is `26.7.0`
- Scenario: Service image versions
  - Given `docker-compose.yml`
  - When service images are read
  - Then `app-data` is `mysql:8.4`, `dataflow` is `postgres:16`, `meilisearch` is `getmeili/meilisearch:v1.12`

**Check:** grep of Dockerfile and compose file.

**Notes:** `mailhog` is `:latest`, deliberately unpinned today. See Open questions.

---

## ENV-005: Wrapper services run project tooling in the app image

**Status:** DRAFT - needs human confirmation

**Statement:** `artisan`, `npm`, `composer` and `build` must run their tool (`php artisan`, `npm`, `composer`, `php artisan build`) inside the app image, with the project code mounted at `/var/www`.

**Scenarios:**

- Scenario: Artisan wrapper
  - Given the stack is built
  - When a developer runs `docker compose run --rm artisan list`
  - Then artisan runs in the app image against `./${PROJECT_DIR}`
- Scenario: Composer and npm wrappers
  - Given the stack is built
  - When a developer runs `docker compose run --rm composer install` or `docker compose run --rm npm install`
  - Then the tool runs in the app image against `./${PROJECT_DIR}`

**Check:** compose file entrypoints and volumes.

---

## ENV-008: nginx serves Laravel through PHP-FPM

**Status:** DRAFT - needs human confirmation

**Statement:** nginx must serve `/var/www/public`, route unmatched paths to `index.php`, pass `.php` requests to `app:9000`, and accept uploads up to 48M.

**Scenarios:**

- Scenario: PHP routed to FPM
  - Given nginx and app are running
  - When a request hits a `.php` path
  - Then nginx forwards it to `app:9000`
- Scenario: Upload limit
  - Given `client_max_body_size`
  - When `containers/nginx/conf/vhost.conf` is read
  - Then it is `48M`

**Check:** grep of `vhost.conf`.

---

## ENV-009: PHP limits

**Status:** DRAFT - needs human confirmation

**Statement:** PHP must allow uploads and posts up to 48M and memory up to 512M.

**Scenarios:**

- Scenario: Configured limits
  - Given `containers/app/php/custom.ini`
  - When it is read
  - Then `upload_max_filesize` and `post_max_size` are `48M` and `memory_limit` is `512M`

**Check:** grep of `custom.ini`.

---

## ENV-010: Services share one network

**Status:** DRAFT - needs human confirmation

**Statement:** All services must attach to the `app-net` network so they reach each other by service name.

**Scenarios:**

- Scenario: Network membership
  - Given `docker-compose.yml`
  - When each service's `networks` is read
  - Then every service includes `app-net`

**Check:** compose parse.

---

## ENV-011: Host ports come from environment variables

**Status:** DRAFT - needs human confirmation

**Statement:** Published host ports must be set by variables (`HTTP_PORT`, `MYSQL_PORT`, `MAILHOG_PORT`, `MEILISEARCH_PORT`, `POSTGRES_PORT`), not hardcoded, so projects can avoid port clashes.

**Scenarios:**

- Scenario: No hardcoded host ports
  - Given `docker-compose.yml`
  - When `ports:` entries are read
  - Then each host port is a `${VAR}` reference

**Check:** compose grep.

---

## ENV-013: Corporate CA cert is supplied manually and never committed

**Status:** DRAFT - needs human confirmation

**Statement:** `containers/app/zscaler-root-ca.crt` must be gitignored and never committed. The app image build requires it, so each project adds it by hand after setup.

**Scenarios:**

- Scenario: Cert ignored
  - Given a developer places the cert at `containers/app/zscaler-root-ca.crt`
  - When they run `git status`
  - Then it is not listed
- Scenario: Cert missing
  - Given a fresh clone without the cert
  - When the app image is built
  - Then the build fails at the `COPY` step (expected until the cert is added)

**Check:** `.gitignore` entry (static).

---

## ENV-014: Local database seed is synthetic

**Status:** DRAFT - needs human confirmation

**Statement:** Scripts in `containers/app-data/init/` must create only synthetic, local-only databases and users.

**Scenarios:**

- Scenario: First MySQL start
  - Given an empty `mysql-data` volume
  - When `app-data` starts
  - Then `01_test_db.sql` creates database `test-data` and user `test-dev` with privileges on that database only

**Check:** static read of init scripts; human review of any new script.

---

## Open questions

- **POSTGRES_PORT:** you said Postgres is optional per project, but `docker-compose.yml` uses `"${POSTGRES_PORT}:5432"`. When the variable is unset this becomes `":5432"`, which Compose may reject or treat oddly. Is optional supported today, or is it intended behavior to be fixed? (I have not run compose to check, since doing so would read `.env`.)
- **mailhog:latest:** should it be pinned, or is unpinned intended?
- **ENV-003:** should the commented-out selenium/cypress/infection services be a rule when enabled?

## Known gaps

Observed drift that is not intended behavior and is not a rule:

- Docs use `docker-compose` (v1) and `composer upgrade`; Makefile uses `docker compose`.
- `docker-compose.yml` has an obsolete `version:` key.
- `containers/phpqa` and the phpqa aliases use PHP 7.4; the app is 8.3.
- Aliases hardcode a network named `omega_app-net`.
- `.env.example` omits `POSTGRES_PORT` and `INSTALL_INFECTION`; `ENV_VARS.MD` omits them too.
- Makefile `include ./.env` fails when `.env` is absent.
- Node is installed with `curl | bash` (nvm).
- MySQL, Postgres and mail ports publish on all interfaces.
