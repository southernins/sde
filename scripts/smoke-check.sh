#!/usr/bin/env bash
#
# Smoke check for the standing rules in spec/infrastructure.md,
# spec/architecture.md, and spec/domain/*.md.
#
# Static by default: reads tracked repo files only. It never reads .env and
# never starts containers.
#
#   ./scripts/smoke-check.sh            static checks
#   ./scripts/smoke-check.sh --config   also validate docker-compose.yml with
#                                       `docker compose config -q`, using a
#                                       temporary file of synthetic values
#
# Every check carries the rule ID it verifies. At the end the script lists
# any standing rule that has no check, and any rule ID that appears twice.
# Exit status: 0 all pass, 1 any failure or uncovered rule.

set -u
cd "$(dirname "$0")/.." || exit 2

# Work from CR-stripped copies so CRLF checkouts (Windows/WSL) behave the same
# as LF ones. Only tracked, non-secret files are copied.
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
for f in docker-compose.yml .gitignore .env.example builds/.gitignore \
         containers/app/Dockerfile containers/nginx/Dockerfile \
         containers/nginx/conf/vhost.conf containers/app/php/custom.ini \
         containers/app-data/init/01_test_db.sql; do
  [ -f "$f" ] || continue
  mkdir -p "$T/$(dirname "$f")"
  tr -d '\r' <"$f" >"$T/$f"
