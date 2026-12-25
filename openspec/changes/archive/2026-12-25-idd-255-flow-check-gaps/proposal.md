# Proposal: the gaps the review of `flow check` left

## Why

The review of #186 left five things (#255): of source lines in another order only the first was reported, a
function point other than the two of the format passed, an empty directory argument was read as the working
directory, two cases had no test, and three documents were behind.

## What Changes

- Of lines of `SOURCES.md` in another order, the fewest that have to move are reported, each of them. A line
  that only stands after a moved one is not reported.
- A section line that `SOURCES.md` lacks is reported by its text wherever it belongs, not only at the end.
- A point line that is a function point other than the two of the format is a format problem. What counts as a
  function point is written in the format document.
- An empty directory argument is a wrong argument, for all four commands.

All four commands read a flow with one reader, so the first three hold for each of them.

## Impact

- Affected specs: `flow-check`, `flow-renumber`, `flow-file`. The three requirements of `flow-renumber` start from
  the text of the change `idd-187-flow-renumber-rows`, which is open and is to be archived first.
- The purpose of `flow-check` is changed in the main specification itself: a change to an existing capability
  holds no Purpose section, so there is no other way, and this line is the record of it.
- Affected code: `FlowFile.swift`, `FlowRun.swift`, `CLI.swift` and the tests of the flow commands.
- A flow that passed with another function point is now refused by `flow renumber` too.
- Not changed: `cli.lock`. No binary is released.
