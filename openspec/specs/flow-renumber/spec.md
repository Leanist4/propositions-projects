# flow-renumber Specification

## Purpose

The position ids of a flow keep their value when a position is reworded or moved, so after several versions they no longer follow the reading order. This capability states what the three subcommands `propositions flow renumber`, `propositions flow renumber-check` and `propositions flow id` do: put the position ids of an approved flow back in reading order, show that nothing but the ids changed, and find a position under the id an earlier version gave it.

## Requirements

### Requirement: The flow commands read FLOW.md as the format document writes it

The commands of this capability SHALL read `FLOW.md` in the directory they are given, as a regular file, and SHALL classify each line as one of: the title line (`# <label>: the flow`, line 1 only), a section line (`# Section <digits>. <title>` or `# Appendix <capital letter>. <title>`), an idea line (`## <idea id> <name>`), a point line (`> point: <text>`), a position line (`- <position id> | <role> | <content>`), a continuation line (a line that begins with two spaces and holds another character), or a blank line (empty, or spaces and tabs only). A carriage return at the end of a line SHALL NOT count when the line is classified. An idea id SHALL be one capital letter A to Z, one or more digits, and at most one lower-case letter a to z; a position id SHALL be one capital letter, one or more digits, a period and one or more digits. Ids SHALL be compared as written. `propositions flow renumber` SHALL report each of the following as a format problem of `FLOW.md`, with its line number, on standard error, and SHALL then exit with 2 without printing a report and without writing a file: a line of none of these kinds; a first line that is not the title line; a position line that holds ` || `; a position line whose id, or an idea line whose id, is not well formed; an idea id or a position id that an earlier line already carries; a role that is not one of `question`, `context`, `definition`, `claim`, `support`, `example`, `contrast`, `scope`, `transition`; a position line that no idea line precedes; an idea line whose next line is not a point line; a point line whose previous line is not an idea line; and a continuation line with no position line before it since the last idea line. `propositions flow renumber-check` and `propositions flow id` SHALL refuse the same files in the same way under their own names.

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

##### Example: an id carried twice and a position under no idea

- **GIVEN** a `FLOW.md` whose lines are `# A ferry study: the flow`, `# Section 1. Setting`, `- K3.1 | claim | Early.`, `## K3 Why`, `> point: P.`, `- K3.2 | claim | One.`, `- K3.2 | support | Two.`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** standard error holds `flow renumber: FLOW.md:3: the position K3.1 stands under no idea` and `flow renumber: FLOW.md:7: the position id K3.2 is already on line 6`, and the exit code is 2

##### Example: carriage returns and continuation lines are read

- **GIVEN** a `FLOW.md` in which every line ends with a carriage return and a line feed, and whose position `K3.1` is followed by a blank line and then the line `  the early crossing and the evening crossing.`
- **WHEN** `propositions flow renumber <directory>` is run
- **THEN** no format problem is reported: the line after the blank line is read as a continuation line, not as a line outside the format

---
### Requirement: SOURCES.md is read against FLOW.md

The commands SHALL read `SOURCES.md` in the same directory and SHALL classify each line as the version line (`> version: <digits>`, line 1 only), a section line, a section note (`> enters with: `, `> hands on: `, `> note: ` or `> displays: ` followed by text), a source line (`- <position id> | <sources>`), or a blank line. They SHALL report as a format problem, in the way and with the exit code of the previous requirement: a line of none of these kinds; a first line that is not the version line; a section note with a source line between it and the section line before it, or with no section line before it; a section line that is not, as written, the section line `FLOW.md` has at that place in the order of its section lines; a position of `FLOW.md` with no source line; a source line whose id `FLOW.md` lacks; a second source line for one id; a source line that is not at the place of its position, counted in the order of the positions of `FLOW.md` and under the same section line; and a last section line of `FLOW.md` that `SOURCES.md` ends without.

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

Without `--write`, `propositions flow renumber <directory>` SHALL write no file. When no id would change it SHALL print the one line `flow renumber: version <N>, <P> positions, every id is in order` and exit with 0. Otherwise it SHALL print, in this order: the line `flow renumber: version <N>, <P> positions, <C> would change`; for each idea that holds a position out of order, in the order of the file, the idea line without its `## `, followed by one line for each such position, `  <id as written> -> <new id>  <reason>`; the line `renamed, in order already: <R>`, followed with `--all` by one line `  <id as written> -> <new id>` for each of those R positions; the lines the requirement on ids named outside an id field gives; the line the requirement on the approved state gives; and the line `dry run: nothing was written`. It SHALL then exit with 1. A position is out of order for one of two reasons, the first that applies: `created under <prefix>` when the prefix of its id as written is not the prefix of the idea it stands under; `steps back after <id>` when the integer of its id, read as a number, is smaller than that of the nearest earlier position of the file whose id has the same prefix, `<id>` being that position as written. A position whose id changes for neither reason counts under `renamed, in order already`.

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

