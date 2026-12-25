## MODIFIED Requirements

### Requirement: Proofread checklist conversion

`proofread-to-verification.py` SHALL read a `.proofread/<file>.md` checklist and the ledger, and SHALL emit one `method=proofread` record per checklist line of the form `- [<mark>] **P<seq>** \`<uuid>\` ... — "<text snippet>" ...`. The mapping SHALL be `[x]` or `[X]` to `supported`, `[~]` to `partial`, `[-]` to `not_attempted`; a line whose mark is `[ ]` SHALL be skipped, whatever follows the mark; any other content of the brackets, of whatever length, none and further brackets included, SHALL cause a non-zero exit naming the line and the mark, a character that cannot be printed written as `\x` and its code. The date the records get, `--checked-at`, SHALL be a date as the validator takes it; with any other value the converter exits with 2 and writes nothing. Each walked line SHALL carry a quoted text snippet after a dash (em dash, en dash or hyphen; straight or curly quotes); a walked line without one SHALL cause a non-zero exit naming the line. A line SHALL resolve only when its backticked id is a full UUID present in the ledger and that prop's `text` starts with the snippet, each run of white space, line breaks included, taken as one space in both and none at the ends. A snippet that was cut before its white space was joined SHALL match as well as one that was cut after. A line of the checklist SHALL end only at a line end of the file (LF, CR or CRLF), and not at another character that counts as white space. When a walked entry begins inside a line, after such a character (U+000B, U+000C, U+001C to U+001E, U+0085, U+2028 or U+2029), the converter SHALL name the line and the character and write no record, with or without `--allow-unmatched`, because the entry would otherwise give no record and no word of it. A line whose backticked id is shorter than a full UUID SHALL NOT be resolved by any means. The view ordinal `P<seq>` SHALL NOT be used to resolve a line. A line with more than one candidate SHALL cause a non-zero exit naming the line with no records written. A line with no candidate, or a line with only a short id prefix, SHALL do the same by default; with `--allow-unmatched` it SHALL be skipped and listed on stderr instead. `evidence_ref` SHALL be the checklist path with the line number. A checklist under `.proofread/ledger/`, the one of the second walk of an empirical section, SHALL be refused with exit code 2 and no record: a record of this script does not say which walk it came from. `propositions records proofread` SHALL refuse it in the same words when neither an option nor a note names the walk.

#### Scenario: Clean walk becomes supported

- **WHEN** a checklist line is `- [x] **P012** \`019e2fbe-7c1a-7d3e-9b2f-4a5c6d7e8f90\` [claim] ... — "Suppose ..."` and it resolves to one ledger id
- **THEN** the output contains a record with that full `prop_id`, `method` `proofread`, `status` `supported`, and `evidence_ref` pointing at that checklist line

##### Example: marks that are no mark

- **GIVEN** a checklist whose first line has the mark `[ok]`, `[]`, `[?]`, `[xx]`, `[done by hand]`, `[[x]]` or `[x]]` and is otherwise a walked line, and whose second line is walked with `[x]`
- **WHEN** the converter runs
- **THEN** it names line 1 and its mark, writes no record, and exits with a code other than 0

##### Example: a date the converter refuses

- **GIVEN** a checklist with one walked line
- **WHEN** the converter runs with `--checked-at 2026-W01-1`, `2026-02-30` or `20260925`
- **THEN** it names the value, writes no record, and exits with 2

#### Scenario: Short prefix is never resolved

- **WHEN** a line carries only an 8-character prefix, even with a snippet equal to one ledger prop's whole text
- **THEN** the line is not resolved; the script reports that the checklist must be regenerated with full ids

#### Scenario: Ambiguous line aborts

- **WHEN** the line's full id appears on two ledger props whose texts both start with the snippet
- **THEN** the script exits non-zero, names the line, and writes no output, with or without `--allow-unmatched`

#### Scenario: Position never decides

- **WHEN** a line's snippet cannot be read, or two candidates remain and the line's `P<seq>` matches one of them
- **THEN** the script exits non-zero and writes no output; it does not pick a candidate by ordinal

#### Scenario: Rewritten text is skipped only on request

- **WHEN** a line's snippet matches no ledger prop because the text was rewritten after the checklist was generated
- **THEN** the script exits non-zero by default, and with `--allow-unmatched` skips that line, lists it on stderr, and writes the remaining records

##### Example: a line not walked yet that carries a note

