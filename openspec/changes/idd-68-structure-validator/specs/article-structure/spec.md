## ADDED Requirements

### Requirement: The Swift command and the Python validator answer alike

The checks S1 to S9 are written twice until the plugin calls a published binary that has them: in `plugins/propositions/scripts/validate-structure.py`, which the skills run and other scripts load, and in the command `propositions validate structure` of the Swift package. The command SHALL take the options `--jsonl`, `--structure`, `--discourse`, `--vocabulary`, `--partial` and `--format text|json` with the meaning they have in the Python, and for the same files the two SHALL print the same bytes on standard output and on standard error and exit with the same code. A test SHALL run both on the same cases and compare them. The Python validator takes no new feature; a bug fixed in one is fixed in the other in the same change.

These are the differences, and the list is closed:

1. For a file or a line that is not JSON, the Swift command does not add the parser's own words, and the line it names in `structure.json` is the one where its own reading stops.
2. `NaN`, `Infinity`, an escaped surrogate that has no partner, a value nested more than 512 deep and a number whose exponent has more than 15 digits are not JSON for the Swift command. A whole number may have any count of digits; the Python stops at more than 4,300.
3. Where the Python stops with a traceback and the exit code 1, the Swift command says what it cannot read and exits with 2: a file that is not UTF-8 or that may not be read, an `id` in the ledger that is a list or an object, and a `cites` that is a number other than 0 or `true`. An `also` that is such a value is a finding of S2 for it, and the other rules run.
4. When a record has a `move` or a paragraph has a `type`, the Swift command needs `--vocabulary` and exits with 2 without it: the vocabulary is a file of the plugin, and the command is not. It needs no PyYAML.
5. The Swift command reads a vocabulary in the form of `catalog/vocabulary.yaml` only: comments on lines of their own; `moves:` and `paragraph_types:` at the start of a line, alone or with `[]`; below them entries whose first key stands after `  - ` and whose other keys stand after four spaces; a value on one line, in quotes when YAML would give it another meaning. It SHALL refuse anything else with the number of the line and exit with 2, also where YAML would read it, and a key written twice in one entry among it.
6. The words of the help and of a message about a wrong argument differ, and an option of the Swift command cannot be shortened. The value of an option that begins with `-` and is a negative number, as in `--jsonl -5`, or holds a space, is the name of a file for the Python; the Swift command exits with 2. Both take `--jsonl=-5`.
7. Each follows the version of Unicode it was built with, so a character added to Unicode later than one of them can be written in a message in two ways.

#### Scenario: A change to one validator

- **WHEN** a change alters what one of the two prints for a case of the test and leaves the other as it was
- **THEN** the test fails

##### Example: the two validators print the same

- **GIVEN** three propositions A, B and C in one paragraph, where the record of B hangs on A by `Consequence`, the record of C is missing, and a record names `stray`
- **WHEN** both validators run on them
- **THEN** both print `[FAIL] S1 records-cover-ledger (2 problem(s))` and `[FAIL] S2 paragraph-trees (1 problem(s))` with the same lines below them, and exit with 1

##### Example: the two validators on generated articles

- **GIVEN** 250 articles made from fixed seeds, each with none, a few or many of these faults: rows retired or sharing an id, records missing, extra, repeated or out of order, and a value of the wrong type or outside the vocabulary in any field that a rule reads
- **WHEN** both validators run on each, with `--format text` and with `--format json`
- **THEN** they print the same bytes and exit with the same code, and the cases reach each of the nine rules and each of the three exit codes

##### Example: where the two validators differ

- **GIVEN** a `structure.json` with the lines `{`, ` "a": 1`, and ` "b": 2}`
- **WHEN** the Swift command runs on it
- **THEN** it prints nothing on standard output, says `error: structure.json: invalid JSON at line 3` on standard error, and exits with 2

---
### Requirement: The report names what each structure rule examined

With `--report <file>` the command `propositions validate structure` SHALL write a JSON file and print what it prints without the option. The file SHALL hold the command, the version, the mode (`"partial": "true"` for a run with `--partial`, and nothing for one without), the path and the SHA-256 of every file that was read, the vocabulary included when it was, and the blocks of the rules. A block SHALL name its rule, the kind of its units and the units in three lists: `examined`, `nothing_to_compare`, for a unit of which the rule asks nothing, and `skipped`, each with the reason; and the findings, each on an examined unit, with severity and message. Every unit of the input SHALL be in exactly one list of each block of its kind. A block that could not be judged for any unit SHALL say why in `not_run` and name no unit.

The blocks SHALL be these, in this order: S1 by proposition and record; S2 by proposition, record and paragraph; S3 and S4 by proposition and record; S5 by article, section, paragraph, proposition and record; S6 by proposition and record; S7 by proposition, record and paragraph; S8 by proposition and record; S9 by proposition, record and paragraph. The propositions are the rows of the ledger, the retired ones included. The records are those of `discourse.jsonl` that belong to no live proposition; every other record is judged with its proposition. A proposition is named by its id; a row whose id is not a string or is empty, or that another live row has too, or, for a retired row, any other row, SHALL be named `ledger line <n>`. A record is named `discourse line <n>`. A section or a paragraph is named by its id, or, when the id is not a string, is empty or is used twice, `section <n>` or `paragraph <n>` by its place in the list.

