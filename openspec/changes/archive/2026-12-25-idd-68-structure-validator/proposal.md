## Why

The structure validator names a unit only when it has a finding for it (#68). An article can pass all nine rules although a rule never looked at one of its propositions: a retired row, a row whose id a later row has again, a record whose head is still pending in a draft, a paragraph in a plan that another entry makes unusable. The obligations table (#47) cannot tell such a unit from one that was examined. New output may not be added to a Python tool, so the validator is ported to Swift first. This is part 3 of the five parts into which #68 is split.

## What Changes

- A command `propositions validate structure` that makes the checks S1 to S9, with the options, the output and the exit codes of `validate-structure.py`. The differences are a closed list in the specification.
- Its option `--report <file>` writes, for each rule, the units it examined, those that gave it nothing to compare and those it passed over, with the reason; whether the run was one with `--partial`; and the SHA-256 of every file it read. The report is that of the specification `check-report`, written as the other checks write it.
- The relations, the commitment kinds and the section roles stand once in the Swift package.
- The vocabulary of moves is read by a strict reader of the form that `vocabulary.yaml` has, because the package has no YAML library.

`validate-structure.py` stays: five other scripts load it, and the skills call it until the plugin pins a binary that has the command.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `article-structure`: the Swift command and its report
- `check-report`: a rule that judges units of several kinds has one object for each; the name of a record

## Impact

- Affected specs: `article-structure`, `check-report`
- Affected code:
  - New: Sources/PropositionsKit/StructureCheck.swift, Sources/PropositionsKit/StructureReport.swift, Sources/PropositionsKit/StructureVocabulary.swift, Sources/PropositionsKit/MoveVocabulary.swift, Sources/PropositionsKit/ValidateStructure.swift, Sources/PropositionsKit/PythonFiles.swift, tests/PropositionsKitTests/ValidateStructureCase.swift, tests/PropositionsKitTests/ValidateStructureTests.swift, tests/PropositionsKitTests/StructureReportTests.swift
  - Modified: Sources/PropositionsKit/CLI.swift, Sources/PropositionsKit/CheckReportFile.swift, Sources/PropositionsKit/JSONValue.swift, Sources/PropositionsKit/SectionPlacement.swift, Sources/PropositionsKit/OutlineCheck.swift, Sources/PropositionsKit/OutlineCommitments.swift, plugins/propositions/docs/STRUCTURE.md, plugins/propositions/docs/OBLIGATIONS.md, plugins/propositions/docs/CHECK-REPORT.md, .claude/rules/swift-is-the-implementation-language.md, CLAUDE.md, CHANGELOG.md
  - Removed: (none)
