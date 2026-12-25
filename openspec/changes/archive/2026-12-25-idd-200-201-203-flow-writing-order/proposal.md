# Proposal: the texts on when to lay out a flow

## Why

- The README had no rule for settled content without a draft, and did not say what "the sources" are (#201).
- The purpose of `flow-skills` still gave a single order of writing (#200).
- The checks of these texts missed a phrase that ran over a line break, and took a heading for an opening (#203).

## What Changes

The maintainer decided on 2026-12-23:

- #201: without a draft the flow is always laid out from the author's plan. Whether a claim the ledger lacks counts
  as unsettled content stays as #198 decided it.
- #200: the purpose is changed in the main specification itself. A change to an existing capability holds no
  Purpose section, so there is no other way; this paragraph is the record of it.
- #203: the checks stay checks of words. White space is folded and headings are skipped, and the requirement
  says what such a check cannot see.

## Impact

- Affected specs: `flow-skills`.
- Affected files: `plugins/flow/README.md`, `tests/PropositionsKitTests/FlowWritingOrderDocsTests.swift`.
