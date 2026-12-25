# flow-check Specification

## Purpose

The files of a flow are written and changed by hand and by the skills of the `flow` plugin, which check their format by reading. This capability states what the subcommand `propositions flow check` does: read `FLOW.md` and `SOURCES.md` with the reader of the other flow commands, report every line outside the format with its line number, and write nothing.

## Requirements

### Requirement: A command checks the format of a flow

`propositions flow check <directory>` SHALL read `FLOW.md` and `SOURCES.md` of the directory by the rules of the capability `flow-renumber` (its requirements on reading the two files), with the same reader and the same messages, and SHALL write nothing. Without a problem it SHALL print one line, `flow check: version <version>, <n> positions, no problem in the format of FLOW.md and SOURCES.md`, and exit with 0. With problems it SHALL print each of them on standard output as `<file>:<line>: <problem>`, or `<file>: <problem>` for one that has no line, in the order the reader gives them, then `flow check: <n> problem(s) in the format`, and exit with 1. As there, `SOURCES.md` is compared with `FLOW.md` only when each file is in the format by itself.

A file or a directory that cannot be read, a file a renumbering left behind, and a wrong argument, an empty directory argument among them, SHALL end the command with 2, with the message on standard error and nothing on standard output.

It does not read `REMOVED.md`, `DECISIONS.md`, `APPROVALS.md` or the reports in `readers/`, so it does not show that an id was used before, and it judges no sentence. Its help SHALL say which files it does not read, and that of lines in another order it reports the fewest that have to move.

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

##### Example: problems of SOURCES.md

- **GIVEN** a flow at version 3 whose `FLOW.md` holds `K3.1`, `K3.9` and `K3.6` under `# Section 1. Setting`, and two states of its `SOURCES.md`: after the version line and the section line, first `- K3 | new`, `a stray line` and `- K3.6 | new`; then `- K3.1 | new`, `- K3.1 | new` and `- K9.9 | new`
- **WHEN** `propositions flow check` runs on each
- **THEN** for the first it prints `SOURCES.md:3: K3 is not a position id`, `SOURCES.md:4: not a line of the format` and `flow check: 2 problem(s) in the format`; for the second it prints `SOURCES.md:4: K3.1 has more than one source line`, `SOURCES.md:5: a source line for K9.9, which FLOW.md lacks`, `SOURCES.md: no source line for K3.9`, `SOURCES.md: no source line for K3.6` and `flow check: 4 problem(s) in the format`; both exit with 1

##### Example: a file a renumbering left behind

- **GIVEN** a directory that holds a flow and a file `.SOURCES.md.renumber-1A2B.kept`
- **WHEN** `propositions flow check` runs on it
- **THEN** it prints `flow check: .SOURCES.md.renumber-1A2B.kept is left by a flow renumber --write that did not finish` on standard error, prints nothing on standard output, and exits with 2, whatever the two files hold
