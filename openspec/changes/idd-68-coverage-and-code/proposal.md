## Why

A check that finds nothing prints one line, and nobody can tell from it which units it looked at (#68). The obligations table (#47, #71) needs that for each of its rows. Two of the checks it names, `coverage:text` and `audit:R3`, are Python scripts, and new output goes only into the Swift package (`.claude/rules/swift-is-the-implementation-language.md`). So both are ported, and the Swift versions write the report.

## What Changes

- `propositions validate coverage` is the port of `check-extraction-coverage.py`, and `propositions audit code` the port of `audit-code-manuscript.py`: the same options, output and exit codes, but for two closed lists of differences.
- Both take `--report <file>`, which writes which units each rule examined, which gave it nothing to compare and which it passed over with the reason, and the digest of each file read (specification `check-report`). Without the option the output is that of the scripts.
- The coverage check judges the text of a range, so its unit is a paragraph. Its report also has each proposition of the ledger. The code pass compares names, so its report has a rule for the names of the documents, one for the names of the code, one for the files, and the rule `R3` for the article as a whole, which the obligations table names as `audit:R3`. The report format gets the unit `name` for this.
- The Python scripts stay, and the skills and `run-audit.sh` go on calling them until a release holds the commands and `hooks/cli.lock` names it.

## Non-Goals

- No skill, no rule that ships with the plugin and no obligation changes.
- The comparison of the two versions on the ledgers and the code of the two reference manuscripts is still to do; the tests compare them on `tests/fixtures`, on this repository and on generated cases.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `proposition-extraction`: the Swift command of the coverage check, and its report
- `manuscript-audit`: the Swift command of the code pass, and its report
- `check-report`: the unit `name`

## Impact

- Affected specs: `proposition-extraction`, `manuscript-audit`, `check-report`
- Affected code:
  - New: Sources/PropositionsKit/CoverageCheck.swift, Sources/PropositionsKit/MappedText.swift, Sources/PropositionsKit/AuditCode.swift, Sources/PropositionsKit/PythonCode.swift, tests/PropositionsKitTests/CoverageCheckTests.swift, tests/PropositionsKitTests/AuditCodeTests.swift, tests/PropositionsKitTests/PythonToolRuns.swift
  - Modified: Sources/PropositionsKit/CLI.swift, Sources/PropositionsKit/CheckReport.swift, Sources/PropositionsKit/FilesRead.swift, Sources/PropositionsKit/PythonFiles.swift, plugins/propositions/docs/CHECK-REPORT.md, plugins/propositions/docs/OBLIGATIONS.md, .claude/rules/swift-is-the-implementation-language.md, CLAUDE.md, CHANGELOG.md
