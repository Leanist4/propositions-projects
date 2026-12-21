## Why

`prop-proofread` defines ten layers for an empirical manuscript, but the walk in its Step 3 lists only E1 to E7. A clean mark therefore does not show that E8, E9 and E10 were read, and the obligations table keeps the three entries for them as gaps owned by issue 57. Two related points of the same step are open as well: what a Mode B walk says about the layers L1 to L5, and the tests of L5, which name `axiomatic` (not a value of `evidence_class`), describe `verified` differently from `docs/SCHEMA.md`, and leave the other classes out.

## What Changes

- Step 3 of `prop-proofread`, Mode B, has two passes and lists every layer once. E9 is read prop by prop; E6, E8 and E10 across props, each with the prop its finding goes to.
- The step says what `[x]` covers in Mode B, and that the L layers of a prop that rests on data are read in a Mode A walk of its own.
- L5 has one test for each evidence class, in the terms of `docs/SCHEMA.md`.
- The entries for E8, E9 and E10 in the obligations table name their checks instead of `gap`; the inventory, `docs/OBLIGATIONS.md` and the guard follow.

ASSUMPTION: the walk of the L layers keeps its own checklist, because the converter to verification records reads one mark for each line. Recording which walk a record came from is issue 62.

## Non-Goals

- What each E layer asks is not changed, and findings outside a layer's criterion are not re-sorted (point 3 of the note of 2026-11-12 on issue 57).
- No check that an interpretation carries one of the data classes (point 4 of that note; issue 70).
- The format of verification records is not changed (issue 62).

## Capabilities

### New Capabilities

- `proposition-walk`: what the per-proposition walk of `propositions:prop-proofread` reads, and what its marks cover.

### Modified Capabilities

- `article-obligations`: the layers E8, E9 and E10 count as implemented checks.

## Impact

- `plugins/propositions/skills/prop-proofread/SKILL.md`
- `plugins/propositions/catalog/obligations.yaml`, `plugins/propositions/docs/OBLIGATIONS.md`
- `tests/test_plugin_payload_tracked.py` (the obligations guard), `tests/PropositionsKitTests/PropositionWalkTests.swift`
