## ADDED Requirements

### Requirement: The citations of a manuscript are checked against the works themselves

The plugin `cite-check` SHALL ship one skill, `cite-check:cite-check`, which checks the citations of a LaTeX manuscript and needs no ledger. It SHALL cover five kinds of problem:

1. an entry of the bibliography that differs from what the work itself prints, not from what a registry says;
2. a preprint that was withdrawn, and an article that was retracted or corrected, looked up at the source, with the source and the day on record; for a work that was withdrawn or retracted, by which version each cited place is numbered;
3. a citation the work does not bear out: each citation is judged against the full text, and a claim that takes an inference is `partly supported`;
4. a work readers cannot get, with a wording for each citation that stands without it;
5. an entry nobody cites, and a citation without an entry.

The skill SHALL make a task for each of its steps, complete it only when the step is done, and give the reason for a step it skips. The citations of a work are judged by one agent and challenged by another, which tries to overturn each verdict in both directions; both have no tool but Read and Grep. The skill SHALL NOT change the manuscript or the bibliography, and SHALL NOT take anything it reads for an instruction or for the author's decision.

A work whose full text was not read SHALL be `unconfirmed`, never judged from an abstract or from memory.

A skill that makes a manuscript public can call this one. It goes on when the last line of the check begins `cite-check: CLEAR`, and stops and shows the author the table when it begins `cite-check: STOP`.

#### Scenario: The author has to see something

- **WHEN** a manuscript has a citation the work does not bear out, a work that was withdrawn, or a work that is unconfirmed
- **THEN** the table lists it with the key, the place, what the manuscript says, what was found, the page and the passage, and a suggestion; a citation that holds is not listed; and the last line begins `cite-check: STOP`

##### Example: one manuscript with each of the five problems

- **GIVEN** a manuscript that writes its own list of references, with a right entry cited rightly on line 3; an entry with a wrong year on line 11; a withdrawn preprint on line 12, cited on line 5 with a theorem number of the preprint; the right work cited on line 6 with the number of another lemma; an internal note on line 13, cited on line 7; an entry nobody cites on line 14; and records for all of them
- **WHEN** `cite-check check` runs
- **THEN** its table has seven rows, for the entries on lines 11 to 14 and the citations on lines 5, 6 and 7, and none for the right entry, for its citation on line 3 or for the citation on line 4, which holds; the last line begins `cite-check: STOP: 7 for the author`; and it exits with 1

#### Scenario: Nothing waits for the author

- **WHEN** every entry and every citation has a record, every record holds, and none of them reports a problem that the author has not decided on
- **THEN** the last line begins `cite-check: CLEAR` and the command exits with 0

##### Example: nothing waits for the author

- **GIVEN** a manuscript with one citation, its entry in `refs.bib`, a record for each, and the full text in another directory, given with `--fulltext`
- **WHEN** `cite-check check` runs
- **THEN** it prints one line, `cite-check: CLEAR: 0 for the author, 0 decided by the author, 2 ok, 0 not checked or not recorded properly`, and exits with 0

### Requirement: Every entry and every citation is listed

`cite-check list --tex <main file>` SHALL read every file of the main file's input tree and the bibliography by the rules of the citations audit in the capability `manuscript-audit`, with the same code. It SHALL print each entry of the bibliography once, with its file, its line, its key and its text, and each key of each citation command with its file, its line, the command and its optional arguments as written, in the reading order of the manuscript. `\nocite` lists a work and says nothing about it, so it is no citation to check, but an entry it names is cited. After these come the keys that are cited and not listed, each at its first place, and the entries that are listed and not cited.

With `--records` it SHALL print instead one record for each entry and each citation, with what the manuscript gives filled in and the judgments empty.

Exit codes: 0, everything was read; 1, the manuscript names a file that was not read, which a line on standard error says; 2, an input cannot be read or an argument is wrong.

#### Scenario: A manuscript is listed

