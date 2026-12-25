## MODIFIED Requirements

### Requirement: Entries are preconditions or obligations

`class` SHALL be `precondition` or `obligation`. There is no third class.

- A `precondition` entry is one whose failure is corrected in the ledger, a structure sidecar or the verification records.
- An `obligation` entry is one whose failure is corrected in the manuscript, or needs a decision by the author. For this rule the manuscript includes the repository's documents and analysis code that the audit's code pass compares.

The class SHALL be written on each entry. It SHALL NOT be derived from which tool runs the check. When one check covers both a precondition and an obligation, the file SHALL hold one entry for each, naming the same check. The `id` prefix SHALL be `index` for a precondition and the group id for an obligation.

A finding that the maintainer has reviewed as information only (crossing arcs under S7, a proposition that no other cites and whose claim type the orphan check does not exempt under R3, a code symbol that the documents never mention under the audit's R3, and a bibliography entry that is never cited under the audit's R2) SHALL have its own entry with one of the two classes, chosen by what would be corrected if the finding were acted on, and `on_warning: info`.

The table SHALL hold the precondition `index.structure-faithful`, which states that the structure sidecars record what each proposition does in the manuscript: the commitments it opens and discharges, its head and relation, the role of its section, and whether it states the thesis. Its check is `proofread:structure`, a reading (specification `obligation-readings`). Without it, an entry that applies by `opens` or by `section_role` is decided from annotations that nothing has compared with the text.

The table SHALL hold the precondition `index.profile-fits-manuscript`, which states that the ledger's profile fits the manuscript: it is empirical when the manuscript reports data. The profile belongs to the ledger and a verification record is about one proposition, so the entry SHALL be decided for each proposition of a ledger with the default profile: that it reports no number and no result from the manuscript's own data. The profile fits when that holds for all of them. A ledger with the empirical profile is not asked, because no entry is passed over when its manuscript reports no data. The check is `proofread:profile`, a reading. Without it, an entry that applies by `profile` is decided from a declaration that nothing has compared with the manuscript.

#### Scenario: One check is split by what gets corrected

- **WHEN** the entries whose `check` is `structure:S5` are listed
- **THEN** one of them is an obligation stating that the article states its thesis, and another is a precondition stating that the section and paragraph plans are well formed

#### Scenario: The fidelity of the sidecars is a precondition

- **WHEN** the entry `index.structure-faithful` is read
- **THEN** it is a precondition decided for each proposition, whose `check` is `proofread:structure`

#### Scenario: The fit of the profile is a precondition

- **WHEN** the entry `index.profile-fits-manuscript` is read
- **THEN** it is a precondition decided for each proposition of a ledger with the default profile, whose `check` is `proofread:profile`

#### Scenario: A third class is refused

- **WHEN** an entry has `class: information`
- **THEN** the guard fails and its message names the entry id and `information`

##### Example: the two entries for the citation graph

- **GIVEN** the ledger validator reports a cycle in `cites` as an error and an uncited proposition as a warning, both under R3
- **WHEN** the entries whose `check` is `ledger:R3` are listed
- **THEN** there are at least two: an obligation in the group `dependence` stating that citations form no cycle, with `on_warning: judge`, and an entry for the uncited proposition with `on_warning: info`

---
### Requirement: Applicability is a list of field values

`applies` is optional. When present it SHALL be a mapping whose keys come from this closed set: `profile`, `claim_type`, `evidence_class`, `cites`, `opens`, `section_role`. Each value SHALL be a non-empty list. A proposition satisfies `applies` when, for every key present, its own value is in the list:

- `profile`: the profile of its ledger;
- `claim_type`, `evidence_class`: its fields in the ledger;
- `cites`: `present` when its `cites` list is not empty, otherwise `absent`; an id in the list that names no proposition still makes it `present`;
- `opens`: it opens at least one commitment of a listed kind;
- `section_role`: the role of the section that contains it.

