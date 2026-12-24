## Why

The review of #192 found that the check of the tags read the headings of the changelog only. A plugin released beside `propositions` is not in the heading, so a missing tag of `flow` went unseen. The tests that carry the examples did not run the case the examples describe.

## What Changes

- The versions come from the manifests in the history. Each has to be in a section of the changelog, and each before the newest release has to have its tag.
- One function finds the problems, and the tests give it the cases of the examples.
- The release document gives the whole command for a tag made afterwards, says what to do when the tag is already on the remote, and how a tag for a version range is pushed and asked for.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `plugin-release-flow`: what the tests check about a release, and what the document says of one left incomplete

## Impact

- Affected specs: `plugin-release-flow`
- Affected code:
  - New: tests/PropositionsKitTests/ReleaseRecordTests.swift
  - Modified: tests/PropositionsKitTests/ReleaseDocumentsTests.swift, docs/RELEASE-FLOW.md, CHANGELOG.md
