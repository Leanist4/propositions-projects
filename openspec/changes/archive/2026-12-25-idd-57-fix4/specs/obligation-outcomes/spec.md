## MODIFIED Requirements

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
