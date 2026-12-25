## ADDED Requirements

### Requirement: The Swift command and the coverage script answer alike

The coverage check is written twice until the skills call a published binary: in `plugins/propositions/scripts/check-extraction-coverage.py`, which they run now, and in `propositions validate coverage` of the Swift package. For the same files and the same `--tex`, `--lines`, `--jsonl`, `--main` and `--format` the two SHALL print the same bytes on standard output and on standard error, and exit with the same code. A test SHALL run both on the same cases, listed and generated, and compare them, and SHALL compare the two normalizations character by character, with the place in the source of each. The script takes no new feature; a bug fixed in one is fixed in the other in the same change.

These are the differences, and the list is closed:

1. For a line of the ledger that is not JSON, the Swift command says `invalid JSON` and does not add the parser's own words.
2. `NaN`, `Infinity`, an escaped surrogate that has no partner, a value nested more than 512 deep and a number whose exponent has more than 15 digits are not JSON for the Swift command.
3. A file that is not UTF-8, or that the system refuses, stops the Swift command with one line on standard error, `error: cannot read <file>: <reason>`, and exit code 2. The script stops there with a traceback and exit code 1, which reads as uncovered text.
4. The words of the help and of a message about a wrong argument differ, an option of the Swift command cannot be shortened, and a value that begins with `-` is taken only when it is joined to its option with `=`.
5. A line number in a `location` that does not fit in 64 bits is not read by the Swift command, so that the proposition is no candidate.
6. Each follows the version of Unicode it was built with, for which characters are letters, digits and white space.

#### Scenario: A change to one version

- **WHEN** a change alters what one of the two prints for a case of the test and leaves the other as it was
- **THEN** the test fails

##### Example: the two coverage checks print the same

- **GIVEN** manuscripts with covered text, a dropped clause, a paraphrase, equal distances, floats, step headings, layout commands, comments, line ends of three kinds, a second file, and ranges that are wrong; 250 manuscripts put together at random from pieces of LaTeX; and the manuscripts of `tests/fixtures/_smoke_tests`
- **WHEN** both versions run on each
- **THEN** standard output, standard error (without the words of the JSON parser) and the exit code are the same

##### Example: the normalization of the coverage check in both languages

- **GIVEN** the pieces of LaTeX, 800 texts put together from them, and the fixtures
- **WHEN** both languages normalize each
- **THEN** the text and the place of each of its characters in the source are the same

##### Example: where the two coverage checks differ

- **GIVEN** a ledger whose line 1 is `{oops`, one whose line 1 holds `NaN`, and a manuscript file with the byte `0xe9` alone
- **WHEN** the Swift command runs on each
- **THEN** it says `error: main.jsonl line 1: invalid JSON`, `error: nan.jsonl line 1: invalid JSON` and `error: cannot read latin.tex: 'utf-8' codec can't decode byte 0xe9 in position 1: invalid continuation byte`, prints nothing on standard output, and exits with 2

### Requirement: The coverage check reports what it checked

With `--report <file>`, `propositions validate coverage` SHALL also write a report as JSON: the command, its version, the lines checked under `mode`, each file read with the SHA-256 of the bytes that were judged, and two rules. What it prints and its exit code stay as without the option. Each unit of a rule SHALL be in exactly one of `examined`, `nothing_to_compare` and `skipped`, and one that was skipped SHALL have a reason.

| Rule | Unit | Examined | Nothing to compare | Skipped |
| ---- | ---- | -------- | ------------------ | ------- |
| `coverage:text` | each paragraph of the file: a run of lines that are not blank, cut where the lines checked begin and end, named by its lines | it holds text that is not excluded | all it holds is excluded or is layout | it is outside the lines checked |
| `coverage:propositions` | each row of the ledger, by its id, or as `line <n>` where it has no string id or another row that is not retired has the same | it is a candidate | (none) | it has a `retired` key; its `location` cannot be read, names another file, or is outside the lines checked |

A finding of `coverage:text` is a run of uncovered text, given to each paragraph in which it has text, with severity `error`; one of `coverage:propositions` is a candidate that could not be placed, with severity `warning`. The `scope` of `coverage:text` SHALL name the lines, the kinds of structure left out, and each float and step heading left out.

The report file SHALL take the place of an earlier report and of nothing else. When it cannot be written, the reason is one line on standard error and the exit code is 2. A run that stops with exit code 2 for its input SHALL write a report in which each rule has `not_run` with the reason, so that an earlier report does not stand for it.

#### Scenario: A range is checked and nothing is uncovered

- **WHEN** the check passes on a range of the manuscript and a report is asked for
- **THEN** the report says which paragraphs were checked and names those outside the range, so that a pass on a part is not read as a pass on the whole

##### Example: the report of a coverage check

- **GIVEN** a file with a section title on line 1, a comment on line 3, a paragraph on lines 5 to 10 with a table on lines 6 to 8, and a paragraph on line 12; and a ledger with one row that covers the first sentence of line 5, one whose text is not there, one at line 12, one with a `retired` key, one of another file and one whose location cannot be read, the last two with the same id
- **WHEN** the check runs on lines 1 to 9 with `--report`
- **THEN** `coverage:text` examined `main.tex:L5-L9`, found nothing to compare in `main.tex:L1` and `main.tex:L3`, and skipped `main.tex:L10` and `main.tex:L12`; `coverage:propositions` examined the first two rows and skipped the other four with their reasons, the last two as `line 5` and `line 6`

##### Example: a report that is not written

- **GIVEN** `--report main.tex`, which is the manuscript
- **WHEN** the check runs
- **THEN** it prints its result, says `error: the report main.tex is there and is not a report`, exits with 2, and the manuscript is unchanged
