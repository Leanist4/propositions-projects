# Proposal: derive asks when there is nothing to state a sentence from

## Why

Two items of issue 89 were left without a rule: a figure or a table whose content was not read and that has no
caption, and a section that is a heading and nothing else. Derive had to write a sentence for both and had
nothing to state it from.

## Decided by the maintainer (2026-12-25)

- Both follow the rule already chosen for a section that was not read: ask the author for the sentence, and stop
  when the author gives none.

## What Changes

- The rule covers a bare heading, and every block (a figure, a table, a theorem-like statement, a proof, a
  displayed formula) whose content is in an included file that was not read or is an image.
- A caption that was read is enough: the point states what it says and no more, and nothing is asked.
- A heading that is followed at once by its subsections is not a bare one: its `says` is stated from theirs.
- All such questions are asked together, with no sentence offered to pick from.

## Impact

- Affected spec: `article-outline`. Affected files: `outline-actions.md`, `OUTLINE.md`. No command changes.
- With this, the three items that `idd-89-outline-decisions` left in #89 are done.
