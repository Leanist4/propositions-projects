## Why

The review of #154 found that a new name for an included file reaches every place that compares names. A ledger that writes the name the file has on disk lost citations in `revise redirect`, a rewrite that changed only the letter case of an `\input` was refused, and a path through a symbolic link still had no location that the validator and the commands both take.

## What Changes

- The name of an included file is made as the Python tools make it: links followed, every other part as it is written.
- A location that differs from the tree's name in letter case only names the same file, where the disk says that it is one file. Every command that places a location reads it so, and `revise relocate` writes the tree's name.
- `write check` on a rewrite does not take a file for a new one when only the letter case of its name changed.
- The sentence that the first version added to three messages is gone: the case it explained is no longer refused.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `citation-order`: the name of an included file, and a location in another letter case
- `ledger-order`, `paragraph-plan`: the messages as they were
- `revise`: relocate and redirect with a location in another letter case
- `write`: prepare and check with a file in another letter case

## Impact

- Affected specs: `citation-order`, `ledger-order`, `paragraph-plan`, `revise`, `write`
- Affected code:
  - New: tests/PropositionsKitTests/LetterCaseTests.swift
  - Modified: Sources/PropositionsKit/ReadingOrder.swift, Sources/PropositionsKit/CiteOrder.swift, Sources/PropositionsKit/LedgerOrder.swift, Sources/PropositionsKit/Paragraphs.swift, Sources/PropositionsKit/Relocate.swift, Sources/PropositionsKit/Revise.swift, Sources/PropositionsKit/WriteParagraph.swift, tests/PropositionsKitTests/ReadingOrderTests.swift, tests/PropositionsKitTests/LedgerOrderTests.swift, tests/PropositionsKitTests/ParagraphsTests.swift, tests/PropositionsKitTests/WriteParagraphTests.swift, CHANGELOG.md