- **GIVEN** a checklist whose first line begins `- [ ] [see the appendix] **P001**`, and whose second line is walked with `[x]`
- **WHEN** the converter runs
- **THEN** it exits with 0 and writes one record, for the second line

##### Example: white space in the text and on the line

- **GIVEN** a proposition whose text holds two spaces together, line breaks, a tab, a no-break space, U+2028 and a form feed, and is longer than 80 characters
- **WHEN** its walked line quotes the first 80 characters with the white space joined before the cut, joined after the cut, or with only the line breaks replaced
- **THEN** each of the three lines gives one record for that proposition, and a line whose snippet lacks one of the spaces gives none

##### Example: a character that is white space and no line end

- **GIVEN** a checklist whose first line quotes a snippet with U+2028, U+2029, a vertical tab, a form feed or U+0085 in it, and whose second line is walked
- **WHEN** the converter runs
- **THEN** it writes two records, whose `evidence_ref` end with `:L1` and `:L2`

##### Example: two entries on one line

- **GIVEN** a line that holds a checklist entry or a heading, then U+2028 or another of these characters, then an entry marked `[~]`
- **WHEN** the converter runs, with or without `--allow-unmatched`
- **THEN** it names the line and the character, writes no record, and exits with 1; when the second entry is marked `[ ]`, the first gives its record as usual

##### Example: the checklist of the second walk

- **GIVEN** one walked line in `.proofread/ledger/main.md`, `.proofread/main.md`, `.proofread/ledger.md` and `ledger/main.md`
- **WHEN** each is converted without an option that names a walk
- **THEN** the first exits with 2 and writes no record, also when the converter runs in that directory with the path `main.md`, and each of the others gives one record; with `--reading ledger` the Swift command converts the first

##### Example: a line broken inside its quoted text

- **GIVEN** a walked line whose quoted text holds a line break, so that its closing quote is on the next line
- **WHEN** the converter runs, with or without `--allow-unmatched`
- **THEN** it names line 1 as a line without a quoted snippet, writes no record, and exits with 1

<!-- @trace
source: add-verification-records
updated: 2026-12-03
code:
  - plugins/propositions/scripts/proofread-to-verification.py
tests:
  - tests/test_verification_records.py
-->

---
### Requirement: The converter records the reading

`propositions records proofread --checklist <file> --ledger <file>` SHALL convert a checklist as the requirement "Proofread checklist conversion" says, with the options of `proofread-to-verification.py`. With `--reading` it SHALL add to each record `covers`, L1 to L5 for `derivation`, E1 to E10 for `empirical` and L1, L2, L3 and L5 for `ledger`, and `inputs`: the proposition, for the first and the last the propositions it cites, the files given with `--input <kind>=<path>`, and for `empirical` with `--artifact-root <directory>` the files in the `artifacts` of the proposition. `--read-at` adds `read_at`, and `--model` and `--run` add `reader`. A record for the mark `[-]` has no `inputs`, and what its proposition cites is not looked up.

A checklist MAY state the same in one line `<!-- proofread-record: {…} -->`, a JSON object whose keys are among `reading`, `read_at`, `reader`, `inputs` (files only) and `ledger_sha256`. An option that says something else, and a file given with `--input` that has another digest than the note gives, stop the run with 2. When the ledger does not have the digest `ledger_sha256`, the run stops with 2 unless `--read-ledger <file>` gives a ledger that has it; the digests of the propositions are then taken from that ledger. When neither the note nor `--read-ledger` says which ledger was read, the command says on standard error that nothing shows it. A file given with `--input` or found through `--artifact-root` is recorded with its present digest; one that the note does not list is named on standard error, because nothing shows that it is as it was read. A checklist with a `[E6: …]` note on a walked line is refused for a reading that is not `empirical`. For the reading `empirical` a walked line without such a note is refused: the walk of E1 to E10 writes it on each line it reads, and a checklist without it is of the earlier walk, which read E1 to E7, or of another one. A line marked `[-]` needs none. A note that is not in the form stops the run with 1.

##### Example: the records of a derivation walk

- **GIVEN** a checklist with an `[x]`, a `[~]` and a `[-]` line
- **WHEN** it is converted on 2026-09-26 with `--reading derivation --read-at 2026-09-25 --model m1 --run r7 --input manuscript=paper/main.tex`
- **THEN** each record has `checked_at` 2026-09-26, `read_at` 2026-09-25, the reader and the five checks; the first two list their proposition, those it cites and `../main.tex` as inputs and the third has none; and the validator calls the two stale after `main.tex` has changed; the command says on standard error that nothing shows that the ledger and `../main.tex` are as they were read