done
# Standing specs: rules live only here (not in spec/features/ or spec/templates/).
mkdir -p "$T/spec/domain"
for f in spec/infrastructure.md spec/architecture.md spec/domain/*.md; do
  [ -f "$f" ] && tr -d '\r' <"$f" >"$T/$f"
done

COMPOSE=$T/docker-compose.yml
DOCKERFILE=$T/containers/app/Dockerfile

pass=0
fail=0
covered=" "

# check <rule-id> <description> <command...>   (runs command; 0 = pass)
check() {
  local id=$1 desc=$2
  shift 2
  covered="$covered$id "
  if "$@" >/dev/null 2>&1; then
    printf 'PASS %s %s\n' "$id" "$desc"
    pass=$((pass + 1))
  else
    printf 'FAIL %s %s\n' "$id" "$desc"
    fail=$((fail + 1))
  fi
}

# compose file with comment lines removed
live_compose() { grep -v '^[[:space:]]*#' "$COMPOSE"; }

# service names defined under services:
services() {
  live_compose | awk '/^services:/{s=1;next} /^[a-z]/{s=0} s && /^  [a-z][a-z0-9-]*:[[:space:]]*$/{gsub(/[ :]/,"");print}'
}

# body of one service (comments removed)
svc() {
  live_compose | awk -v n="$1" '/^services:/{s=1;next} /^[a-z]/{s=0} s && /^  [a-z][a-z0-9-]*:[[:space:]]*$/{t=$1;sub(/:$/,"",t);on=(t==n);next} s && on'
}

# ---------- check bodies ----------

secret_shapes_absent() {
  # obvious secret shapes in tracked files, excluding this script
  ! git ls-files -z | grep -zv '^scripts/smoke-check.sh$' | xargs -0 grep -InE \
    'AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{30,}|xox[baprs]-[A-Za-z0-9-]{10,}'
}

env_example_values_safe() {
  # secret-like variables in .env.example must be blank or the documented local default
  ! grep -E '^[A-Z_]*(PASSWORD|SECRET|TOKEN|KEY)[A-Z_]*=.+' "$T/.env.example" \
    | grep -vE '^MEILISEARCH_KEY=MeilisearchLocalDevelopment$'
}

env_ignored()      { grep -qxF '.env' "$T/.gitignore"; }
env_not_tracked()  { ! git ls-files --error-unmatch .env; }
env_example_tracked() { git ls-files --error-unmatch .env.example; }

services_present() {
  local want="app app-data dataflow nginx redis mailhog meilisearch artisan npm composer build"
  local have; have=" $(services | tr '\n' ' ')"
  local s
  for s in $want; do case "$have" in *" $s "*) ;; *) return 1 ;; esac; done
}

versions_pinned() {
  grep -qE '^FROM php:8\.3-fpm' "$DOCKERFILE" &&
  grep -qE '^FROM composer:2 ' "$DOCKERFILE" &&
  grep -qE "^ARG NODE_VERSION='26\.7\.0'" "$DOCKERFILE" &&
  svc app-data    | grep -qE 'image: mysql:8\.4$' &&
  svc dataflow    | grep -qE 'image: postgres:16$' &&
  svc meilisearch | grep -qE 'image: getmeili/meilisearch:v1\.12$' &&
  grep -qE '^FROM nginx:alpine' "$T/containers/nginx/Dockerfile" &&
  svc redis       | grep -qE 'image: redis:alpine$'
}

wrapper_entrypoints() {
  svc artisan  | grep -qF "'php', '/var/www/artisan'" &&
  svc npm      | grep -qF "[ 'npm' ]" &&
  svc composer | grep -qF "[ 'composer' ]" &&
  svc build    | grep -qE "artisan', 'build'" &&
  for s in artisan npm composer build; do
    svc "$s" | grep -qF 'image: ${COMPOSE_PROJECT_NAME}-app' || return 1
  done
}

project_mounts() {
  svc app   | grep -qF './${PROJECT_DIR}:/var/www' &&
  svc nginx | grep -qF './${PROJECT_DIR}:/var/www'
}

container_names() {
  local s
  for s in $(services); do
    svc "$s" | grep -qE 'container_name: \$\{COMPOSE_PROJECT_NAME\}\.[a-z]+' || return 1
  done
}

nginx_conf() {
  local f=$T/containers/nginx/conf/vhost.conf
  grep -qE 'root /var/www/public;' $f &&
  grep -qE 'fastcgi_pass app:9000;' $f &&
  grep -qE 'try_files \$uri \$uri/ /index\.php\?\$query_string;' $f &&
  grep -qE 'client_max_body_size 48M;' $f
}

php_limits() {
  local f=$T/containers/app/php/custom.ini
  grep -qE '^upload_max_filesize = 48M' $f &&
  grep -qE '^post_max_size = 48M' $f &&
  grep -qE '^memory_limit = 512M' $f
}

all_on_network() {
  local s
  for s in $(services); do
    svc "$s" | grep -qE '^[[:space:]]+- app-net$' || return 1
  done
}

ports_from_vars() {
  # no hardcoded host port, and at least the five expected variables used
  ! live_compose | grep -E '^[[:space:]]*-[[:space:]]*"?[0-9]+:[0-9]+' &&
  for v in HTTP_PORT MYSQL_PORT MAILHOG_PORT MEILISEARCH_PORT POSTGRES_PORT; do
    live_compose | grep -qF "\${$v}:" || return 1
  done
}

optional_flags() {
  grep -qE 'if \[ "\$wkhtmltopdf" = "true" \]' "$DOCKERFILE" &&
  grep -qE "if \[ \"\\\$infection\" = 'true' \]" "$DOCKERFILE" &&
  grep -qE '^ARG wkhtmltopdf=false' "$DOCKERFILE" &&
  grep -qE '^ARG infection=false' "$DOCKERFILE"
}

zscaler_ignored() { grep -qxF 'containers/app/zscaler-root-ca.crt' "$T/.gitignore"; }
zscaler_untracked() { ! git ls-files --error-unmatch containers/app/zscaler-root-ca.crt; }

seed_synthetic() {
  local d=$T/containers/app-data/init
  [ -d "$d" ] &&
  # grants must be scoped to a named database, never *.*
  ! grep -iE 'GRANT .* ON \*\.\*' "$d"/*.sql &&
  grep -qE 'CREATE DATABASE `test-data`' "$d/01_test_db.sql" &&
  grep -qE "CREATE USER 'test-dev'" "$d/01_test_db.sql"
}

builds_ignored() {
  grep -qxF '*' "$T/builds/.gitignore" &&
  grep -qxF '!.gitignore' "$T/builds/.gitignore" &&
  [ "$(git ls-files builds | tr '\n' ' ')" = "builds/.gitignore " ]
}

compose_config_valid() {
  # synthetic values only; --env-file overrides the project's real .env
  command -v docker >/dev/null 2>&1 || return 2
  local tmp; tmp=$(mktemp) || return 1
  cat >"$tmp" <<'EOF'
COMPOSE_PROJECT_NAME=smoke
PROJECT_DIR=smoke-app
HTTP_PORT=18000
MYSQL_PORT=18036
POSTGRES_PORT=18432
MAILHOG_PORT=18025
MEILISEARCH_PORT=18077
MEILISEARCH_KEY=synthetic-not-a-secret
DB_DATABASE=smoke_db
DB_USERNAME=smoke_user
DB_PASSWORD=synthetic-not-a-secret
INSTALL_WKHTMLTOPDF=false
INSTALL_INFECTION=false
EOF
  docker compose --env-file "$tmp" -f "$COMPOSE" config -q
  local rc=$?
  rm -f "$tmp"
  return $rc
}

# ---------- checks (each tagged with its rule ID) ----------

# spec: ENV-001
check ENV-001 "no obvious secret shapes in tracked files"        secret_shapes_absent
check ENV-001 ".env.example holds no secret-like values"         env_example_values_safe
# spec: ENV-002
check ENV-002 ".env is gitignored"                                env_ignored
check ENV-002 ".env is not tracked"                               env_not_tracked
check ENV-002 ".env.example is tracked"                           env_example_tracked
# spec: ENV-003
check ENV-003 "all eleven services defined"                       services_present
# spec: ENV-004
check ENV-004 "runtime versions pinned (PHP 8.3, Node 26.7.0, MySQL 8.4, PG 16, Meili 1.12)" versions_pinned
# spec: ENV-005
check ENV-005 "wrapper services use app image and expected entrypoints" wrapper_entrypoints
# spec: ENV-006
check ENV-006 "app and nginx mount ./\${PROJECT_DIR} at /var/www"  project_mounts
# spec: ENV-007
check ENV-007 "container names use \${COMPOSE_PROJECT_NAME}.<role>" container_names
# spec: ENV-008
check ENV-008 "nginx serves public/, routes PHP to app:9000, 48M limit" nginx_conf
# spec: ENV-009
check ENV-009 "PHP limits 48M / 48M / 512M"                       php_limits
# spec: ENV-010
check ENV-010 "every service is on app-net"                       all_on_network
# spec: ENV-011
check ENV-011 "host ports come from variables"                    ports_from_vars
# spec: ENV-012
check ENV-012 "wkhtmltopdf/infection install only when flag is true, default false" optional_flags
# spec: ENV-013
check ENV-013 "zscaler CA cert is gitignored"                     zscaler_ignored
check ENV-013 "zscaler CA cert is not tracked"                    zscaler_untracked
# spec: ENV-014
check ENV-014 "init SQL is scoped synthetic test database/user"   seed_synthetic
# spec: ENV-015
check ENV-015 "builds/ ignores everything but its .gitignore"     builds_ignored

if [ "${1:-}" = "--config" ]; then
  compose_config_valid >/dev/null 2>&1
  case $? in
    0) printf 'PASS ----- docker compose config validates with synthetic values\n'; pass=$((pass + 1)) ;;
    2) printf 'SKIP ----- docker not available; --config skipped\n' ;;
    *) printf 'FAIL ----- docker compose config failed with synthetic values\n'; fail=$((fail + 1)) ;;
  esac
fi

# ---------- coverage: every rule in the spec must have a check ----------

uncovered=0
rules=0
for f in spec/infrastructure.md spec/architecture.md; do
  [ -f "$T/$f" ] || { printf 'FAIL ----- %s not found\n' "$f"; fail=$((fail + 1)); }
done
ids=$(grep -hoE '^## [A-Z]{2,4}-[0-9]{3}:' "$T"/spec/infrastructure.md "$T"/spec/architecture.md "$T"/spec/domain/*.md 2>/dev/null | awk '{print $2}' | tr -d ':')
for id in $ids; do
  rules=$((rules + 1))
  case "$covered" in
    *" $id "*) ;;
    *) printf 'NOCHECK %s has no check\n' "$id"; uncovered=$((uncovered + 1)) ;;
  esac
done
for id in $(printf '%s\n' $ids | sort | uniq -d); do
  printf 'FAIL ----- rule %s is defined more than once\n' "$id"
  fail=$((fail + 1))
done

printf '\n%d rules in spec\n' "$rules"
printf '%d passed, %d failed, %d rules without a check\n' "$pass" "$fail" "$uncovered"
[ "$fail" -eq 0 ] && [ "$uncovered" -eq 0 ]
