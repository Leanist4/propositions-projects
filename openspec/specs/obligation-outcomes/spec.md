# obligation-outcomes Specification

## Purpose

The rules that turn the reports of the checks and the verification records into the outcome of each entry of the obligations table for each unit, and the command `propositions obligations` that applies them and says whether the article is sound (issue 71).

## Requirements

### Requirement: A command computes the outcome of every entry

`propositions obligations` SHALL compute, for each entry of the obligations table and each of its units, one of the outcomes `not_applicable`, `passed`, `failed` and `unverified`, as the specification `article-obligations` defines them. It SHALL run no check and write no file. It takes:

- `--jsonl`, the ledger, and `--tex`, the main file of the manuscript;
- `--structure`, `--discourse` and `--records`, the sidecars. One that is not given is the file of the usual name beside the ledger, when it is there. `_meta.json` is the one beside the ledger. A link that leads to nothing is a file that cannot be read, not one that is missing;
- `--table`, the obligations table, which has to be given because it is a file of the plugin;
- `--report`, one or more files that checks wrote (specification `check-report`);
- `--code-root` and `--manuscript-root`, the directories that `audit code` was given;
- `--json`, to print one JSON object.

It SHALL print the reports that do not count with the reason, each entry that is `failed` or `unverified` with its units and the reasons, how many outcomes of each kind there are, and whether the article is sound. A gap is printed with the issue that owns it. While a precondition is `failed` or `unverified` the obligations are headed as not to be trusted, with their outcomes as computed. With `--json` it SHALL print every outcome of every unit, with its reasons, the findings that count for it and the records that judge them, and the digest of each file of the article that was read.

The exit code SHALL be 0 when the article is sound, 1 when it is not, and 2 when the outcomes cannot be computed: a file cannot be read, the table or a report is not in its form, or an argument is wrong. With 2 nothing is printed on standard output.

#### Scenario: An article in order is sound

- **WHEN** every entry is `passed` or `not_applicable` for every unit
- **THEN** the command says that the article is sound and exits with 0

#### Scenario: Without reports nothing passes

- **WHEN** the command is given no report and there are no verification records
- **THEN** no outcome is `passed` or `failed`, and the exit code is 1

##### Example: one entry of each outcome

- **GIVEN** an article of five propositions with an empirical ledger, reports that the commands wrote, and records of two readings by two models, where the last proposition cites an id that is not in the ledger
- **WHEN** the command runs
- **THEN** the entry on numbers is `not_applicable` for a proposition whose evidence class is `open` and `passed` for the one that is `measured`; the entry whose `check` is `ledger:R2` is `failed` for the last proposition; the entry whose `check` is `proofread:contradiction` is `passed` for the first proposition and `unverified` for the one that the last cites, whose readings are of an earlier version of the last; the entry on the works that the manuscript cites, a gap, is `unverified` with the issue 50; and the exit code is 1

### Requirement: Applicability is decided before any report is read

The units SHALL be those of the specification `article-obligations`: each proposition whose `retired` key holds no well-formed block, named as every report names it, and the article. The value of each key of `applies` SHALL be read from the ledger and the sidecars under the conditions that specification gives, the eleven on the section list among them. The first of these that fits decides:

1. A value can be read and is not in the entry's list: `not_applicable`.
2. A value cannot be read: `unverified`, with the reason. A finding on that unit is listed there, counts nowhere else and does not change the outcome.
3. The entry is a gap: `unverified`.

#### Scenario: A finding where the applicability cannot be read

- **WHEN** a proposition's `cites` is a string and the ledger validator reports each of its characters as an id that does not resolve
- **THEN** the entry on resolving ids is `unverified` for that proposition, the findings are listed under it, and the article is no unit of that entry

##### Example: ids that are not usable

- **GIVEN** a ledger in which two propositions that are not retired share an id
- **WHEN** the command runs
- **THEN** each of the two is named by its line; a finding of the ledger validator on one of them counts for that one alone; and every entry that applies by `opens` or by `section_role` is `unverified` for every proposition

### Requirement: A report counts only when it is about the article as it is

A report SHALL count when all of the following hold. Otherwise none of its rules decides anything, and the command prints the first reason.