---
### Requirement: Ids named outside an id field are reported and left as written

`propositions flow renumber` SHALL look, in `FLOW.md` and `SOURCES.md`, at every place outside the id field of a position line or source line for a position id: a capital letter, digits, a period and digits, not preceded by a letter A to Z or a to z, a digit 0 to 9 or a period, and not followed by such a letter, such a digit, or a period and a digit. A character outside those, a Chinese character for one, on either side does not hide the id. For each such id that is the id as written of a position whose id would change, it SHALL print `  <file>:<line> names <id>, which becomes <new id>`; for each that is the id of no position as written and is the new id of one, it SHALL print `  <file>:<line> names <id>, which no position has now and <id as written> would take`. These lines SHALL follow a line `named outside an id field: <M>` and SHALL be left out, with that line, when M is 0. The text of those places SHALL NOT be changed by `--write`.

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

---
### Requirement: The approved state is read from the approval record

A flow stands as approved when `APPROVALS.md` is a regular file of the directory, its last entry (the lines after the last line that begins `## approval `) holds a line `- version: <digits>`, a line `- FLOW.md: <64 hexadecimal digits>` and a line `- SOURCES.md: <64 hexadecimal digits>`, that version is the version of `SOURCES.md`, and the two values are the SHA-256 of the bytes of `FLOW.md` and `SOURCES.md`. A report of `propositions flow renumber` SHALL hold one line that begins `approval: ` and says which of these holds, and `--write` SHALL be refused unless the flow stands as approved.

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

---
### Requirement: Writing changes the id fields and the version line and nothing else

`propositions flow renumber <directory> --write`, for a flow at version N that stands as approved and in which at least one id would change, SHALL replace, in `FLOW.md`, the id of every position line and, in `SOURCES.md`, the id of every source line by the new id, SHALL replace the digits of the version line of `SOURCES.md` by N+1, and SHALL leave every other byte of the two files as it was, the line endings and the presence or absence of a final line ending included. It SHALL write `RENUMBER_v<N+1>.tsv` in the directory: one line for each position of `FLOW.md`, in the order of the file, holding the id as it was written, one tab character, the new id and a line feed, the positions whose id did not change included, and no other line. It SHALL write nothing else and SHALL NOT read or change `DECISIONS.md`, `REMOVED.md` or `readers/`. Before it writes, it SHALL put the ids and the version back in the new contents by the mapping and SHALL refuse to write unless the result is, byte for byte, the two files it read. It SHALL print the report with, in place of the last line, `written: FLOW.md, SOURCES.md (version <N+1>), RENUMBER_v<N+1>.tsv`, and exit with 0. It SHALL refuse, with the exit code 2, a line on standard error and no file changed, when `RENUMBER_v<N+1>.tsv` is already in the directory. A write that is refused, for this reason or because the flow does not stand as approved, SHALL print the report without its last line. When a file cannot be written it SHALL put back the files it had already replaced, remove the mapping file it wrote, say so on standard error and exit with 2.

#### Scenario: Only id fields and the version line differ after writing

- **WHEN** an approved flow at version 3 is renumbered with `--write`
- **THEN** `SOURCES.md` begins `> version: 4`, every position line and source line carries its new id, every other byte of `FLOW.md` and `SOURCES.md` is as before, and `RENUMBER_v4.tsv` holds one line for each position

##### Example: the three files after writing

- **GIVEN** an approved flow at version 3 whose `FLOW.md` holds, under `## K3 Why the timetable changed`, the lines `- K3.1 | question | Why did it change?`, `- K3.9 | claim | The ferry was withdrawn,` followed by the continuation line `  as K3.6 says.`, and `- K3.6 | support | The harbour record gives the date.`, with a final line that has no line ending, and whose `SOURCES.md` ends each line with a carriage return and a line feed
- **WHEN** `propositions flow renumber <directory> --write` is run
- **THEN** the three position lines begin `- K3.1 |`, `- K3.2 |` and `- K3.3 |`, the continuation line still reads `  as K3.6 says.`, `FLOW.md` still has no final line ending, every line of `SOURCES.md` still ends with a carriage return and a line feed and its first line is `> version: 4`, `RENUMBER_v4.tsv` is the three lines `K3.1<TAB>K3.1`, `K3.9<TAB>K3.2` and `K3.6<TAB>K3.3`, each ended by a line feed, and standard output ends with `written: FLOW.md, SOURCES.md (version 4), RENUMBER_v4.tsv`

