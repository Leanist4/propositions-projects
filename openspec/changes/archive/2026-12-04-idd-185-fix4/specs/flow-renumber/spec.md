## MODIFIED Requirements

### Requirement: The flow commands read FLOW.md as the format document writes it

The commands of this capability SHALL read `FLOW.md` in the directory they are given and SHALL classify each line as one of: the title line (`# <label>: the flow`, line 1 only), a section line (`# Section <digits>. <title>` or `# Appendix <capital letter>. <title>`), an idea line (`## <idea id> <name>`), a point line (`> point: <text>`), a position line (`- <position id> | <role> | <content>`), a blank line (empty, or spaces and tabs only; line 1 is never read as a blank line), or a continuation line (a line that begins with two spaces and is not a blank line). The label, the title, the name, the text and the content of these forms SHALL each hold a character other than a space or a tab. A carriage return at the end of a line SHALL NOT count when the line is classified and is not part of what a command takes from the line or prints of it: an id, a role, a name, a section line, and in `APPROVALS.md` the time of an entry and a value, are taken without it. Every other byte of the line counts, a byte order mark included, and a line that is not UTF-8 is a line of none of these kinds. The marks of a form (`# `, `: the flow`, `# Section `, `# Appendix `, `. `, `## `, the space that ends an idea id, `> point: `, `- `, ` | `, ` || ` and the two spaces of a continuation line) SHALL be looked for in the bytes of the line: a combining character after a mark does not hide the mark. An idea id SHALL be one capital letter A to Z, one or more digits, and at most one lower-case letter a to z; a position id SHALL be one capital letter, one or more digits, a period and one or more digits. Ids SHALL be compared as written. `propositions flow renumber` SHALL report each of the following as a format problem of `FLOW.md`, with its line number, on standard error, and SHALL then exit with 2 without printing a report and without writing a file: a line of none of these kinds; a first line that is not the title line; a position line that holds ` || `; a position line whose id, or an idea line whose id, is not well formed; an idea id or a position id that an earlier line already carries; a role that is not one of `question`, `context`, `definition`, `claim`, `support`, `example`, `contrast`, `scope`, `transition`; a position line that no idea line precedes; an idea line whose next line is not a point line; a point line whose previous line is not an idea line; and a continuation line whose nearest earlier line that is not blank is neither a position line nor a continuation line, so that of several continuation lines that follow no position the first is reported and the others are not. Each problem of a line SHALL be reported, also when the line has another: a position line whose id is not well formed and that no idea line precedes is reported for both. `propositions flow renumber-check` and `propositions flow id` SHALL refuse the same files in the same way under their own names.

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

---
### Requirement: A write is prepared in full, checked again, and undone when a step fails

