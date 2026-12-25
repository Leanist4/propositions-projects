## MODIFIED Requirements

### Requirement: Each entry has one of four outcomes for a unit

`plugins/propositions/docs/OBLIGATIONS.md` SHALL define the outcome of an entry for one unit as exactly one of four:

- `not_applicable`: the entry does not apply to the unit;
- `passed`: the entry applies to the unit and is settled in the unit's favour;
- `failed`: the entry applies to the unit and is settled against it;
- `unverified`: none of the other three is established.

What settles an entry in a unit's favour or against it, that is, what the entry's check has to report or its verification records have to hold, is in the specification `obligation-outcomes`, with the command that computes it.

This capability fixes seven points that those rules have to keep:

1. `unverified` is what remains: whenever none of the other three outcomes is established, the outcome is `unverified`.
2. `passed` needs the entry's check to have examined the unit. `passed` SHALL NOT be presented as proof that the criterion holds: a check can be weaker than the criterion it serves, and that difference is corrected in the check, not by rewording the criterion to follow the code.
3. `failed` needs a finding of the entry's check, or a record of one of its methods, that stands against the unit. Where there is none, the outcome is not `failed`.
4. Under `on_warning: info`, the warning that the entry was reviewed for is no reason against `passed` and no reason for `failed`.
5. Under `on_warning: judge`, a warning that nobody has judged keeps the unit from `passed`.
6. A `supported` record counts only for the checks that its reading performed.
7. With the released tools no outcome is `passed`, because nothing shows that a check examined a unit: no released mechanical check reports which units it examined (issue 68; the report is that of the specification `check-report`, and comes with a later binary), and the verification records that the released tools write do not show which reading produced them or which version they read (issue 62 gives the format the fields for both).

Three outcomes follow from the data file and from the manuscript's ledger and sidecars alone. The first of these rules that fits decides:

1. A value that `applies` needs can be read for the unit and is not in the entry's list: `not_applicable`.
2. A value that `applies` needs cannot be read for the unit: `unverified`.
3. `check` is `gap`: `unverified`.

Rule 2 is a consequence of the definitions: when the value cannot be read, whether the entry applies to the unit is not established, so none of the other three outcomes is. It holds also when a check printed something about the unit.

For every other entry and unit the outcome is `passed`, `failed` or `unverified`, and the specification `obligation-outcomes` says which.

The table below holds what follows from the data file and the document alone. An independent reader decided its cases; the cases, the reader's answers and the commit they were decided against are recorded on issue 47.

#### Scenario: A reader derives the same outcome from the rules

- **WHEN** a reader who has only the data file and the document is given an entry and a unit with its fields
- **THEN** the reader reaches the outcome in the table below

| Entry | Unit | Outcome |
| ----- | ---- | ------- |
| the entry whose `check` is `proofread:E1` | a proposition in a ledger with the default profile | `not_applicable` |
| the entry whose `check` is `proofread:E1` | a proposition whose `evidence_class` is `external`, in a ledger with the empirical profile | `not_applicable` |
| the entry whose `check` is `proofread:E1` | a proposition of a ledger with the empirical profile whose ledger entry has no `evidence_class` | `unverified` |
| the entry whose `check` is `proofread:E1` | a proposition of a ledger with the default profile whose ledger entry has no `evidence_class` | `not_applicable` |
| the entry whose `check` is `proofread:E1` | a proposition of a ledger with the empirical profile whose `evidence_class` is `null` | `unverified` |
| the entry whose `check` is `proofread:E1` | a proposition of a ledger with the empirical profile whose `evidence_class` is the string `Measured` | `unverified` |
| the entry whose `check` is `proofread:E1` | a proposition whose `evidence_class` is `measured`, in a ledger whose `_meta.json` cannot be parsed | `unverified` |
| `dependence.cites-backward` | a proposition whose `cites` list is empty | `not_applicable` |
| the entry whose `check` is `ledger:R2` | a proposition whose `cites` field is `null` | `unverified` |
| the entry whose `check` is `ledger:R2` | a proposition whose `cites` field is the string `abc`; the ledger validator reported an id that does not resolve for each character | `unverified` |
| the entry whose `check` is `structure:S6` | a proposition whose one record in the discourse sidecar has an empty `opens` list | `not_applicable` |
| the entry whose `check` is `structure:S6` | a proposition whose one record in the discourse sidecar has no `opens` key; `structure.json` is missing | `not_applicable` |
| the entry whose `check` is `structure:S6` | a proposition with two records in the discourse sidecar | `unverified` |
| `placement.method-does-not-interpret` | a proposition with no record in the discourse sidecar; the section list is usable and places it in a section whose role is `results` | `not_applicable` |
| `placement.method-does-not-interpret` | a proposition in a section whose role is `results`; another section's `parent` names a later section, and S5 reports nothing else | `not_applicable` |
| `placement.method-does-not-interpret` | a proposition of a manuscript in which one section's `first_prop` names a proposition whose ledger entry carries a `retired` key | `unverified` |
| `truth.cited-work-agrees` | a proposition of a ledger with the default profile | `unverified` |

