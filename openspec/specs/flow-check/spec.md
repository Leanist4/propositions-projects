# flow-check Specification

## Purpose

The files of a flow are written and changed by hand and by the skills of the `flow` plugin, which check their format by reading. This capability states what the subcommand `propositions flow check` does: read `FLOW.md` and `SOURCES.md` with the reader of the other flow commands, report every line outside the format with its line number, and write nothing.

## Requirements

### Requirement: A command checks the format of a flow

`propositions flow check <directory>` SHALL read `FLOW.md` and `SOURCES.md` of the directory by the rules of the capability `flow-renumber` (its requirements on reading the two files), with the same reader and the same messages, and SHALL write nothing. Without a problem it SHALL print one line, `flow check: version <version>, <n> positions, no problem in the format of FLOW.md and SOURCES.md`, and exit with 0. With problems it SHALL print each of them on standard output as `<file>:<line>: <problem>`, or `<file>: <problem>` for one that has no line, in the order the reader gives them, then `flow check: <n> problem(s) in the format`, and exit with 1. As there, `SOURCES.md` is compared with `FLOW.md` only when each file is in the format by itself.

A file or a directory that cannot be read, a file a renumbering left behind, and a wrong argument SHALL end the command with 2, with the message on standard error and nothing on standard output.

It does not read `REMOVED.md`, `DECISIONS.md`, `APPROVALS.md` or the reports in `readers/`, so it does not show that an id was used before, and it judges no sentence. Its help SHALL say which files it does not read.

#### Scenario: A flow is checked before it is shown to a reader

- **WHEN** the command runs on a flow in which some lines are outside the format
- **THEN** it names each of them with its line, exits with 1, and no file of the directory has changed

##### Example: what flow check prints

- **GIVEN** a flow at version 3 with three positions, and the same flow with the lines `### K9`, `- K3b.1 | claim | A ferry.` and `- K3.99 | remark | A ferry.` added at the end of `FLOW.md`
- **WHEN** `propositions flow check` runs on each
- **THEN** for the first it prints `flow check: version 3, 3 positions, no problem in the format of FLOW.md and SOURCES.md` and exits with 0; for the second it prints the three lines `not a line of the format`, `K3b.1 is not a position id` and `remark is not one of the nine roles`, each after `FLOW.md:` and its line number, then `flow check: 3 problem(s) in the format`, and exits with 1

##### Example: a directory flow check cannot read

- **GIVEN** a flow without its `SOURCES.md`
- **WHEN** `propositions flow check` runs on it
- **THEN** it prints `flow check: cannot read SOURCES.md` on standard error, prints nothing on standard output, and exits with 2