`propositions flow renumber <directory> --write` SHALL change the directory in these steps and in this order. First it SHALL create the three new files in the directory under the names `.FLOW.md.renumber-<tag>`, `.SOURCES.md.renumber-<tag>` and `.RENUMBER_v<N+1>.tsv.renumber-<tag>`, `<tag>` being the same for one run; a name that is taken is not written over, and the step has then failed. Each SHALL be created with no permission bit that the file it takes its bits from lacks and SHALL be given exactly those bits once its bytes are written, the two files taking them from the file they replace and the mapping file from `SOURCES.md`; the step has failed when a file is created and is not whole, does not end with those bits, or cannot be handed to the system to be written and closed. Second it SHALL give the `SOURCES.md` that is there a second name, `.SOURCES.md.renumber-<tag>.kept`, without copying it. Third it SHALL look at `FLOW.md` and then at `SOURCES.md`, once each, and SHALL go on only when each has the device and the file number of the file the command opened at the start, and the bytes and the permission bits it had then, and `SOURCES.md` has the device and the file number of the second name. That is how the command tells that a file is still the same file; a file system that gives a new file the number of a removed one makes the two look like one. A change made to one of the two after the command has looked at it in this step is treated as one made after the step. Fourth it SHALL put the mapping file in place under its name `RENUMBER_v<N+1>.tsv`, never over a file that is there, and remove the name it created that file under; the step has failed when that name cannot be removed. Fifth it SHALL put `SOURCES.md` in place, and sixth `FLOW.md`, each by one rename, so that another program finds under each name the old file or the new one and never a part of one. Last it SHALL remove the second name; when it cannot, all three files are in place, and it SHALL print the report without its last line and the line `flow renumber: left unfinished: the three files are written; left in the directory: ` followed by that name on standard error, and exit with 2. When the first, second, third or fourth step fails it SHALL remove the names it created, the mapping file under its name included; a name that is no longer there counts as removed, and a name it could not create because another program had taken it is left. The command has then changed neither `FLOW.md` nor `SOURCES.md`. When the fifth fails it SHALL also remove the mapping file. When the sixth fails it SHALL give `SOURCES.md` its name back by one rename of the second name, so that `SOURCES.md` is again the file that was there and not a copy of it, and SHALL remove the mapping file. In each of these cases it SHALL print the report without its last line, print one line on standard error that begins `flow renumber: not written: `, and exit with 2; what follows on that line names the step: `the directory cannot be written to` (first), `SOURCES.md cannot be kept under a second name in the directory` (second), `<file> changed while the command ran` (third), `RENUMBER_v<N+1>.tsv is already there` when a file has that name and `RENUMBER_v<N+1>.tsv cannot be written` otherwise (fourth), `SOURCES.md cannot be written` (fifth), and `FLOW.md cannot be written; SOURCES.md was put back` (sixth). When the command ends and a file it created under a name that holds `.renumber-` is still in the directory, or the mapping file of a write that did not put all three files in place, that line SHALL begin `flow renumber: left unfinished: ` instead and SHALL end with `; left in the directory: ` and the names of those files, the mapping file first and the others in the order of their names, with a comma and a space between them; the exit code is 2. When `SOURCES.md` cannot be given its name back, the line SHALL read `FLOW.md cannot be written and SOURCES.md could not be put back` before the names, and the command SHALL leave the second name, the new `FLOW.md` under its `.renumber-` name and the mapping file where they are, so that the write can be finished or undone by hand. The command takes it that no other program changes the directory while it runs, and SHALL NOT lock the directory or its files against one that does. What it finds out about another program is that a name it is about to create is taken, in the first, the second and the fourth step, and what the third step says. Beyond that it acts on the names of the directory as it finds them at each step: a change another program makes to `FLOW.md` or `SOURCES.md` after the third step is replaced by the new file, a file another program puts under a name the write created is removed with that name, and the path of the directory is followed anew at each step. After a write `FLOW.md` and `SOURCES.md` are new files with the permission bits of the old ones: another name the old file had keeps the old bytes, and the owner, the group, the extended attributes and the access control list of the old file are not carried over; each file the write creates, the mapping file included, has the owner and the group that a file created in the directory gets. The command hands the new files to the system to be written before it renames them, and promises nothing about a loss of power: after one, the directory can be in any of the states this requirement names.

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
| `SOURCES.md` is replaced, while the new files are created, by another file that holds the same bytes | `not written: SOURCES.md changed while the command ran` | as the other program left them | none |
| the second name is removed by another program before the third step | `not written: SOURCES.md changed while the command ran` | as read | none |
| `SOURCES.md` is replaced before the third step by another file that holds the same bytes | `not written: SOURCES.md changed while the command ran` | as the other program left them | none |
| the permission bits of `FLOW.md` are set to `r--r--r--` before the third step | `not written: FLOW.md changed while the command ran` | as read | none |
| the mapping file, because a file of that name has appeared | `not written: RENUMBER_v4.tsv is already there` | as read | `RENUMBER_v4.tsv`, the file that appeared |
| the mapping file, for another reason than a file of that name | `not written: RENUMBER_v4.tsv cannot be written` | as read | none |
| the removal of the name the mapping file was created under, at the fourth step and again when the write ends | `left unfinished: RENUMBER_v4.tsv cannot be written; left in the directory: .RENUMBER_v4.tsv.renumber-<tag>` | as read | `.RENUMBER_v4.tsv.renumber-<tag>`, and no `RENUMBER_v4.tsv` |
| `SOURCES.md` | `not written: SOURCES.md cannot be written` | as read | none |
| `FLOW.md` | `not written: FLOW.md cannot be written; SOURCES.md was put back` | as read, and `SOURCES.md` is the same file as before, not a copy | none |
| `SOURCES.md`, and then the removal of the mapping file | `left unfinished: SOURCES.md cannot be written; left in the directory: RENUMBER_v4.tsv` | as read | `RENUMBER_v4.tsv` |
| `FLOW.md`, and then the removal of the mapping file | `left unfinished: FLOW.md cannot be written; SOURCES.md was put back; left in the directory: RENUMBER_v4.tsv` | as read, and `SOURCES.md` is the same file as before | `RENUMBER_v4.tsv` |
| `FLOW.md`, and then the rename that gives `SOURCES.md` its name back | `left unfinished: FLOW.md cannot be written and SOURCES.md could not be put back; left in the directory: RENUMBER_v4.tsv, .FLOW.md.renumber-<tag>, .SOURCES.md.renumber-<tag>.kept` | `FLOW.md` as read, `SOURCES.md` the new one | `RENUMBER_v4.tsv`, `.FLOW.md.renumber-<tag>`, `.SOURCES.md.renumber-<tag>.kept` |
| the removal of the second name, after all three files are in place | `left unfinished: the three files are written; left in the directory: .SOURCES.md.renumber-<tag>.kept` | the new ones | `RENUMBER_v4.tsv`, `.SOURCES.md.renumber-<tag>.kept` |

Every row but the first has the exit code 2.

##### Example: permissions and names of the files of a write

- **GIVEN** an approved flow at version 3 in which two ids would change, whose `FLOW.md` has the permission bits `rw-------` and whose `SOURCES.md` has `rw-r-----` and a second name `sources-link` in the same directory
- **WHEN** `propositions flow renumber <directory> --write` is run
- **THEN** at the moment before the mapping file is put in place, `.FLOW.md.renumber-<tag>` has the bits `rw-------`, and `.SOURCES.md.renumber-<tag>` and `.RENUMBER_v4.tsv.renumber-<tag>` have `rw-r-----`; after the command, `FLOW.md` has `rw-------`, `SOURCES.md` and `RENUMBER_v4.tsv` have `rw-r-----`, `sources-link` still holds the bytes `SOURCES.md` had before, and the directory holds no name with `.renumber-` in it