When the value a key needs cannot be read for a unit, the entry SHALL be `unverified` for that unit and not `not_applicable`, unless another key whose value can be read already rules the unit out. A value is read from the ledger and the sidecars themselves: no run of a validator is needed to read it, and a run that was not given a file, or that stopped before it reported anything, changes nothing about what can be read. A value can be read only under the conditions below; in every other case it cannot be read, and a condition that cannot be established counts as not holding. In these conditions a proposition is live when its ledger entry carries no `retired` key, which is the structure validator's test and is narrower than the test for a unit; and the ledger's ids are usable when each line of the ledger is a JSON object, apart from a line that is empty or starts with `//` once the white space around it is removed; every proposition in the ledger, retired or not, has an `id` that is a non-empty string, where a line that holds the `id` key twice is read with the last value, as the validators read it; and no two live propositions share an id. Two propositions that share an id leave the ids usable when at most one of them is live.

- `profile`: the ledger has no `_meta.json`, or its `_meta.json` is a JSON object without a `profile` key, and the profile is then `default`; or its `_meta.json` is a JSON object with a `profile` that the ledger validator accepts, and the profile is then the one declared. The validator rejects a `profile` key that holds `null`, a name that is not one of its profiles, and a profile declared under a schema version that does not allow one; in all three the profile cannot be read.
- `claim_type`, `evidence_class`: the field holds a value of its vocabulary for the ledger's profile; when the profile cannot be read, a value of the vocabulary of either profile can be read. A field that is left out, one that holds `null` and a misspelled value cannot be read. From schema version 1.10 on, `SCHEMA.md` requires `claim_type`, and `evidence_class` unless the `claim_type` is `connective`, `reference`, `scope_qualifier` or `commentary`; `propositions validate ledger` reports a proposition of such a ledger that leaves one out, and the Python validator reports none. Whatever the version is, a field that is left out cannot be read.
- `cites`: the field is absent, which reads as `absent`, or it holds a list.
- `opens`: all of these hold: the ledger's ids are usable; the proposition is live; the discourse sidecar exists and each of its lines that is not blank is a JSON object; exactly one of its records names the proposition; and that record has no `opens` key, or its `opens` is a list in which every item is an object whose `id` and `kind` the structure validator both accepts. The value is the kinds in that list: a record without `opens`, or with an empty list, opens nothing, and that is a value. Whether the commitments are otherwise in order, for instance an id opened twice or a commitment opened inside the abstract, is asked by other entries and does not change what is read.
- `section_role`: all of these hold: the ledger's ids are usable; the proposition is live; `structure.json` can be parsed as a JSON object and carries the structure version that the structure validator reads; and its section list is usable. The section of a proposition follows from the list and the ledger's order, so a discourse record is not needed to read `section_role`.

The section list is unusable exactly when one of these eleven holds, which are the errors that the structure validator reports under S5 about the list itself: `sections` is not a non-empty list; an item is not an object; an item's `id` is not a non-empty string; two items share an id; an item's `heading` is not a string, or is empty or holds only white space; an item's `role` is not a value of the vocabulary; an item's `first_prop` is not the id of a live proposition; an item with the role `abstract` is not the first item; an item's `first_prop` does not come after the `first_prop` of the item before it in the ledger's order; the ledger has no live proposition; the first item's `first_prop` is not the first live proposition. Nothing else that the structure validator reports under S5 makes the section list unusable: an error about the thesis, about a section's `parent`, about a commitment opened inside the abstract or about the paragraph plan.