#### Scenario: Nothing passes without a report

- **WHEN** an entry whose `check` is not `gap` applies to a unit, and no check wrote a report, as no released one does
- **THEN** its outcome for that unit is never `passed`, and the document says what has to be released before it can be

#### Scenario: A gap is unverified wherever it applies

- **WHEN** an entry has `check: gap` and a unit satisfies its `applies`
- **THEN** the outcome is `unverified`

---
### Requirement: An article is sound only when every applicable entry passes

`plugins/propositions/docs/OBLIGATIONS.md` SHALL define a sound article as one for which every entry has the outcome `passed` or `not_applicable` for every unit, and SHALL add no condition outside the table. A verdict against a proposition from a method that no entry lists SHALL count through an entry of its own, `truth.not-refuted`, which states that no verdict on the proposition that counts now, of any method and any reading, is `refuted` or `partial`; its check is `records:not-refuted`, and the specification `verification-records` says which verdict counts. The document SHALL state that an `unverified` outcome counts against soundness in the same way as `failed`, and that while any precondition entry is `failed` or `unverified` the outcomes of obligation entries are not to be trusted until the ledger, sidecars or records are corrected; those outcomes are left as computed. It SHALL state what a report names: for each outcome that is `failed` or `unverified`, the entry and the unit, and for a gap the issue in its `owner`. A report names a proposition by its id, and by its line in the ledger when the proposition has no id that is a non-empty string or shares its id with another proposition that is not retired. What else the command prints is in the specification `obligation-outcomes`.

Where it defines the word, the document SHALL state what the word does not promise: that the article is interesting, or that its argument persuades. It SHALL say that this explains the definition and is no condition outside the table. It SHALL state that the table does not record how much the argument rests on a proposition and that no entry changes with it, with the reason: passing every entry would then mean something else in every article, and an order of work can be computed from data that exists.

The document SHALL state that no article is sound yet and SHALL list the four reasons with the issue that owns each: entries whose `check` is `gap`, each owned by the issue in its `owner`; released checks that do not report which units they examined (issue 68, which takes in issue 63): the commands that do, by the specification `check-report`, are not released; verification records that do not say what they cover: the format has the fields, and one for the judgment of a warning under `on_warning: judge` (issue 62), and no released tool writes them; and `cross_model` records, which no tool produces yet (issue 21). It SHALL state that the command that computes an outcome from what the checks report (issue 71) is not released either, and name the three rules that cannot settle their entry for some articles: R9 on a manuscript without a labelled theorem-like environment, the check on the profile of a ledger without `_meta.json`, and R7, R11 and R12 under a schema version below 1.2.

It SHALL also state how the audit's code pass runs on a manuscript that has no analysis code: on an empty directory, as the capability `manuscript-audit` requires. It SHALL state that the pass reads only `.py` files, so that for a manuscript with analysis code in other files the entries that the pass verifies are unverified. The commands of the `propositions` command-line tool are released for macOS only; where the pinned binary is not there, the checks that need it do not run, and the entries they verify are unverified.

It SHALL state one limit of what the table reaches. Numbers are compared with artifacts only in a ledger with the empirical profile. No entry compares the numbers of a manuscript whose ledger has the default profile with an artifact; that is the scope the maintainer accepted on 2026-11-13. Whether a ledger's profile fits its manuscript is a precondition that has no check yet (issue 70).

The command `propositions obligations` computes soundness by this definition. The guard checks that the document names the four outcomes and the issues that own the reasons no article is sound yet, and that it makes the two statements about the code pass.

#### Scenario: A gap keeps an article from being sound