##### Example: when --write writes nothing

| State of the directory | Standard error | Exit code | Files changed |
| ---------------------- | -------------- | --------- | ------------- |
| approved, ids out of order, no `RENUMBER_v4.tsv` | none | 0 | `FLOW.md`, `SOURCES.md`, new `RENUMBER_v4.tsv` |
| approved, every id in order | none | 0 | none |
| not approved, ids out of order | `flow renumber: not written: the flow does not stand as approved` | 2 | none |
| approved, ids out of order, `RENUMBER_v4.tsv` is there | `flow renumber: not written: RENUMBER_v4.tsv is already there` | 2 | none |
| approved, ids out of order, the directory cannot be written to | a line that begins `flow renumber: not written: ` | 2 | none |

---
### Requirement: The check puts the ids back and compares with the approval record

`propositions flow renumber-check <directory>` SHALL take the mapping file `RENUMBER_v<M>.tsv` of the directory with the largest M, M being an integer written without leading zeros, as `--write` names the file; a file under another name is not a mapping file. It SHALL report, each on a line of standard output and with the exit code 1: a line of the mapping file that is not two position ids with one tab between them, and an old id or a new id the file holds twice; and, when the mapping file has no such line, a version of `SOURCES.md` that is not M; a position of `FLOW.md` whose id is not a new id of the mapping, and a new id of the mapping that `FLOW.md` lacks; and ids of `FLOW.md` that the numbering of this capability would change. When none of these holds it SHALL replace, in the bytes of `FLOW.md` and `SOURCES.md`, each id field by the old id of the mapping and the digits of the version line by M-1, compute the SHA-256 of both, and look in `APPROVALS.md` for an entry of version M-1 that records both values. When it finds one it SHALL print `ok renumber-check: FLOW.md and SOURCES.md are version <M-1> as approved on <time>, with <C> position ids renamed by RENUMBER_v<M>.tsv`, C being the number of lines of the mapping whose two ids differ, and exit with 0. Otherwise it SHALL say which of the two files, with its ids put back, no approval of version M-1 records, and exit with 1. It SHALL exit with 2 when the directory holds no mapping file. It SHALL write no file.

#### Scenario: A renumbered flow is shown to be the approved flow

- **WHEN** `propositions flow renumber <directory> --write` has just renumbered a flow that was approved at version 3 and `propositions flow renumber-check <directory>` is run
- **THEN** the output is the one line that begins `ok renumber-check: FLOW.md and SOURCES.md are version 3 as approved on ` and names `RENUMBER_v4.tsv`, and the exit code is 0

##### Example: what the check reports

The directory was renumbered from version 3, approved on 2026-12-02 15:40 +08:00, to version 4; two ids changed.

| Change made after the renumbering | Standard output | Exit code |
| --------------------------------- | --------------- | --------- |
| none | `ok renumber-check: FLOW.md and SOURCES.md are version 3 as approved on 2026-12-02 15:40 +08:00, with 2 position ids renamed by RENUMBER_v4.tsv` | 0 |
| a new approval of version 4 appended to `APPROVALS.md` | the same line | 0 |
| one word of a position's content changed | `FLOW.md, with its ids put back, is not the FLOW.md of an approval of version 3` | 1 |
| one source line's text changed | `SOURCES.md, with its ids put back, is not the SOURCES.md of an approval of version 3` | 1 |
| the version line set to 5 | `SOURCES.md is at version 5; RENUMBER_v4.tsv made version 4` | 1 |
| a line `K3.9<TAB>K3.2` of the mapping written twice | `RENUMBER_v4.tsv:3: the old id K3.9 is already on line 2` and `RENUMBER_v4.tsv:3: the new id K3.2 is already on line 2` | 1 |
| a line of the mapping with a space in place of the tab | `RENUMBER_v4.tsv:2: not two position ids with a tab between them` | 1 |
| two position lines of `FLOW.md` exchanged, with their source lines | `FLOW.md: the ids are not in order` | 1 |
| `RENUMBER_v4.tsv` removed | none; standard error holds `flow renumber-check: no RENUMBER_v<integer>.tsv in the directory` | 2 |

