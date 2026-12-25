## Why

Two checks of a rewrite still asked the disk about a staged file after it was read (#242). A staged `part.tex` that the staged text includes as `Part` could not be found once the file was gone. A staged ledger replaced by a symbolic link made the ledger the link leads to count as this ledger, so a valid replacement in it was reported.

## What Changes

- Whether the staged files are on a volume that ignores letter case is asked when they are read. On such a volume a staged file is found by its path in any letter case, without the disk.
- This ledger is the path and the file that were read, not what stands at the path when the check runs.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `write`: what names a staged file, and which ledger is this ledger

## Impact

- Affected specs: write
- Affected code:
  - New: (none)
  - Modified: Sources/PropositionsKit/ReadingOrder.swift, Sources/PropositionsKit/ReviseOtherLedger.swift, Sources/PropositionsKit/ReviseRun.swift, Sources/PropositionsKit/WriteParagraph.swift, Sources/PropositionsKit/WriteRewrite.swift, tests/PropositionsKitTests/LetterCaseTests.swift, tests/PropositionsKitTests/WriteRewriteTests.swift, CHANGELOG.md
  - Removed: (none)
