## Why

The obligations table has to know whether a check examined a proposition and found nothing, or did not look at it. The ledger validator names only what it has a finding on, and two rules name part of what they set aside: reading the script turned up 95 ways in which one of its rules passes over a unit without saying so (#68). R9 gives the propositions it did not examine as two counts, and does not count those whose block it could not resolve (#63). The repository adds nothing new to the Python scripts, so the validator is ported to Swift first and the report is added to the port.

`SCHEMA.md` requires `claim_type` and no validator reports a proposition without it; what a missing `evidence_class` means was not said (#70). The guard of the obligations table reads its vocabularies from the Python scripts, because Swift had no source for them (#95).

## What Changes

- `propositions validate ledger` is the port of `validate-propositions.py`: the same options, output and exit codes, `view-ordinal` and the `source.parts` check included. The differences are a closed list in the specification. A test runs both on every fixture, on a table of cases and on generated ledgers, and compares the bytes.
- `--report <file>` writes, for each rule, the units it examined, those that gave it nothing to compare, those it skipped with the reason, and the SHA-256 of each file read. It is the report of the specification `check-report`, written as the other checks write it.
- One form of a text for every comparison: `MatchText` also gives the place of each character, and the coverage check, which had its own copy, uses it.
- R9 lists each proposition it did not examine with the reason (#63).
- Schema version 1.10: a proposition without `claim_type` is an error, one without `evidence_class` a warning, except for the four claim types that assert nothing (#70, item 1). Ledgers of an older version get the checks they had.
- The vocabularies of the profiles and the methods of a verification record have one Swift source, compared with the Python (#95, item 1).

## Non-Goals

- The skills go on calling the Python validator: `hooks/cli.lock` pins a binary without this command.
- The Python validator is not changed. It gets neither the list of R9 nor the checks of schema 1.10.
- Items 2 to 4 of #70 are readings, which wait for #62. The guard of the obligations table stays in pytest (#95, items 2 and 3).
- The two versions are not yet compared on the two reference manuscripts, whose place the maintainer has to give.

## Capabilities

### New Capabilities

- `ledger-validation`: the ledger validator as a command, where it differs from the Python script, its report, and what it asks of a ledger of schema 1.10

### Modified Capabilities

- `multifile-manuscript-support`: the Swift reader ends a verbatim-like environment at an `\end` that a backslash stands before, as the Python one does
- `article-obligations`: what a `claim_type` or an `evidence_class` that is left out means

## Impact

- Affected specs: `ledger-validation` (new), `article-obligations`, `multifile-manuscript-support`
- Affected code:
  - New: Sources/PropositionsKit/LedgerValidator.swift, Sources/PropositionsKit/LedgerValidatorCLI.swift, Sources/PropositionsKit/LedgerInput.swift, Sources/PropositionsKit/LedgerTextRules.swift, Sources/PropositionsKit/LedgerSectionRule.swift, Sources/PropositionsKit/LedgerCitationRules.swift, Sources/PropositionsKit/LedgerContradictionRule.swift, Sources/PropositionsKit/LedgerEnvironmentRule.swift, Sources/PropositionsKit/LedgerFieldRules.swift, Sources/PropositionsKit/LedgerVocabulary.swift, Sources/PropositionsKit/MatchText.swift, Sources/PropositionsKit/TheoremEnvironments.swift, tests/PropositionsKitTests/LedgerValidatorCase.swift, tests/PropositionsKitTests/LedgerValidatorCases.swift, tests/PropositionsKitTests/LedgerValidatorTests.swift, tests/PropositionsKitTests/MatchTextTests.swift
  - Modified: Sources/PropositionsKit/CLI.swift, Sources/PropositionsKit/CheckReportFile.swift, Sources/PropositionsKit/MappedText.swift, Sources/PropositionsKit/ReadingOrder.swift, Sources/PropositionsKit/SectionPlacement.swift, Sources/PropositionsKit/TschemaCheck.swift, docs/SCHEMA.md, plugins/propositions/docs/SCHEMA.md, plugins/propositions/docs/OBLIGATIONS.md, plugins/propositions/docs/CHECK-REPORT.md, .claude/rules/swift-is-the-implementation-language.md, tests/fixtures/input-tree-cases.json, CHANGELOG.md
  - Removed: (none)
