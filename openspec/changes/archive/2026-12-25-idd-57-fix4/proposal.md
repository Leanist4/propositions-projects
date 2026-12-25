## Why

A second review of the pull request of issue 57 found that a checklist of the earlier walk, which read E1 to E7, could be converted as one of E1 to E10; that nothing but a sentence kept the checklist of the second walk from being converted; that the walk did not say which propositions it reads, which roles of a variable fit together, what it means for a claim to hold for a component, or how E10 treats exposures with more than two levels and models with different samples; and that a record on E6, E8 or E10, which are read across the manuscript, counted without naming the manuscript.

## What Changes

- `propositions records proofread` takes a walked line as one of the empirical walk only with its `[E6: …]` note.
- Both converters refuse a checklist under `.proofread/ledger/` when nothing names the walk, and a second entry on one line.
- The empirical walk reads the propositions of the classes `measured`, `tested`, `descriptive` and `not_computable`, and marks any other `[-]`.
- E8, E9 and E10 say what is a finding and what is none.
- `prop-fix` has a route for E9 and E10, and leaves them to the authors.
- `propositions obligations` counts a record for E6, E8 and E10 only when it names the files of the manuscript.

## Non-Goals

- `proofread-to-verification.py` gets no option that names the walk; that is what `propositions records proofread` is for.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `proposition-walk`, `verification-records` and `obligation-outcomes`: the points above.

## Impact

- `Sources/PropositionsKit/ProofreadRecords.swift`, `Sources/PropositionsKit/ObligationChecks.swift`, `plugins/propositions/scripts/proofread-to-verification.py`
- `plugins/propositions/skills/prop-proofread/SKILL.md`, `plugins/propositions/skills/prop-fix/SKILL.md`, `plugins/propositions/docs/VERIFICATION.md`, `plugins/propositions/docs/OBLIGATIONS.md`, `CHANGELOG.md`
- `tests/test_verification_records.py` and the tests of the walk, the converter and the outcomes in `tests/PropositionsKitTests/`