---
### Requirement: An id of an earlier version is found through the mapping files

`propositions flow id <directory> <position id> --from-version <v>` SHALL take every mapping file `RENUMBER_v<M>.tsv` of the directory with M greater than v, in the order of M, and SHALL replace the id by the new id of the line whose old id it is, one file after another. When a file has no line with that old id it SHALL print `<id> of version <v> left the flow before version <M>` and exit with 1 without reading the later files. After the last file it SHALL print `<id> of version <v> is <id now>` and exit with 0 when `FLOW.md` holds that position, and `<id> of version <v> is <id now>, which FLOW.md does not hold` with the exit code 1 when it does not. It SHALL exit with 2 when v is not an integer from 1 to the version of `SOURCES.md`, or when the id given is not a position id. It SHALL write no file.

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

---
### Requirement: The earlier ids of a position are listed

`propositions flow id <directory> <position id>`, without `--from-version`, SHALL treat the id as that of a position of `FLOW.md` and SHALL print the id the position had in each run of versions, newest first. It SHALL read the mapping files from the largest M down, starting with the id given and no upper version. For each file: when the id is a new id of the file, it SHALL print `<id> from version <M>` when there is no upper version and `<id> from version <M> to version <U - 1>` when the upper version is U, and SHALL go on with the old id of that line and M as the upper version; when the id is not a new id of the file, the position was not in the flow when version M was made, and it SHALL print `<id>, not in the flow when version <M> was made` when there is no upper version and `<id> to version <U - 1>, not in the flow when version <M> was made` when the upper version is U, and stop. After the file with the smallest M it SHALL print `<id> to version <U - 1>`. When the directory holds no mapping file it SHALL print `<id> in every version`. It SHALL print `<id> is not a position of FLOW.md` and exit with 1 when `FLOW.md` lacks the id, and otherwise exit with 0. It SHALL write no file.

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

---
### Requirement: The flow commands use the exit codes and the argument handling of the other commands

Each command of this capability SHALL exit with 0 when it has nothing to report or has written, with 1 when it reports something (ids that would change in a dry run, a failed check, an id that is not found), and with 2 when a file cannot be read, a file has a format problem, an argument is wrong, or a write is refused. It SHALL read `FLOW.md`, `SOURCES.md`, `APPROVALS.md` and the mapping files as regular files only: a symbolic link or another kind of file under one of those names is a file that cannot be read. Text taken from a file SHALL be printed with its control characters escaped. `propositions flow --help`, `propositions flow renumber --help`, `propositions flow renumber-check --help` and `propositions flow id --help` SHALL print the help of the command named and exit with 0, and the help of each of the three SHALL state its exit codes.

#### Scenario: A directory without the flow files

- **WHEN** `propositions flow renumber <directory>` is run and the directory holds no `FLOW.md`
- **THEN** standard error holds `flow renumber: cannot read FLOW.md` and the exit code is 2

##### Example: exit codes of the three commands

| Command | State | Exit code |
| ------- | ----- | --------- |
| `flow renumber <directory>` | no `SOURCES.md` | 2 |
| `flow renumber <directory>` | `FLOW.md` is a symbolic link to a regular file | 2 |
| `flow renumber` | no directory given | 2 |
| `flow renumber <directory> --bogus` | an option the command does not have | 2 |
| `flow renumber-check <directory>` | no `APPROVALS.md` | 2 |
| `flow id <directory>` | no position id given | 2 |
| `flow id <directory> k3.1` | not a position id | 2 |
| `flow renumber --help` | | 0 |
| `flow id --help` | | 0 |

---
### Requirement: The id rules of the flow format are not changed by these commands

The requirements of the capability `flow-file` on identifiers (an id is not given to another position; the prefix of a position id does not change) and the list of skills of the capability `flow-skills` SHALL stand as they are while no skill calls these commands. The change of those requirements, the meaning of a mapping file for the records of a flow, and the skill that calls `propositions flow renumber` belong to the change that adds that skill.

No executable check: this requirement states the boundary of the capability against two other capabilities; the tests that compare those capabilities with `plugins/flow/docs/FLOW.md` already fail when either is edited without the other.

#### Scenario: The plugin directories are untouched

- **WHEN** this capability is added
- **THEN** no file under `plugins/` and neither `openspec/specs/flow-file/spec.md` nor `openspec/specs/flow-skills/spec.md` is changed
