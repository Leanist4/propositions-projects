# Proposal: the ten rows left by the last verification of the flow commands

## Why

The sixth verification of #185 left ten rows (#187): sentences the specification lacked, one wrong
message, help texts and tests. No row was about a file written wrongly.

## What Changes

- Row 1: an empty `FLOW.md` or `SOURCES.md` is reported on line 1, as the commands already did.
- Row 2: ids are compared by their bytes, also ids outside the form.
- Rows 3, 4, 7 and 8: the specification says what the commands do.
- Row 5: two tests check the whole of their example.
- Row 6: the help texts.
- Row 9: the loop that writes the bytes of a new file has tests.
- Row 10: a comment stands above what it describes.

Each refusal, each exit code 2 and each message was compared with the specification; `design.md` has the table.

## Impact

- Affected specs: `flow-renumber`.
- Affected code: `FlowFile.swift`, `FlowWrite.swift`, `CLI.swift` and the tests of the flow commands.
- Not changed: `plugins/`, the specifications `flow-file` and `flow-skills`, `cli.lock`. No binary is released.
- Left to the maintainer: the permission bits of the mapping file, and the premise that no other program
  changes the directory while a command runs.
