# flow-renumber Specification

## Purpose

The position ids of a flow keep their value when a position is reworded or moved, so after several versions they no longer follow the reading order. This capability states what the three subcommands `propositions flow renumber`, `propositions flow renumber-check` and `propositions flow id` do: put the position ids of an approved flow back in reading order, show that nothing but the ids changed, and find a position under the id an earlier version gave it.

## Requirements

### Requirement: The flow commands read FLOW.md as the format document writes it

The commands of this capability SHALL read `FLOW.md` in the directory they are given and SHALL classify each line as one of: the title line (`# <label>: the flow`, line 1 only), a section line (`# Section <digits>. <title>` or `# Appendix <capital letter>. <title>`), an idea line (`## <idea id> <name>`), a point line (`> point: <text>`), a position line (`- <position id> | <role> | <content>`), a blank line (empty, or spaces and tabs only; line 1 is never read as a blank line), or a continuation line (a line that begins with two spaces and is not a blank line). The label, the title, the name, the text and the content of these forms SHALL each hold a character other than a space or a tab. A carriage return at the end of a line SHALL NOT count when the line is classified and is not part of what a command takes from the line or prints of it: an id, a role, a name, a section line, and in `APPROVALS.md` the time of an entry and a value, are taken without it. Every other byte of the line counts, a byte order mark included, and a line that is not UTF-8 is a line of none of these kinds. The marks of a form (`# `, `: the flow`, `# Section `, `# Appendix `, `. `, `## `, the space that ends an idea id, `> point: `, `- `, ` | `, ` || ` and the two spaces of a continuation line) SHALL be looked for in the bytes of the line: a combining character after a mark does not hide the mark. An idea id SHALL be one capital letter A to Z, one or more digits, and at most one lower-case letter a to z; a position id SHALL be one capital letter, one or more digits, a period and one or more digits. Ids SHALL be compared as written, byte by byte: two ids that look alike and have other bytes are two ids. `propositions flow renumber` SHALL report each of the following as a format problem of `FLOW.md`, with its line number, on standard error, and SHALL then exit with 2 without printing a report and without writing a file: a line of none of these kinds; a first line that is not the title line, an empty file being reported on line 1 as one; a position line that holds ` || `; a position line whose id, or an idea line whose id, is not well formed; an idea id that an earlier idea line already carries, or a position id that an earlier position line already carries, whether or not the id is well formed; a role that is not one of `question`, `context`, `definition`, `claim`, `support`, `example`, `contrast`, `scope`, `transition`; a position line that no idea line precedes; an idea line whose next line is not a point line; a point line whose previous line is not an idea line; a point line that is a function point other than the two of the format; and a continuation line whose nearest earlier line that is not blank is neither a position line nor a continuation line, so that of several continuation lines that follow no position the first is reported and the others are not. A point is a function point when its text begins with an em dash (`—`), or, spaces, tabs, hyphens, en dashes and em dashes at its beginning aside, with `(function:`; the two of the format are `— (function: road map)` and `— (function: data availability)`, compared byte by byte with everything after `> point: `, a space at the end included. A point that holds the word `function` in another place is a proposition and SHALL NOT be reported for it. Each problem of a line SHALL be reported, also when the line has another: a position line whose id is not well formed and that no idea line precedes is reported for both. `propositions flow renumber-check` and `propositions flow id` SHALL refuse the same files in the same way under their own names.

#### Scenario: A file written before the present format is refused

- **WHEN** `propositions flow renumber <directory>` is run and a position line of `FLOW.md` carries its source after ` || `
- **THEN** standard error names `FLOW.md`, the line number and the problem, standard output is empty, the exit code is 2, and no file of the directory has changed

##### Example: lines of FLOW.md and the problem each is reported with

Every row is line 5 of a `FLOW.md` whose lines 1 to 4 are `# A ferry study: the flow`, `# Section 1. Setting`, `## K3 Why the timetable changed` and `> point: The second ferry was withdrawn.`; a row marked (line 3) replaces line 3 and a row marked (line 4) replaces line 4.

| Line | Message on standard error |
| ---- | ------------------------- |
| `- K3.1 \| claim \| The ferry was withdrawn.` | none: the file is read |
| `### K3.1` | `flow renumber: FLOW.md:5: not a line of the format` |
| `- K3.1 \| claim \| The ferry was withdrawn. \|\| ledger: 0198f3a2` | `flow renumber: FLOW.md:5: a source is written after \|\| on the position line; sources are kept in SOURCES.md` |
| `- K3b.1 \| claim \| The ferry was withdrawn.` | `flow renumber: FLOW.md:5: K3b.1 is not a position id` |
| `- K3.1 \| remark \| The ferry was withdrawn.` | `flow renumber: FLOW.md:5: remark is not one of the nine roles` |
| `- K3.1 \| claim` | `flow renumber: FLOW.md:5: not a line of the format` |
| (line 3) `## k3 Why the timetable changed` | `flow renumber: FLOW.md:3: k3 is not an idea id` |
| (line 4) a blank line | `flow renumber: FLOW.md:3: the idea K3 has no point` |
| (line 4) `> point: — (function: summary)` | `flow renumber: FLOW.md:4: — (function: summary) is not one of the two function points` |

##### Example: an id carried twice and a position under no idea

- **GIVEN** a `FLOW.md` whose lines are `# A ferry study: the flow`, `# Section 1. Setting`, `- K3.1 | claim | Early.`, `## K3 Why`, `> point: P.`, `- K3.2 | claim | One.`, `- K3.2 | support | Two.`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error holds `flow renumber: FLOW.md:3: the position K3.1 stands under no idea` and `flow renumber: FLOW.md:7: the position id K3.2 is already on line 6`, and the exit code is 2

##### Example: carriage returns and continuation lines are read

- **GIVEN** a `FLOW.md` in which every line ends with a carriage return and a line feed, and whose position `K3.1` is followed by a blank line and then the line `  the early crossing and the evening crossing.`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** no format problem is reported: the line after the blank line is read as a continuation line, not as a line outside the format

##### Example: a byte order mark, a content that holds nothing and a continuation line after a section line

The flow is that of the example "lines of FLOW.md and the problem each is reported with" with the line `- K3.1 | claim | The ferry was withdrawn.` as line 5. Each row changes it in one way; `<BOM>` stands for the three bytes of a byte order mark. In every row `SOURCES.md` holds the version line, the source line of the position, and each section line of the row's `FLOW.md` at its place.

| Change | Message on standard error |
| ------ | ------------------------- |
| line 1 is `<BOM># A ferry study: the flow` | `flow renumber: FLOW.md:1: the first line is not the title line` |
| line 5 is `<BOM>- K3.1 \| claim \| The ferry was withdrawn.` | `flow renumber: FLOW.md:5: not a line of the format` |
| line 5 is `- K3.1 \| claim \| ` with nothing after its last space | `flow renumber: FLOW.md:5: not a line of the format` |
| line 5 is `- K3.1 \| claim \| ` followed by two spaces and a tab | `flow renumber: FLOW.md:5: not a line of the format` |
| lines 6 and 7 are added: `# Section 2. Result` and `  the early crossing.` | `flow renumber: FLOW.md:7: a continuation line that follows no position` |
| lines 6 and 7 are added: a blank line and `  the early crossing.` | none: the file is read |
| lines 6 and 7 are added: `# Section 2. Result` and a line of three spaces | none: the file is read, the line of spaces being a blank line |
| lines 6 to 8 are added: `# Section 2. Result`, `  the early crossing.` and `  the evening crossing.` | `flow renumber: FLOW.md:7: a continuation line that follows no position`, and no line for line 8 |
| line 5 is `- K3.1 \| claim \| ` followed by the combining character U+0301 and `The ferry was withdrawn.` | none: the file is read |
| line 5 is `- K3.1 \| claim \| The ferry was withdrawn. \|\| ` followed by the combining character U+0301 and `ledger: 0198f3a2` | `flow renumber: FLOW.md:5: a source is written after \|\| on the position line; sources are kept in SOURCES.md` |

##### Example: a position line with two problems

- **GIVEN** a `FLOW.md` whose lines are `# A ferry study: the flow`, `# Section 1. Setting`, `- K3b.1 | claim | Early.`, `## K3 Why`, `> point: P.` and `- K3.1 | claim | One.`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error is the two lines `flow renumber: FLOW.md:3: K3b.1 is not a position id` and `flow renumber: FLOW.md:3: the position K3b.1 stands under no idea`, and the exit code is 2

##### Example: an id that is not well formed and is carried twice

- **GIVEN** a `FLOW.md` whose lines are `# A ferry study: the flow`, `# Section 1. Setting`, `## K3 Why`, `> point: P.`, `- K3b.1 | claim | One.`, `- K3b.1 | support | Two.`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error is the three lines `flow renumber: FLOW.md:5: K3b.1 is not a position id`, `flow renumber: FLOW.md:6: K3b.1 is not a position id` and `flow renumber: FLOW.md:6: the position id K3b.1 is already on line 5`, and the exit code is 2

##### Example: two ids that look alike

- **GIVEN** a `FLOW.md` whose lines are `# A ferry study: the flow`, `# Section 1. Setting`, `## K3 Why`, `> point: P.`, a position line whose id is `K`, U+00E9 and `.1`, and one whose id is `K`, `e`, U+0301 and `.1`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error is two lines, each saying of one of the two that it is not a position id, and none says that an id is already on an earlier line

##### Example: points that are and are not one of the two function points

