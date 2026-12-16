# Architecture spec

How this repo is organized, what the template provides, placement and convention rules, and recipes for common changes. Services, versions, commands, and compliance are in [infrastructure.md](infrastructure.md).

Expected behavior of the SDE Docker Compose environment. Every rule below was written from what the repo does today and is **DRAFT - needs human confirmation**: a human must confirm each is intended before it becomes APPROVED.

Rule IDs keep the `ENV-` prefix they were created with. New rules in this file use `ARC-`.

## Repo organization

| Path | Purpose |
|---|---|
| `docker-compose.yml` | Service definitions; the core of the template |
| `containers/app/` | App image: PHP-FPM, Node (nvm), Composer, optional wkhtmltopdf and infection |
| `containers/nginx/` | nginx image and vhost config |
| `containers/app-data/init/` | MySQL first-start scripts (synthetic, local only) |
| `containers/phpqa/` | Optional PHP QA image (see `build_qa.sh`) |
| `aliases/`, `use_aliases.sh` | Shell aliases for QA tools |
| `builds/` | Output folder for deployment packages; contents are untracked |
| `.env.example` | Template for the untracked `.env` |
| `*.MD`, `README.md` | End-user docs: setup, commands, env vars, aliases, code quality |
| `spec/` | This spec (source of truth for expected behavior) |
| `scripts/` | Checks for this repo, including `smoke-check.sh` |
| `.claude/` | Claude Code agents and permissions |

The end user's Laravel app is cloned into `./${PROJECT_DIR}` and is not part of this repo.

## What the template provides

Containers for the app (PHP-FPM), web (nginx), MySQL, Postgres, Redis, Mailhog, and Meilisearch, plus one-shot wrapper services for `artisan`, `npm`, `composer`, and `build`. Exact services and versions are specified in [infrastructure.md](infrastructure.md).

## Module map

This repo has no application modules. Repos that inherit this structure list their modules here, one row per business area, and mirror each in `spec/domain/<area>.md`.

## Rules

## ENV-006: Project code mounts from `PROJECT_DIR`

**Status:** DRAFT - needs human confirmation

**Statement:** The app and nginx services must mount `./${PROJECT_DIR}` at `/var/www`. The app code lives outside this repo's tracked files.

**Scenarios:**

- Scenario: Code visible to app and web
  - Given `PROJECT_DIR` names a folder containing a Laravel app
  - When the stack is up
  - Then both `app` and `nginx` see that folder at `/var/www`

**Check:** compose volumes.

---

## ENV-007: Container naming by project

**Status:** DRAFT - needs human confirmation

**Statement:** Each service container must be named `${COMPOSE_PROJECT_NAME}.<role>` so multiple projects can run side by side.

**Scenarios:**

- Scenario: Names carry the project
  - Given `COMPOSE_PROJECT_NAME=demo`
  - When the stack is up
  - Then containers include `demo.app`, `demo.nginx`, and `demo.data`

**Check:** compose `container_name` entries.

**Notes:** Roles are not all the service name (`app-data` is `.data`, `mailhog` is `.mail`, `meilisearch` is `.search`).

---

## ENV-012: Optional build components default off

**Status:** DRAFT - needs human confirmation

**Statement:** wkhtmltopdf and infection must install only when `INSTALL_WKHTMLTOPDF` / `INSTALL_INFECTION` are exactly `true`.

**Scenarios:**

- Scenario: Flag enabled
  - Given `INSTALL_WKHTMLTOPDF=true`
  - When the app image is built
  - Then wkhtmltopdf is installed
- Scenario: Flag unset or other value
  - Given `INSTALL_INFECTION` is unset
  - When the app image is built
  - Then infection is not installed and the build still succeeds

**Check:** Dockerfile conditions (static).

**Notes:** `INSTALL_INFECTION` is not in `.env.example`; the Dockerfile treats unset as off. See Open questions for `POSTGRES_PORT`.

---

## ENV-015: Build outputs are not tracked

**Status:** DRAFT - needs human confirmation

**Statement:** Files written to `builds/` (deployment packages) must not be committed; only `builds/.gitignore` is tracked.

**Scenarios:**

- Scenario: Build artifact ignored
  - Given a package is written to `builds/`
  - When a developer runs `git status`
  - Then it is not listed

**Check:** `builds/.gitignore` contents.

---

## Open questions

- **ENV-007 roles:** are the container suffixes (`.data`, `.mail`, `.search`) intended, or accidental?

## How to add X

These recipes follow the rules above. They are derived from the rules and need human confirmation. All changes go through the spec workflow in [README.md](README.md): propose the spec change first, get approval, then write the check and the change.

### Add a service

1. Add the service to `docker-compose.yml` with `container_name: ${COMPOSE_PROJECT_NAME}.<role>` (ENV-007) and `app-net` under `networks` (ENV-010).
2. Publish host ports from `${VAR}` references only (ENV-011). Add each new variable to `.env.example` with no real value, and document it in `ENV_VARS.MD`.
3. If the service is optional for projects, keep it optional (ENV-012).
4. Update ENV-003 (service set) and add or extend its check in `scripts/smoke-check.sh`.

### Bump a version

1. Change the pin where it lives: `containers/app/Dockerfile` (PHP base image, Composer, `NODE_VERSION`) or `docker-compose.yml` (MySQL, Postgres, Meilisearch, redis, nginx).
2. Update ENV-004 and the `versions_pinned` check in `scripts/smoke-check.sh` in the same change.
3. Rebuild with `docker compose build` and run `./scripts/smoke-check.sh`.

### Add an optional build component

1. Add an `ARG` defaulting to `false` in `containers/app/Dockerfile` and install only when it equals `true` (ENV-012).
2. Pass it from `docker-compose.yml` as `${INSTALL_<NAME>}`.
3. Update ENV-012 and its check.
