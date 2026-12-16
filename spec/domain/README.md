# spec/domain/

Business rules and terminology.

**This repo has no business rules**, so this folder holds only this README. It is a template for the app repos that inherit this structure.

## What belongs here (in an app repo)

- `glossary.md`: shared terms, one definition each, used consistently across the spec and code.
- One file per business area, mirroring the module map in [../architecture.md](../architecture.md). If the module map lists `billing` and `claims`, this folder has `billing.md` and `claims.md`.

## How files map to the module map

- One module-map row = one file here. Same name.
- A rule about behavior that crosses areas goes in the area that owns the outcome and names the other area.
- Each file uses one ID prefix for its area (for example `BIL-001` in `billing.md`). Prefixes are unique across the spec. Existing prefixes: `ENV-` (infrastructure), `ARC-` (architecture).

## Rule format

Use [../templates/rule.md](../templates/rule.md). Rules start as `DRAFT - needs human confirmation`.

## How rules get here

When a feature ships, its standing rules are merged from the feature spec in [../features/](../features/) into the matching file here, in the same PR that ships the feature. See [../README.md](../README.md).

## Content constraints

No PHI, bank data, real credentials, or production data. Examples are synthetic and obviously fake.