Each row is the point line of an idea in a flow that is otherwise in the format.

| Point line | Problem |
| ---------- | ------- |
| `> point: — (function: road map)` | none |
| `> point: — (function: data availability)` | none |
| `> point: The function of the second ferry was to serve the evening.` | none: a proposition |
| `> point: The timetable is a road map (function: the order of the crossings).` | none: a proposition |
| `> point: — (function: summary)` | `— (function: summary) is not one of the two function points` |
| `> point: — (function: road map) and more` | `— (function: road map) and more is not one of the two function points` |
| `> point: — (function: road map)` with a space after it | that text, the space included, `is not one of the two function points` |
| `> point: —` | `— is not one of the two function points` |
| `> point: - (function: road map)` | `- (function: road map) is not one of the two function points` |
| `> point: (function: road map)` | `(function: road map) is not one of the two function points` |

---
### Requirement: SOURCES.md is read against FLOW.md

The commands SHALL read `SOURCES.md` in the same directory and SHALL classify each line as the version line (`> version: <version>`, line 1 only), the field line (`> field: ` followed by text, line 2 only), a section line, a section note (`> enters with: `, `> hands on: `, `> note: ` or `> displays: ` followed by text), a source line (`- <position id> | <sources>`), or a blank line, reading the bytes of a line as the previous requirement does; the text of the field line, the text of a note and the sources of a source line SHALL each hold a character other than a space or a tab. They SHALL report as a format problem, in the way and with the exit code of the previous requirement: a line of none of these kinds; a first line that is not the version line, an empty file being reported on line 1 as one; a field line on another line than line 2; a source line whose id is not a position id; a section note with a source line between it and the section line before it, or with no section line before it; a section line that is not at its place, or whose bytes, the carriage return at its end aside, are not those of a section line of `FLOW.md`; a position of `FLOW.md` with no source line; a source line whose id `FLOW.md` lacks; a second source line for one id; a source line that is not at the place of its position, in the order of the positions of `FLOW.md` and under the same section line; and a section line of `FLOW.md` that `SOURCES.md` lacks. Every problem of a line of `FLOW.md` and of a line of `SOURCES.md` SHALL be reported, those of `FLOW.md` first. The problems that set `SOURCES.md` against `FLOW.md` SHALL be looked for only when no line of either file has a problem of its own: then every position with no source line, every source line whose id `FLOW.md` lacks and every second source line for one id, an id `FLOW.md` lacks included, SHALL be reported, and only when there is none of these, every source line and section line that is out of place, and every section line that is missing. The lines out of place SHALL be the fewest lines of `SOURCES.md` without which the others, in their order, are lines of `FLOW.md` in its order; when more than one set has that number, it is the set whose first line comes earliest, then whose second line does, and so on, so that of two lines exchanged the first is reported. A section line of `FLOW.md` SHALL be reported as missing when it is not among the lines that keep their place and no section line out of place accounts for it, one for one: a line with its bytes accounts for it as the line moved, and any other section line out of place accounts for one that belongs between the same two lines that keep their place. It is reported without a line number, after the others, in the order of `FLOW.md`.

#### Scenario: A position without a source line stops the command

- **WHEN** `FLOW.md` holds the position `K3.8` and `SOURCES.md` has no source line for it
- **THEN** `propositions flow renumber` prints `flow renumber: SOURCES.md: no source line for K3.8` on standard error and exits with 2

##### Example: source lines against the positions K3.1, K3.2 under Section 1 and K4.1 under Section 2

| Lines of `SOURCES.md` after `> version: 3` | Message on standard error |
| ------------------------------------------- | ------------------------- |
| `# Section 1. Setting`, `- K3.1 \| new`, `- K3.2 \| new`, `# Section 2. Result`, `- K4.1 \| new` | none |
| `# Section 1. Setting`, `- K3.1 \| new`, `# Section 2. Result`, `- K4.1 \| new` | `flow renumber: SOURCES.md: no source line for K3.2` |
| `# Section 1. Setting`, `- K3.2 \| new`, `- K3.1 \| new`, `# Section 2. Result`, `- K4.1 \| new` | `flow renumber: SOURCES.md:3: the source line of K3.2 is not where FLOW.md has the position` |
| `# Section 1. Setting`, `- K3.1 \| new`, `- K3.2 \| new`, `- K4.1 \| new`, `# Section 2. Result` | `flow renumber: SOURCES.md:5: the source line of K4.1 is not where FLOW.md has the position` |
| `# Section 1. Setting`, `- K3.1 \| new`, `- K3.2 \| new`, `- K9.9 \| new`, `# Section 2. Result`, `- K4.1 \| new` | `flow renumber: SOURCES.md:5: a source line for K9.9, which FLOW.md lacks` |
| `# Section 1. The setting`, `- K3.1 \| new`, `- K3.2 \| new`, `# Section 2. Result`, `- K4.1 \| new` | `flow renumber: SOURCES.md:2: not the section line FLOW.md has here` |
| `> version: three` as line 1 | `flow renumber: SOURCES.md:1: the first line is not the version line` |

##### Example: a section line with no position after it

- **GIVEN** a `FLOW.md` that ends with the line `# Appendix A. Proofs` after its last position, and a `SOURCES.md` that holds every source line and not that section line
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error holds `flow renumber: SOURCES.md: the section line # Appendix A. Proofs of FLOW.md is missing` and the exit code is 2; with the line added at the end of `SOURCES.md` the files are read

##### Example: a note and a source line that hold nothing, and a byte order mark

`FLOW.md` is the four lines of the example "lines of FLOW.md and the problem each is reported with" and the position line `- K3.1 | claim | The ferry was withdrawn.`; `SOURCES.md` is `> version: 3`, `# Section 1. Setting`, `> note: The harbour record is cited here.` and `- K3.1 | new`. Each row replaces one line of `SOURCES.md`; `<BOM>` stands for the three bytes of a byte order mark.

| Line of `SOURCES.md` | Standard error, in full |
| -------------------- | ----------------------- |
| line 3 is `> note: ` with nothing after its space | `flow renumber: SOURCES.md:3: not a line of the format` |
| line 4 is `- K3.1 \| ` with nothing after its last space | `flow renumber: SOURCES.md:4: not a line of the format` |
| line 1 is `<BOM>> version: 3` | `flow renumber: SOURCES.md:1: the first line is not the version line` |

##### Example: the problems of the lines come before the two files are set against each other

- **GIVEN** a `FLOW.md` whose lines 5 and 6 are `- K3.1 | remark | One.` and `- K3.2 | claim | Two.`, and a `SOURCES.md` whose lines are `> version: 3`, `# Section 1. Setting`, `stray` and `- K3.2 | new`
- **WHEN** `propositions flow renumber <directory>` is run, then run again with the role of line 5 set to `claim` and the line `stray` removed, then run again with the line `- K3.1 | new` added at the end of `SOURCES.md` and a line `- K9.9 | new` after it
- **THEN** standard error of the first run is the two lines `flow renumber: FLOW.md:5: remark is not one of the nine roles` and `flow renumber: SOURCES.md:3: not a line of the format`, and says nothing of the source line `K3.1` lacks; that of the second run is the one line `flow renumber: SOURCES.md: no source line for K3.1`; that of the third run is the one line `flow renumber: SOURCES.md:5: a source line for K9.9, which FLOW.md lacks`, and says nothing of the source line of `K3.2` that stands before that of `K3.1`

##### Example: two section lines that look alike

- **GIVEN** a `FLOW.md` whose section line is `# Section 1. Café` with its last letter written as the one character U+00E9, and a `SOURCES.md` whose section line reads the same and writes that letter as `e` followed by U+0301
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error holds `flow renumber: SOURCES.md:2: not the section line FLOW.md has here` and the exit code is 2

##### Example: a source line whose id is not a position id

- **GIVEN** a `FLOW.md` that holds the one position `K3.1` and a `SOURCES.md` whose lines are `> version: 1`, `# Section 1. Setting` and `- K3 | new`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error is the one line `flow renumber: SOURCES.md:3: K3 is not a position id` and the exit code is 2

##### Example: an id FLOW.md lacks, written twice

- **GIVEN** a `FLOW.md` that holds the one position `K3.1` under `# Section 1. Setting`, and a `SOURCES.md` whose lines are `> version: 3`, `# Section 1. Setting`, `- K3.1 | new`, `- K9.9 | new` and `- K9.9 | new`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error is the three lines `flow renumber: SOURCES.md:4: a source line for K9.9, which FLOW.md lacks`, `flow renumber: SOURCES.md:5: a source line for K9.9, which FLOW.md lacks` and `flow renumber: SOURCES.md:5: K9.9 has more than one source line`, and the exit code is 2

##### Example: an empty file

- **GIVEN** a directory that holds a flow in the format
- **WHEN** `propositions flow renumber <directory>` is run with `FLOW.md` made empty, and then with `FLOW.md` as it was and `SOURCES.md` made empty
- **THEN** standard error of the first run is `flow renumber: FLOW.md:1: the first line is not the title line`, that of the second is `flow renumber: SOURCES.md:1: the first line is not the version line`, and the exit code of both is 2

##### Example: lines of SOURCES.md out of place

The flow is that of the example "source lines against the positions K3.1, K3.2 under Section 1 and K4.1 under Section 2". Each message stands after `flow renumber: ` on standard error, and `flow check` prints the same messages on standard output.

