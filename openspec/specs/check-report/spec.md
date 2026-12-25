# check-report Specification

## Purpose

The report that a check writes with `--report <file>`: which units each of its rules examined, which gave it nothing to compare and which it skipped, with the reason, and the digest of every file that was judged (issue 68).

## Requirements

### Requirement: A check reports which units it looked at

A command that has the option `--report <file>` SHALL, when it is given, also write one JSON object to that file, with the keys `report` (the version of the format, `1`), `tool`, `version`, `command`, `mode`, `inputs` and `rules`, in that order. The format is described in `plugins/propositions/docs/CHECK-REPORT.md`.

`rules` SHALL hold one object for each rule of the command, and for a rule that judges units of several kinds one for each kind, with `id`, `unit` (`proposition`, `record`, `paragraph`, `section`, `article`, `file` or `name`), and four lists: `examined`, `nothing_to_compare`, `skipped` (each a `unit` and a `reason`) and `findings` (each a `unit`, a `severity` of `error`, `warning` or `info`, and a `message`). For each rule that ran:

1. Every unit of the input SHALL be in exactly one of `examined`, `nothing_to_compare` and `skipped`. `nothing_to_compare` is for a unit that the rule read and of which its criterion asks nothing; `skipped` is for a unit on which nothing was decided.
2. A finding SHALL be on a unit in `examined`.
3. A unit that a rule judged only in part SHALL NOT be in `examined` without a sign of it: a finding of severity `warning` names what was not judged, also when the command prints nothing about it. Otherwise the unit is in `skipped`. What was left out alike for every unit that the rule examined SHALL be named once, in `scope`, and not on each of them.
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

### Requirement: The report is an addition to what a check prints

With `--report`, a command SHALL print what it prints without it, on both streams, and exit with the same code. When the report cannot be written, the command SHALL still print its whole result, say on standard error why the report is not there, and exit with 2.

A report SHALL take the place of an earlier report only. The command SHALL refuse to write it over a file that it read, by whatever path or link that file is named, and over any other file that holds something and is not a report.

#### Scenario: The report has nowhere to go

- **WHEN** the file cannot be written, or is one that the command reads
- **THEN** the result is printed, no file is changed, and the exit code is 2

##### Example: the report cannot be written

- **GIVEN** a main file with one placeholder
- **WHEN** `propositions placeholders` runs with `--report` and a path in a directory that does not exist, and then with the path of the main file
- **THEN** each run lists the placeholder, gives the reason on standard error and exits with 2, and the main file is as it was

### Requirement: The checks of order, placement, overlap and the audits give a report

These commands SHALL have `--report`: `cite-order` (rule `order:cites`), `ledger-order` without `--write` (`order:ledger`), `placement` (`placement:hypothesis` and `placement:interpretation`), `overlap` (`overlap`), `placeholders` (`placeholder:left`), `audit symbols` (`R1`) and `audit citations` (`R2` and `R2-bis`). `ledger-order` SHALL refuse `--report` together with `--write` as a wrong argument, and write nothing.

When one of them stops with 2 because a file cannot be read or used, it SHALL write a report in which each of its rules has `not_run` with the reason and `inputs` is empty, so that an earlier report is not taken for one of this run.

What each rule lists:

- `order:cites`, by proposition. A proposition without citations has nothing to compare. A retired one, one whose `location` or `cites` cannot be read, one whose location names a file outside the input tree, and one of whose citations none could be compared, is skipped. A citation is not compared when the cited id is no proposition of the ledger, is retired or has no place, and when both start on the same line. One of an id that several propositions have is compared with the first of them, and a warning says so. A forward citation is a `warning`; one that the sentence announces or that is made in the abstract is `info`, and `mode` names the file by which it is known.
- `order:ledger`, for the article. It is skipped or has a warning where a proposition has a `retired` block that is not well formed, and it has a warning for each place where several propositions start. `scope` names the retired propositions and the lines without an object, which stay behind the proposition before them, or at the head of the file.
- `placement:hypothesis` and `placement:interpretation`, by proposition. A proposition of another section than the rule's has nothing to compare. What the command prints as `NOT CHECKED` is skipped, and so is a retired proposition.
- `overlap`, by proposition. One whose text is not found as written or has no settled place is skipped, and so is one that carries `retired`. An overlap is an `error` on both propositions. `scope` names those that are not retired and were skipped, because the propositions examined were not compared with them.
- `placeholder:left`, `R1`, `R2` and `R2-bis`, for the article. A command that names a file which is not read is a warning under each. Under `R2-bis` so are a bibliography that is remote or is named without braces, an entry of a bibliography file that has no end or no key, and a citation whose key is the parameter of a macro. Under `R2` so is a citation with a note, or a parenthesis after it, that holds the parameter of a macro. `scope` names a citation-like command without keys, each placeholder in a comment, a path that is not reported because it names a bibliography, and each `\nocite{*}`, by which every entry counts as cited. Without a citation command whose keys can be read `R2` has nothing to compare, and without a cited key and an entry neither has `R2-bis`. The severity `definite` of the audits is `error`, `FYI` is `info`, and the other two are `warning`.

#### Scenario: Every line of a ledger is accounted for

- **WHEN** a command that judges propositions runs with `--report` on a ledger with retired, unreadable and repeated propositions
- **THEN** every line that holds something other than a comment is in exactly one list of each of its rules

##### Example: a run that stops

- **GIVEN** a main file that inputs a file which is not there
- **WHEN** `propositions audit citations` runs with `--report`
- **THEN** it exits with 2, and in the report `R2` and `R2-bis` have `not_run` with the reason and no units

##### Example: a note that is a macro's parameter

- **GIVEN** a main file with `\newcommand{\lem}[1]{\cite[#1]{known}}` and `\lem{Lemma~\texttt{main\_lemma}}`
- **WHEN** `propositions audit citations` runs with `--report`
- **THEN** `R2` has `article` in `examined`, with a warning that names the citation in the macro as one whose notes were not read

### Requirement: The check of replacements gives a report

`propositions revise check` SHALL have `--report`, with one rule, `ledger:replaced-by`, whose unit is the article. Its criterion is about the lists `replaced_by` of the retired propositions. The article is `examined` when a list names something or a problem was found, and has nothing to compare otherwise. Each problem that the command prints is a finding of the severity `error`. `scope` gives the number of retired propositions that have no `replaced_by`. `inputs` SHALL list the ledger and each other ledger that was read, and `mode` SHALL have `ledger-dir` when that option was given.

When the command stops with 2, the report SHALL have `not_run` with the reason.

#### Scenario: A ledger named by a replacement is part of the report

- **WHEN** a `replaced_by` names a proposition of another ledger, and that ledger changes after the run
- **THEN** the digest of that ledger in the report is not that of the file, so the report is known to be about an earlier version

##### Example: the report of the check of replacements

- **GIVEN** a ledger without a retired proposition; and one with three, of which one is replaced by a proposition of the ledger, one by a proposition of another ledger, and one has no `replaced_by`
- **WHEN** `propositions revise check --report` runs on each
- **THEN** the first report has the article under `nothing_to_compare`; the second has it under `examined` without a finding, both ledgers under `inputs`, and says in `scope` that 1 has none; and what is printed is the same with and without the option
