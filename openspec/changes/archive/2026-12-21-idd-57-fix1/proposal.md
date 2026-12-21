## Why

Verify round 1 of issue 57 found that the E10 step misses exposures that are each other's complement, that the two walks of one section share a checklist path, that the mark does not say whether E6 compared anything, that a command from the ledger is run without a word on reading it, and that the inventory of the obligations table still gives its old size.

## What Changes

- Step 3 of `prop-proofread`: E10 names the tables in which two exposures are not separable, on the sample of the model; each line says whether E6 compared; the second walk of an empirical section leaves L4 out and has its own checklist path; commands and scripts are read before they are run; `tested` asks that the result supports the claim.
- The inventory has 50 ids, and the guard compares that number.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `proposition-walk`: the points above.
- `article-obligations`: the size of the inventory.

## Impact

- `plugins/propositions/skills/prop-proofread/SKILL.md`, `tests/PropositionsKitTests/PropositionWalkTests.swift`, `tests/test_plugin_payload_tracked.py`