| Lines of `SOURCES.md` after `> version: 3` | Messages |
| ------------------------------------------- | -------- |
| `# Section 1. Setting`, `# Section 2. Result`, `- K3.1 \| new`, `- K3.2 \| new`, `- K4.1 \| new` | `SOURCES.md:3: not the section line FLOW.md has here`: moving that one line puts the others in order |
| `# Section 1. Setting`, `- K4.1 \| new`, `- K3.2 \| new`, `- K3.1 \| new`, `# Section 2. Result` | `SOURCES.md:3: the source line of K4.1 is not where FLOW.md has the position` and `SOURCES.md:4: the source line of K3.2 is not where FLOW.md has the position` |
| `# Section 2. Result`, `- K4.1 \| new`, `# Section 1. Setting`, `- K3.1 \| new`, `- K3.2 \| new` | `SOURCES.md:2: not the section line FLOW.md has here` and `SOURCES.md:3: the source line of K4.1 is not where FLOW.md has the position` |
| `# Section 1. The setting`, `- K3.1 \| new`, `- K3.2 \| new`, `# Section 2. Results`, `- K4.1 \| new` | `SOURCES.md:2: not the section line FLOW.md has here` and `SOURCES.md:5: not the section line FLOW.md has here` |
| `# Section 1. Setting`, `- K3.1 \| new`, `- K3.2 \| new`, `- K4.1 \| new` | `SOURCES.md: the section line # Section 2. Result of FLOW.md is missing` |
| `# Section 2. Result`, `- K3.1 \| new`, `- K3.2 \| new`, `# Section 2. Result`, `- K4.1 \| new` | `SOURCES.md:2: not the section line FLOW.md has here` |
| `# Section 1. Setting`, `- K3.2 \| new`, `- K3.1 \| new`, `- K4.1 \| new` | `SOURCES.md:3: the source line of K3.2 is not where FLOW.md has the position` and `SOURCES.md: the section line # Section 2. Result of FLOW.md is missing` |

##### Example: the field line

The flow holds the one position `K3.1` under `# Section 1. Setting`. Each message stands after `flow renumber: ` on standard error, and `flow check` prints the same messages on standard output.

| Lines of `SOURCES.md` | Messages |
| --------------------- | -------- |
| `> version: 3`, `# Section 1. Setting`, `- K3.1 \| new` | none |
| `> version: 3`, `> field: psychology`, `# Section 1. Setting`, `- K3.1 \| new` | none |
| `> version: 3`, a blank line, `> field: psychology`, `# Section 1. Setting`, `- K3.1 \| new` | `SOURCES.md:3: the field line is not directly after the version line` |
| `> version: 3`, `# Section 1. Setting`, `> field: psychology`, `- K3.1 \| new` | `SOURCES.md:3: the field line is not directly after the version line` |
| `> version: 3`, `> field: psychology`, `> field: mathematics`, `# Section 1. Setting`, `- K3.1 \| new` | `SOURCES.md:3: the field line is not directly after the version line` |
| `> version: 3`, `> field: ` with only spaces after it, `# Section 1. Setting`, `- K3.1 \| new` | `SOURCES.md:2: not a line of the format` |

##### Example: the field line is kept

- **GIVEN** an approved flow in which ids would change, whose `SOURCES.md` has a field line with two spaces after its colon, characters outside ASCII, a space at its end and a carriage return
- **WHEN** `propositions flow renumber <directory> --write` is run, and then `propositions flow renumber-check <directory>`
- **THEN** the second line of the new `SOURCES.md` is that field line, byte for byte, and the check holds; when a byte of the field line is then changed, the check prints that `SOURCES.md`, with its ids put back, is not that of the last approval

---
### Requirement: A position takes the prefix of its idea and the next number of that prefix

The new id of a position SHALL be the id of the idea it stands under without that idea's lower-case letter, a period, and an integer written without leading zeros. The integers of one prefix SHALL run from 1 upwards in the order of the positions in `FLOW.md`, across every idea that has that prefix. Idea ids SHALL NOT change.

#### Scenario: Ideas that share a prefix are numbered as one run

- **WHEN** idea `K3` holds three positions and idea `K3b`, later in the file, holds two
- **THEN** the positions of `K3` become `K3.1` to `K3.3` and those of `K3b` become `K3.4` and `K3.5`

##### Example: new ids of a flow whose positions were moved and removed

| Idea | Position as written | New id |
| ---- | ------------------- | ------ |
| `K3` | `K3.1` | `K3.1` |
| `K3` | `K3.9` | `K3.2` |
| `K3` | `K3.6` | `K3.3` |
| `K3` | `K2.4` | `K3.4` |
| `K3b` | `K3.12` | `K3.5` |
| `K4` | `K3.2` | `K4.1` |
| `K4` | `K4.03` | `K4.2` |

---
### Requirement: A dry run lists the positions that are out of order

Without `--write`, `propositions flow renumber <directory>` SHALL write no file. When no id would change it SHALL print the one line `flow renumber: version <N>, <P> positions, every id is in order` and exit with 0. Otherwise it SHALL print, in this order: the line `flow renumber: version <N>, <P> positions, <C> would change`; for each idea that holds a position out of order, in the order of the file, the idea line without its `## `, followed by one line for each such position, `  <id as written> -> <new id>  <reason>`; the line `renamed, in order already: <R>`, followed with `--all` by one line `  <id as written> -> <new id>` for each of those R positions; the lines the requirement on ids named outside an id field gives; the line the requirement on the approved state gives; and the line `dry run: nothing was written`. It SHALL then exit with 1. A position is out of order for one of two reasons, the first that applies: `created under <prefix>` when the prefix of its id as written is not the prefix of the idea it stands under; `steps back after <id>` when the integer of its id, read as a number, is smaller than that of the nearest earlier position of the file whose id has the same prefix, `<id>` being that position as written. A position whose id changes for neither reason counts under `renamed, in order already`. A position that is out of order SHALL be listed whether or not its id changes: when its new id is its id as written, its line shows that id on both sides of the arrow, and it does not count in C.

#### Scenario: A flow whose ids already follow the order

- **WHEN** every position of `FLOW.md` already carries the id the numbering gives it
- **THEN** the command prints `flow renumber: version <N>, <P> positions, every id is in order`, exits with 0 and writes nothing, with or without `--write`

##### Example: the report of a flow at version 3 with seven positions

- **GIVEN** the flow of the example "new ids of a flow whose positions were moved and removed", idea lines `## K3 Why the timetable changed`, `## K3b The winter exception` and `## K4 What replaced it`, `SOURCES.md` at version 3, and no `APPROVALS.md`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard output is

```
flow renumber: version 3, 7 positions, 6 would change
K3 Why the timetable changed
  K3.6 -> K3.3  steps back after K3.9
  K2.4 -> K3.4  created under K2
K4 What replaced it
  K3.2 -> K4.1  created under K3
renamed, in order already: 3
approval: none (no APPROVALS.md)
dry run: nothing was written
```

and the exit code is 1; with `--all` the three lines `  K3.9 -> K3.2`, `  K3.12 -> K3.5` and `  K4.03 -> K4.2` follow the line `renamed, in order already: 3`

##### Example: a position that steps back and keeps its id

- **GIVEN** a flow at version 1 whose idea `## K3 Why the timetable changed` holds the two positions `K3.5` and `K3.2`, in that order, and no `APPROVALS.md`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard output is

```
flow renumber: version 1, 2 positions, 1 would change
K3 Why the timetable changed
  K3.2 -> K3.2  steps back after K3.5
renamed, in order already: 1
approval: none (no APPROVALS.md)
dry run: nothing was written
```

and the exit code is 1: `K3.5` becomes `K3.1` and is counted, not listed, and `K3.2` is listed although it keeps its id

---
### Requirement: Ids named outside an id field are reported and left as written

`propositions flow renumber` SHALL look, in `FLOW.md` and `SOURCES.md`, at every place outside the id field of a position line or source line for a position id: a capital letter, digits, a period and digits, not preceded by a letter A to Z or a to z, a digit 0 to 9 or a period, and not followed by such a letter, such a digit, or a period and a digit. A character outside those, a Chinese character for one, on either side does not hide the id. For each such id that is the id as written of a position whose id would change, it SHALL print `  <file>:<line> names <id>, which becomes <new id>`; for each that is the id of no position as written and is the new id of one, it SHALL print `  <file>:<line> names <id>, which no position has now and <id as written> would take`. An id that one line names more than once SHALL be printed once for that line, at the place of its first naming, and the ids of one line SHALL be printed in the order of their first naming. These lines SHALL follow a line `named outside an id field: <M>`, M being the number of lines printed, and SHALL be left out, with that line, when M is 0. The text of those places SHALL NOT be changed by `--write`.

#### Scenario: A position whose content names another position

- **WHEN** the content of a position names `K3.6` and `K3.6` would become `K3.3`
- **THEN** the report holds `named outside an id field: 1` and a line naming the file, the line number, `K3.6` and `K3.3`, and after `--write` that content still reads `K3.6`

##### Example: where an id is and is not found outside an id field

The flow is that of the example "new ids of a flow whose positions were moved and removed", written as the title line, one section line, and each idea line followed by its point line and its positions, so that the position `K4.03` is line 15; each row replaces that line. `K3.6` would become `K3.3`; `K3.5` is the id of no position as written and `K3.12` would become `K3.5`; `K3.1` stays `K3.1`.

