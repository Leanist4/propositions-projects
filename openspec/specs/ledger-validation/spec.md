# ledger-validation Specification

## Purpose

`propositions validate ledger`, the ledger validator in the Swift package: where it differs from `validate-propositions.py`, whose port it is, what its report says of each rule, which propositions R9 names as not examined, and what a ledger of schema version 1.10 has to have (issues 68, 63, 70 and 95).

## Requirements

### Requirement: The Swift ledger validator and the Python one answer alike

The ledger validator is written twice until the skills call the published binary: in `plugins/propositions/scripts/validate-propositions.py`, which the skills run, and as `propositions validate ledger`. The command SHALL take the options `--jsonl`, `--json`, `--meta`, `--tex` and `--strict` and the subcommand `view-ordinal <path> [--uuid <id>]`. For the same files and arguments the two SHALL print the same bytes on standard output and on standard error and exit with the same code: 0 when there is no error, 1 when there is one or, with `--strict`, a warning, and 2 when the check could not be done. Neither SHALL write the ledger, its metadata or the manuscript. A test SHALL run both on the fixtures, on a table of cases that reaches every rule and on generated ledgers, and compare them. A bug fixed in one is fixed in the other in the same change; what is new goes into the Swift command only.

These are the differences, and the list is closed:

1. R9 lists the propositions it did not examine, as the requirement below says.
2. For a ledger of schema version 1.10 or later the Swift command reports the propositions without a `claim_type` or an `evidence_class`, as the requirement below says.
3. Where a field has a type that a rule cannot use, the Python validator stops with a traceback and exits with 1, the code of a finding. The Swift command prints nothing on standard output, names the entry and the field in one line on standard error, and exits with 2. The fields are `text` (missing, or not a string), `location` and `containing_block` (not a string, and not empty; for `containing_block` also `null` beside strings from schema version 1.2 on), `cites`, `asserts` and `introduces` (not a list, a string or an object), the items of `cites` (a list or an object) and of `asserts` (not a string), `claim_type` and `id` (a list or an object), and `schema_version` (not a string). The same holds for a `_meta.json` or a ledger of the older layout that is not an object, for `propositions` that is `null`, a number, `true` or `false`, for `view-ordinal` with a line that is not an object or has no `id`, and for a file that cannot be read or, the manuscript's, is not UTF-8. The Python validator goes on in two cases that the Swift command refuses: a `containing_block` that is a number or a list in every proposition of a manuscript without theorem-like environments, and, for `view-ordinal`, an `id` that is a list or an object.
4. For a file that is not JSON or not UTF-8 the words after `parse error:` differ. `NaN`, `Infinity`, an escaped surrogate that has no partner, a value nested more than 512 deep and a number whose exponent has more than 15 digits are not JSON for the Swift command. It keeps a number as it is written, so that one past the range of a double is not `inf`; it reads a whole number of more than 4300 digits, at which the Python validator exits with 2.
5. The Python validator stops with a traceback at a chain of about a thousand citations, and at a circle of citations through an `id` that is not a string. The Swift command follows both.
6. Without `--jsonl` and `--json` the Swift command looks for `manuscript/propositions/main.jsonl` with its `_meta.json`, then for `manuscript/propositions/main.json`, and without `--tex` for `manuscript/main.tex`, in the working directory; the Python validator looks for them beside its own directory.
7. The input tree and the `\section` commands of R1.5 are read as the specification `multifile-manuscript-support` says, with the two differences it lists; where one of them changes the tree, or the number of a line in a warning about an import macro, what is printed differs. A `%` or a backslash with a combining mark after it begins a comment or a command for the Python validator only. A `\section` whose short title holds an `\href` with options is read by the Swift command only. For an `\input` nested too deep the Python validator names the file by its resolved path and the Swift command as it is written. When the tree cannot be read, the Swift command does not print the warnings about import macros that came before, and on a disk that ignores the case of letters a message names a file in the case the disk has, and two spellings of one file are one file.
8. A line number in a `location` that does not fit into 64 bits makes the location unreadable for the Swift command.
9. The words of the help and of a message about a wrong argument differ, an option of the Swift command cannot be shortened, and an argument that begins with `-` is a value only when it is written with `=`.
10. Each follows the version of Unicode it was built with.

#### Scenario: A change to one validator