1. Its command is one that a check of the table names, its `version` is that of the tool that reads it, because a rule of another version may have asked for less, and the run judged something.
2. Its `mode` holds nothing but these: `strict` of `validate ledger`; `lines` and `main` of `validate coverage`; `tex` of `ledger-order`; `discourse` and `structure` of `cite-order`; `latex-source-root` of `audit code`. So a run with `--partial` does not count.
3. Each file under `inputs`, found from the working directory, can be read and has the digest that the report gives.
4. These files are among them, by the place that each path leads to and not by the digest alone, because a copy with the same bytes has another bibliography and other artifacts beside it: the ledger, for every command that reads one; `_meta.json`, for `validate ledger`, when the ledger has one; the structure file and the discourse file, for `validate structure`; the structure file, for `placement`; the records, for `validate verification`; and every file of the input tree, for a command that reads the manuscript. For `audit code` the main file is enough. For `validate coverage` see the requirement on lines; a run on an included file has to name the main file with `--main`, because the locations of the ledger are taken from its directory.
5. Every other file under `inputs` is one of the article, by its place too, except for the commands that read others: `validate structure`, `validate verification`, `audit citations`, `audit code` and `revise check`. The other file of `validate structure` is the vocabulary, and SHALL be the one beside the table.
6. For `audit code`, `--code-root` was given, and the Python files and Markdown documents of the report are those that are there now. A new script changes no file that the report lists.

The rules of all reports that count are taken together: a unit is looked at when one of them has it under `examined`, or under `nothing_to_compare` in a rule whose `scope` has no phrase that begins with `not read`, and a finding of any of them counts. Nothing else of `scope` decides an outcome. What a rule left out of a unit that it examined is mostly a warning on that unit; a few rules name it in `scope` alone, such as a citation command that no keys follow beside one that was read, and there it changes no outcome.

#### Scenario: A file is changed after the runs

- **WHEN** the main file is changed after the checks ran
- **THEN** each report that lists it does not count, the entries that rest on them are `unverified`, and the entries that rest on reports of the ledger and its sidecars alone keep their outcome

#### Scenario: A run that was not given the metadata

- **WHEN** the ledger has `_meta.json` and `validate ledger` ran without `--meta`, so that its rules on the vocabularies did not run
- **THEN** that report does not count

##### Example: runs that asked for less or judged something else

- **GIVEN** reports of `validate structure --partial`, `ledger-order` without `--tex`, `placeholders` on an older copy of the manuscript, `audit citations` on a copy with the same bytes, `validate coverage` on an included file without `--main`, `cite-order` with the discourse file of another article, `audit code --fyi-min-length 30`, and one that another version of the tool wrote
- **WHEN** the command is given each
- **THEN** none counts, and the reason names the option, the file or the version

##### Example: nothing to compare, and something that was not read

- **GIVEN** a manuscript whose only citation command is a `\cite` that no keys follow, so that `audit citations` has the article under `nothing_to_compare` for `R2` and names the command in `scope`
- **WHEN** the command is given that report
- **THEN** the entry on leaked labels is `unverified` with that phrase as the reason; with no citation command at all it is `passed`

### Requirement: A check decides an entry by what it looked at and found

One table in the code SHALL say, for each mechanical check of the inventory, which command makes it and which rules of its report it is, and which entry a finding counts for when several entries name the check. Tests SHALL compare it with the checks that the obligations table names, and the ids of the rules with those in reports that the commands write.

The weight of a finding SHALL follow from its severity: `error` stands against the unit; `warning` and `info` have to be judged. The list of exceptions is closed:

- a finding of `coverage:text` has to be judged, though its severity is `error`: a finished ledger leaves some text outside every proposition;
- a finding of `records:not-refuted` stands against the unit, though its severity is `warning`: it is a verdict that someone reached, and a later record replaces it by naming it;
- an `info` of `ledger:R1` (a retired text that is gone), of `ledger:R3` (a claim type that need not be cited) and of `order:cites` (a citation that the sentence announces or that the abstract makes) lists what the criterion allows, and has no weight;
- the warning for which an entry with `on_warning: info` was reviewed is listed under that entry and has no weight. Anything else that the check reports and that counts for such an entry has to be judged.

For a unit to which the entry applies, the first of these that fits decides:

1. `failed`: a finding stands against it, or a warning was judged to be right.
2. `unverified`: a warning has not been judged, or a rule of the check did not run, skipped the unit or does not name it, or no report counts.
3. `passed`: the rules looked at the unit, and nothing is left.

A finding counts for the only entry that names its check, whether or not the entry's criterion speaks of it. For the checks that several entries name:

| Check | The finding | Counts for |
| ----- | ----------- | ---------- |
| `ledger:R1` | an error on a proposition without a well-formed `retired` block | the entry on texts |
| | any finding on a proposition with a `retired` block, well formed or not | the entry on retirements; so a text that is missing under a malformed block counts for both |
| `ledger:R3` | an error | the entry on cycles |
| | a warning | the entry on uncited propositions |
| `structure:S4` | one on a commitment of the kind `setup` | the entry on setups |
| | an error | the entry on commitments that have to be kept |
| `structure:S5` | one on the thesis, an id that names no live proposition included | the entry on the thesis |
| | one on a proposition or a record | the entry on the abstract |
| | any other | the entry on the plans |
| `audit:R2` | one of the rule `R2` | the entry on leaked labels |
| | an `info` of `R2-bis` | the entry on uncited bibliography entries |
| | any other of `R2-bis`, unless it says that something was not read | the entry on cited keys |
| `audit:R3` | one on a name that the code defines | the entry on names the documents mention |
| | any other, a document that names a label of the manuscript included | the entry on names the code defines |

A finding that no row takes, such as a warning that a part of a unit was not judged, SHALL count for every entry of its check. So SHALL a finding that begins with `not read:` or with `no name taken from`, whatever its row: a file that the check left out could hold something for each of the entries. Of `audit:R2` it counts for the entries of its rule.

Under an entry whose unit is `article`, every finding counts for the article, and every unit of the rule has to have been looked at; the entry on retirements asks about the propositions with a `retired` block alone. Under an entry whose unit is `proposition`, a finding counts for the proposition it is on. A finding on anything else (a retired proposition, a proposition to which the entry does not apply, a record, a section, a paragraph) counts for the article, which is then one more unit of that entry, and so does a unit of such a kind that the rule skipped. A problem of a paragraph that the report also has on propositions counts for these alone.

#### Scenario: A warning that nobody judged

- **WHEN** S6 warns that an announcement is taken up too late, and no record judges the warning
- **THEN** the entry is `unverified` for the proposition

#### Scenario: A rule that passed over a unit

- **WHEN** R13 lists a proposition as one it could not anchor
- **THEN** the entry on locations is `unverified` for it, with the reason that the report gives

##### Example: outcomes of the worked cases of issue 47 that need a report

| Finding | Outcome |
| ------- | ------- |
| R2 reports an id that names no proposition on a retired proposition | `failed` for the article under the entry on resolving ids, and `passed` for the propositions that cite others |
| R3 reports a cycle of two propositions; a third cites another | `failed` for the two and `passed` for the third |
| R1 does not find the text of a proposition retired as a comment environment | `failed` for the article under the entry on retirements; the proposition is no unit of the entry on texts |
| S7 warns that two arcs of a paragraph cross | `passed`, with the warning listed |
| S1 reports a record that belongs to no proposition | `failed` for the article, `passed` for each proposition |
| S5 reports that the abstract opens a commitment | `failed` for that proposition under the entry on the abstract; `passed` under the entries on the plans and on the thesis |
| S5 reports that the thesis is empty, or names no live proposition | `failed` under the entry on the thesis, `passed` under the entry on the plans |
| the ledger is not in reading order | `failed` |
| a `lean` record is `refuted` | `failed` under the entry whose check is `records:not-refuted` |
| R3 warns that nobody cites a proposition | `passed` under both entries of R3, with the warning listed under the one on uncited propositions |

##### Example: a missing text and a malformed retirement

- **GIVEN** a proposition whose text is not in the manuscript and whose `retired` is `{"since": "2026-11-01"}`, one with that block whose text is there, and one whose text is not there and whose `retired` is `null`
- **WHEN** the command runs on each with a report of `validate ledger`
- **THEN** the first fails the entry on texts and the entry on retirements; the second passes the first and leaves the second to be judged; the third fails the entry on texts and leaves the entry on retirements `passed`

### Requirement: Coverage is asked for every line of the body

The entry whose check is `coverage:text` SHALL be `passed` only when, for each file of the input tree, every line of the body that is not blank lies in a paragraph that a report which counts has under `examined` or `nothing_to_compare`. The body of the main file is what stands between `\begin{document}` and `\end{document}`; every line of another file is of the body. Several runs on parts of a file count together. An uncovered run outside the body is no finding for the entry.

What a command names that brings in a file outside the input tree (`\subfile`, `\import` and the others that `placeholders` reports) is text of the article that no run covers. While there is one, this entry and the one whose check is `ledger:R1.5` SHALL be `unverified`, with the command and its line as the reason.

#### Scenario: A run on a part of the text

- **WHEN** the coverage check ran on the first ten lines and found nothing
- **THEN** the entry is `unverified`, and the reason gives the file and the lines that no run covers

##### Example: two runs on the two parts of a file