| Line 15 of `FLOW.md` | Line printed |
| -------------------- | ------------ |
| `- K4.03 \| support \| As K3.6 says, the ferry was withdrawn.` | `  FLOW.md:15 names K3.6, which becomes K3.3` |
| `- K4.03 \| support \| The fare was 3.6 crowns in K3.` | none |
| `- K4.03 \| support \| See K3.61 and XK3.6.` | none |
| `- K4.03 \| support \| See K3.5.` | `  FLOW.md:15 names K3.5, which no position has now and K3.12 would take` |
| `- K4.03 \| support \| 如K3.6所述，渡輪停駛。` | `  FLOW.md:15 names K3.6, which becomes K3.3` |
| `- K4.03 \| support \| See K3.1.` | none |

##### Example: an id named twice in one line

- **GIVEN** a flow whose idea `K3` holds the positions `K3.1`, `K3.9` and `K3.6`, in that order, with the continuation line `  as K3.6 says, and K3.6 again, before K3.9.` as line 7, after the position `K3.9`, and whose `SOURCES.md` holds `> note: K3.9 was moved here.` as line 3 and `- K3.9 | manuscript: Section 2; v2: split from K3.6 (2026-11-30, version 2)` as line 5
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** the report holds, in this order, `named outside an id field: 4`, `  FLOW.md:7 names K3.6, which becomes K3.3`, `  FLOW.md:7 names K3.9, which becomes K3.2`, `  SOURCES.md:3 names K3.9, which becomes K3.2` and `  SOURCES.md:5 names K3.6, which becomes K3.3`: line 7 names `K3.6` twice and is printed for it once

---
### Requirement: The approved state is read from the approval record

An entry of `APPROVALS.md` SHALL begin at a line whose bytes begin `## approval ` and end before the next such line; what follows on that line is the time of the entry, as it is written: it is printed with its control characters escaped and nothing is taken from either end of it but the carriage return that ends the line. An entry can be read when its first line is UTF-8 and it holds exactly one line that begins `- version: `, exactly one that begins `- FLOW.md: ` and exactly one that begins `- SOURCES.md: `, the first followed by a version and each of the other two by 64 hexadecimal digits, in either case of the letters, and nothing after them but a carriage return at the end of the line. A flow whose last entry cannot be read does not stand as approved: the entry before it SHALL NOT be used in its place. A flow stands as approved when `APPROVALS.md` is a regular file of the directory, its last entry can be read, the version of that entry is the version of `SOURCES.md`, and its two values are the SHA-256 of the bytes of `FLOW.md` and `SOURCES.md`. A report of `propositions flow renumber` that lists ids that would change SHALL hold one line that begins `approval: ` and says which of these holds, and `--write` SHALL then be refused unless the flow stands as approved. The approved state is the one the command finds when it reads `APPROVALS.md`, which it does once, before it prepares a write: what another program adds to that file while the command runs is not looked at. An `APPROVALS.md` that is in the directory and is not a regular file that can be read SHALL stop a command that reads it, which `propositions flow renumber` does when an id would change, with `cannot read APPROVALS.md` on standard error under its own name and the exit code 2, and no report is printed.

#### Scenario: A flow changed since its approval is not renumbered

- **WHEN** `FLOW.md` differs from the file whose SHA-256 the last entry of `APPROVALS.md` records and `propositions flow renumber <directory> --write` is run
- **THEN** the report is printed, standard error holds `flow renumber: not written: the flow does not stand as approved`, the exit code is 2 and no file has changed

##### Example: the approval line of the report

The flow is at version 3 and the last entry is headed `## approval 2026-12-02 15:40 +08:00`.

| State | Line of the report |
| ----- | ------------------ |
| the entry is of version 3 and both values are those of the files | `approval: version 3 as approved on 2026-12-02 15:40 +08:00` |
| there is no `APPROVALS.md` | `approval: none (no APPROVALS.md)` |
| `APPROVALS.md` holds no line that begins `## approval ` | `approval: none (APPROVALS.md has no entry)` |
| the entry is of version 2 | `approval: none (the last approval, 2026-12-02 15:40 +08:00, is of version 2)` |
| the value for `FLOW.md` is another | `approval: none (FLOW.md is not as approved on 2026-12-02 15:40 +08:00)` |
| both values are others | `approval: none (FLOW.md and SOURCES.md are not as approved on 2026-12-02 15:40 +08:00)` |
| the entry has no line `- SOURCES.md: ` | `approval: none (the last entry of APPROVALS.md cannot be read)` |

##### Example: a last entry that cannot be read

The flow is at version 3. `APPROVALS.md` holds an entry of version 3 that records the two files as they are, and after it a last entry that would record them too but for what its row says. In every row the line of the report is `approval: none (the last entry of APPROVALS.md cannot be read)`, and `--write` is refused with `flow renumber: not written: the flow does not stand as approved`.

| The last entry |
| -------------- |
| holds the line `- version: 3` twice |
| holds a second line `- FLOW.md: ` with another value |
| has a byte that is not UTF-8 in the line that begins `## approval ` |
| writes its version as `03` |
| gives 63 hexadecimal digits for `SOURCES.md` |

##### Example: the time of an entry is printed as it is written

- **GIVEN** a flow at version 3 in which ids would change, and an `APPROVALS.md` whose one entry records the two files and is headed `## approval 2026-12-02 15:40 +08:00` followed by one tab character
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** the report holds the line `approval: version 3 as approved on 2026-12-02 15:40 +08:00\u{9}`: the tab is kept and printed escaped

##### Example: an approval record whose lines end with a carriage return

- **GIVEN** a flow at version 3 in which ids would change, and an `APPROVALS.md` in which every line ends with a carriage return and a line feed, whose one entry is headed `## approval 2026-12-02 15:40 +08:00` and records the two files, the value for `FLOW.md` written with capital letters
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** the report holds the line `approval: version 3 as approved on 2026-12-02 15:40 +08:00`, with no carriage return in it

---
### Requirement: Writing changes the id fields and the version line and nothing else

`propositions flow renumber <directory> --write`, for a flow at version N that stands as approved and in which at least one id would change, SHALL replace, in `FLOW.md`, the id of every position line and, in `SOURCES.md`, the id of every source line by the new id, SHALL replace the digits of the version line of `SOURCES.md` by N+1, and SHALL leave every other byte of the two files as it was, the line endings and the presence or absence of a final line ending included. It SHALL write `RENUMBER_v<N+1>.tsv` in the directory: one line for each position of `FLOW.md`, in the order of the file, holding the id as it was written, one tab character, the new id and a line feed, the positions whose id did not change included, and no other line; the file has the permission bits of `SOURCES.md`. When it ends as written the directory holds no other new file, and it SHALL NOT read or change `DECISIONS.md`, `REMOVED.md` or `readers/`. Before it writes, it SHALL put the ids and the version back in the new contents by the mapping and SHALL refuse to write unless the result is, byte for byte, the two files it read (`flow renumber: not written: the new files do not go back to the files that were read`, with the report and the exit code of the refusals below). It SHALL print the report with, in place of the last line, `written: FLOW.md, SOURCES.md (version <N+1>), RENUMBER_v<N+1>.tsv`, and exit with 0. It SHALL refuse to write, with the report printed without its last line, one line on standard error, the exit code 2 and no file changed, in each of these cases, the first that holds: the flow does not stand as approved (`flow renumber: not written: the flow does not stand as approved`); N+1 is not a version, which is so for the version written with eighteen nines and for no other (`flow renumber: not written: the version <N> has no next version`); the directory holds a mapping file `RENUMBER_v<M>.tsv` with M greater than N, whatever kind of file is under that name (`flow renumber: not written: RENUMBER_v<M>.tsv is already there`, with the smallest such M); the permission bits of `FLOW.md`, or else of `SOURCES.md`, as they were when the command read the file, give the owner of the file no permission to write (`flow renumber: not written: <file> is read-only`). How the files are then put in place, and what the command does when a step of that cannot be done, is the requirement on a write that is prepared in full.

#### Scenario: Only id fields and the version line differ after writing

- **WHEN** an approved flow at version 3 is renumbered with `--write`
- **THEN** `SOURCES.md` begins `> version: 4`, every position line and source line carries its new id, every other byte of `FLOW.md` and `SOURCES.md` is as before, and `RENUMBER_v4.tsv` holds one line for each position

##### Example: the three files after writing

- **GIVEN** an approved flow at version 3 whose `FLOW.md` holds, under `## K3 Why the timetable changed`, the lines `- K3.1 | question | Why did it change?`, `- K3.9 | claim | The ferry was withdrawn,` followed by the continuation line `  as K3.6 says.`, and `- K3.6 | support | The harbour record gives the date.`, with a final line that has no line ending, and whose `SOURCES.md` ends each line with a carriage return and a line feed
- **WHEN** `propositions flow renumber <directory> --write` is run
- **THEN** the three position lines begin `- K3.1 |`, `- K3.2 |` and `- K3.3 |`, the continuation line still reads `  as K3.6 says.`, `FLOW.md` still has no final line ending, every line of `SOURCES.md` still ends with a carriage return and a line feed and its first line is `> version: 4`, `RENUMBER_v4.tsv` is the three lines `K3.1<TAB>K3.1`, `K3.9<TAB>K3.2` and `K3.6<TAB>K3.3`, each ended by a line feed, and standard output ends with `written: FLOW.md, SOURCES.md (version 4), RENUMBER_v4.tsv`

##### Example: when --write writes nothing

The flow is at version 3 but in the row that names another version.