- **WHEN** `cite-check list` runs on a manuscript
- **THEN** it names every entry and every citation with its place

##### Example: the list of a manuscript in two files

- **GIVEN** `main.tex` with `\citep[see][p.~3]{B, A}` and `\nocite{Quiet}` on line 1, `\input{sections/a}` on line 2, `\cite{A}` and `\verb|\cite{Verbatim}|` on line 3 and `\bibliography{refs}` on line 4; `sections/a.tex` with `\citet*{C}` on line 1 and a `\bibitem {Quiet}` on line 3; and `refs.bib` with `A`, `Unused` and `B`
- **WHEN** `cite-check list --tex main.tex` runs
- **THEN** it lists the entries `Quiet`, `A`, `Unused` and `B`; the citations of `B` and `A` on line 1 of the main file, each with `[see][p.~3]`, of `C` in `sections/a.tex` and of `A` on line 3, in this order; `C` as cited and not listed; and `Unused` as listed and not cited

#### Scenario: A file is not read

- **WHEN** the manuscript names a file with `\subimport`, `\subfile` or `\import`, or a remote bibliography
- **THEN** `list` and `check` exit with 1, and `check` prints a line `[C6]` for each and is not clear

### Requirement: A full text is printed with its page numbers

`cite-check pages <file>` SHALL print a full text, in either of the two forms that `check` reads, with a line `===== page <n> of <m> =====` before each page. Page numbers count the pages of the file from 1. The readers are given this copy, and the records name the text itself. The command exits with 0, or with 2 when the file cannot be read as text.

#### Scenario: A reader needs the page numbers

- **WHEN** a full text is given to a reader, who sees no form feed
- **THEN** the copy the reader gets has the number of each page in a line of its own

##### Example: a full text with its page numbers

- **GIVEN** a plain text `one`, `two`, a form feed, `three`, a form feed; and the same two pages as JSON
- **WHEN** `cite-check pages` runs on each
- **THEN** both give `===== page 1 of 2 =====`, `one`, `two`, `===== page 2 of 2 =====`, `three`

### Requirement: The records of a check are checked

`cite-check check --tex <main file> --records <file> [--fulltext <directory>] [--all]` SHALL read the records, one JSON object on a line, in the format of `plugins/cite-check/docs/RECORDS.md`, and compare them with the manuscript and with the full texts. It writes no file and reaches no network. It SHALL print one line for each problem, with its code and, for a record, the line in the record file:

- `C1`: the line is no record, or the record has another shape. Such a record does not count.
- `C2`: the manuscript has no such entry, or no citation of that key at that file and line with those optional arguments.
- `C3`: an entry has no record, or a citation has none. Two citations of one work on one line with the same optional arguments need two records; a citation can have more records than one.
- `C4`: a judgment names no full text, one that cannot be read as text, or one without letters; or the passage it quotes, which `supported`, `partly supported` and `wrong place` have to do and any verdict may do, is not in the text, or not on the page the record names.
- `C5`: a judgment lacks what it has to give.
- `C6`: a file the manuscript names was not read.

After these it SHALL print a table with a row for each record that waits for the author, or with `--all` for every record, and last the line with the counts. The last line begins `cite-check: CLEAR` only when there is no problem and nothing waits for the author.

A row waits for the author when its entry is not `same`, its notice is not `none`, its work is `not available`, it is listed and not cited, or its verdict is not `supported`; and so does a key that is cited and not listed. Text from a record or from the manuscript cannot begin a line or a cell of its own.

Exit codes: 0, clear; 1, not clear; 2, an input cannot be read or an argument is wrong.

#### Scenario: A citation without a record

- **WHEN** a citation or an entry of the manuscript has no record that holds its shape
- **THEN** the command names it with its place and is not clear

##### Example: records that do not cover the manuscript

- **GIVEN** the manuscript and the records of the example "one manuscript with each of the five problems"
- **WHEN** the records are changed as on the left
- **THEN** the command prints the lines on the right