- **GIVEN** a manuscript of one file, with a run on each half of its body, and the command for the bibliography judged by a person
- **WHEN** the command is given both reports
- **THEN** the entry is `passed`; and with a second file that the main file inputs and no run covers it is `unverified`

##### Example: a file outside the input tree

- **GIVEN** a manuscript whose main file has `\subfile{two}`, with runs that cover every line of the main file
- **WHEN** the command is given the reports
- **THEN** the entries on uncovered text and on sections without a proposition are `unverified`, and the reason names `\subfile{two}` and its line

### Requirement: A judgement settles a warning

A verification record with `judges` SHALL judge a finding when `check` is the id of the check in the obligations table and `finding` is its message. When the finding is on a proposition, `prop_id` is its id; a proposition that its id does not single out cannot be judged. When it is on anything else, `prop_id` may be any proposition.

Judgements count by the rule "Which verdict counts" of the specification `verification-records`. One that is `refuted` or `partial` stands, whoever made it, and the warning is right. Otherwise the warning is set aside when a `supported` judgement shows that it was made on the present version (each of its `inputs` is as it was read, its proposition among them, and, when the finding is on anything but a proposition, a file among them, and each file of the article that the finding names), and it is by a person (`human`), or it is by `proofread` and another one by `cross_model`, both of which name their model and the second a model that made none of the first; two names that differ in letter case, spaces and marks alone are one model. In every other case the warning has not been judged. So it is when a line of the records has an error and may hold a judgement on it, and while a `refuted` or `partial` judgement of any method is out of date and not settled in the sense of "Which verdict counts": nothing shows that what was found wrong was read again.

#### Scenario: The warning is judged to be right

- **WHEN** S6 warns and a record judges that warning `refuted`
- **THEN** the entry is `failed`, although the check only warned

##### Example: judgements that do not settle a warning

- **GIVEN** a warning of S6, and a `supported` judgement without `inputs`; on another proposition; on other words; by `proofread` alone; by `proofread` and `cross_model` of one model; by `lean`; and an `unresolved` one
- **WHEN** the command runs with each
- **THEN** the entry stays `unverified`

##### Example: a judgement of an earlier version

- **GIVEN** a warning of S6 that a person judged `refuted` with a file among the inputs that has changed since, and that the same person judges `supported` now
- **WHEN** the later judgement lists only the proposition; lists the file too, as it is now; or the earlier one was by `proofread`
- **THEN** the entry is `unverified`; `passed`; and `unverified`

### Requirement: Readings decide an entry that lists methods

For an entry that lists methods, the verdicts that count are those of these methods, on the proposition, whose `covers` holds the entry's check, by the rule "Which verdict counts". The first of these that fits decides:

1. `failed`: one of them is `refuted` or `partial`. The verdict is one on all that its reading covers, so it stands against each of those entries.
2. `unverified`: a line of the records has an error and may hold a verdict on the proposition; or the id of the proposition does not single it out; or there are no records; or one of these verdicts was `refuted` or `partial` on an earlier version and is not settled, in the sense of "Which verdict counts": no current record that carries the verdict lists everything it lists, and none names it in `supersedes`.
3. `passed`: for each of the methods there is a `supported` record that settles the check, and when both `proofread` and `cross_model` are listed, one of each by two different models.
4. `unverified` otherwise, with the reason for each method.

A `supported` record settles a check when each of its `inputs` is as it was read, the proposition among them; when, for `proofread:L4`, each id in the proposition's `cites` is among them as `cited_proposition`; when, for `proofread:E1` to `proofread:E10`, at least one `artifact` is among them and so is each file that the proposition's `artifacts` name (the path of the input ends in the path of the artifact, because the ledger does not say from which directory it writes these); when, for `proofread:E6`, `proofread:E8`, `proofread:E10` and a reading of the specification `obligation-readings`, the inputs in the table below are among them; and when, under an entry that lists both methods, it names its model and is not a `cross_model` record by the model of a first reading.

| Check | Among the inputs, besides the proposition |
| ----- | ---------------------------------------- |
| `proofread:E6`, `proofread:E8`, `proofread:E10` | the artifacts, as above; every file of the input tree, as `manuscript` |
| `proofread:contradiction` | each proposition that is in a comparison group with it, as `proposition`; every file of the input tree, as `manuscript` |
| `proofread:structure` | the structure file and the discourse file, as `sidecar`; every file of the input tree |
| `proofread:profile` | `_meta.json`, when the ledger has one, as `sidecar`; every file of the input tree |
| `proofread:data-class` | every file of the input tree |
| `proofread:interpretation` | the structure file, as `sidecar`; every file of the input tree |