- **WHEN** a change alters what one of the two prints for a case of the test and leaves the other as it was
- **THEN** the test fails

##### Example: the two validators print the same

- **GIVEN** the ledgers of `tests/fixtures`, the table of cases and the generated ledgers of the tests
- **WHEN** both validators run on each
- **THEN** standard output, without the list of R9, standard error and the exit code are the same

##### Example: a text is normalized alike in both languages

- **GIVEN** texts put together from the pieces that a step of the normalization reads
- **WHEN** both languages normalize them
- **THEN** the results are the same bytes

##### Example: the vocabularies are those of the Python validators

- **GIVEN** the claim types and evidence classes of each profile, and the methods of a verification record
- **WHEN** the Swift lists are compared with those of the Python validators
- **THEN** they are the same, in the same order

##### Example: a field that a rule cannot use

- **GIVEN** a ledger whose second line has no `text`
- **WHEN** the Swift command runs
- **THEN** it prints nothing on standard output, says ``✗ entry 2 (<id>): it has no `text` `` on standard error, and exits with 2

##### Example: a line that is not JSON

- **GIVEN** a ledger whose second line is `{oops`
- **WHEN** the Swift command runs
- **THEN** the line on standard error begins with `✗ parse error: JSONL line 2 parse error: `, and it exits with 2

##### Example: a chain of citations

- **GIVEN** 3,000 propositions, each of which cites the next one
- **WHEN** the Swift command runs
- **THEN** it prints `[PASS] R3 DAG — no cycles` and exits with 0

##### Example: the default files

- **GIVEN** a directory with `manuscript/main.tex`, `manuscript/propositions/main.jsonl` and `manuscript/propositions/_meta.json`
- **WHEN** the Swift command runs there without options
- **THEN** it checks these three files

### Requirement: The ledger validator reports what each rule looked at

With `--report <file>` the Swift command SHALL write the report of the specification `check-report`. The report SHALL have one entry for each rule, in the order in which the validator runs them: `PROFILE`, `R1`, `R1.5`, `R2`, `R3`, `R4`, `R7`, `R8`, `R9`, `R10`, `R11`, `R12`, `R13`, `source.parts`. `mode` SHALL have the option `--strict` when it was given, and `scope`, for a rule that reads the manuscript or depends on the schema version, what it read.

The unit is the proposition, except for R1.5, whose units are the `\section` commands, R4, which judges the ledger as one unit, `article`, and `PROFILE` and `source.parts`, whose unit is `_meta.json`. A proposition is named as in every report. A ledger of the older layout has no lines, so a proposition of it that its `id` does not single out is named `entry <n>` by its place in the list.

A unit is sorted as follows.

| Rule | Nothing to compare | Skipped |
|---|---|---|
| R1 | — | retired as `line_comment` or `removed`, with a text that has no words |
| R1.5 | — | a `\section` that does not begin its line, or whose title opens on a later line |
| R2, R3 | R2: no `cites` | an entry whose `id` a later entry has too |
| R4 | none of the words that its two patterns look for | — |
| R9 | the `containing_block` names no theorem-like environment | the cases of the requirement about R9 |
| R10 | a `claim_type` other than `connective` and `reference` | no `claim_type` |
| R11 | no `evidence_class`, and a `claim_type` that needs none | no `evidence_class`, under a schema below 1.10 |
| R12 | — | no `claim_type`, under a schema below 1.10 |
| R13 | retired as `line_comment` or `removed`, and the text is gone | no words in the text; the text is in no file; the location cannot be read; the text cannot be anchored; another entry with the `id` is retired |

R7, R11 and R12 do not run under a schema version below 1.2, R11 and R12 do not run when the profile is not valid, and R9 does not run when no theorem-like environment has a label. A retired proposition whose absence R1 confirmed has a finding of the severity `info`. On a circle of citations every proposition SHALL have a finding of R3, also those that the printed line does not name; one that nobody cites and whose `claim_type` need not be cited has a finding of the severity `info`. The scope of R1.5 SHALL name the propositions whose location covers no line; that of R4 what each of its two patterns found, that both are written in the words of one manuscript, and the propositions that introduce `H` after the first, which pattern C does not read.

In the report of a check that exits with 2 because it could not be done, every rule SHALL have `not_run` with the reason.

#### Scenario: A rule that passes over a proposition