- **WHEN** one proposition is `unverified` under `dependence.symbols-introduced`, a gap whose `owner` is 55
- **THEN** the article is not sound, and a report names that entry, that proposition and issue 55

#### Scenario: A sound article need not be interesting

- **WHEN** every entry is `passed` or `not_applicable` for every unit, and a reader finds the article neither interesting nor persuasive
- **THEN** the article is sound, and the reader's finding is no failed entry

#### Scenario: A proposition that the argument rests on is asked the same

- **WHEN** an entry applies to two propositions, one that many others depend on and one that none does
- **THEN** the entry has the same criterion and the same `verified_by` for both

#### Scenario: A verdict from a method that no entry lists counts inside the table

- **WHEN** the latest `lean` record for one proposition is `refuted` and no entry lists `lean` in `verified_by`
- **THEN** the verdict counts under `truth.not-refuted`, whose check `records:not-refuted` reports the proposition, and under no condition outside the table

#### Scenario: A failed precondition is corrected first

- **WHEN** `index.text-in-manuscript` is `failed` for one proposition
- **THEN** the article is not sound, and the outcomes of the obligation entries are marked as not to be trusted

#### Scenario: A proposition without an id of its own is named by its line

- **WHEN** two propositions that are not retired share an id and an entry is `unverified` for each of them
- **THEN** a report names each of the two by its line in the ledger

---
### Requirement: The explanatory document describes the table without restating it

`plugins/propositions/docs/OBLIGATIONS.md` SHALL describe the keys of the data file, the two classes and how to tell them apart, the eight groups and their axioms (and why `motivation` is a group of its own rather than part of `placement`), how applicability is stated and the cases in which a value cannot be read, which checks count as implemented and why the excluded ones are excluded, what the fields of a gap mean, which entries need an external source and why that mark is a key of its own, the two values of `on_warning`, that `info` covers only the warning an entry was reviewed for and that a unit can pass one of the four `info` entries while its criterion does not hold, the four outcomes, the seven points that the outcome rules have to keep, the three outcomes that the table decides by itself, as rules of which the first that fits decides, and that the second of them holds also when a check printed something about the unit, how the outcomes are computed: the runs that are needed, when a report counts, and what a finding, a judgment and a reading do; why no entry passes yet, soundness, the reasons no article is sound yet, how to add or change an entry, why the seventh kind of the premise check of an outline does not fill the entry of the group `motivation` (it reads a plan, and a verdict on a proposition of the ledger needs a reading of the text whose records cover a check of that entry), and how the kinds of finding of `propositions:flow-reader` stand to the groups. It SHALL NOT list the entries: it SHALL mention at most two entry ids, as examples.

The specification `obligation-outcomes` holds the rules in full; the document gives them in short and points there. No executable check for this list beyond what the guard requirement names. A search for a phrase shows that a sentence is present and not that the document explains the thing, and no such search is written for the rest of the list. An independent reader decides cases about outcomes and about the scope of the table from the data file and the document alone; the cases, the reader's answers and the commit they were decided against are recorded on issue 47. What the list asks beyond those cases is checked by review only.

`plugins/propositions/docs/VERIFICATION.md` SHALL say that its description of a `supported` proofread record is of the derivation walk, that a record does not say which walk produced it, and that its rule of taking each method's latest record is for the disagreement warning only. For how a record counts toward an article being sound it SHALL point to `OBLIGATIONS.md` and state no rule of its own. It SHALL NOT change the record format. The guard checks for the three phrases that carry these statements: `derivation walk`, `for this warning only` and `OBLIGATIONS.md`.

#### Scenario: A copy of the table in the document is refused

- **WHEN** the document mentions three or more entry ids of the data file
- **THEN** the guard fails and its message gives the number found

##### Example: a document that names three entries

- **GIVEN** a table with three entries and a document whose text contains the ids of all three
- **WHEN** the document check runs
- **THEN** it reports a problem that gives the number 3

##### Example: a verification document without the pointer

- **GIVEN** the text of a verification document that names neither `OBLIGATIONS.md` nor the derivation walk
- **WHEN** the check on that document runs
- **THEN** it reports a problem for each missing phrase, and one of them names `OBLIGATIONS.md`

#### Scenario: The document says why a defined layer is a gap

- **WHEN** a reader looks up why the proofread layer E9 is a gap
- **THEN** the document says that the walk of the proofread skill does not list E8, E9 and E10, so a verdict does not show that they were read
