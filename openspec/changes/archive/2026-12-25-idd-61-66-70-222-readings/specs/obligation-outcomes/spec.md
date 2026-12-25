## MODIFIED Requirements

### Requirement: A command computes the outcome of every entry

`propositions obligations` SHALL compute, for each entry of the obligations table and each of its units, one of the outcomes `not_applicable`, `passed`, `failed` and `unverified`, as the specification `article-obligations` defines them. It SHALL run no check and write no file. It takes:

- `--jsonl`, the ledger, and `--tex`, the main file of the manuscript;
- `--structure`, `--discourse` and `--records`, the sidecars. One that is not given is the file of the usual name beside the ledger, when it is there. `_meta.json` is the one beside the ledger;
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

### Requirement: Readings decide an entry that lists methods

For an entry that lists methods, the verdicts that count are those of these methods, on the proposition, whose `covers` holds the entry's check, by the rule "Which verdict counts". The first of these that fits decides:

1. `failed`: one of them is `refuted` or `partial`. The verdict is one on all that its reading covers, so it stands against each of those entries.
2. `unverified`: a line of the records has an error and may hold a verdict on the proposition; or the id of the proposition does not single it out; or there are no records; or one of these verdicts was `refuted` or `partial` on an earlier version and is not settled, in the sense of "Which verdict counts": no current record that carries the verdict lists everything it lists, and none names it in `supersedes`.
3. `passed`: for each of the methods there is a `supported` record that settles the check, and when both `proofread` and `cross_model` are listed, one of each by two different models.
4. `unverified` otherwise, with the reason for each method.

A `supported` record settles a check when each of its `inputs` is as it was read, the proposition among them; when, for `proofread:L4`, each id in the proposition's `cites` is among them as `cited_proposition`; when, for `proofread:E1` to `proofread:E7`, at least one `artifact` is among them; when, for a reading of the specification `obligation-readings`, the inputs in the table below are among them; and when, under an entry that lists both methods, it names its model and is not a `cross_model` record by the model of a first reading.

| Check | Among the inputs, besides the proposition |
| ----- | ---------------------------------------- |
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

- **GIVEN** a `proofread` record that covers E1 to E7, is `refuted` and lists a script that has changed since, and later a `proofread` and a `cross_model` record, both `supported`, by two models, on the same checks
- **WHEN** the later two list another file; list the script as it is now; or list another file, and the first of them names the refuted record in `supersedes`
- **THEN** the entry whose check is `proofread:E1` is `unverified`, `passed` and `passed`, and so is the entry whose check is `records:not-refuted`; it is `failed` in none of the three, because the refutation is not about the present version

##### Example: what a reading has to name

- **GIVEN** for each of the five readings, two `supported` records by two models that name everything the table lists, and the same with one of these inputs left out of the first
- **WHEN** the command runs with each
- **THEN** the entry is `passed` with both complete, and otherwise `unverified` with a reason that gives the file or the proposition that is not named; and with a second file that the main file inputs, records that name the main file alone settle nothing

##### Example: a contradiction that was not looked for everywhere

- **GIVEN** two `supported` records for `proofread:contradiction` that name every proposition in a group with the one they are about
- **WHEN** a proposition that lists the same object is added; or 25 that share another object with it; or its citations are taken away, so that it is in no group; or its `introduces` is a string
- **THEN** the entry is `unverified` each time, and `passed` for a proposition that asserts nothing