| State of the directory | Standard error | Exit code | Files changed |
| ---------------------- | -------------- | --------- | ------------- |
| approved, ids out of order, no `RENUMBER_v4.tsv` | none | 0 | `FLOW.md`, `SOURCES.md`, new `RENUMBER_v4.tsv` |
| approved, every id in order | none | 0 | none |
| not approved, ids out of order | `flow renumber: not written: the flow does not stand as approved` | 2 | none |
| approved, ids out of order, `RENUMBER_v4.tsv` is there | `flow renumber: not written: RENUMBER_v4.tsv is already there` | 2 | none |
| approved, ids out of order, `RENUMBER_v9.tsv` is there and no `RENUMBER_v4.tsv` | `flow renumber: not written: RENUMBER_v9.tsv is already there` | 2 | none |
| approved at version 999999999999999999, ids out of order | `flow renumber: not written: the version 999999999999999999 has no next version` | 2 | none |
| approved, ids out of order, `FLOW.md` has the permission bits `r--r--r--` | `flow renumber: not written: FLOW.md is read-only` | 2 | none |
| approved, ids out of order, `SOURCES.md` has the permission bits `r--r--r--` | `flow renumber: not written: SOURCES.md is read-only` | 2 | none |

---
### Requirement: The check puts the ids back and compares with the approval record

`propositions flow renumber-check <directory>` SHALL take the mapping file `RENUMBER_v<M>.tsv` of the directory with the largest M; a file under another name is not a mapping file. A line of a mapping file SHALL be two position ids with one tab character between them and nothing else, and ends with the line feed: a carriage return in a line of a mapping file makes it a line that is not of that form. The command SHALL report, each on a line of standard output and with the exit code 1: a line of the mapping file that is not of that form, a last line that no line feed ends (`RENUMBER_v<M>.tsv:<line>: the line does not end with a line feed`), and an old id or a new id the file holds twice; and, when the mapping file has no such line, a version of `SOURCES.md` that is not M; a position of `FLOW.md` whose id is not a new id of the mapping, and a new id of the mapping that `FLOW.md` lacks; and ids of `FLOW.md` that the numbering of this capability would change. When none of these holds it SHALL replace, in the bytes of `FLOW.md` and `SOURCES.md`, each id field by the old id of the mapping and the digits of the version line by M-1, and compute the SHA-256 of both. It SHALL then take one entry of `APPROVALS.md` and no other: the last entry that is of version M-1 or of no version. An entry is of a version when it holds exactly one line that begins `- version: ` and a version follows on that line, whatever its other lines hold; an entry of another version is passed over also when it cannot be read. When there is no such entry it SHALL print `APPROVALS.md has no approval of version <M-1>` and exit with 1. When that entry cannot be read it SHALL print `APPROVALS.md: the last entry that could be the approval of version <M-1> cannot be read` and exit with 1. When that entry records both values it SHALL print `ok renumber-check: FLOW.md and SOURCES.md are version <M-1> as approved on <time>, with <C> position ids renamed by RENUMBER_v<M>.tsv`, C being the number of lines of the mapping whose two ids differ, and exit with 0. Otherwise it SHALL print, for each of the two files whose value that entry does not record, `<file>, with its ids put back, is not the <file> of the last approval of version <M-1>`, and exit with 1. It SHALL exit with 2, with a line on standard error, when the directory holds no mapping file, when `APPROVALS.md` cannot be read, and when the mapping file it takes cannot be read. It looks for these three in that order, before it looks at a line of the mapping file, so that a directory with one of them gives 2 whatever the lines of the mapping file hold. It SHALL write no file.

#### Scenario: A renumbered flow is shown to be the approved flow

- **WHEN** `propositions flow renumber <directory> --write` has just renumbered a flow that was approved at version 3 and `propositions flow renumber-check <directory>` is run
- **THEN** the output is the one line that begins `ok renumber-check: FLOW.md and SOURCES.md are version 3 as approved on ` and names `RENUMBER_v4.tsv`, and the exit code is 0

##### Example: what the check reports

The directory was renumbered from version 3, approved on 2026-12-02 15:40 +08:00, to version 4; two ids changed.

| Change made after the renumbering | Standard output | Exit code |
| --------------------------------- | --------------- | --------- |
| none | `ok renumber-check: FLOW.md and SOURCES.md are version 3 as approved on 2026-12-02 15:40 +08:00, with 2 position ids renamed by RENUMBER_v4.tsv` | 0 |
| a new approval of version 4 appended to `APPROVALS.md` | the same line | 0 |
| one word of a position's content changed | `FLOW.md, with its ids put back, is not the FLOW.md of the last approval of version 3` | 1 |
| one source line's text changed | `SOURCES.md, with its ids put back, is not the SOURCES.md of the last approval of version 3` | 1 |
| the version line set to 5 | `SOURCES.md is at version 5; RENUMBER_v4.tsv made version 4` | 1 |
| a line `K3.9<TAB>K3.2` of the mapping written twice | `RENUMBER_v4.tsv:3: the old id K3.9 is already on line 2` and `RENUMBER_v4.tsv:3: the new id K3.2 is already on line 2` | 1 |
| a line of the mapping with a space in place of the tab | `RENUMBER_v4.tsv:2: not two position ids with a tab between them` | 1 |
| a carriage return put before the line feed of line 2 of the mapping | `RENUMBER_v4.tsv:2: not two position ids with a tab between them` | 1 |
| the line feed that ends the last line of the mapping removed | `RENUMBER_v4.tsv:3: the line does not end with a line feed` | 1 |
| two position lines of `FLOW.md` exchanged, with their source lines | `FLOW.md: the ids are not in order` | 1 |
| `RENUMBER_v4.tsv` removed | none; standard error holds `flow renumber-check: no RENUMBER_v<integer>.tsv in the directory` | 2 |

##### Example: which entry of the approval record the check takes

The flow was approved at version 3 twice: on 2026-12-01 10:00 +08:00 with the position `K3.9` reading `The ferry was NOT withdrawn.`, and on 2026-12-02 15:40 +08:00 with it reading `The ferry was withdrawn.` It was then renumbered to version 4.

| Change made after the renumbering | Standard output | Exit code |
| --------------------------------- | --------------- | --------- |
| none | `ok renumber-check: FLOW.md and SOURCES.md are version 3 as approved on 2026-12-02 15:40 +08:00, with 2 position ids renamed by RENUMBER_v4.tsv` | 0 |
| the content of that position set back to `The ferry was NOT withdrawn.` | `FLOW.md, with its ids put back, is not the FLOW.md of the last approval of version 3` | 1 |
| an entry appended whose line `- version: ` is written twice | `APPROVALS.md: the last entry that could be the approval of version 3 cannot be read` | 1 |
| an entry of version 4 appended whose value for `FLOW.md` has 63 digits | the line of the first row | 0 |
| both entries of version 3 rewritten as entries of version 2 | `APPROVALS.md has no approval of version 3` | 1 |

---
### Requirement: An id of an earlier version is found through the mapping files

`propositions flow id <directory> <position id> --from-version <v>` SHALL exit with 2, with a line on standard error, when the id given is not a position id, which it looks at before it reads the directory, and when v is not an integer from 1 to the version N of `SOURCES.md`. It SHALL then refuse, with the line `flow id: RENUMBER_v<M>.tsv is of version <M>; the flow is at version <N>` on standard error and the exit code 2, a directory that holds a mapping file with M greater than N, the smallest such M being named, and SHALL read no mapping file before it does so. It SHALL take the mapping files `RENUMBER_v<M>.tsv` of the directory with M greater than v, in the order of M, and SHALL replace the id by the new id of the line whose old id it is, one file after another, reading each file only when it comes to it. When a file it comes to cannot be read, or has a line that `propositions flow renumber-check` reports for a mapping file, it SHALL print that on standard error under its own name and exit with 2. When a file has no line with that old id it SHALL print `<id> of version <v> left the flow before version <M>` and exit with 1 without reading the later files. After the last file it SHALL print `<id> of version <v> is <id now>` and exit with 0 when `FLOW.md` holds that position, and `<id> of version <v> is <id now>, which FLOW.md does not hold` with the exit code 1 when it does not. It SHALL write no file.

#### Scenario: A record of an earlier version names a position that was renumbered twice

- **WHEN** the directory holds `RENUMBER_v4.tsv` and `RENUMBER_v7.tsv` and a record of version 2 names `K3.6`
- **THEN** `propositions flow id <directory> K3.6 --from-version 2` applies the mapping of version 4 and then that of version 7, and prints the id the position has now

##### Example: ids through two renumberings

`RENUMBER_v4.tsv` holds `K3.9<TAB>K3.2` and `K3.6<TAB>K3.3`; `RENUMBER_v7.tsv` holds `K3.2<TAB>K3.1` and `K3.3<TAB>K4.1`; `FLOW.md`, at version 7, holds `K3.1` and `K4.1`.

| Arguments after the directory | Standard output | Exit code |
| ----------------------------- | --------------- | --------- |
| `K3.6 --from-version 2` | `K3.6 of version 2 is K4.1` | 0 |
| `K3.6 --from-version 3` | `K3.6 of version 3 is K4.1` | 0 |
| `K3.3 --from-version 4` | `K3.3 of version 4 is K4.1` | 0 |
| `K3.2 --from-version 6` | `K3.2 of version 6 is K3.1` | 0 |
| `K4.1 --from-version 7` | `K4.1 of version 7 is K4.1` | 0 |
| `K3.5 --from-version 2` | `K3.5 of version 2 left the flow before version 4` | 1 |
| `K3.9 --from-version 5` | `K3.9 of version 5 left the flow before version 7` | 1 |
| `K9.9 --from-version 7` | `K9.9 of version 7 is K9.9, which FLOW.md does not hold` | 1 |
| `K3.6 --from-version 8` | none; standard error holds `flow id: the flow is at version 7` | 2 |

