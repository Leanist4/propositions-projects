# Proposal: the open decisions and small faults of the outline skills

## Why

Issue 89 collects what the verification of #87 left: decisions for the maintainer, and faults that need none.

## Decided by the maintainer (2026-12-25)

- The heading of an abstract without one stays "Abstract", whatever word the page prints.
- When the text of one section only was not read, derive asks for its sentence and stops without it.
- The four places where approval was unclear each get a sentence: a finding of the fifth kind does not stop an
  approval and is pointed out; a section can be named by its heading; the check is not run again when the reply
  arrives; and a section without a paragraph is said to have none.

## What Changes

Beside these, the seven faults that the diagnosis of 2026-12-23 says need no decision:

- The check of an approval stops the approval at any of its steps.
- The includes of a manuscript compiled from the root of the repository are found.
- A string without an end is read once by the test for JSON.
- What a failed append left is not called a change by hand.
- The documents say that a byte that is not UTF-8 goes unreported inside a string only.
- Draft does not follow the stopping rules of derive.
- Where derive reads is written down, the `\abstract{…}` of the apa7 class included.

## Impact

- Affected spec: `article-outline`. Affected files: `outline-actions.md`, `OUTLINE.md`.
- Left in #89: what the point of a figure or a table says when its content was not read and it has no caption;
  a section that is a heading and nothing else; direction marks in the file name a ledger gives.