An entry without `applies` applies to every unit. An entry with `unit: article` SHALL use no key other than `profile`, and for the article `profile` is the profile of the manuscript's ledger. The file SHALL have no other way to state applicability: no negation and no alternative between keys. Every listed value SHALL belong to the vocabulary of its field: the accepted profiles and the claim types and evidence classes of every profile in the ledger validator, and the commitment kinds and section roles in the structure validator. The relation of a record SHALL NOT be a key: the root of a paragraph has none, and no entry's requirement differs by the relation of the other records except that a `basis` edge needs a citation, which one entry asks of every proposition. The move and the paragraph type SHALL NOT be keys: the sidecars leave them optional, so an unannotated proposition would be treated as not applicable. `opens` is optional too and is a key, which is why the table holds the precondition `index.structure-faithful`.

Every entry whose `check` is one of `proofread:E1` to `proofread:E7`, and each of the three entries whose `owner` is 57, SHALL have `applies` with exactly two keys: `profile: [empirical]` and `evidence_class: [measured, tested, descriptive, not_computable]`. Those four classes mark a claim made about data. The proofread skill says that its layers E1 to E8 do not apply to an `external` proposition, which has no artifact to re-run, and the table gives the entries for E9 and E10 the same limit. `not_computable` is one of the four because it marks a quantity the data cannot produce, which the entry for E2 is there to fail. Without the `profile` key, a proposition of a ledger with the default profile that leaves `evidence_class` out would be `unverified` under those entries and not `not_applicable`; without the evidence classes, every proposition of an empirical ledger that has no artifact would stay `unverified`. A proposition of an empirical ledger that carries any other evidence class is outside these entries, also when its text interprets data. That a proposition which reports a number or a result from the manuscript's own data carries one of the four is asked by a precondition of its own, whose check is the reading `proofread:data-class`; it asks nothing of a sentence that reports no number and no result from the manuscript's own data, that is, one that only reports another work's result, which is `external`, or one that only interprets a result; a sentence that reports both a result of its own and another work's is asked. To report a result is to present it as coming from the manuscript's data, whether or not the data can produce it; the manuscript's own data includes the output of its own models and simulations; and a number computed from the manuscript's own numbers is a number from its data. The layer L5 states a test for `derived` and for `verified` and none for the four (issue 57). Some criteria concern only propositions with a feature that no key selects, such as an assignment to a theorem-like block, a `basis` edge, a cited figure or a cited work; such an entry is not narrowed to those propositions: it applies to every proposition that its `applies` admits, and to every proposition when it has none. How a check reports a unit of which the criterion asks nothing belongs to issue 68.

#### Scenario: An entry applies only where every key matches

- **WHEN** an entry has `applies` with `profile: [empirical]` and `claim_type: [result]`
- **THEN** it applies to a `result` proposition in an empirical ledger and to no proposition in a ledger with the default profile

#### Scenario: A proposition without the field is not exempt

- **WHEN** an entry has `applies` with `evidence_class: [external]` and a proposition's ledger entry has no `evidence_class`
- **THEN** the entry is `unverified` for that proposition

#### Scenario: A misspelled value is not a reason to exempt a proposition

- **WHEN** an entry has `applies` with `profile: [empirical]` and `evidence_class: [measured, tested, descriptive, not_computable]`, and a proposition of an empirical ledger holds `evidence_class: Measured`
- **THEN** the value cannot be read, and the entry is `unverified` for that proposition

#### Scenario: A proposition with two records is not read from either

- **WHEN** an entry has `applies` with `opens: [hypothesis]` and the discourse sidecar holds two records for a proposition
- **THEN** the entry is `unverified` for that proposition

#### Scenario: An error outside the section list leaves the role readable

- **WHEN** one section's `parent` names a later section and the structure validator reports no other error under S5
- **THEN** the section list is usable, and an entry that applies by `section_role` is decided from the role of each proposition's section

#### Scenario: A value outside the vocabulary is refused

- **WHEN** an entry lists `claim_type: [lemma]`
- **THEN** the guard fails and its message names the entry id and `lemma`

#### Scenario: An empirical layer without the profile limit is refused

- **WHEN** an entry with `check: proofread:E3` has no `applies`
- **THEN** the guard fails and its message names the entry id

