## MODIFIED Requirements

### Requirement: A check reports which units it looked at

A command that has the option `--report <file>` SHALL, when it is given, also write one JSON object to that file, with the keys `report` (the version of the format, `1`), `tool`, `version`, `command`, `mode`, `inputs` and `rules`, in that order. The format is described in `plugins/propositions/docs/CHECK-REPORT.md`.

`rules` SHALL hold one object for each rule of the command, and for a rule that judges units of several kinds one for each kind, with `id`, `unit` (`proposition`, `record`, `paragraph`, `section`, `article`, `file` or `name`), and four lists: `examined`, `nothing_to_compare`, `skipped` (each a `unit` and a `reason`) and `findings` (each a `unit`, a `severity` of `error`, `warning` or `info`, and a `message`). For each rule that ran:

1. Every unit of the input SHALL be in exactly one of `examined`, `nothing_to_compare` and `skipped`. `nothing_to_compare` is for a unit that the rule read and of which its criterion asks nothing; `skipped` is for a unit on which nothing was decided.
2. A finding SHALL be on a unit in `examined`.
3. A unit that a rule judged only in part SHALL NOT be in `examined` without a sign of it: a finding of severity `warning` names what was not judged, also when the command prints nothing about it. Otherwise the unit is in `skipped`.
4. A rule that did not run at all SHALL have `not_run` with the reason and empty lists.
5. A rule that judges a whole article or file SHALL say in `scope` what it read of it, because the list of files does not say what a rule looked at in them.

`mode` SHALL name what relaxed or changed the criteria of the run, and is empty when nothing did. `inputs` SHALL list every file that was judged, with its path and the SHA-256 of the bytes that were judged; a file SHALL NOT be read a second time for the digest. No date of a file is recorded.

A proposition SHALL be named by its id. It SHALL be named by its line in the ledger when it has no id that is a non-empty string or when another proposition that is not retired has the same id, as the specification `article-obligations` has it for a unit. That name is `line <n>` in every report. A record is named by its line in the file that holds it, `line <n>`, and a record of the discourse file by the file as well, `discourse line <n>`.

#### Scenario: A clean result says what it is about

- **WHEN** a check finds nothing and was given `--report`
- **THEN** the report tells the units it examined from those it skipped, each with the reason

##### Example: the citations of a ledger

- **GIVEN** a ledger in which `first` (line 1) cites nothing, `later` (line 9) cites `first`, `dangling` cites an id that the ledger does not hold, `old` is retired, `forward` (line 2) cites `later` and an id that the ledger does not hold, and two propositions have the id `twice`
- **WHEN** `propositions cite-order` runs with `--report`
- **THEN** `examined` holds `later` and `forward`; `nothing_to_compare` holds `first` and the two that share an id, each by its line; `skipped` holds `dangling` and `old` with their reasons; and `forward` has two warnings, one for the citation that points forward and one for the citation that was not compared

##### Example: a file that is not read

- **GIVEN** a main file with `\import{x/}{y}`, which the input tree does not follow
- **WHEN** `propositions placeholders` runs with `--report`
- **THEN** the unit `article` is in `examined` with a warning that names the command and its place
