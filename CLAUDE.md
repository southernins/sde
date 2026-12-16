# CLAUDE.md

SDE ("Stock Dev Environment") is a Docker Compose scaffold for local development of Laravel apps that deploy to AWS Elastic Beanstalk. It contains **no application code**: the end user's app is cloned into `./${PROJECT_DIR}`. Laravel app tests are the end user's, not tests of this repo. Tests of this repo are `scripts/smoke-check.sh`.

HIPAA and SOC 2 apply. No PHI, bank data, real credentials or production data in this repo or visible to Claude. Seed data is synthetic only.

## Where things are

| Need | Read |
|---|---|
| Services, versions, commands, compliance rules | [spec/infrastructure.md](spec/infrastructure.md) |
| Repo layout, conventions, "how to add X" | [spec/architecture.md](spec/architecture.md) |
| Business rules and terms (app repos) | [spec/domain/](spec/domain/README.md) |
| Why a strange thing is deliberate | [spec/decisions/](spec/decisions/0000-template.md) |
| Feature specs and their status | [spec/features/](spec/features/README.md) |
| Spec format, workflow, ID prefixes | [spec/README.md](spec/README.md) |
| Roles | `.claude/agents/` (`pm`, `code`, `reviewer`) |

## Versions

PHP 8.3-fpm, Composer 2, Node 26.7.0 (nvm), MySQL 8.4, PostgreSQL 16 (optional per project), Meilisearch v1.12, nginx:alpine, redis:alpine, mailhog:latest.

## Commands

Docker Compose v2 (`docker compose`; older docs say `docker-compose`). Run from the repo root.

```bash
docker compose build
docker compose up -d
docker compose down
docker compose ps
docker compose config --no-interpolate   # plain `config` prints .env values; do not use it
docker compose run --rm artisan <args>   # e.g. artisan test
docker compose run --rm composer <args>
docker compose run --rm npm <args>
docker exec -it <project>.app bash
docker exec -it <project>.app ./vendor/bin/phpunit ./tests/
./scripts/smoke-check.sh                 # this repo's checks; add --config to validate compose
```

The Makefile (`make build`, `make up`, `make fresh`) includes `./.env`, so it fails if `.env` is missing.

## Workflow

request -> proposed spec change -> human approval -> tests + code -> review -> PR into `development` with the updated spec. Details in [spec/README.md](spec/README.md). Tag every test or check with the rule ID it covers.

## Hard rules

1. Never read or edit `.env` files (`.env`, `.env.*`). `.env.example` is read-only reference.
2. Never run `aws` commands or any deploy command.
3. Never run build-for-production commands (`docker compose run build ...`, `artisan build ...`).
4. No code changes before the spec change is approved by a human.
5. Tag tests and checks with spec rule IDs.
6. Never add real credentials, PHI, bank data or production data. Seed data is synthetic only; placeholders must look like placeholders.
7. Keep optional pieces optional (for example `POSTGRES_PORT`, `INSTALL_INFECTION`).
8. Never commit `containers/app/zscaler-root-ca.crt` (see [ADR 0001](spec/decisions/0001-zscaler-cert-gitignored-but-required.md)).
9. Do not push. Open PRs only when asked, targeting `development`.
