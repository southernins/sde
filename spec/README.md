# spec/

The source of truth for expected behavior of this repo (the SDE Docker environment).
If code or config and the spec disagree, one of them is a bug. Fix it through the workflow below.

Scope: this spec describes the **environment scaffold**. It does not describe any Laravel app
cloned into `./${PROJECT_DIR}`; those apps have their own tests.

## Layout

| Path | Purpose |
|---|---|
| [infrastructure.md](infrastructure.md) | Services, versions, EB parity, commands, compliance rules (HIPAA/SOC 2, no PHI, no real credentials or production data, synthetic seed data only) |
| [architecture.md](architecture.md) | How the repo is organized, what the template provides, placement and convention rules, module map, "how to add X" recipes |
| [domain/](domain/README.md) | Business rules and terminology, one file per area in the module map. Empty in this repo; a template for app repos |
| [decisions/](decisions/0000-template.md) | ADRs: one short note per deliberate oddity, so it is not "fixed" by mistake |
| [features/](features/README.md) | Per-feature specs (status: draft, approved, shipped), written before work starts |
| [templates/](templates/) | `rule.md` (standing rule), `feature.md` (feature spec), `adr.md` (decision) |

Standing specs (`infrastructure.md`, `architecture.md`, `domain/*.md`) describe current behavior and hold the rules. Feature specs describe changes in flight; their rules join the standing specs when the feature ships.

## Workflow

1. **Request** - someone describes a wanted change.
2. **Proposed spec change** - the `pm` agent writes a feature spec in `features/` and proposes edits to the standing specs, listing impacted rule IDs and open questions. No code.
3. **Human approval** - a person approves the spec change and the feature's status becomes `approved`. Nothing else starts before this.
4. **Tests + code** - the `code` agent writes checks from the approved scenarios first, then implements.
5. **Review** - the `reviewer` agent checks the diff against the spec.
6. **PR** into `development`. In the same PR, the `pm` agent merges the feature's standing rules into the matching standing spec and marks the feature `shipped`.

## Rule format

Use [templates/rule.md](templates/rule.md). Each rule has:

- **ID** - a prefix per area plus a number, for example `ENV-001`. Stable. Never reused or renumbered. A removed rule is marked `RETIRED`, not deleted.
- **Status** - one of:
  - `DRAFT - needs human confirmation` - written from observed behavior; a human must confirm it is intended.
  - `APPROVED` - confirmed by a human (record who and when in the rule).
  - `RETIRED` - no longer applies (keep the ID and say why).
- **Statement** - one plain sentence using "must" or "must not".
- **Scenarios** - Given / When / Then. Each should be checkable.
- **Check** - how it is verified (script, command, or `manual`). A rule with no check is flagged by the reviewer.

### ID prefixes

One prefix per area. A rule keeps the prefix it was created with even if it moves between files.

| Prefix | Area |
|---|---|
| `ENV-` | Infrastructure (and the first rules written for architecture) |
| `ARC-` | Architecture (new rules) |
| per area | Domain files, chosen when the area is added to the module map; unique across the spec |

## Tagging checks with rule IDs

Every test or check names the rule(s) it covers, using the ID verbatim, for example
`# spec: ENV-004` in a shell script or a `@spec ENV-004` comment/annotation in test code.
This lets the reviewer map rules to checks and find rules with none.

## Running the smoke check

```bash
./scripts/smoke-check.sh            # static: reads tracked files only, starts nothing
./scripts/smoke-check.sh --config   # also validates the compose file with synthetic values
```

Each line is `PASS`/`FAIL` plus the rule ID it verifies. The script also prints `NOCHECK <ID>` for any standing rule that no check covers, reports a rule defined twice, prints the rule count, and exits nonzero on any problem. It never reads `.env`. When you add a standing rule, add its check to the script in the same change.

## Hard constraints on spec content

- No PHI, bank data, real credentials, or production data, ever. Examples and seed values are synthetic and look obviously fake.
- Do not paste values from `.env`. Reference variable names only.

## Changing the spec

- Edit rules only through the workflow above.
- Behavior that exists but is not in the spec is a gap: add it as a `DRAFT` rule or remove the behavior.
- Known drift that is not intended behavior goes in "Known gaps" at the bottom of the relevant spec file, not in a rule.
- A deliberate oddity that someone might "fix" gets an ADR in `decisions/`.