##### Example: a mapping file the lookup does not come to

`RENUMBER_v4.tsv` holds `K3.9<TAB>K3.2` and `K3.6<TAB>K3.3`; `RENUMBER_v7.tsv` holds the one line `K3.2 K3.1`, with a space where the tab belongs; `FLOW.md`, at version 8, holds `K3.1` and `K4.1`. The last row adds a file `RENUMBER_v9.tsv` to the directory.

| Arguments after the directory | Result | Exit code |
| ----------------------------- | ------ | --------- |
| `K4.1 --from-version 7` | standard output `K4.1 of version 7 is K4.1`: no mapping file is of a version after 7 | 0 |
| `K3.5 --from-version 2` | standard output `K3.5 of version 2 left the flow before version 4`: the file of version 7 is not read | 1 |
| `K3.6 --from-version 2` | standard error `flow id: RENUMBER_v7.tsv:1: not two position ids with a tab between them` | 2 |
| `K4.1 --from-version 8`, with `RENUMBER_v9.tsv` in the directory | standard error `flow id: RENUMBER_v9.tsv is of version 9; the flow is at version 8` | 2 |

---
### Requirement: The earlier ids of a position are listed

`propositions flow id <directory> <position id>`, without `--from-version`, SHALL treat the id as that of a position of `FLOW.md`. It SHALL exit with 2, with the line `<id> is not a position id` on standard error, when the id given is not a position id, which it looks at before it reads the directory, as with `--from-version`. For a position id it SHALL print `<id> is not a position of FLOW.md` and exit with 1 when `FLOW.md` lacks the id, and SHALL read no mapping file then; it does so also when the directory holds a mapping file of a later version, which is looked for after the id. It SHALL refuse a directory that holds a mapping file of a version after that of `SOURCES.md` as the previous requirement does. Otherwise it SHALL print the id the position had in each run of versions, newest first. It SHALL read the mapping files from the largest M down, each only when it comes to it, starting with the id given and no upper version; a file it comes to that cannot be read, or has a line that `propositions flow renumber-check` reports for a mapping file, SHALL stop the command as the previous requirement says, and nothing is then printed on standard output: the ids found in the files read before it are not printed. For each file: when the id is a new id of the file, it SHALL print `<id> from version <M>` when there is no upper version and `<id> from version <M> to version <U - 1>` when the upper version is U, and SHALL go on with the old id of that line and M as the upper version; when the id is not a new id of the file, the position was not in the flow when version M was made, and it SHALL print `<id>, not in the flow when version <M> was made` when there is no upper version and `<id> to version <U - 1>, not in the flow when version <M> was made` when the upper version is U, and stop without reading the files of a smaller M. After the file with the smallest M it SHALL print `<id> to version <U - 1>`. When the directory holds no mapping file it SHALL print `<id> in every version`. It SHALL exit with 0 when it has printed the ids. It SHALL write no file.

#### Scenario: The ids a position had before two renumberings

- **WHEN** a position is `K4.1` now, was `K3.3` from version 4 to version 6 and `K3.6` before that
- **THEN** `propositions flow id <directory> K4.1` prints those three ids with the versions each held for

##### Example: the history of three positions

The mapping files are those of the example "ids through two renumberings"; `FLOW.md`, now at version 8, holds `K3.1`, `K4.1` and a position `K4.2` that was added in version 8.

| Arguments after the directory | Standard output | Exit code |
| ----------------------------- | --------------- | --------- |
| `K4.1` | `K4.1 from version 7`, `K3.3 from version 4 to version 6`, `K3.6 to version 3` | 0 |
| `K3.1` | `K3.1 from version 7`, `K3.2 from version 4 to version 6`, `K3.9 to version 3` | 0 |
| `K4.2` | `K4.2, not in the flow when version 7 was made` | 0 |
| `K7.7` | `K7.7 is not a position of FLOW.md` | 1 |

##### Example: a position added between two renumberings

- **GIVEN** `RENUMBER_v4.tsv` holds `K3.9<TAB>K3.1`, `RENUMBER_v7.tsv` holds `K3.1<TAB>K3.1` and `K3.5<TAB>K3.2`, and `FLOW.md` holds `K3.1` and `K3.2`
- **WHEN** `propositions flow id <directory> K3.2` is run
- **THEN** standard output is the two lines `K3.2 from version 7` and `K3.5 to version 6, not in the flow when version 4 was made`, and the exit code is 0

##### Example: a mapping file the history does not come to

`RENUMBER_v4.tsv` holds the one line `K3.9 K3.1`, with a space where the tab belongs; `RENUMBER_v7.tsv` holds `K3.1<TAB>K3.1` and `K3.5<TAB>K3.2`; `FLOW.md`, at version 8, holds `K3.1`, `K3.2` and a position `K3.3` that was added in version 8.

| Arguments after the directory | Result | Exit code |
| ----------------------------- | ------ | --------- |
| `K3.3` | standard output `K3.3, not in the flow when version 7 was made`: the file of version 4 is not read | 0 |
| `K7.7` | standard output `K7.7 is not a position of FLOW.md`: no mapping file is read | 1 |
| `K7.7`, with a file `RENUMBER_v9.tsv` in the directory | the same line: the id is looked at first | 1 |
| `K3.2` | standard error `flow id: RENUMBER_v4.tsv:1: not two position ids with a tab between them`, and nothing on standard output although the file of version 7 was read | 2 |

---
### Requirement: The flow commands use the exit codes and the argument handling of the other commands

Each command of this capability SHALL exit with 0 when it has nothing to report or has written, with 1 when it reports something (ids that would change in a dry run, a failed check, an id that is not found), and with 2 when a file or the directory cannot be read, `FLOW.md` or `SOURCES.md` has a format problem, an argument is wrong, or a write is refused or left unfinished. A directory argument that is empty is a wrong argument: the command SHALL print `the directory argument is empty` on standard error under its own name and SHALL NOT read the working directory in its place. It SHALL also exit with 2 when the directory holds a name that begins with a period and holds `.renumber-`, `propositions flow renumber-check` when the directory holds no mapping file, and `propositions flow id` when a mapping file is of a later version than the flow, as their requirements say. A problem of a line of a mapping file is reported by `propositions flow renumber-check` with 1 and stops `propositions flow id` with 2, as their requirements say. It SHALL read `FLOW.md`, `SOURCES.md`, `APPROVALS.md` and the mapping files as regular files only, by opening the name without following a symbolic link and without waiting for another program, and then asking what it has opened: a symbolic link, a directory, a named pipe or another kind of file under one of those names is a file that cannot be read. A symbolic link that is the directory it is given, or a part of the path that leads to it, is followed; only the names inside the directory are read in this way. It SHALL list the names of the directory once; when they cannot be listed it SHALL print `cannot list the directory` on standard error under its own name and exit with 2, and SHALL NOT take the directory for one that holds no mapping file. Text taken from a file or from the name of a file SHALL be printed with each control character, format character, line separator and paragraph separator of it written as `\u{`, its number in hexadecimal, and `}`; where this capability says that control characters are escaped, it means these. Where a requirement or an Example of this capability gives the words of a message, the message has those words; of a message whose words none gives, the capability fixes the file, the line number and the exit code, and not the words. `propositions flow --help`, `propositions flow renumber --help`, `propositions flow renumber-check --help` and `propositions flow id --help` SHALL print the help of the command named and exit with 0, and the help of each of the three SHALL state its exit codes, and among the cases of 2 a directory that holds a file under a name that begins with a period and has `.renumber-` in it.

#### Scenario: A directory without the flow files

- **WHEN** `propositions flow renumber <directory>` is run and the directory holds no `FLOW.md`
- **THEN** standard error holds `flow renumber: cannot read FLOW.md` and the exit code is 2

##### Example: exit codes of the three commands

| Command | State | Exit code |
| ------- | ----- | --------- |
| `flow renumber <directory>` | no `SOURCES.md` | 2 |
| `flow renumber <directory>` | `FLOW.md` is a symbolic link to a regular file | 2 |
| `flow renumber` | no directory given | 2 |
| `flow renumber ""` | the directory argument is empty, and the working directory holds a flow: standard error is the one line `flow renumber: the directory argument is empty` | 2 |
| `flow id "" K3.1` | the directory argument is empty | 2 |
| `flow renumber <directory> --bogus` | an option the command does not have | 2 |
| `flow renumber <directory>` | an id would change and `APPROVALS.md` is a symbolic link | 2 |
| `flow renumber-check <directory>` | no `APPROVALS.md` | 2 |
| `flow id <directory>` | no position id given | 2 |
| `flow id <directory> k3.1` | not a position id | 2 |
| `flow id <directory> k3.1` | not a position id, and the directory holds `.FLOW.md.renumber-1A2B`: standard error is the one line `flow id: k3.1 is not a position id` | 2 |
| `flow renumber --help` | | 0 |
| `flow id --help` | | 0 |

##### Example: names that are not regular files, and a directory that cannot be listed