#### Scenario: An empirical layer that reaches a proposition without data is refused

- **WHEN** an entry with `check: proofread:E3` has `applies` with `profile: [empirical]` and no `evidence_class`
- **THEN** the guard fails and its message names the entry id

#### Scenario: An optional sidecar field is refused as a key

- **WHEN** an entry's `applies` has the key `move`
- **THEN** the guard fails and its message names the entry id and `move`

##### Example: a claim type that no profile accepts

- **GIVEN** a table in which the entry `index.text-in-manuscript` has `applies` with `claim_type: [lemma]`
- **WHEN** the format check runs
- **THEN** it reports a problem that names `index.text-in-manuscript` and `lemma`

---
### Requirement: A check is named only when it is implemented

`check` SHALL be either `gap` or one id from the inventory below. The inventory is closed, has 56 ids, and is the normative list; what its members have in common is that each reports findings, or leaves records, about units under an id of its own.

- `ledger:R1`, `ledger:R1.5`, `ledger:R2`, `ledger:R3`, `ledger:R4`, `ledger:R7`, `ledger:R8`, `ledger:R9`, `ledger:R10`, `ledger:R11`, `ledger:R12`, `ledger:R13`, reported by the ledger validator;
- `ledger:profile`, the ledger validator's check that a profile declared in the ledger's `_meta.json` is one it accepts under the ledger's schema version; it reports nothing for a ledger that declares none;
- `structure:S1` to `structure:S9`, reported by the structure validator;
- `records:V1` to `records:V6`, reported by the verification records validator;
- `records:not-refuted`, a finding of the `validate verification` command of the `propositions` command-line tool: a proposition on which the verdict of some method, by some reading, that counts now is `refuted` or `partial` (specification `verification-records`, "Which verdict counts");
- `coverage:text`, the extraction coverage check;
- `order:ledger`, the dry run of `propositions ledger-order`, which reports whether the ledger's line order is the reading order;
- `ledger:replaced-by`, the `revise check` command of the `propositions` command-line tool, which reports each `retired.replaced_by` that does not name a live proposition;
- `order:cites`, the `cite-order` command of the `propositions` command-line tool, which warns about every citation of a proposition that comes later in reading order, except one made in the abstract, when the section list of `structure.json` can be read, and, when it is given the discourse sidecar, one made by a sentence that opens a `plan` or an `announcement`;
- `placement:hypothesis` and `placement:interpretation`, the two findings of the `placement` command of the `propositions` command-line tool: a proposition of a discussion section that opens a hypothesis, and one of a method section whose claim type is `interpretation`;
- `placeholder:left`, the `placeholders` command of the `propositions` command-line tool, which lists each `{PENDING: …}` left in the manuscript;
- `audit:R1`, `audit:R2`, `audit:R3`, the three passes of the cross-artifact audit (`propositions audit symbols`, `propositions audit citations` and `audit-code-manuscript.py`);
- `proofread:L1` to `proofread:L5` and `proofread:E1` to `proofread:E7`, the layers listed in the per-proposition walk of the proofread skill;
- `proofread:contradiction`, `proofread:structure`, `proofread:profile`, `proofread:data-class` and `proofread:interpretation`, the readings that `plugins/propositions/docs/READINGS.md` describes, each of which leaves a verification record for each proposition it asks. The first starts from the groups that the command `comparison-groups` lists; where the pinned binary does not have the command the reading is not made.

