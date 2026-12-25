## ADDED Requirements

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