The first, second and fourth rows are run for `flow renumber <directory>`, `flow renumber-check <directory>` and `flow id <directory> K3.1`, and `<command>` stands for `renumber`, `renumber-check` and `id`; the third row is run for `flow renumber <directory>` and `flow id <directory> K3.1`. The command returns in every row; it does not wait for a program to write to the pipe.

| State of the directory | Standard error | Exit code |
| ---------------------- | -------------- | --------- |
| `FLOW.md` is a named pipe that no program has opened | `flow <command>: cannot read FLOW.md` | 2 |
| `SOURCES.md` is a directory | `flow <command>: cannot read SOURCES.md` | 2 |
| the directory is reached through a symbolic link to it and holds a flow whose ids are in order | none: `flow renumber` prints its one line and `flow id` prints `K3.1 in every version` | 0 |
| the permission bits of the directory let its files be opened and its names not be listed | `flow <command>: cannot list the directory` | 2 |

---
### Requirement: The id rules of the flow format are not changed by these commands

The requirements of the capability `flow-file` on identifiers (an id is not given to another position; the prefix of a position id does not change) SHALL stand as they are while no skill calls these commands, the list of skills of the capability `flow-skills` SHALL hold no skill that calls them, and no file under `plugins/` SHALL name one of the three commands or a mapping file until the change that adds the skill that calls them. The change of those requirements, the meaning of a mapping file for the records of a flow, and the skill that calls `propositions flow renumber` belong to that change.

#### Scenario: The plugin directories are untouched

- **WHEN** this capability is added
- **THEN** no file under `plugins/` names one of the three commands or a mapping file, and the requirements of `openspec/specs/flow-file/spec.md` on identifiers are unchanged

##### Example: what stands while no skill calls the commands

| Where | What a test of this repository finds there |
| ----- | ------------------------------------------ |
| `openspec/specs/flow-file/spec.md` | the sentence `The prefix of a position id SHALL NOT change afterwards` and the sentence `An id that has left the flow SHALL NOT be given to another position.` |
| `openspec/specs/flow-skills/spec.md` | the words `SHALL ship exactly these six skills, each in` |
| `plugins/flow/skills/` | the six directories `flow-approve`, `flow-draft`, `flow-revise`, `flow-status`, `flow-sync` and `flow-write`, none of which calls the commands, and no other |
| every file under `plugins/` | none of `flow renumber`, `renumber-check`, `propositions flow id` and `RENUMBER_v` |

---
### Requirement: A version is written in one way

A version SHALL be written as one to eighteen digits 0 to 9 of which the first is not 0, so that the smallest version is 1 and the largest is the number written with eighteen nines. This form SHALL hold wherever a command of this capability reads a version: the version line of `SOURCES.md`, the line `- version: ` of an entry of `APPROVALS.md`, and the M of a mapping file `RENUMBER_v<M>.tsv`, where M SHALL also be 2 or more. A first line of `SOURCES.md` that holds anything else after `> version: ` SHALL be reported as a first line that is not the version line. A file whose name holds another M is not a mapping file: no command reads it, and no command takes it for the mapping of a version. The value of `--from-version` is an argument and not a version written in a file: it is read as an integer, so that `03` there is 3.

#### Scenario: A version written with a leading zero is not read

- **WHEN** the first line of `SOURCES.md` is `> version: 03`
- **THEN** each of the three commands prints, under its own name, `SOURCES.md:1: the first line is not the version line` on standard error and exits with 2

##### Example: versions as they are and are not written

The first five rows are the first line of the `SOURCES.md` of a flow whose ids are in order, read by `propositions flow renumber <directory>`. The last three are the one file a renumbered directory holds under a name of that kind, read by `propositions flow renumber-check <directory>`.

| Text | Result |
| ---- | ------ |
| `> version: 3` | standard output `flow renumber: version 3, 1 positions, every id is in order`, exit code 0 |
| `> version: 999999999999999999` | standard output `flow renumber: version 999999999999999999, 1 positions, every id is in order`, exit code 0 |
| `> version: 03` | standard error `flow renumber: SOURCES.md:1: the first line is not the version line`, exit code 2 |
| `> version: 0` | the same line, exit code 2 |
| `> version: 1000000000000000000` | the same line, exit code 2 |
| a file named `RENUMBER_v04.tsv` | standard error `flow renumber-check: no RENUMBER_v<integer>.tsv in the directory`, exit code 2 |
| a file named `RENUMBER_v1.tsv` | the same line, exit code 2 |
| a file named `RENUMBER_v0.tsv` | the same line, exit code 2 |

---
### Requirement: A write is prepared in full, checked again, and undone when a step fails

`propositions flow renumber <directory> --write` SHALL change the directory in these steps and in this order. First it SHALL create the three new files in the directory under the names `.FLOW.md.renumber-<tag>`, `.SOURCES.md.renumber-<tag>` and `.RENUMBER_v<N+1>.tsv.renumber-<tag>`, `<tag>` being the same for one run; a name that is taken is not written over, and the step has then failed. Each SHALL be created with no permission bit that the file it takes its bits from lacks and SHALL be given exactly those bits once its bytes are written, the two files taking them from the file they replace and the mapping file from `SOURCES.md`; the step has failed when a file is created and is not whole (the system can take the bytes in parts, and a call that was interrupted is made again; a call that takes no byte ends the writing), does not end with those bits, or cannot be handed to the system to be written and closed. Second it SHALL give the `SOURCES.md` that is there a second name, `.SOURCES.md.renumber-<tag>.kept`, without copying it. Third it SHALL look at `FLOW.md` and then at `SOURCES.md`, once each, and SHALL go on only when each has the device and the file number of the file the command opened at the start, and the bytes and the permission bits it had then, and `SOURCES.md` has the device and the file number of the second name. That is how the command tells that a file is still the same file; a file system that gives a new file the number of a removed one makes the two look like one. A change made to one of the two after the command has looked at it in this step is treated as one made after the step. Fourth it SHALL put the mapping file in place under its name `RENUMBER_v<N+1>.tsv`, never over a file that is there, and remove the name it created that file under; the step has failed when that name cannot be removed. Fifth it SHALL put `SOURCES.md` in place, and sixth `FLOW.md`, each by one rename, so that another program finds under each name the old file or the new one and never a part of one. Last it SHALL remove the second name; when it cannot, all three files are in place, and it SHALL print the report without its last line and the line `flow renumber: left unfinished: the three files are written; left in the directory: ` followed by that name on standard error, and exit with 2. When the first, second, third or fourth step fails it SHALL remove the names it created, the mapping file under its name included; a name that is no longer there counts as removed, and a name it could not create because another program had taken it is left. The command has then changed neither `FLOW.md` nor `SOURCES.md`. When the fifth fails it SHALL also remove the mapping file. When the sixth fails it SHALL give `SOURCES.md` its name back by one rename of the second name, so that `SOURCES.md` is again the file that was there and not a copy of it, and SHALL remove the mapping file. In each of these cases it SHALL print the report without its last line, print one line on standard error that begins `flow renumber: not written: `, and exit with 2; what follows on that line names the step: `the directory cannot be written to` (first), `SOURCES.md cannot be kept under a second name in the directory` (second), `<file> changed while the command ran` (third), `RENUMBER_v<N+1>.tsv is already there` when a file has that name and `RENUMBER_v<N+1>.tsv cannot be written` otherwise (fourth), `SOURCES.md cannot be written` (fifth), and `FLOW.md cannot be written; SOURCES.md was put back` (sixth). When the command ends and a file it created under a name that holds `.renumber-` is still in the directory, or the mapping file of a write that did not put all three files in place, that line SHALL begin `flow renumber: left unfinished: ` instead and SHALL end with `; left in the directory: ` and the names of those files, the mapping file first and the others in the order of their names, with a comma and a space between them; the exit code is 2. When `SOURCES.md` cannot be given its name back, the line SHALL begin `flow renumber: left unfinished: ` whatever is left, since `SOURCES.md` is then the new file beside the old `FLOW.md`, and SHALL read `FLOW.md cannot be written and SOURCES.md could not be put back` before the names; it ends there, without `; left in the directory: `, when none of those names is in the directory any more, and a name it cannot look at is named as left; and the command SHALL leave the second name, the new `FLOW.md` under its `.renumber-` name and the mapping file where they are, so that the write can be finished or undone by hand. The command takes it that no other program changes the directory while it runs, and SHALL NOT lock the directory or its files against one that does. What it finds out about another program is that a name it is about to create is taken, in the first, the second and the fourth step, and what the third step says. Beyond that it acts on the names of the directory as it finds them at each step: a change another program makes to `FLOW.md` or `SOURCES.md` after the third step is replaced by the new file, a file another program puts under a name the write created is removed with that name, and the path of the directory is followed anew at each step. After a write `FLOW.md` and `SOURCES.md` are new files with the permission bits of the old ones: another name the old file had keeps the old bytes, and the owner, the group, the extended attributes and the access control list of the old file are not carried over; each file the write creates, the mapping file included, has the owner and the group that a file created in the directory gets. The command hands the new files to the system to be written before it renames them, and promises nothing about a loss of power: after one, the directory can be in any of the states this requirement names.

#### Scenario: A change made while the command runs is not overwritten

- **WHEN** another program saves `FLOW.md` after the command has read it and before the command reads it the second time
- **THEN** standard error holds `flow renumber: not written: FLOW.md changed while the command ran`, the exit code is 2, `FLOW.md` is the file the other program saved, and no other file of the directory has changed

##### Example: the step of a write that cannot be done

