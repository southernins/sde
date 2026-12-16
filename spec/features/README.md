# spec/features/

Per-feature specs, one file each. Written before work starts.

## Naming

`NNNN-short-slug.md`, numbered in order of creation (`0001-make-postgres-optional.md`). Copy [../templates/feature.md](../templates/feature.md).

## Status

Every feature spec has a `Status` field:

| Status | Meaning |
|---|---|
| `draft` | Being written by the `pm` role. No tests or code yet. |
| `approved` | A human approved it (name and date recorded in the file). Tests and code may start. |
| `shipped` | The feature is merged. Its standing rules are in the standing specs. |

## Lifecycle

1. `pm` writes the feature spec as `draft`, and proposes edits to the standing specs if behavior changes.
2. A human approves it. Status becomes `approved`.
3. `code` writes checks from the scenarios, then implements.
4. `reviewer` checks the diff against the spec.
5. In the same PR that ships the feature, `pm` merges the feature's standing rules into the matching standing file (`spec/domain/<area>.md`, [../infrastructure.md](../infrastructure.md), or [../architecture.md](../architecture.md)) and sets Status to `shipped`. Merged rules keep the feature's approval record.

A shipped feature spec stays in this folder as history. The standing specs are the source of truth for current behavior.
