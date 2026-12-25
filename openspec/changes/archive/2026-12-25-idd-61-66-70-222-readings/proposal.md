## Why

Five entries of the obligations table are gaps that no script can fill: that no two propositions contradict each other (#61), that the structure sidecars say what the text does (#66), that the ledger's profile fits the manuscript and that results of its own data carry a data class (#70, items 2 to 4), and that a method section interprets no result in a ledger with the default profile (#222). Each needs a reading, repeated by a second model. They waited for a record that says which check a reading did, on which version, and whom else the verdict is about (#62).

## What Changes

- `docs/READINGS.md` of the propositions plugin describes four readings: what the reader is given and not told, the task message, which status each answer gives, how a second model repeats it, and how the records are written. `prop-proofread` hosts them as its seventh procedure.
- Five check ids: `proofread:contradiction`, `proofread:structure`, `proofread:profile`, `proofread:data-class`, `proofread:interpretation`. The five entries name them, each with `verified_by: [proofread, cross_model]` and decided for a proposition.
- `consistency.no-contradiction` and `index.profile-fits-manuscript` change from `article` to `proposition`. The second asks each proposition of a ledger with the default profile that it reports none of the manuscript's own data: the ledger fits when that holds for all of them, and no record about an article is needed.
- `propositions comparison-groups` lists the propositions worth comparing for a contradiction, with the reason, and names what it leaves out. It judges nothing.
- `validate verification` accepts the five ids in `covers`.
- `prop-fix` takes the findings of the readings.
- `propositions obligations` (#71) computes the five entries from the records. A favourable record counts when it names among its `inputs` what `docs/READINGS.md` lists: the files of the manuscript, the sidecars that the reading is about, and for contradictions every proposition of the comparison groups, which the command forms from the ledger as it is.

## Which readings can be made now

The skills run the binary 0.8.1, which has neither the command nor the new fields of a record. `validate-verification.py` passes over the fields, so four of the five checks can be made now, with records written by hand as the document describes. The reading of contradictions starts from the command, so it waits for the release; its entry names the check, as those of `placement` and `placeholders` do, and is unverified until then.

## Non-Goals

- No tool that starts the second model (#21), and no converter for these records.
- No record about an article.
- What makes a verdict count at all is #71; this change says what the record of each reading has to name.
- R4 of the ledger validator stays as it is.

## Capabilities

### New Capabilities

- `obligation-readings`: the readings, and the command that lists what is to be compared

### Modified Capabilities

- `article-obligations`: five entries have a check; the inventory has 56 ids
- `obligation-outcomes`: what the record of each reading has to name
- `verification-records`: the checks a record can cover
- `skill-division`: the seventh procedure of `prop-proofread`

## Impact

- New: `Sources/PropositionsKit/ComparisonGroups.swift`, `tests/PropositionsKitTests/ComparisonGroupsTests.swift`, `plugins/propositions/docs/READINGS.md`
- Modified: `Sources/PropositionsKit/CLI.swift`, `Sources/PropositionsKit/VerificationRecords.swift`, `Sources/PropositionsKit/ObligationArticle.swift`, `ObligationChecks.swift`, `ObligationOutcomes.swift` and `ObligationReports.swift`, `plugins/propositions/catalog/obligations.yaml`, `plugins/propositions/docs/` (`OBLIGATIONS.md`, `VERIFICATION.md`, `CHECK-REPORT.md`, `STRUCTURE.md`, `SKILLS.md`), the skills `prop-proofread` and `prop-fix`, `tests/test_plugin_payload_tracked.py`, the Swift test files of the obligations and three others, both READMEs, `CLAUDE.md`, `.claude/rules/swift-is-the-implementation-language.md`, `CHANGELOG.md`
