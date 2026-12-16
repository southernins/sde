# NNNN: <Feature title>

**Status:** draft | approved | shipped
**Approved by:** <name, date - required before status is `approved`>
**Standing spec affected:** <spec/infrastructure.md | spec/architecture.md | spec/domain/<area>.md>

## Business spec

**Problem / request:** <what is wanted and why, in plain language>

**Behavior:**

<New or changed rules in `templates/rule.md` format. Use the next unused ID for the area. New rules start `DRAFT - needs human confirmation`.>

## Technical plan

<Short: files and services touched, approach, anything that must not change. Keep it to a few bullets.>

## Task list

- [ ] Write checks from the scenarios (tagged with rule IDs)
- [ ] Implement
- [ ] Review against the spec
- [ ] Merge rules into the standing spec and set Status to `shipped` (same PR)

## Open questions

- <anything a human must decide>

## Out of scope

- <what this deliberately does not change>

Constraints: no PHI, bank data, real credentials, or production data. Examples are synthetic.
