## Why

The guard of the obligations table was a group of pytest cases, an exception to the rule that new code is Swift, because it read its vocabularies from the Python validators (#47). The validators are ported now (#68) and the vocabularies have a source in Swift, so the condition under which the exception ends is met (#95). Issue 47 also left two gaps in the tests of the guard: eleven refusals, and three of the four pinned gaps, could be taken out without a failing case.

## What Changes

- The guard is `tests/PropositionsKitTests/ObligationGuard.swift`, and its cases are `ObligationGuardTests.swift`. The pytest cases `test_obligations_…` are deleted, with their `spec-example:` marks moved. `design.md` lists every earlier case with the one that takes its place.
- It takes the vocabularies from `LedgerVocabulary` and `StructureVocabulary`, by which `propositions validate` judges, and reads the table with the reader of `propositions obligations`. PyYAML is not needed.
- Every refusal has a name and a case that fails when it is no longer reported. A test compares the names with the cases, so a refusal without a case fails.
- The entries that the specification pins are one list, each with every key that the specification gives. Each of them has a case by its name for its absence and for a change of each pinned key.
- Exception 3 of the rule on the implementation language is gone. Its number stays as a line that says so, because the hooks, the outline procedure, a test and earlier comments cite the exceptions after it by number.

## Non-Goals

- No entry of the table changes, and the guard accepts and refuses the same tables as before.
- The strict reading of the table by the command (`ObligationTable`) stays as it is: it refuses what the command could read in a wrong way, and the guard what makes the table incomplete or changes what was reviewed.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `article-obligations`: where the guard is, what it reads, and that each refusal has a case

## Impact

- Affected specs: `article-obligations`
- Affected code:
  - New: tests/PropositionsKitTests/ObligationGuard.swift, tests/PropositionsKitTests/ObligationGuardTests.swift
  - Modified: tests/PropositionsKitTests/ObligationTableTests.swift, tests/test_plugin_payload_tracked.py, plugins/propositions/catalog/obligations.yaml (a comment), plugins/propositions/docs/OBLIGATIONS.md, .claude/rules/swift-is-the-implementation-language.md, CLAUDE.md, CHANGELOG.md
