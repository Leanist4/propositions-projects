## Why

The obligations table (#47) says what a sound article has to satisfy, and nothing computes it. The rules that turn the output of the checks into outcomes were written as text once, and four rounds of review found new edge cases in them each time; the maintainer decided to write them together with the tool that applies them, so that tests hold them (#71). What they need exists now: each check can say what it examined (#68), and a verification record what it covers and which version it read (#62).

## What Changes

- `propositions obligations` reads the table, the reports that the checks wrote with `--report`, and the verification records, and gives each entry one of the four outcomes for each unit. It prints what is failed or unverified with the reasons and says whether the article is sound; `--json` prints everything. Exit codes: 0 sound, 1 not sound, 2 cannot be computed. It runs no check.
- The rules are in the new specification `obligation-outcomes`: when a report counts, which entry and which unit a finding counts for, what a judgement and a reading do, and the condition under which an entry passes. `design.md` lists how each of the 19 open cases of #71 is settled.
- `propositions revise check` takes `--report` too. It was the only mechanical check of the table without one, so its entry could never have passed.
- The strict reader of `vocabulary.yaml` is now one for both data files of the catalog.
- `docs/OBLIGATIONS.md` says how to compute the outcomes, and no longer that no tool does.

## Non-Goals

- No skill changes: the pinned binary has neither this command nor `--report`. When it does, `prop-status` can call it to say whether an article is sound; that is a change of its own.
- No entry of the table changes, and no gap gets its check.
- The command does not run the checks itself. A session does, and the reports say what they judged.

## Capabilities

### New Capabilities

- `obligation-outcomes`: the outcome of each entry of the obligations table for each unit, and the command that computes it

### Modified Capabilities

- `article-obligations`: the outcome rules are written, and where
- `check-report`: the report of `revise check`

## Impact

- Affected specs: `obligation-outcomes`, `article-obligations`, `check-report`
- Affected code:
  - New: Sources/PropositionsKit/ObligationTable.swift, Sources/PropositionsKit/ObligationChecks.swift, Sources/PropositionsKit/ObligationArticle.swift, Sources/PropositionsKit/ObligationReports.swift, Sources/PropositionsKit/ObligationOutcomes.swift, Sources/PropositionsKit/ObligationsCLI.swift, Sources/PropositionsKit/CatalogFile.swift, tests/PropositionsKitTests/ObligationCase.swift, tests/PropositionsKitTests/ObligationEndToEndTests.swift, tests/PropositionsKitTests/ObligationOutcomesTests.swift, tests/PropositionsKitTests/ObligationTableTests.swift
  - Modified: Sources/PropositionsKit/CLI.swift, Sources/PropositionsKit/CheckReport.swift, Sources/PropositionsKit/MoveVocabulary.swift, Sources/PropositionsKit/ReviseRun.swift, Sources/PropositionsKit/ReviseOtherLedger.swift, Sources/PropositionsKit/SectionPlacement.swift, Sources/PropositionsKit/AuditCode.swift, Sources/PropositionsKit/VerificationCheck.swift, tests/PropositionsKitTests/ValidateStructureTests.swift, plugins/propositions/catalog/obligations.yaml, plugins/propositions/docs/OBLIGATIONS.md, plugins/propositions/docs/CHECK-REPORT.md, plugins/propositions/docs/VERIFICATION.md, plugins/propositions/README.md, .claude/rules/swift-is-the-implementation-language.md, CLAUDE.md, CHANGELOG.md