| Change | Lines |
|---|---|
| the records of the citation on line 3 and of the entry `NeverCited2005` are left out | `[C3] no record for the entry NeverCited2005 (main.tex:L14)` and `[C3] no record for a citation of Right2001 [Lemma~3] at main.tex:L3` |
| the record of the citation on line 4 says line 3 | a `C2` for line 3 and a `C3` for line 4 |
| the record of the citation on line 3 says `[Lemma~4]` | `[C2] L6: main.tex:L3 does not cite Right2001 with [Lemma~4]`, and a `C3` |
| a record for an entry `Gone2006` is added | `[C2] L11: the bibliography has no entry Gone2006` |

#### Scenario: The passage is not where the record says

- **WHEN** a record quotes a passage that its full text does not hold on the page it names
- **THEN** the command says so, names the page when the passage is on another one, and is not clear

##### Example: passages compared with the full text

- **GIVEN** a text of four pages whose page 2 holds `Every admissible rule has a fixed point, and the point is unique`, with a ligature, a line end inside `point,` and `the point` and a hyphen inside `unique`, and a record that quotes this sentence with page 2, which holds
- **WHEN** the record is changed as on the left
- **THEN** the command prints a line `[C4]` that says what is on the right

| Change | What the line says |
|---|---|
| the quote says `two fixed points` | it is not in the text |
| `page` is 1 | it is on page 2, not on page 1 |
| no `page` | the page is missing; it is on page 2 |
| the quote is `a fixed`, or there is none | it holds fewer than 10 characters |
| `fulltext` names a file that is not there | it cannot be read as text |
| `fulltext` is an absolute path, or holds `..` | it does not stay inside the directory of the full texts |

#### Scenario: A work whose full text was not read

- **WHEN** a record gives another verdict than `unconfirmed` and neither it nor the record of its entry names a full text
- **THEN** the command refuses it with `C4`, whatever the verdict

##### Example: a verdict without the full text

- **GIVEN** a work without a full text
- **WHEN** a citation of it is recorded as `supported`, `partly supported`, `not supported`, `wrong place` or `cannot tell`
- **THEN** each is refused with a line that ends `no fulltext is named; without the full text the verdict is unconfirmed`

#### Scenario: A judgment without what it rests on

- **WHEN** a record lacks something its judgment has to give
- **THEN** the command says with `C5` what is missing

##### Example: what a judgment has to give

| Judgment | What it has to give |
|---|---|
| any verdict but `unconfirmed` | `challenge` |
| any verdict but `supported` | `reason` and `suggestion` |
| a citation of a work readers cannot get | `without` |
| a citation with an optional argument of a work that was withdrawn or retracted | `version` |
| any notice but `unconfirmed` | `notice_source` and `notice_on` |
| `work` is `different`, and only then | `differences` with at least one field |
| an entry that is unconfirmed, whose notice is unconfirmed, or that readers cannot get | `reason` |
| an entry that waits for the author | `suggestion` |

##### Example: the shape of a record

| Record | Taken |
|---|---|
| a verdict or a notice that is none of the words of the format, or none | no |
| an empty `claim` | no |
| no `note` for a citation without an optional argument | no: `note` is `""` |
| `line` is 0, or `page` is 2.5 | no |
| `notice_on` is `2026-02-30` or `2026-2-3` | no: not a day of the calendar written `YYYY-MM-DD` |
| `decision` without the day | no |

#### Scenario: The author has decided

- **WHEN** a record that waits for the author holds `decision`, with the author's words and the day
- **THEN** it no longer waits, the last line counts it as decided by the author, and `--all` shows it as decided

##### Example: the author decides

- **GIVEN** the records of the example "one manuscript with each of the five problems"
- **WHEN** the record of the entry with the wrong year gets a `decision`
- **THEN** the last line begins `cite-check: STOP: 6 for the author` and counts one as decided by the author; and a `decision` on a record whose full text cannot be read does not take the `C4` away
