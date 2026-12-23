## Why

The review of #135 found that a staged file replaced by a symbolic link was still judged by the file the link names. The reading order resolved the link before it asked for the text, so the checks of a rewrite could pass a text that `write commit` does not write. The test asked the reader directly and did not run a check.

## What Changes

- The checks of a rewrite take a staged file by the path the manifest gives it, whatever stands at that path since; the reading order of the input tree does the same.
- `retire` tells an id that is not in the ledger from other reasons by a value, not by the words of the message.
- A message about another ledger calls it "that ledger".
- The specification `write` says that each step of a rewrite reads the other ledger itself.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `write`: a staged file replaced after it was read, and when the other ledger is read
- `revise`: the words of two messages

## Impact

- Affected specs: `write`, `revise`
- Affected code:
  - Modified: Sources/PropositionsKit/ReadingOrder.swift, Sources/PropositionsKit/WriteParagraph.swift, Sources/PropositionsKit/WriteRewrite.swift, Sources/PropositionsKit/ReviseLedger.swift, Sources/PropositionsKit/ReviseOtherLedger.swift, tests/PropositionsKitTests/WriteRewriteTests.swift, tests/PropositionsKitTests/ReviseOtherLedgerTests.swift, CHANGELOG.md
