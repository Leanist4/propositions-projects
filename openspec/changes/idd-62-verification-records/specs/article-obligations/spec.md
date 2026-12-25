## MODIFIED Requirements

### Requirement: A check is named only when it is implemented

`check` SHALL be either `gap` or one id from the inventory below. The inventory is closed, has 51 ids, and is the normative list; what its members have in common is that each reports findings, or leaves records, about units under an id of its own.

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
- `proofread:L1` to `proofread:L5` and `proofread:E1` to `proofread:E7`, the layers listed in the per-proposition walk of the proofread skill.

The following SHALL NOT be inventory ids: the fourth pass of the cross-artifact audit (it runs the ledger validator); the theorem-boundary audit (it compares what `ledger:R9` compares; what it reports beyond R9, the environments it could not close and the propositions whose block it could not resolve, belongs to issue 68); the dry run of the location refresh (it has no rule id of its own; it searches the manuscript for each proposition's text and reports every `location` that differs from where it finds the text, which is more than `ledger:R13`, the check on that field, reports; what R13 passes over in silence belongs to issue 68); the link catalog's currency check (its subject is a file of the plugin, not a manuscript); the checks of the `tschema-check` plugin; the stumble categories that `propositions:prop-clarify` and the readability sweep of `propositions:prop-proofread` use, the counts in the summary of `propositions:prop-annotate` and the states that `propositions:prop-status` reports (none of them leaves a finding or a record for a unit under an id); the `location` layer of the proofread walk (a spot-check of the field that `ledger:R13` checks; the skill's layer table names R13 as its mechanical form); the warning of `validate-verification.py` that two methods disagree on a proposition (it has no rule id of its own, and what it reports is part of what `records:not-refuted` reports); the lines `stale` and `same-model` of the `validate verification` command (they say which records are about an earlier version and which second reading is by the model of the first; they settle no entry by themselves, and the outcome rules of issue 71 use them); and the proofread layers E8, E9 and E10 (defined in the layer table but absent from the walk, so a verdict does not show that they were read).

A change that implements a new check SHALL add its id to this inventory and to the guard in the same change. When `check` is `gap`, the entry SHALL have `owner`, the number of the issue in this repository that will supply the check. When `check` is an inventory id, the entry SHALL NOT have `owner`. Exactly three entries SHALL have `owner: 57`: `consistency.variable-roles` for the layer E8, `truth.composite-holds-per-component` for E9 and `support.exposures-separable` for E10. At least one entry SHALL have each of the owners 50, 55, 66, 70 and 141 (issue 141 supplies the check of the motivation obligation).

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
- **THEN** each has `class: obligation`, `group: placement` and `unit: proposition`; the first has `applies` with `section_role: [discussion]` and no other key, `check: placement:hypothesis`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`; the second has `applies` with `profile: [empirical]` and `section_role: [method]` and no other key, `check: placement:interpretation`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`; the third has `applies` with `profile: [default]` and `section_role: [method]` and no other key, `check: gap`, `owner: 222` and `verified_by: [proofread, cross_model]`

##### Example: the placeholder obligation

- **GIVEN** the `placeholders` command lists each placeholder left in the manuscript
- **WHEN** the entry `completeness.no-placeholder` is read
- **THEN** it has `class: obligation`, `group: completeness`, `unit: article`, no `applies`, `check: placeholder:left`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`

##### Example: the obligation on verdicts

- **GIVEN** the `validate verification` command reports each proposition that a verdict stands against
- **WHEN** the entry `truth.not-refuted` is read
- **THEN** it has `class: obligation`, `group: truth`, `unit: proposition`, no `applies`, `check: records:not-refuted`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`

---
### Requirement: Each entry has one of four outcomes for a unit

`plugins/propositions/docs/OBLIGATIONS.md` SHALL define the outcome of an entry for one unit as exactly one of four:

- `not_applicable`: the entry does not apply to the unit;
- `passed`: the entry applies to the unit and is settled in the unit's favour;
- `failed`: the entry applies to the unit and is settled against it;
- `unverified`: none of the other three is established.

What settles an entry in a unit's favour or against it, that is, what the entry's check has to print or its verification records have to hold, is not part of this capability. Issue 71 owns those rules together with the tool that applies them, so that tests hold them: which outputs of a check are errors and which are warnings, which entry and which unit a finding counts for, when a run still counts, what a judgment does, and the condition under which an entry is `passed`.

This capability fixes seven points that those rules have to keep:

1. `unverified` is what remains: whenever none of the other three outcomes is established, the outcome is `unverified`.
2. `passed` needs the entry's check to have examined the unit. `passed` SHALL NOT be presented as proof that the criterion holds: a check can be weaker than the criterion it serves, and that difference is corrected in the check, not by rewording the criterion to follow the code.
3. `failed` needs a finding of the entry's check, or a record of one of its methods, that stands against the unit. Where there is none, the outcome is not `failed`.
4. Under `on_warning: info`, the warning that the entry was reviewed for is no reason against `passed` and no reason for `failed`.
5. Under `on_warning: judge`, a warning that nobody has judged keeps the unit from `passed`.
6. A `supported` record counts only for the checks that its reading performed.
7. Today no outcome is `passed`, because nothing shows that a check examined a unit: no released mechanical check reports which units it examined (issue 68; the report is that of the specification `check-report`, and comes with a later binary), and the verification records that the released tools write do not show which reading produced them or which version they read (issue 62 gives the format the fields for both).

Three outcomes follow from the data file and from the manuscript's ledger and sidecars alone. The first of these rules that fits decides:

1. A value that `applies` needs can be read for the unit and is not in the entry's list: `not_applicable`.
2. A value that `applies` needs cannot be read for the unit: `unverified`.
3. `check` is `gap`: `unverified`.

Rule 2 is a consequence of the definitions: when the value cannot be read, whether the entry applies to the unit is not established, so none of the other three outcomes is. It holds also when a check printed something about the unit.

For every other entry and unit the outcome is `passed`, `failed` or `unverified`, and the rules of issue 71 decide which. By points 3 and 7 it is today `unverified` wherever no finding and no record stands against the unit; elsewhere it is `failed` or `unverified`.

No executable check: these are definitions, and no program computes an outcome in this change. An independent reader decided the worked cases below from the data file and the document alone; the cases, the reader's answers and the commit they were decided against are recorded on issue 47.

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
| `dependence.cites-backward` | a proposition that cites two others | `unverified` |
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
| the entry whose `check` is `ledger:R2` | a proposition that cites one other; the ledger validator reported no violation for it | `unverified` |
| the entry whose `check` is `proofread:L4` | a proposition that cites one other; its `proofread` and `cross_model` records are both `supported` | `unverified` |
| the entry whose `check` is `structure:S7` | a proposition whose paragraph has two arcs that cross; the structure validator warned of it and reported nothing else about the proposition | `unverified` |
| the entry whose `check` is `structure:S6` | a proposition that opens an announcement; the structure validator warned that it is first discharged two sections later | `failed` or `unverified`; which of the two is left to issue 71 |

#### Scenario: Nothing passes today

- **WHEN** an entry whose `check` is not `gap` applies to a unit
- **THEN** its outcome for that unit is `failed` or `unverified` and never `passed`, it is `unverified` where no finding and no record stands against the unit, and the document says which issues have to be done before it can be `passed`

#### Scenario: A gap is unverified wherever it applies

- **WHEN** an entry has `check: gap` and a unit satisfies its `applies`
- **THEN** the outcome is `unverified`

---
### Requirement: An article is sound only when every applicable entry passes

`plugins/propositions/docs/OBLIGATIONS.md` SHALL define a sound article as one for which every entry has the outcome `passed` or `not_applicable` for every unit, and SHALL add no condition outside the table. A verdict against a proposition from a method that no entry lists SHALL count through an entry of its own, `truth.not-refuted`, which states that no verdict on the proposition that counts now, of any method and any reading, is `refuted` or `partial`; its check is `records:not-refuted`, and the specification `verification-records` says which verdict counts. The document SHALL state that an `unverified` outcome counts against soundness in the same way as `failed`, and that while any precondition entry is `failed` or `unverified` the outcomes of obligation entries are not to be trusted until the ledger, sidecars or records are corrected; those outcomes are left as computed. It SHALL state what a report names: for each outcome that is `failed` or `unverified`, the entry and the unit, and for a gap the issue in its `owner`. A report names a proposition by its id, and by its line in the ledger when the proposition has no id that is a non-empty string or shares its id with another proposition that is not retired. What else a report lists is left to issue 71.

Where it defines the word, the document SHALL state what the word does not promise: that the article is interesting, or that its argument persuades. It SHALL say that this explains the definition and is no condition outside the table. It SHALL state that the table does not record how much the argument rests on a proposition and that no entry changes with it, with the reason: passing every entry would then mean something else in every article, and an order of work can be computed from data that exists.

The document SHALL state that no article is sound yet and SHALL list the four reasons with the issue that owns each: entries whose `check` is `gap`, each owned by the issue in its `owner`; released checks that do not report which units they examined (issue 68, which takes in issue 63): the commands that do, by the specification `check-report`, are not released, and the check `ledger:replaced-by` has no such report; verification records that do not say what they cover: the format has the fields, and one for the judgment of a warning under `on_warning: judge` (issue 62), and no released tool writes them; and `cross_model` records, which no tool produces yet (issue 21). It SHALL state that the rules that compute an outcome from what the checks report are not written yet (issue 71).

It SHALL also state how the audit's code pass runs on a manuscript that has no analysis code: on an empty directory, as the capability `manuscript-audit` requires. It SHALL state that the pass reads only `.py` files, so that for a manuscript with analysis code in other files the entries that the pass verifies are unverified. The commands of the `propositions` command-line tool are released for macOS only; where the pinned binary is not there, the checks that need it do not run, and the entries they verify are unverified.

It SHALL state one limit of what the table reaches. Numbers are compared with artifacts only in a ledger with the empirical profile. No entry compares the numbers of a manuscript whose ledger has the default profile with an artifact; that is the scope the maintainer accepted on 2026-11-13. Whether a ledger's profile fits its manuscript is a precondition that has no check yet (issue 70).

No executable check: soundness is a definition that the document states for readers and for later tools, and nothing in this change computes it. The guard checks that the document names the four outcomes and the issues that own the reasons no article is sound yet, and that it makes the two statements about the code pass.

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