- **WHEN** a rule does not look at a proposition of the ledger
- **THEN** the report names the proposition under that rule, with the reason or as one of which the rule asks nothing

##### Example: every unit is in one list

- **GIVEN** the table of cases and the generated ledgers of the tests
- **WHEN** the command reports on each
- **THEN** every rule that ran has each proposition in exactly one list, no finding is on a unit that was not examined, and the errors and warnings of the report are as many as the ones printed, apart from the further propositions on a circle

##### Example: what a rule passes over

- **GIVEN** a ledger in which the lines 1, 3 and 4 have the same `id`
- **WHEN** the command reports on it
- **THEN** R2 has `line 1` and `line 3` in `skipped` and `line 4` in one of the two other lists

##### Example: the report changes no line

- **GIVEN** a ledger, its metadata and a manuscript of two files
- **WHEN** the command runs with and without `--report report.json`
- **THEN** both runs print the same and exit with the same code, the run without the option writes no file, and the report has the SHA-256 of the four files

##### Example: a report in place of an input

- **GIVEN** a ledger `main.jsonl` and a symbolic link `link` to it
- **WHEN** the command runs with `--report link`
- **THEN** it exits with 2 and the ledger is unchanged

### Requirement: R9 names the propositions it did not examine

When R9 runs, the Swift command SHALL print, below the line with its counts, the number of propositions it did not examine and one line for each, with its `id`, or as `line <n>` or `entry <n>` where another proposition has the same `id`, and the reason, in the manner of the list of R13; when there is none, it prints no such line. These are the reasons: no `containing_block`; no `location`; a `location` that cannot be read; a `location` that names a file outside the input tree, or names a file under a schema version below 1.6; a `containing_block` whose label is that of an environment that has no `\end`; one whose label stands more than two lines after the `\begin` of an environment with no label on its first three lines; and one that names a theorem-like environment whose label no environment has, or whose label stands in an environment after the label that names it. A label in a proof names no environment. A `containing_block` names a theorem-like environment when it has a type in front (`theorem:thm:x`), or when its label begins with `thm:`, `lem:`, `prop:`, `cor:`, `def:`, `rem:`, `conj:` or the name of an environment that the manuscript declares with `\newtheorem`. A proposition with any other `containing_block` is not in the list: R9 asks nothing of it.

#### Scenario: A block that no environment has

- **WHEN** a proposition has the `containing_block` `thm:none` and no environment has that label
- **THEN** R9 lists it with that reason

##### Example: R9 names what it did not examine

- **GIVEN** a manuscript with a theorem labelled `thm:main`, and propositions with the `containing_block` `thm:none`, `discussion/2`, and `thm:main` with the location `page 3`
- **WHEN** the command runs
- **THEN** the list has the first and the third, with the reasons that no environment has the label and that the location cannot be read

##### Example: a label that does not name its environment

- **GIVEN** a theorem with `\label{thm:a}` on its first line, `\label{eq:b}` in an equation on its second line and `\label{thm:c}` on its fourth, a proof with `\label{pf:a}`, and a proposition with each of the last three labels as its `containing_block`
- **WHEN** the command runs
- **THEN** the list has the one with `thm:c`, with the reason that its environment has another label before it, and not the two others

### Requirement: A ledger of schema 1.10 classifies every proposition

For a ledger whose `schema_version` is 1.10 or later, the Swift command SHALL report a proposition without the field `claim_type` as an error of R12, and one without the field `evidence_class` as a warning of R11, unless its `claim_type` is `connective`, `reference`, `scope_qualifier` or `commentary`, which assert nothing. For a ledger of an older version it SHALL report neither, so that a ledger in use keeps its result until its author raises the version. A field that is there and holds `null` is not missing: R11 and R12 report its value.

#### Scenario: A ledger moves to schema 1.10

- **WHEN** the `schema_version` of a ledger is raised from 1.9 to 1.10 and every proposition has both fields
- **THEN** the output is the same as before

##### Example: a proposition without its class

| `schema_version` | `claim_type` | `evidence_class` | Finding |
|---|---|---|---|
| 1.10 | `claim` | missing | warning of R11 |
| 1.10 | `commentary` | missing | none |
| 1.10 | missing | `derived` | error of R12 |
| 1.10 | missing | missing | error of R12, warning of R11 |
| 1.9 | missing | missing | none |