The directory holds an approved flow at version 3 in which two ids would change. Each row makes one step fail; the names in the last column are the names of the directory afterwards, beside `APPROVALS.md`, `FLOW.md` and `SOURCES.md`.

| Step that cannot be done | Line on standard error after `flow renumber: ` | Bytes of `FLOW.md` and `SOURCES.md` | Other names |
| ------------------------ | ---------------------------------------------- | ----------------------------------- | ----------- |
| none | none; exit code 0 | the new ones | `RENUMBER_v4.tsv` |
| one of the three new files, which cannot be created | `not written: the directory cannot be written to` | as read | none |
| one of the three new files, whose name another program has taken | `not written: the directory cannot be written to` | as read | the file of the other program, under the `.renumber-` name it took |
| the second name for `SOURCES.md` | `not written: SOURCES.md cannot be kept under a second name in the directory` | as read | none |
| `FLOW.md` is changed before the third step | `not written: FLOW.md changed while the command ran` | as the other program left them | none |
| one of the three new files, which is created and cannot be written whole | `not written: the directory cannot be written to` | as read | none |
| one of the three new files, which is written whole and cannot be handed to the system to be written | `not written: the directory cannot be written to` | as read | none |
| one of the three new files, which is written whole and cannot be closed | `not written: the directory cannot be written to` | as read | none |
| `SOURCES.md` is replaced, while the new files are created, by another file that holds the same bytes | `not written: SOURCES.md changed while the command ran` | as the other program left them | none |
| the second name is removed by another program before the third step | `not written: SOURCES.md changed while the command ran` | as read | none |
| `SOURCES.md` is replaced before the third step by another file that holds the same bytes | `not written: SOURCES.md changed while the command ran` | as the other program left them | none |
| the permission bits of `FLOW.md` are set to `r--r--r--` before the third step | `not written: FLOW.md changed while the command ran` | as read | none |
| the mapping file, because a file of that name has appeared | `not written: RENUMBER_v4.tsv is already there` | as read | `RENUMBER_v4.tsv`, the file that appeared |
| the mapping file, for another reason than a file of that name | `not written: RENUMBER_v4.tsv cannot be written` | as read | none |
| the removal of the name the mapping file was created under, at the fourth step and again when the write ends | `left unfinished: RENUMBER_v4.tsv cannot be written; left in the directory: .RENUMBER_v4.tsv.renumber-<tag>` | as read | `.RENUMBER_v4.tsv.renumber-<tag>`, and no `RENUMBER_v4.tsv` |
| the removal of the name the mapping file was created under, at the fourth step, the name being removed when the write ends | `not written: RENUMBER_v4.tsv cannot be written` | as read | none |
| `SOURCES.md` | `not written: SOURCES.md cannot be written` | as read | none |
| `FLOW.md` | `not written: FLOW.md cannot be written; SOURCES.md was put back` | as read, and `SOURCES.md` is the same file as before, not a copy | none |
| `SOURCES.md`, and then the removal of the mapping file | `left unfinished: SOURCES.md cannot be written; left in the directory: RENUMBER_v4.tsv` | as read | `RENUMBER_v4.tsv` |
| `FLOW.md`, and then the removal of the mapping file | `left unfinished: FLOW.md cannot be written; SOURCES.md was put back; left in the directory: RENUMBER_v4.tsv` | as read, and `SOURCES.md` is the same file as before | `RENUMBER_v4.tsv` |
| `FLOW.md`, and then the rename that gives `SOURCES.md` its name back | `left unfinished: FLOW.md cannot be written and SOURCES.md could not be put back; left in the directory: RENUMBER_v4.tsv, .FLOW.md.renumber-<tag>, .SOURCES.md.renumber-<tag>.kept` | `FLOW.md` as read, `SOURCES.md` the new one | `RENUMBER_v4.tsv`, `.FLOW.md.renumber-<tag>`, `.SOURCES.md.renumber-<tag>.kept` |
| `FLOW.md`, and then the rename that gives `SOURCES.md` its name back, another program having removed the three names by the time the write ends | `left unfinished: FLOW.md cannot be written and SOURCES.md could not be put back` | `FLOW.md` as read, `SOURCES.md` the new one | none |
| the removal of the second name, after all three files are in place | `left unfinished: the three files are written; left in the directory: .SOURCES.md.renumber-<tag>.kept` | the new ones | `RENUMBER_v4.tsv`, `.SOURCES.md.renumber-<tag>.kept` |

Every row but the first has the exit code 2.

##### Example: permissions and names of the files of a write

- **GIVEN** an approved flow at version 3 in which two ids would change, whose `FLOW.md` has the permission bits `rw-------` and whose `SOURCES.md` has `rw-r-----` and a second name `sources-link` in the same directory
- **WHEN** `propositions flow renumber <directory> --write` is run
- **THEN** at the moment before the mapping file is put in place, `.FLOW.md.renumber-<tag>` has the bits `rw-------`, and `.SOURCES.md.renumber-<tag>` and `.RENUMBER_v4.tsv.renumber-<tag>` have `rw-r-----`; after the command, `FLOW.md` has `rw-------`, `SOURCES.md` and `RENUMBER_v4.tsv` have `rw-r-----`, `sources-link` still holds the bytes `SOURCES.md` had before, and the directory holds no name with `.renumber-` in it

##### Example: the bytes of a new file are handed over in parts

| What the system does with the ten bytes of a new file | The file |
| ----------------------------------------------------- | -------- |
| takes three bytes at a time | whole |
| is interrupted once and then takes them | whole |
| takes three bytes and then none | not whole: the step has failed |
| takes three bytes and then fails for another reason | not whole: the step has failed |

---
### Requirement: A name that begins with a period and holds .renumber- stops every command

A name of the directory that begins with a period and holds `.renumber-` is taken for a file that a `--write` created and did not remove, whoever put it there. The period and `.renumber-` are looked for in the bytes of the name: a combining character after either does not hide it. Each command of this capability that comes to read the directory SHALL refuse a directory that holds such a name (`propositions flow id` with an id that is not a position id is refused for the id before it reads the directory), once it has opened `FLOW.md` and `SOURCES.md` and listed the names, so that a directory in which one of the two cannot be read is reported as that: it SHALL print, for each such name in the order of the names, `<name> is left by a flow renumber --write that did not finish` on standard error under its own name, SHALL print no problem of the lines of the two files, and SHALL exit with 2 without writing or removing a file. Of these names, when a write left them, the one that ends `.kept` is another name of the file that was under the name `SOURCES.md` at the second step of that write, and holds what that file holds, and the others hold the new file of the name between the first period and `.renumber-`, whole, or in part when the write was stopped while it wrote that file; a file another program put under such a name holds what that program wrote. A mapping file `RENUMBER_v<N+1>.tsv` that a write could not remove is not such a name and does not stop the commands in this way: with `SOURCES.md` still at version N, `propositions flow renumber --write` refuses because the mapping file is there when an id would change, `propositions flow renumber-check` reports that the version of `SOURCES.md` is not that of the mapping file, and `propositions flow id` refuses the mapping file of a later version, but for an id without `--from-version` that `FLOW.md` does not hold, which it reports before it looks at a mapping file.

#### Scenario: A write that was stopped from outside is named

- **WHEN** a `--write` was stopped after it had put the new `SOURCES.md` in place and before it put `FLOW.md` in place, and `propositions flow renumber-check <directory>` is run
- **THEN** standard error names each name of the directory that begins with a period and holds `.renumber-`, does not name the mapping file, which is already in place under its own name, says nothing about the source lines that no longer match `FLOW.md`, and the exit code is 2

##### Example: a directory with a file left by a write

- **GIVEN** a directory that holds an approved flow at version 3, a file `.SOURCES.md.renumber-1A2B.kept` and a file `.FLOW.md.renumber-1A2B`
- **WHEN** `propositions flow renumber <directory>`, `propositions flow renumber-check <directory>` and `propositions flow id <directory> K3.1` are run
- **THEN** each prints on standard error, under its own name, the two lines `.FLOW.md.renumber-1A2B is left by a flow renumber --write that did not finish` and `.SOURCES.md.renumber-1A2B.kept is left by a flow renumber --write that did not finish`, prints nothing on standard output, exits with 2, and leaves every file of the directory as it was

##### Example: a mapping file left without the other files of its write

- **GIVEN** an approved flow at version 3 in which two ids would change, and a write in which `SOURCES.md` cannot be put in place and the mapping file cannot then be removed, so that the directory holds `RENUMBER_v4.tsv` and no name with `.renumber-` in it
- **WHEN** `propositions flow renumber <directory>`, `propositions flow renumber <directory> --write`, `propositions flow renumber-check <directory>` and `propositions flow id <directory> K3.1` are run
- **THEN** the dry run prints its report and exits with 1; `--write` prints `flow renumber: not written: RENUMBER_v4.tsv is already there` on standard error and exits with 2; `renumber-check` prints `SOURCES.md is at version 3; RENUMBER_v4.tsv made version 4` as its first line, before the other ways in which the files do not fit the mapping, and exits with 1; and `flow id` prints `flow id: RENUMBER_v4.tsv is of version 4; the flow is at version 3` on standard error and exits with 2

##### Example: a name in which a combining character follows the mark

- **GIVEN** a directory that holds an approved flow at version 3 and a file whose name is `.FLOW.md.renumber-`, the combining character U+0301 and `tag`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error is one line that begins `flow renumber: .FLOW.md.renumber-` and ends ` is left by a flow renumber --write that did not finish`, standard output is empty, and the exit code is 2
