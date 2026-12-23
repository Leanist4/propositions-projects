## MODIFIED Requirements

### Requirement: A citation of a later proposition is reported as a warning

A proposition is retired when its ledger line has a well-formed `retired` block, as `docs/SCHEMA.md` defines it and the ledger validator checks it: an object whose `since` is a calendar date written `YYYY-MM-DD`, whose `mechanism` is `comment_env`, `line_comment` or `removed`, whose `match` is `exact` or `by_reading`, and whose `reason` is a string that is not blank. Any other `retired` value retires nothing: the proposition is checked like one without it. For every proposition that is not retired, and every id in its `cites` that names a proposition of the ledger that is not retired, the check SHALL report a warning when the cited proposition's position is later than the citing one's. Each proposition is judged from its own position. Two propositions at the same position are not reported. The check SHALL NOT read `claim_type`. A roadmap or a promissory note may point forward, and which sentence is one is read from the discourse sidecar when the command is given it (`--discourse <path>`): a forward citation made by a proposition whose record there opens a commitment of the kind `plan` or `announcement` SHALL be counted apart and SHALL NOT be a warning. No other kind counts, and the commitment has to be opened by the proposition that cites, not by the one it cites. Every forward citation that proposition makes is counted apart, so the output SHALL name each of them for the author to judge. A proposition of the abstract opens no commitment (the capability `article-structure`), so its forward citations stay warnings. Without the sidecar every forward citation is a warning, and the author judges it. Warnings SHALL NOT make the command fail: with warnings only, the exit code is 0. A citation of an id the ledger does not hold is not this check's concern and is skipped. When an id is used by more than one proposition, which is another check's concern, a citation of that id is judged against the first of them in the ledger's line order that is not retired and whose position could be read.

#### Scenario: A backward citation passes

- **WHEN** the proposition at `L12` cites the proposition at `L5`
- **THEN** no warning is reported

##### Example: three citations

| Citing | Cited | Result |
|---|---|---|
| `L12`, a `claim` | `L30` | warning |
| `L3`, a `restatement` | `L30` | warning |
| `L12` | `L5` | no warning |

##### Example: which commitments announce a later proposition

- **GIVEN** a proposition `A` at `L12` that cites `B` at `L30`, and a discourse record of `A` that opens one commitment

| Kind of the commitment | Result |
|---|---|
| `plan` | no warning; counted as announced |
| `announcement` | no warning; counted as announced |
| `aim`, `question`, `hypothesis`, `setup`, `future_work` | warning |

##### Example: the record of the cited proposition announces nothing

- **GIVEN** the same two propositions, where the record of `B` opens a `plan` and the record of `A` opens nothing
- **WHEN** the check runs with the sidecar
- **THEN** the citation is a warning

##### Example: a retired proposition is not checked

- **GIVEN** a retired proposition at `L3` that cites the proposition at `L30`
- **WHEN** the check runs
- **THEN** no warning is reported and the citation is not counted as checked

##### Example: warnings leave the exit code at 0

- **GIVEN** a ledger with one forward citation and no other problem
- **WHEN** `propositions cite-order` runs on it
- **THEN** it prints one `WARN cite-order:` line, a last line that says `1 forward citation(s) among 1 citation(s) checked`, and exits with 0

##### Example: a second proposition with an id already used

- **GIVEN** propositions with the id `A` at `L5` and at `L35`, the second citing `B`, and a proposition `B` at `L30` that cites `A`
- **WHEN** the check runs
- **THEN** no warning is reported: the second `A` is judged from `L35`, and the citation of `A` against the first `A`, at `L5`

##### Example: a retired block that is not well formed

- **GIVEN** a proposition at `L3` whose `retired` is `true`, or an object without `since`, and which cites the proposition at `L30`
- **WHEN** the check runs
- **THEN** the citation is checked and reported as a warning

---

### Requirement: The command states its interface

