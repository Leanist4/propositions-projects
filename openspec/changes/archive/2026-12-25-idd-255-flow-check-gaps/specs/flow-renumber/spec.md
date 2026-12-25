## MODIFIED Requirements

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

The commands SHALL read `SOURCES.md` in the same directory and SHALL classify each line as the version line (`> version: <version>`, line 1 only), a section line, a section note (`> enters with: `, `> hands on: `, `> note: ` or `> displays: ` followed by text), a source line (`- <position id> | <sources>`), or a blank line, reading the bytes of a line as the previous requirement does; the text of a note and the sources of a source line SHALL each hold a character other than a space or a tab. They SHALL report as a format problem, in the way and with the exit code of the previous requirement: a line of none of these kinds; a first line that is not the version line, an empty file being reported on line 1 as one; a source line whose id is not a position id; a section note with a source line between it and the section line before it, or with no section line before it; a section line that is not at its place, or whose bytes, the carriage return at its end aside, are not those of a section line of `FLOW.md`; a position of `FLOW.md` with no source line; a source line whose id `FLOW.md` lacks; a second source line for one id; a source line that is not at the place of its position, in the order of the positions of `FLOW.md` and under the same section line; and a section line of `FLOW.md` that `SOURCES.md` lacks. Every problem of a line of `FLOW.md` and of a line of `SOURCES.md` SHALL be reported, those of `FLOW.md` first. The problems that set `SOURCES.md` against `FLOW.md` SHALL be looked for only when no line of either file has a problem of its own: then every position with no source line, every source line whose id `FLOW.md` lacks and every second source line for one id, an id `FLOW.md` lacks included, SHALL be reported, and only when there is none of these, every source line and section line that is out of place, and every section line that is missing. The lines out of place SHALL be the fewest lines of `SOURCES.md` without which the others, in their order, are lines of `FLOW.md` in its order; when more than one set has that number, it is the set whose first line comes earliest, then whose second line does, and so on, so that of two lines exchanged the first is reported. A section line of `FLOW.md` SHALL be reported as missing when it is not among the lines that keep their place and no section line out of place accounts for it, one for one: a line with its bytes accounts for it as the line moved, and any other section line out of place accounts for one that belongs between the same two lines that keep their place. It is reported without a line number, after the others, in the order of `FLOW.md`.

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