A unit with a finding is examined. A unit without one SHALL be in `skipped` when a part of what the rule asks of it was passed over, so that `examined` without a finding says that the rule holds for the unit. These are the parts that a rule passes over:

- every rule: a row with a `retired` key, and the reason says when that key does not hold a well-formed block; a row whose id a later live row has, because the records are taken to be of that row; every rule but S1: a proposition without a record;
- S2: a proposition and a paragraph whose paragraph has a proposition without a record, with a head that is not usable or with a head that is still `pending`; a paragraph without a root that `--partial` accepts; a proposition with several records, of which only the last is in the tree; every proposition when the paragraph plan is invalid; a record of no live proposition;
- S3: a proposition that discharges a commitment that only a record of no live proposition opens;
- S4 and S6: a proposition whose `opens` is not a list, has an item without a valid id and kind, or opens an id that is used before; one whose commitment is discharged only by records of no live proposition; for S6 also an announcement that is never discharged; S6 did not run when the section plan is invalid;
- S5: a section or a paragraph without a finding in a list that another entry makes unusable, or in an article whose other list is unusable; one in a section that has a paragraph with a head that is not usable, because that paragraph is counted as a root; a proposition when the section plan is invalid, and one of the abstract whose `opens` is not a list or holds no object;
- S7: a proposition whose head is `pending` or not usable, one with several records, and one in whose paragraph another arc is not known; the same for paragraphs; S7 did not run when the paragraph plan is invalid;
- S8: a proposition whose head, or a target of its `also`, is joined by `basis` and names no live proposition, one with a relation outside the vocabulary or an `also` that is not a list, and one whose id a later row of the ledger has, because the `cites` of that row were compared.

A problem of a paragraph's tree (its count of roots, a cycle) SHALL be a finding of the paragraph and of each of its propositions; one of a section's tree, of the section and of each of its paragraphs; a crossing, of both arcs; and every problem of `structure.json`, of the article as well. An open commitment and an empty thesis in a run with `--partial` are findings of the severity `info`. The two printed lines that say that S2 or S6 was not evaluated are no findings: the report says it by `skipped` and `not_run`.

The command SHALL write no report when it exits with 2 for a reason of the input, and SHALL refuse, with exit code 2, to write the report over a file it has read.

#### Scenario: A rule passes over a unit in silence

- **WHEN** a rule leaves a unit unexamined and the validator prints nothing about it
- **THEN** the report has the unit in `skipped` of that rule with the reason

##### Example: every unit is in one list

- **GIVEN** the 250 generated articles
- **WHEN** the command runs on each with `--report`
- **THEN** in every block the three lists together name as many different units as the files hold, every finding is on an examined unit, and every printed problem of a rule is a finding of one of its blocks

##### Example: rows that the rules pass over

- **GIVEN** four rows on the ledger lines 3 to 6, where line 5 has the id of line 4, and `discourse.jsonl` has a record for each of the three ids
- **WHEN** the command runs without `--partial` and with `--report`
- **THEN** all nine rules are marked PASS and the exit code is 0, and the report has `ledger line 4` in `skipped` of every rule with the reason `ledger line 5 has its id again, and the records are taken to be of that line`

##### Example: a head that is still pending

- **GIVEN** a draft whose last paragraph is the propositions 3 to 5, where 4 has the head `pending`
- **WHEN** the command runs with `--partial` and `--report`
- **THEN** the exit code is 0, the mode is `"partial": "true"`, and S2 has 4 in `skipped` because `its head is `pending`, which --partial accepts`, and 3 and 5 because the head of #4 is still pending

##### Example: a paragraph that is no tree

- **GIVEN** a paragraph of the propositions 1 to 3, where 2 hangs on 3 and 3 on 2, and one of 7 to 9, where the head of 8 names nothing
- **WHEN** the command runs with `--report`
- **THEN** S2 has the cycle as a finding of 1, 2 and 3, and has 7 in `skipped` because #8 of its paragraph has a head that is not usable

##### Example: plans that are not usable

- **GIVEN** two sections, of which the second has the role `x`
- **WHEN** the command runs with `--report`
- **THEN** S5 has the second section in `examined` with a finding and the first in `skipped`, because its parent and its paragraphs were not judged, and S6 says in `not_run` that the section plan is invalid

##### Example: basis edges that are not compared

- **GIVEN** a record whose `also` holds an entry with the relation `basis` and a `to` that names nothing, and one without any `basis` relation
- **WHEN** the command runs with `--report`
- **THEN** S8 has the first in `skipped` and the second in `nothing_to_compare`
