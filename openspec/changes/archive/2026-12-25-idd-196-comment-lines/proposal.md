## Why

A sentence of a manuscript can have a line that is all comment between two of its lines. No document said whether the `text` of its ledger row holds that line, and `propositions revise relocate` reported the row as missing in both forms, while R1 of the ledger validator and the coverage check found it in both (#196). Read by `relocate` alone, such a row would be retired although its sentence stands.

## What Changes

- The rule is stated in `docs/SCHEMA.md`, field `text`: such a line is left out of the text, as LaTeX reads it. The extraction prompt and `prop-extract` point to it.
- `propositions revise relocate` finds a text across such lines. A text of an earlier ledger that holds the line is found as well: it is kept where the same line stands in the manuscript, and otherwise written again without it. `propositions overlap` finds texts with the same code, so it follows the rule too.

## Non-Goals

- A comment at the end of a line of text is not covered. The words before it are on the same line, so leaving it out would change that line; `relocate` still reports a text with such a comment inside as missing, and R1 still finds it after its normalisation. A percent sign written `\%` is text everywhere, as before.
- A line that is all comment before the first line of the text or after its last is not inside the sentence, and a text that begins or ends with one is still missing.
- The ledger validator and the coverage check do not change.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `proposition-extraction`: what the text of a proposition holds of a comment line
- `revise`: how `relocate` reads a line that is all comment
- `ledger-overlap`: how the words a record takes are found

## Impact

- Affected specs: `proposition-extraction`, `revise`, `ledger-overlap`
- Affected code:
  - Modified: Sources/PropositionsKit/Relocate.swift, Sources/PropositionsKit/Revise.swift, Sources/PropositionsKit/Overlap.swift, Sources/PropositionsKit/CLI.swift, docs/SCHEMA.md, plugins/propositions/docs/SCHEMA.md, plugins/propositions/docs/EXTRACTION-PROMPT.md, plugins/propositions/skills/prop-extract/SKILL.md, tests/PropositionsKitTests/RelocateTests.swift, tests/PropositionsKitTests/OverlapTests.swift, tests/test_check_extraction_coverage.py, CHANGELOG.md