A file is among the inputs when one of the named kind has the digest that the file has now. The comparison groups are those of the specification `obligation-readings`, formed from the ledger as it is and without a limit on their size. A `supported` record for `proofread:contradiction` does not settle the check for a proposition that is in no group, or of which a field that makes a group cannot be read; for one that asserts nothing, no other proposition is asked.

An entry verified by methods has no unit but its propositions. A verdict on a retired proposition, or on one to which the entry does not apply, changes no outcome of it.

#### Scenario: Records of the earlier format

- **WHEN** a proposition has a `proofread` and a `cross_model` record, both `supported` and without `covers`
- **THEN** every entry that lists the two methods is `unverified` for it

##### Example: what keeps two favourable readings from settling a check

- **GIVEN** a `proofread` and a `cross_model` record that support L1 to L5 of a proposition that cites one other
- **WHEN** the second record has no `inputs`; names the model of the first; the first names no model; the first does not name the cited proposition; or the proposition is changed afterwards
- **THEN** the entry whose check is `proofread:L4` is `unverified` each time, with that reason; and without the cited proposition among the inputs the entry whose check is `proofread:L1` is `passed`

##### Example: a refutation of an earlier version

- **GIVEN** a `proofread` record that covers E1 to E10, is `refuted` and lists a script that has changed since, and later a `proofread` and a `cross_model` record, both `supported`, by two models, on the same checks
- **WHEN** the later two list another file; list the script as it is now; or list another file, and the first of them names the refuted record in `supersedes`
- **THEN** the entry whose check is `proofread:E1` is `unverified`, `passed` and `passed`, and so is the entry whose check is `records:not-refuted`; it is `failed` in none of the three, because the refutation is not about the present version

##### Example: what a reading has to name

- **GIVEN** for each of the five readings, two `supported` records by two models that name everything the table lists, and the same with one of these inputs left out of the first
- **WHEN** the command runs with each
- **THEN** the entry is `passed` with both complete, and otherwise `unverified` with a reason that gives the file or the proposition that is not named; and with a second file that the main file inputs, records that name the main file alone settle nothing

##### Example: an artifact that a reading left out

- **GIVEN** a proposition whose `artifacts` name `code/fit.py` and `table.csv`, and two favourable readings of E1 to E10 that list the script alone
- **WHEN** the command runs
- **THEN** the entry whose check is `proofread:E1` is `unverified`, and the reason names `table.csv`; without `table.csv` among the artifacts it is `passed`

##### Example: a layer that is read across the manuscript

- **GIVEN** a `proofread` and a `cross_model` record by two models that support E1 to E10 of a proposition
- **WHEN** both list the script it rests on; or both list the script and the one file of the manuscript
- **THEN** the entries whose checks are `proofread:E6`, `proofread:E8` and `proofread:E10` are `unverified`, with the file of the manuscript in the reason, and then `passed`; the entry whose check is `proofread:E1` is `passed` both times

##### Example: a contradiction that was not looked for everywhere

- **GIVEN** two `supported` records for `proofread:contradiction` that name every proposition in a group with the one they are about
- **WHEN** a proposition that lists the same object is added; or 25 that share another object with it; or its citations are taken away, so that it is in no group; or its `introduces` is a string
- **THEN** the entry is `unverified` each time, and `passed` for a proposition that asserts nothing

### Requirement: The table is read strictly

The command SHALL read the table with a reader of its own that takes the form `catalog/obligations.yaml` has and refuses any other line, with its number: an entry's keys after four spaces, the keys of `applies` after six, and as values one line of text, a list of words in brackets, a whole number or `true`. The reader of the vocabulary of moves is the same one, without the last four.

It SHALL refuse, with exit code 2 and the id of the entry, a table that it could read in a wrong way: a key, class, unit, method, key of `applies` or value of a vocabulary that it does not know; an owner on an entry that is no gap, or none on one that is; a check that it does not know; several entries of one check that are not those for which it can tell the findings apart; and `on_warning: info` on an entry for which it does not know the warning that was reviewed.

#### Scenario: A new check in the table and not in the command

- **WHEN** an entry names a check that is not in the table of the code
- **THEN** the command exits with 2 and names the entry and the check, and does not report the entry as `unverified`

##### Example: the shipped table in both readers

- **GIVEN** `plugins/propositions/catalog/obligations.yaml`
- **WHEN** the command's reader and PyYAML read it
- **THEN** both give the same data
