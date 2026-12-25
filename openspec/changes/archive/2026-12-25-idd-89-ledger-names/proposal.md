# Proposal: the file name a ledger gives is shown as it is written

## Why

Issue 89, third round of #87: the command that lists the ledgers leaves out paths with characters that turn the
direction of text, but prints the `source.file` of a ledger with only the escapes jq makes, so U+202E in it
reaches the author's screen and one name can read as another. Which ledger names the manuscript is decided on
the real path and was never affected.

## What Changes

- The `jq` block writes these characters, those that break a line and the control characters as their codes, in
  the name and in the path of the ledger. `propositions outline ledgers` does so already; a test compares both.

## Impact

- Affected spec: `article-outline`. Affected files: `outline-actions.md`, `OUTLINE.md`.
- Left in #89, for the maintainer: what the point of a figure or a table says when its content was not read and
  it has no caption; what `says` holds for a section that is a heading and nothing else.