`propositions cite-order` SHALL take `--jsonl <path>` for the ledger and `--tex <path>` for the manuscript's main file, with the defaults `manuscript/propositions/main.jsonl` and `manuscript/main.tex`, and `--discourse <path>` for the discourse sidecar, which has no default. With `--discourse`, one line for each citation counted apart (`ANNOUNCED cite-order: <id> (<location>) cites <id> (<location>), which comes later`) follows the warnings, a line `cite-order: <n> more forward citation(s) announced by the sentence that makes them` follows the count line, and the JSON object has the further key `announced`, a list like `forward`; a sidecar that cannot be read ends the command with 2, a blank line of it is skipped, and any other line that is not an object with a non-empty string `prop_id`, or whose `opens` is not a list of objects, is an item that could not be read; a path that is not absolute is taken from the directory the command runs in, and a message shows a path as it was given. Without `--json` it prints one line for each item that could not be read (`UNREADABLE cite-order: …`), one line for each warning (`WARN cite-order: <id> (<location>) cites <id> (<location>), which comes later`), and then the count line; an id or a location is printed with its control and format characters written as escapes, so that text from a ledger cannot start a line of its own. With `--json` it SHALL print one JSON object with exactly the keys (and `announced`, with `--discourse`) `checked` (a number), `forward` (a list of objects with the keys `from`, `fromLocation`, `to` and `toLocation`) and `unreadable` (a list of strings), and the exit codes are the same. Text that comes from a manuscript file is escaped the same way where a message on standard error quotes it. An argument the command does not know SHALL exit with 2, with the usage on standard error and nothing on standard output. `propositions` with no subcommand SHALL print its help, which names `cite-order`, on standard output and exit with 0. `propositions cite-order --help`, `propositions cite-order -h` and `propositions help cite-order` SHALL print the help of `cite-order`, which names its options and its exit codes, and exit with 0. `propositions --version` SHALL print the version of the package on standard output and exit with 0; the release script compares it with the version it was asked to release.

##### Example: the JSON object

- **GIVEN** a ledger with the proposition `A` at `L12` citing the proposition `B` at `L30`
- **WHEN** `propositions cite-order --json` runs on it
- **THEN** it prints `{"checked":1,"forward":[{"from":"A","fromLocation":"L12","to":"B","toLocation":"L30"}],"unreadable":[]}` and exits with 0

##### Example: the JSON object with a discourse file

- **GIVEN** the same ledger and a discourse record of `A` that opens a `setup` and a `plan`
- **WHEN** `propositions cite-order --json --discourse` runs on them
- **THEN** it prints `{"announced":[{"from":"A","fromLocation":"L12","to":"B","toLocation":"L30"}],"checked":1,"forward":[],"unreadable":[]}`

##### Example: a discourse file that cannot be used

- **GIVEN** a path at which there is no file, and a file with the lines `{not json`, `{"opens": []}`, `{"prop_id": "A", "opens": "plan"}` and `{"prop_id": ""}`
- **WHEN** the command runs with each as `--discourse`
- **THEN** for the first it says that it cannot read the discourse file and exits with 2; for the second it prints one `UNREADABLE cite-order: discourse line <n>` line for each of the four and exits with 1

##### Example: the lines of a discourse file

- **GIVEN** a proposition `A` at `L12` that cites `B` at `L30` and `C` at `L5`, and a discourse file, named by a path that is not absolute, with a blank line, a record of `A` that opens an `aim`, a `plan` and a `setup`, a line of two spaces and a record of `B`
- **WHEN** the command runs on them
- **THEN** it prints `ANNOUNCED cite-order: A (L12) cites B (L30), which comes later`, `cite-order: 0 forward citation(s) among 2 citation(s) checked` and `cite-order: 1 more forward citation(s) announced by the sentence that makes them`, and exits with 0

##### Example: the defaults of the two paths

- **GIVEN** a directory that holds `manuscript/propositions/main.jsonl` and `manuscript/main.tex`, and a directory that holds neither
- **WHEN** `propositions cite-order` runs with no option in each
- **THEN** in the first it checks that ledger against that main file, and in the second it says that it cannot read the ledger `manuscript/propositions/main.jsonl` and exits with 2

##### Example: a wrong argument

- **GIVEN** the argument `--bogus`
- **WHEN** `propositions cite-order --bogus` runs
- **THEN** it prints nothing on standard output, names `--bogus` on standard error and exits with 2

##### Example: the version

- **GIVEN** the package at version `0.1.0`
- **WHEN** `propositions --version` runs
- **THEN** it prints `0.1.0` on standard output and exits with 0

##### Example: the line for an import macro that is not followed

- **GIVEN** a main file whose line 1 is `\subfile{x}` and a ledger with nothing forward
- **WHEN** `propositions cite-order` runs on them
- **THEN** standard error holds the one line `[warn] non-standard import macro skipped at main.tex:1 (\subimport/\subfile/\import unsupported)` and the exit code is 0

##### Example: no subcommand

- **GIVEN** no argument
- **WHEN** `propositions` runs
- **THEN** it prints help that names `cite-order` on standard output, nothing on standard error, and exits with 0

##### Example: help for the subcommand

- **GIVEN** the arguments `cite-order --help`
- **WHEN** `propositions` runs with them
- **THEN** it prints help that names `--jsonl` and the exit codes on standard output, and exits with 0