---
### Requirement: A file left by a write stops every command

A name of the directory that begins with a period and holds `.renumber-` is taken for a file that a `--write` created and did not remove, whoever put it there. Each command of this capability SHALL refuse a directory that holds such a name, once it has opened `FLOW.md` and `SOURCES.md` and listed the names, so that a directory in which one of the two cannot be read is reported as that: it SHALL print, for each such name in the order of the names, `<name> is left by a flow renumber --write that did not finish` on standard error under its own name, SHALL print no problem of the lines of the two files, and SHALL exit with 2 without writing or removing a file. Of these names, when a write left them, the one that ends `.kept` is another name of the file that was under the name `SOURCES.md` at the second step of that write, and holds what that file holds, and the others hold the new file of the name between the first period and `.renumber-`, whole, or in part when the write was stopped while it wrote that file; a file another program put under such a name holds what that program wrote. A mapping file `RENUMBER_v<N+1>.tsv` that a write could not remove is not such a name and does not stop the commands in this way: with `SOURCES.md` still at version N, `propositions flow renumber --write` refuses because the mapping file is there, `propositions flow renumber-check` reports that the version of `SOURCES.md` is not that of the mapping file, and `propositions flow id` refuses the mapping file of a later version.

#### Scenario: A write that was stopped from outside is named

- **WHEN** a `--write` was stopped after it had put the new `SOURCES.md` in place and before it put `FLOW.md` in place, and `propositions flow renumber-check <directory>` is run
- **THEN** standard error names each file the write left, says nothing about the source lines that no longer match `FLOW.md`, and the exit code is 2

##### Example: a directory with a file left by a write

- **GIVEN** a directory that holds an approved flow at version 3, a file `.SOURCES.md.renumber-1A2B.kept` and a file `.FLOW.md.renumber-1A2B`
- **WHEN** `propositions flow renumber <directory>`, `propositions flow renumber-check <directory>` and `propositions flow id <directory> K3.1` are run
- **THEN** each prints on standard error, under its own name, the two lines `.FLOW.md.renumber-1A2B is left by a flow renumber --write that did not finish` and `.SOURCES.md.renumber-1A2B.kept is left by a flow renumber --write that did not finish`, prints nothing on standard output, exits with 2, and leaves every file of the directory as it was

##### Example: a mapping file left without the other files of its write

- **GIVEN** an approved flow at version 3 in which two ids would change, and a write in which `SOURCES.md` cannot be put in place and the mapping file cannot then be removed, so that the directory holds `RENUMBER_v4.tsv` and no name with `.renumber-` in it
- **WHEN** `propositions flow renumber <directory>`, `propositions flow renumber <directory> --write`, `propositions flow renumber-check <directory>` and `propositions flow id <directory> K3.1` are run
- **THEN** the dry run prints its report and exits with 1; `--write` prints `flow renumber: not written: RENUMBER_v4.tsv is already there` on standard error and exits with 2; `renumber-check` prints `SOURCES.md is at version 3; RENUMBER_v4.tsv made version 4` as its first line, before the other ways in which the files do not fit the mapping, and exits with 1; and `flow id` prints `flow id: RENUMBER_v4.tsv is of version 4; the flow is at version 3` on standard error and exits with 2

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

`propositions flow id <directory> <position id>`, without `--from-version`, SHALL treat the id as that of a position of `FLOW.md`. It SHALL print `<id> is not a position of FLOW.md` and exit with 1 when `FLOW.md` lacks the id, and SHALL read no mapping file then; it does so also when the directory holds a mapping file of a later version, which is looked for after the id. It SHALL refuse a directory that holds a mapping file of a version after that of `SOURCES.md` as the previous requirement does. Otherwise it SHALL print the id the position had in each run of versions, newest first. It SHALL read the mapping files from the largest M down, each only when it comes to it, starting with the id given and no upper version; a file it comes to that cannot be read, or has a line that `propositions flow renumber-check` reports for a mapping file, SHALL stop the command as the previous requirement says, and nothing is then printed on standard output: the ids found in the files read before it are not printed. For each file: when the id is a new id of the file, it SHALL print `<id> from version <M>` when there is no upper version and `<id> from version <M> to version <U - 1>` when the upper version is U, and SHALL go on with the old id of that line and M as the upper version; when the id is not a new id of the file, the position was not in the flow when version M was made, and it SHALL print `<id>, not in the flow when version <M> was made` when there is no upper version and `<id> to version <U - 1>, not in the flow when version <M> was made` when the upper version is U, and stop without reading the files of a smaller M. After the file with the smallest M it SHALL print `<id> to version <U - 1>`. When the directory holds no mapping file it SHALL print `<id> in every version`. It SHALL exit with 0 when it has printed the ids. It SHALL write no file.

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