##### Example: the records of an empirical walk

- **GIVEN** a proposition whose `artifacts` name `output/model.rds`, and whose line ends with `[E6: compared]`
- **WHEN** its line is converted with `--reading empirical --artifact-root .`
- **THEN** the record lists the proposition and that file, by its path from the ledger's directory, and no cited proposition

##### Example: a checklist of the walk of seven layers

- **GIVEN** a checklist with one line, marked `[x]` or `[~]`, that has no `[E6: …]` note
- **WHEN** it is converted with `--reading empirical`, or with a note that gives this reading
- **THEN** the command names the line, writes no record, and exits with 1; without a reading it writes the record, which has no `covers`; and a line marked `[-]` is converted with `--reading empirical`

##### Example: a checklist that says what was read

- **GIVEN** a checklist whose note gives the reading, its date, the model, a file and the digest of the ledger
- **WHEN** it is converted without further options, then with `--reading ledger`, then after the ledger has changed, then with `--read-ledger` and a copy of the earlier ledger
- **THEN** the first and the last give the same records, and the other two stop with 2

##### Example: options the converter refuses

- **GIVEN** a checklist without a note
- **WHEN** it is converted with `--input` and no `--reading`, with an input of the kind `tex`, with an input that is not there, with `--run` and no `--model`, or with a `--read-at` that is no date or is after `--checked-at`
- **THEN** the command exits with 2 and prints no record

---
### Requirement: The Swift commands and the Python tools answer alike

`propositions validate verification` and `propositions records proofread` are ports of `validate-verification.py` and `proofread-to-verification.py`, which stay until the skills call the commands. For the same files, of the format without the further fields, and the same options the two SHALL print the same bytes on standard output and on standard error and exit with the same code. A test SHALL run both on the same cases and compare them. The Python tools take no new feature; a bug fixed in one is fixed in the other in the same change.

These are the differences, and the list is closed:

1. The Swift validator prints the lines `not-refuted` where the Python validator prints `[WARN] disagreement`. On a proposition that is retired, or that shares its id with another one, the Python validator prints a disagreement and the Swift one prints nothing; the report says that it was skipped.
2. The Swift tools read the fields of "A record says what it counts for" and the note of a checklist, and have the options that go with them. With such an option or note that names the walk, the Swift converter takes a checklist under `.proofread/ledger/`, which the Python one always refuses.
3. For a line that is not JSON the Swift tools say `malformed JSON` or `JSONL line <n> parse error` and do not add the parser's own words. For a file that cannot be read they name the path and do not add the system's own words; of a ledger that is not UTF-8 they say `the ledger is not UTF-8`.
4. `NaN`, `Infinity`, an escaped surrogate that has no partner, a value nested more than 512 deep and a number whose exponent has more than 15 digits are not JSON for the Swift tools. A whole number of more than 4,300 digits stops the Python tools with 2.
5. A ledger whose `id` is a list or an object is an input error for the Swift tools, which exit with 2; the Python tools stop with a traceback.
6. The words of the help and of a message about a wrong argument differ, and an option of the Swift commands cannot be shortened. Both exit with 2 on a wrong argument.

##### Example: the two validators print the same

- **GIVEN** record files with every kind of error, with characters that end a line only for Python, and 400 files made from a fixed start
- **WHEN** both validators run on them
- **THEN** apart from the lines `not-refuted` and `[WARN] disagreement` they print the same and exit with the same code, and each proposition of a disagreement line, none of them retired or with a shared id, has a `not-refuted` line

##### Example: a ledger that cannot be read

- **GIVEN** a ledger with a line `5`, one that starts with a byte-order mark, one with a line that is not JSON, one with a proposition without `id`, and one that holds only comments and propositions
- **WHEN** both validators and both converters read it
- **THEN** they exit with the same code and print the same, but for the words of Python's own parser

##### Example: the two converters print the same

- **GIVEN** checklists with every kind of mark, quote, dash and white space, some on a ledger that holds one proposition twice, and 200 made from a fixed start
- **WHEN** both converters run on them, also with `--allow-unmatched` and with `--checker`
- **THEN** they print the same bytes on both streams and exit with the same code

##### Example: dates the converters refuse

- **GIVEN** a checklist with one walked line
- **WHEN** both converters run with `--checked-at 2026-W01-1`, `2026-02-30`, `20260925` and `it's`
- **THEN** both exit with 2 and print the same message
