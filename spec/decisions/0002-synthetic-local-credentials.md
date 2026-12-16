# 0002: Local database credentials and a Sonar token in docs are synthetic placeholders

**Status:** Proposed - needs owner confirmation
**Related rules:** ENV-001, ENV-014

## Context

`containers/app-data/init/01_test_db.sql` creates a local database `test-data` and user `test-dev` with a matching password. `CODE_QUALITY.MD` contains a Sonar token value that looks real. A scan or a reader may take either for a leaked credential.

## Decision

Both are deliberate and synthetic. The database exists only in a local dev container. The Sonar token is a placeholder from a local-only Sonar server that was once defined in docker-compose; it is not live.

## Consequences

Secret scanners may flag them. Do not "rotate" or replace them as if they were real, and do not model new credentials on them. Any real credential in the repo is still a violation of ENV-001.

## Do not change unless

The values become real, are used outside local dev, or the owner chooses to replace them with more obviously fake values.
