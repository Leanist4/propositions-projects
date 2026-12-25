## MODIFIED Requirements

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
