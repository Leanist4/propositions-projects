## MODIFIED Requirements

### Requirement: The records of a check are checked

`cite-check check --tex <main file> --records <file> [--fulltext <directory>] [--all]` SHALL read the records, one JSON object on a line, in the format of `plugins/cite-check/docs/RECORDS.md`, and compare them with the manuscript and with the full texts. It writes no file and reaches no network. It SHALL print one line for each problem, with its code and, for a record, the line in the record file:

- `C1`: the line is no record, the record has another shape, or an object in it has a key twice. Such a record does not count.
- `C2`: the manuscript has no such entry, or no citation of that key at that file and line with those optional arguments.
- `C3`: an entry has no record, or a citation has none. Two citations of one work on one line with the same optional arguments need two records whose claims differ, white space apart; records of one claim count once. A citation can have more records than one.
- `C4`: a judgment names no full text, one that cannot be read as text, one without letters, the copy that `cite-check pages` prints, or a file of records; or the passage it quotes, which `supported`, `partly supported` and `wrong place` have to do and any verdict may do, is not in the text, or not on the page the record names.
- `C5`: a judgment lacks what it has to give.
- `C6`: something of the manuscript was not read: what `list` names as not read.

A passage is compared with the text after compatibility forms are resolved and white space is left out. A hyphen right after a letter with a letter as the next character that is no white space is left out in both, because a line of the work can end inside a word; every other hyphen counts. A passage SHALL NOT be found where it cuts a word or a number of the text: beside it stands no letter next to its letter and no digit next to its digit, no point or comma that goes on with its number, and no minus sign or range before its first digit. White space, and a hyphen between two parts of a word on one line, end a word; a hyphen at the end of a line does not. Letters are compared so only in scripts with capital letters, since others part no words by spaces, and a digit after a letter can be the mark of a note.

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

##### Example: signs, ranges and divided words

| The text holds | The record quotes | Found |
|---|---|---|
| `was 0.45 in both samples` | `was -0.45 in both samples` | no |
| `was -0.45 in both samples` | `was 0.45 in both samples` | no |
| `The items 10-19 were left out` | `The items 1019 were left out` | no |
| `The difference a - b is positive` | `The difference a b is positive` | no |
| `A two-parameter mo-`, a line end, `del of responses` | `A two-parameter model of responses` | yes |

##### Example: a passage that is cut inside a word or a number

| The text holds | The record quotes | Found |
|---|---|---|
| `The slope was 0.45 in both samples.` | `The slope was 0.4` | no |
| `The slope was 0.45 in both samples.` | `The slope was 0.45` | yes |
| `The slope was -0.45 in both samples.` | `0.45 in both samples` | no |
| `An insignificant difference was found.` | `significant difference was found` | no |
| `A non-significant difference was found.` | `significant difference was found` | yes |
| `The crossings of two ferries` with the mark of a note, `were counted.` | `The crossings of two ferries` | yes |
| `渡し船は一日に二回走る` | `船は一日に二回` | yes |

##### Example: texts that are no full text

- **GIVEN** the copy of a text that `cite-check pages` printed, and the file of the records
- **WHEN** a record names one of them as its `fulltext`
- **THEN** the command refuses each with `C4` and says what it is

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
| `decision` without the day, or whose words are only white space | no |
| `verdict` twice, one of them `null` or not | no |

#### Scenario: The author has decided

- **WHEN** a record that waits for the author holds `decision`, with the author's words and the day
- **THEN** it no longer waits, the last line counts it as decided by the author, and `--all` shows it as decided

##### Example: the author decides

- **GIVEN** the records of the example "one manuscript with each of the five problems"
- **WHEN** the record of the entry with the wrong year gets a `decision`
- **THEN** the last line begins `cite-check: STOP: 6 for the author` and counts one as decided by the author; and a `decision` on a record whose full text cannot be read does not take the `C4` away
