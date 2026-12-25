## MODIFIED Requirements

### Requirement: Verification record format

A verification record SHALL be one JSON object per line in a sidecar file `verification.jsonl` placed next to the ledger's `main.jsonl`. Each record SHALL describe one verification method's verdict on one proposition. A record SHALL contain `prop_id` (a string), `method` (a string), `status` (a string), and `checked_at` (a `YYYY-MM-DD` date string). A record MAY contain `evidence_ref` (string), `evidence_snapshot` (string), `tool` (object with `name` and optional `version`), `checker` (string), `notes` (string), and the fields of the requirement "A record says what it counts for". Adding `verification.jsonl` SHALL NOT require a change to the ledger format or to `validate-propositions.py`.

#### Scenario: Several methods on one proposition

- **WHEN** a proposition has been checked by proofread and by Lean
- **THEN** `verification.jsonl` holds two records with the same `prop_id` and different `method` values, and both are valid

#### Scenario: Ledger untouched

- **WHEN** a `verification.jsonl` file is added next to a ledger
- **THEN** `validate-propositions.py` results for that ledger are unchanged

---
### Requirement: Cross-method disagreement report

`validate-verification.py` SHALL list every proposition for which one method's latest record is `supported` while another method's latest record is `refuted` or `partial`. For each such proposition it SHALL name the methods and statuses involved. Disagreements SHALL be reported as warnings, not errors. The command `propositions validate verification` does not print this warning: a proposition with such a disagreement is one that its finding `not-refuted` names, with every method and its verdict, when the proposition is not retired and no other one has its id.

#### Scenario: Lean supports, proofread finds a problem

- **WHEN** a proposition's latest `lean` record is `supported` and its latest `proofread` record is `partial`
- **THEN** the report lists that proposition with `lean=supported` and `proofread=partial`, and the exit code is not raised by this finding

#### Scenario: Latest record wins within a method

- **WHEN** a method has two records for one proposition, an older `refuted` and a newer `supported` (by `checked_at`)
- **THEN** only the newer record is used for the disagreement report

## ADDED Requirements

### Requirement: A record says what it counts for

A record MAY have these further fields. A record without them stays valid, and `validate-verification.py` passes over them.

- `read_at`: the date of the reading, `YYYY-MM-DD`, not after `checked_at`. For a record that a converter makes, `checked_at` is the day of the conversion.
- `reader`: an object with `model`, a non-empty string, and optionally `run`, a non-empty string that names the session or the job.
- `covers`: a non-empty list of check ids, each once: the checks the reading did. A check id has the form `<source>:<name>`; one whose source is `proofread` is a layer of the proofread walk. The derivation walk and the empirical walk are told apart by it.
- `inputs`: a non-empty list of objects with `kind`, `ref` and `sha256`, no two with the same `kind` and `ref`. `kind` is `proposition` (`ref` is `prop_id` or an id in `concerns`), `cited_proposition`, `manuscript`, `artifact` or `sidecar`. For the last three `ref` is a path from the directory that holds the ledger, never absolute, and `sha256` that of the bytes of the file.
- `judges`: an object with `check`, a check id, and `finding`, a non-empty string: the warning that this record judges. A record with `judges` has no `covers`.
- `supersedes`: a non-empty list of record digests: the records this one replaces.
- `concerns`: a non-empty list of further proposition ids the verdict is about, without `prop_id`.