The following SHALL NOT be inventory ids: the fourth pass of the cross-artifact audit (it runs the ledger validator); the theorem-boundary audit (it compares what `ledger:R9` compares; what it reports beyond R9, the environments it could not close and the propositions whose block it could not resolve, belongs to issue 68); the dry run of the location refresh (it has no rule id of its own; it searches the manuscript for each proposition's text and reports every `location` that differs from where it finds the text, which is more than `ledger:R13`, the check on that field, reports; what R13 passes over in silence belongs to issue 68); the link catalog's currency check (its subject is a file of the plugin, not a manuscript); the checks of the `tschema-check` plugin; the stumble categories that `propositions:prop-clarify` and the readability sweep of `propositions:prop-proofread` use, the counts in the summary of `propositions:prop-annotate` and the states that `propositions:prop-status` reports (none of them leaves a finding or a record for a unit under an id); the `location` layer of the proofread walk (a spot-check of the field that `ledger:R13` checks; the skill's layer table names R13 as its mechanical form); the warning of `validate-verification.py` that two methods disagree on a proposition (it has no rule id of its own, and what it reports is part of what `records:not-refuted` reports); the lines `stale` and `same-model` of the `validate verification` command (they say which records are about an earlier version and which second reading is by the model of the first; they settle no entry by themselves, and the outcome rules of issue 71 use them); the command `comparison-groups` (it lists what is worth reading and judges nothing); and the proofread layers E8, E9 and E10 (defined in the layer table but absent from the walk, so a verdict does not show that they were read).

A change that implements a new check SHALL add its id to this inventory and to the guard in the same change. When `check` is `gap`, the entry SHALL have `owner`, the number of the issue in this repository that will supply the check. When `check` is an inventory id, the entry SHALL NOT have `owner`. Exactly three entries SHALL have `owner: 57`: `consistency.variable-roles` for the layer E8, `truth.composite-holds-per-component` for E9 and `support.exposures-separable` for E10. At least one entry SHALL have each of the owners 50, 55 and 141 (issue 141 supplies the check of the motivation obligation).

For a gap, `unit`, `verified_by` and `on_warning` say how the entry is expected to be verified. They are provisional: the change that supplies the check SHALL set them to what the check does.

#### Scenario: A layer that is defined but not walked is a gap

- **WHEN** the entries whose `owner` is 57 are listed
- **THEN** they are exactly the three entries named for E8, E9 and E10, each has `check: gap`, and each `verified_by` lists `proofread` and `cross_model`

#### Scenario: A gap without an owner is refused

- **WHEN** an entry has `check: gap` and no `owner`
- **THEN** the guard fails and its message names the entry id

#### Scenario: An id outside the inventory is refused

- **WHEN** an entry has `check: ledger:R6`
- **THEN** the guard fails and its message names the entry id and `ledger:R6`

##### Example: the forward-citation obligation

- **GIVEN** the `cite-order` command reports each citation of a proposition that comes later
- **WHEN** the entry `dependence.cites-backward` is read
- **THEN** it has `class: obligation`, `group: dependence`, `unit: proposition`, `applies` with `cites: [present]` and no other key, `check: order:cites`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`; its `criterion` names a roadmap, a promissory note and the abstract as what may point forward, and the example in `plugins/propositions/docs/OBLIGATIONS.md` quotes that `criterion` as it is

##### Example: the placement obligations

- **GIVEN** the `placement` command reports the two findings above, and can read whether a proposition interprets a result only in a ledger with the empirical profile
- **WHEN** the entries `placement.discussion-opens-no-hypothesis`, `placement.method-does-not-interpret` and `placement.method-does-not-interpret-default` are read
- **THEN** each has `class: obligation`, `group: placement` and `unit: proposition`; the first has `applies` with `section_role: [discussion]` and no other key, `check: placement:hypothesis`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`; the second has `applies` with `profile: [empirical]` and `section_role: [method]` and no other key, `check: placement:interpretation`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`; the third has `applies` with `profile: [default]` and `section_role: [method]` and no other key, `check: proofread:interpretation`, no `owner` and `verified_by: [proofread, cross_model]`

##### Example: the entries that a reading decides

- **GIVEN** the five readings above
- **WHEN** the entries that name them are read
- **THEN** each has `unit: proposition`, `verified_by: [proofread, cross_model]` and no `owner`; and they are the obligation `consistency.no-contradiction` of the group `consistency` without `applies`, the precondition `index.structure-faithful` without `applies`, the precondition `index.profile-fits-manuscript` with `profile: [default]`, the precondition `index.data-claims-carry-data-class` with `profile: [empirical]`, and the obligation `placement.method-does-not-interpret-default`

##### Example: the placeholder obligation

- **GIVEN** the `placeholders` command lists each placeholder left in the manuscript
- **WHEN** the entry `completeness.no-placeholder` is read
- **THEN** it has `class: obligation`, `group: completeness`, `unit: article`, no `applies`, `check: placeholder:left`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`

##### Example: the obligation on verdicts

- **GIVEN** the `validate verification` command reports each proposition that a verdict stands against
- **WHEN** the entry `truth.not-refuted` is read
- **THEN** it has `class: obligation`, `group: truth`, `unit: proposition`, no `applies`, `check: records:not-refuted`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`

---
### Requirement: An article is sound only when every applicable entry passes

`plugins/propositions/docs/OBLIGATIONS.md` SHALL define a sound article as one for which every entry has the outcome `passed` or `not_applicable` for every unit, and SHALL add no condition outside the table. A verdict against a proposition from a method that no entry lists SHALL count through an entry of its own, `truth.not-refuted`, which states that no verdict on the proposition that counts now, of any method and any reading, is `refuted` or `partial`; its check is `records:not-refuted`, and the specification `verification-records` says which verdict counts. The document SHALL state that an `unverified` outcome counts against soundness in the same way as `failed`, and that while any precondition entry is `failed` or `unverified` the outcomes of obligation entries are not to be trusted until the ledger, sidecars or records are corrected; those outcomes are left as computed. It SHALL state what a report names: for each outcome that is `failed` or `unverified`, the entry and the unit, and for a gap the issue in its `owner`. A report names a proposition by its id, and by its line in the ledger when the proposition has no id that is a non-empty string or shares its id with another proposition that is not retired. What else the command prints is in the specification `obligation-outcomes`.

Where it defines the word, the document SHALL state what the word does not promise: that the article is interesting, or that its argument persuades. It SHALL say that this explains the definition and is no condition outside the table. It SHALL state that the table does not record how much the argument rests on a proposition and that no entry changes with it, with the reason: passing every entry would then mean something else in every article, and an order of work can be computed from data that exists.

The document SHALL state that no article is sound yet and SHALL list the four reasons with the issue that owns each: entries whose `check` is `gap`, each owned by the issue in its `owner`; released checks that do not report which units they examined (issue 68, which takes in issue 63): the commands that do, by the specification `check-report`, are not released; verification records that do not say what they cover: the format has the fields, and one for the judgment of a warning under `on_warning: judge` (issue 62), and no released tool writes them; and `cross_model` records, which no tool produces yet (issue 21). It SHALL state that the command that computes an outcome from what the checks report (issue 71) is not released either, and name the three rules that cannot settle their entry for some articles: R9 on a manuscript without a labelled theorem-like environment, the check on the profile of a ledger without `_meta.json`, and R7, R11 and R12 under a schema version below 1.2; and the reading of contradictions, which cannot settle its entry for a proposition that is in no comparison group.

It SHALL also state how the audit's code pass runs on a manuscript that has no analysis code: on an empty directory, as the capability `manuscript-audit` requires. It SHALL state that the pass reads only `.py` files, so that for a manuscript with analysis code in other files the entries that the pass verifies are unverified. The commands of the `propositions` command-line tool are released for macOS only; where the pinned binary is not there, the checks that need it do not run, and the entries they verify are unverified.

It SHALL state one limit of what the table reaches. Numbers are compared with artifacts only in a ledger with the empirical profile. No entry compares the numbers of a manuscript whose ledger has the default profile with an artifact; that is the scope the maintainer accepted on 2026-11-13. Whether a ledger's profile fits its manuscript is a precondition that a reading decides (issue 70).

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
