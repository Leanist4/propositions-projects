## Why

The review of #136 found that `revise repoint` leads nowhere during a rewrite. `revise retire` asks for it when the rewrite retires a proposition that replaced an earlier one, and `write check` then refused the ledger because the earlier retirement had changed. The issue names this way out: a rewrite that may change `replaced_by` only.

## What Changes

- `write check` on a rewrite accepts an earlier retirement whose `replaced_by` alone changed, and judges each new item: it has to name one live proposition.
- Any other change of an earlier retirement is refused as before; the message says so.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `write`: what a rewrite may change in a retirement, and how it is judged

## Impact

- Affected specs: `write`
- Affected code:
  - Modified: Sources/PropositionsKit/WriteRewrite.swift, Sources/PropositionsKit/WriteParagraph.swift, tests/PropositionsKitTests/WriteRewriteTests.swift, tests/PropositionsKitTests/ReviseOtherLedgerTests.swift, docs/SCHEMA.md, CHANGELOG.md