The digest of a JSON object SHALL be the SHA-256 of its canonical form in UTF-8: the keys of every object sorted by code point, a key written twice once with its last value, no white space outside strings, numbers as they are written, and in strings only `"`, `\` and the characters below U+0020 escaped (`\b`, `\t`, `\n`, `\f`, `\r`, `\u00xx`). The digest of a proposition is that of its row in the ledger without the keys `location`, `notes` and `cited_by_inferred`, which hold where the text stands, a note, and a list that other propositions fill. The digest of a record is that of the whole record, so a record written before these fields existed has one too.

The fields make a record comparable with the files, the reader and the run it names. They are no proof against forgery. A record is about one proposition: a verdict on an article or a section has no record, because `prop_id` is required and names a proposition of the ledger, and a reader of the earlier format would attach such a verdict to the proposition it names.

#### Scenario: Two walks of one proposition

- **WHEN** a proposition has a `proofread` record that covers `proofread:L1` to `proofread:L5` and one that covers `proofread:E1` to `proofread:E7`
- **THEN** each says which walk it comes from, and both are valid

##### Example: the digest of a proposition

- **GIVEN** a ledger row whose keys stand in any order, with text outside ASCII, control characters, nested objects and the keys `location` and `notes`
- **WHEN** its digest is computed by the command and, from this description, by a program in another language
- **THEN** the two are the same, and they do not change with `location` or `notes`

##### Example: the digest of a proposition with standard tools

- **GIVEN** the `jq` command line that `docs/VERIFICATION.md` gives
- **WHEN** it runs on a ledger
- **THEN** the SHA-256 of what it prints is the digest of the proposition

---
### Requirement: Which verdict counts

One function of `PropositionsKit` SHALL say which verdicts on a proposition count now, and every tool that reads verdicts uses it. Verdicts are kept apart by proposition, by method and by reading, which is the set of checks in `covers`; a record with `judges` is kept apart by the check and the finding it judges. Within one of these:

1. A record that another record with a verdict names in `supersedes` is replaced, and stays replaced when that other record is itself replaced or goes out of date.
2. `unresolved` and `not_attempted` are no verdicts: they do not count and they replace nothing.
3. A record with an input whose digest is not the present one, or that names a proposition no longer in the ledger, is out of date and does not count.
4. Of the records that have none of `covers`, `inputs`, `supersedes` and `judges` only the latest verdict counts: the greatest `checked_at`, and on the same day the later line. The latest is picked before the replaced records are left out, so an earlier one does not come back when the latest is replaced. Nothing else goes by date.
5. Of the verdicts that are left the unfavourable one stands: `refuted`, then `partial`, then `supported`.

A verdict is current when a record that carries it has inputs, its own proposition among them, that are all as they were read. A record that does not show this, because it has no inputs or because a file it names cannot be read, still counts when it is unfavourable; when it is `supported`, the function says that the verdict is not shown to be current.

An out-of-date `refuted` or `partial` is settled by a current record that carries the verdict only when that record lists in `inputs` every input, by `kind` and `ref`, that the out-of-date one lists. Otherwise nothing shows that what was found wrong was read again, and the function names the out-of-date record as one that is not settled.

#### Scenario: A walk of the derivation does not hide a walk of the data

- **WHEN** an empirical walk recorded `refuted` and a later derivation walk of the same proposition recorded `supported`
- **THEN** the verdict of the empirical walk stands

##### Example: which verdict counts

| Records of one proposition, in the order of the file | Stands against it |
|---|---|
| `cas` `refuted`, then `cas` `supported` on a later day, both without the further fields | nothing |
| `cas` `refuted`, then `cas` `not_attempted` on a later day | the first |
| derivation walk `refuted`, then `supported`, on the present inputs | the first |
| the same, and the second names the first in `supersedes` | nothing |
| derivation walk `refuted` on inputs that have changed, then `supported` on the present ones | nothing |
| `proofread` `partial` without the further fields, then a derivation walk `supported` that does not name it | the first |
| `proofread` `refuted`, then `supported` on a later day, both without the further fields, then a derivation walk `supported` that names the second in `supersedes` | nothing |

##### Example: a current verdict that leaves out what was found wrong

- **GIVEN** an empirical walk `refuted` whose inputs are the proposition and a model that has changed since, and a later one `supported` that lists only the proposition
- **WHEN** the command runs
- **THEN** it prints `[set-aside]` for the proposition and no `[not-refuted]` line, and the rule `not-refuted` of the report skips the proposition; when the later record also lists the model as it is now, or names the first in `supersedes`, there is no `[set-aside]` line and the proposition is examined

---
### Requirement: The command that validates verification records

`propositions validate verification --records <file> --ledger <file>` SHALL make the checks V1 to V6 of `validate-verification.py`, and these:

- V1, an error: a field of the requirement "A record says what it counts for" that is not of its form. Also a `supersedes` on a record whose status is no verdict, and one that names no record of the file, a record of another proposition or method, a record that covers a check this one does not, or one that judges another finding.
- V2, an error: an id in `concerns` that is not in the ledger. V4, an error: a `read_at` that is no date or is after `checked_at`.
- `stale`: an input whose digest is not the present one, a proposition that is no longer in the ledger, or a file that cannot be read. It is a note, not an error.
- `same-model`, a warning: a `cross_model` record whose `reader.model` is that of a `proofread` record on the same proposition that shares a check with it (or, like it, has no `covers`) and is neither replaced nor out of date.
- `not-refuted`, a warning on a proposition that is not retired: a verdict of some method by some reading, a judgement on a warning excepted, that counts by "Which verdict counts" is `refuted` or `partial`. The line names every verdict on the proposition, and the records that stand against it with their digests. It takes the place of the disagreement warning.
- `set-aside`, a note on a proposition that is not retired: a verdict against it is out of date, and no current one that lists the same inputs stands instead. The line names the records. It is no finding of the report, where it is the reason for which `not-refuted` skips the proposition.

For V6, two records of which one has any of the further fields are duplicates only when nothing in them differs. A record with an error is not used by the last four. They do not change the exit code, which is 0 without errors, 1 with at least one, and 2 when a file cannot be read or an argument is wrong.

With `--report <file>` the command SHALL write the report of the specification `check-report`, with the nine rules `V1` to `V6`, `stale`, `same-model` and `not-refuted`. The units of the first eight are the lines of the records that are not blank, and those of the last the propositions of the ledger. That rule skips a proposition that is retired, one whose id is not a string or is empty, one that shares its id with another one, one about which a record with an error may hold a verdict, and one against which only an out-of-date verdict stands and on which its reading has no current one that lists the same inputs. In the report of a run that stops with 2, every rule SHALL have `not_run` with the reason.

##### Example: an input that has changed

- **GIVEN** a `refuted` record whose inputs are its proposition, a proposition it cites and the file `../main.tex`
- **WHEN** the `claim_type` of the proposition, the text of the cited one or the file changes, or the cited one is no longer in the ledger
- **THEN** the command prints one line `[stale]` that names the input, one line `[set-aside]` that names the proposition, and no `[not-refuted]` line; when only `location` or `notes` changes it prints neither a `[stale]` line nor anything else about it; when the file is gone it says so and the refutation stands

##### Example: a second reading by the same model

- **GIVEN** a `proofread` record by the model `m1` that covers L1 to L5
- **WHEN** a `cross_model` record of the same proposition covers L4 and names the model `m1`
- **THEN** the command prints `[same-model]` with the line of the second record; with `m2`, with no `reader`, or with a record that covers only E1 to E7 it does not

##### Example: fields that are not in the format

- **GIVEN** records with `"covers": []`, `"covers": ["proofread:L6"]`, an input of the kind `file`, an input with an absolute path, `"read_at": "2026-02-30"`, a `reader` without `model`, `judges` without `finding`, and `supersedes` with a digest that no record has
- **WHEN** the command runs on each
- **THEN** it reports V1, or V4 for the date, exits with 1, and does not use the verdict of the record

##### Example: a record that cannot replace the one it names

- **GIVEN** a `refuted` record of an empirical walk
- **WHEN** a record of a derivation walk, one of another method, one of another proposition or one with the status `unresolved` names it in `supersedes`
- **THEN** the command reports V1 on that record, and the refutation stands

##### Example: the report of a run

- **GIVEN** a `refuted` record on the first of three propositions whose manuscript has changed since, a `not_attempted` record and a `cross_model` record without `reader` on the second
- **WHEN** the command runs with `--report`
- **THEN** `not-refuted` skips the first proposition because the verdict against it is about an earlier version, examines the second, and has nothing to compare for the third; `stale` skips the two records without inputs; and `same-model` skips the `cross_model` record because it names no model

---
### Requirement: The converter records the reading

`propositions records proofread --checklist <file> --ledger <file>` SHALL convert a checklist as the requirement "Proofread checklist conversion" says, with the options of `proofread-to-verification.py`. With `--reading` it SHALL add to each record `covers`, L1 to L5 for `derivation`, E1 to E7 for `empirical` and L1, L2, L3 and L5 for `ledger`, and `inputs`: the proposition, for the first and the last the propositions it cites, the files given with `--input <kind>=<path>`, and for `empirical` with `--artifact-root <directory>` the files in the `artifacts` of the proposition. `--read-at` adds `read_at`, and `--model` and `--run` add `reader`. A record for the mark `[-]` has no `inputs`, and what its proposition cites is not looked up.

A checklist MAY state the same in one line `<!-- proofread-record: {…} -->`, a JSON object whose keys are among `reading`, `read_at`, `reader`, `inputs` (files only) and `ledger_sha256`. An option that says something else, and a file given with `--input` that has another digest than the note gives, stop the run with 2. When the ledger does not have the digest `ledger_sha256`, the run stops with 2 unless `--read-ledger <file>` gives a ledger that has it; the digests of the propositions are then taken from that ledger. When neither the note nor `--read-ledger` says which ledger was read, the command says on standard error that nothing shows it. A file given with `--input` or found through `--artifact-root` is recorded with its present digest; one that the note does not list is named on standard error, because nothing shows that it is as it was read. A checklist with a `[E6: …]` note on a walked line is refused for a reading that is not `empirical`. A note that is not in the form stops the run with 1.

##### Example: the records of a derivation walk

- **GIVEN** a checklist with an `[x]`, a `[~]` and a `[-]` line
- **WHEN** it is converted on 2026-09-26 with `--reading derivation --read-at 2026-09-25 --model m1 --run r7 --input manuscript=paper/main.tex`
- **THEN** each record has `checked_at` 2026-09-26, `read_at` 2026-09-25, the reader and the five checks; the first two list their proposition, those it cites and `../main.tex` as inputs and the third has none; and the validator calls the two stale after `main.tex` has changed; the command says on standard error that nothing shows that the ledger and `../main.tex` are as they were read

##### Example: the records of an empirical walk

- **GIVEN** a proposition whose `artifacts` name `output/model.rds`
- **WHEN** its line is converted with `--reading empirical --artifact-root .`
- **THEN** the record lists the proposition and that file, by its path from the ledger's directory, and no cited proposition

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
2. The Swift tools read the fields of "A record says what it counts for" and the note of a checklist, and have the options that go with them.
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
