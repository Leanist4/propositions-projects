## MODIFIED Requirements

### Requirement: A check is named only when it is implemented

`check` SHALL be either `gap` or one id from the inventory below. The inventory is closed, has 49 ids, and is the normative list; what its members have in common is that each reports findings, or leaves records, about units under an id of its own.

- `ledger:R1`, `ledger:R1.5`, `ledger:R2`, `ledger:R3`, `ledger:R4`, `ledger:R7`, `ledger:R8`, `ledger:R9`, `ledger:R10`, `ledger:R11`, `ledger:R12`, `ledger:R13`, reported by the ledger validator;
- `ledger:profile`, the ledger validator's check that a profile declared in the ledger's `_meta.json` is one it accepts under the ledger's schema version; it reports nothing for a ledger that declares none;
- `structure:S1` to `structure:S9`, reported by the structure validator;
- `records:V1` to `records:V6`, reported by the verification records validator;
- `coverage:text`, the extraction coverage check;
- `order:ledger`, the dry run of `propositions ledger-order`, which reports whether the ledger's line order is the reading order;
- `ledger:replaced-by`, the `revise check` command of the `propositions` command-line tool, which reports each `retired.replaced_by` that does not name a live proposition;
- `order:cites`, the `cite-order` command of the `propositions` command-line tool, which warns about every citation of a proposition that comes later in reading order;
- `placement:hypothesis` and `placement:interpretation`, the two findings of the `placement` command of the `propositions` command-line tool: a proposition of a discussion section that opens a hypothesis, and one of a method section whose claim type is `interpretation`;
- `audit:R1`, `audit:R2`, `audit:R3`, the three passes of the cross-artifact audit (`propositions audit symbols`, `propositions audit citations` and `audit-code-manuscript.py`);
- `proofread:L1` to `proofread:L5` and `proofread:E1` to `proofread:E7`, the layers listed in the per-proposition walk of the proofread skill.

The following SHALL NOT be inventory ids: the fourth pass of the cross-artifact audit (it runs the ledger validator); the theorem-boundary audit (it compares what `ledger:R9` compares; what it reports beyond R9, the environments it could not close and the propositions whose block it could not resolve, belongs to issue 68); the dry run of the location refresh (it has no rule id of its own; it searches the manuscript for each proposition's text and reports every `location` that differs from where it finds the text, which is more than `ledger:R13`, the check on that field, reports; what R13 passes over in silence belongs to issue 68); the link catalog's currency check (its subject is a file of the plugin, not a manuscript); the checks of the `tschema-check` plugin; the stumble categories that `propositions:prop-clarify` and the readability sweep of `propositions:prop-proofread` use, the counts in the summary of `propositions:prop-annotate` and the states that `propositions:prop-status` reports (none of them leaves a finding or a record for a unit under an id); the `location` layer of the proofread walk (a spot-check of the field that `ledger:R13` checks; the skill's layer table names R13 as its mechanical form); the verification records validator's warning that two methods disagree on a proposition (it has no rule id of its own; it reports part of what `truth.not-refuted` states, and where it counts is left to the outcome rules of issue 71); and the proofread layers E8, E9 and E10 (defined in the layer table but absent from the walk, so a verdict does not show that they were read).

A change that implements a new check SHALL add its id to this inventory and to the guard in the same change. When `check` is `gap`, the entry SHALL have `owner`, the number of the issue in this repository that will supply the check. When `check` is an inventory id, the entry SHALL NOT have `owner`. Exactly three entries SHALL have `owner: 57`: `consistency.variable-roles` for the layer E8, `truth.composite-holds-per-component` for E9 and `support.exposures-separable` for E10. At least one entry SHALL have each of the owners 50, 55, 62, 66, 70, 81 and 141 (issue 81 supplies the check of placeholders, whose written form issue 49 decided; issue 141 the check of the motivation obligation).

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
- **THEN** it has `class: obligation`, `group: dependence`, `unit: proposition`, `applies` with `cites: [present]` and no other key, `check: order:cites`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`

##### Example: the two placement obligations

- **GIVEN** the `placement` command reports the two findings above
- **WHEN** the entries `placement.discussion-opens-no-hypothesis` and `placement.method-does-not-interpret` are read
- **THEN** both have `class: obligation`, `group: placement`, `unit: proposition`, no `owner`, `verified_by: [mechanical]` and `on_warning: judge`; the first has `applies` with `section_role: [discussion]` and no other key and `check: placement:hypothesis`, the second `applies` with `section_role: [method]` and no other key and `check: placement:interpretation`

### Requirement: Each entry states how it is verified

`verified_by` SHALL be a non-empty list. It SHALL be either exactly `[mechanical]` or a list drawn from the six built-in verification methods of `plugins/propositions/docs/VERIFICATION.md` (`proofread`, `lean`, `exact_certificate`, `cas`, `cross_model`, `human`); every listed method is required.

- An entry whose `check` comes from the ledger, structure, records, coverage, order, placement or audit sources SHALL have `[mechanical]`.
- An entry with `unit: article` SHALL have `[mechanical]`, because a verification record names a proposition.
- An entry whose `check` comes from the proofread source SHALL list `proofread`.
- Every entry that lists `proofread` SHALL also list `cross_model`: each proofread layer is read by a language model, and a judgment by a language model needs a second reading by another model.

The three kinds of verification that issue 47 names are stated on each entry as follows. A check by a script is `mechanical`. A judgment by a language model is `proofread` together with `cross_model`. A prover, a certificate, a computer-algebra system and a human review are the methods of those names. A check that has to consult a source outside the manuscript's repository is marked with `external_source: true`, whether a script or a reading decides it; the mark is a key of its own for that reason, and an entry keeps it when a gap's check is supplied. Exactly four entries SHALL carry it: `truth.references-exist`, `truth.external-support-found`, `truth.external-support-agrees` and `truth.cited-work-agrees`.

`truth.cited-work-agrees` SHALL be an obligation of the group `truth`, decided for each proposition, with no `applies`. It states that each work outside the manuscript that the proposition's text cites says what the proposition takes from it. It has no `applies` because only the empirical profile has an evidence class for support outside the paper, and a proposition of a ledger with the default profile that relies on another work has to be asked too. It SHALL be a gap owned by issue 50 until a check reports it. In an empirical ledger, a proposition of the class `external` whose text cites a work falls under this entry and under `truth.external-support-agrees`; whether the two are merged is left to issue 50. The two entries on support outside the paper keep `evidence_class: [external]` as their only key, as the maintainer reviewed them, so a proposition of a ledger with the default profile that leaves `evidence_class` out is `unverified` under them and not `not_applicable`; issue 50 settles their keys together with the merge.

`on_warning` SHALL be present on every entry whose `verified_by` is `[mechanical]` and absent from every other entry. Its value SHALL be `judge` or `info`, with no third value:

- `judge`: the unit cannot pass until someone has judged the warning.
- `info`: the warning is listed in a report. It neither keeps the unit from passing nor makes the entry fail for the unit.

A warning is what a check reports about a unit without reporting it as an error, whatever the script itself calls it. The level says how the script treats what it reports, not whether the criterion is violated: some checks only warn, and what they warn of is that the criterion does not hold. Which outputs of a check are errors and which are warnings, and what a judgment does to the outcome, are left to the outcome rules of issue 71.

`on_warning: info` SHALL appear only on entries that the maintainer has reviewed for it. The guard holds the list of those entries, each named by its `id` together with its `check`: `index.proposition-is-cited` with `ledger:R3`, `index.arcs-do-not-cross` with `structure:S7`, `consistency.code-symbols-mentioned` with `audit:R3` and `completeness.bibliography-entries-cited` with `audit:R2`. Each of them SHALL have `on_warning: info`. Every other entry whose `verified_by` is `[mechanical]` SHALL have `judge`, including another entry that names one of those checks, and a listed entry whose `check` has been changed.

The criterion of each of the four states the condition that its warning reports, so a unit can pass such an entry while the criterion does not hold for it. That is the maintainer's decision: the condition is worth listing, and an article can be sound without it. `info` covers that one warning and nothing else that the check reports.

#### Scenario: A judgment by a language model needs a second reading

- **WHEN** an entry's `verified_by` lists `proofread` without `cross_model`
- **THEN** the guard fails and its message names the entry id

#### Scenario: A mechanical entry without a warning rule is refused

- **WHEN** an entry with `verified_by: [mechanical]` has no `on_warning`
- **THEN** the guard fails and its message names the entry id

#### Scenario: An unreviewed entry cannot set a warning aside

- **WHEN** the entry whose `check` is `ledger:R1.5` has `on_warning: info`
- **THEN** the guard fails and its message names the entry id

#### Scenario: Another entry of a reviewed check cannot set a warning aside

- **WHEN** the obligation stating that citations form no cycle, whose `check` is `ledger:R3`, has `on_warning: info`
- **THEN** the guard fails and its message names the entry id

#### Scenario: A warning rule on a non-mechanical entry is refused

- **WHEN** an entry with `verified_by: [proofread, cross_model]` has `on_warning: judge`
- **THEN** the guard fails and its message names the entry id

#### Scenario: The entries that need an outside source are marked

- **WHEN** the entries that carry `external_source` are listed
- **THEN** they are exactly `truth.references-exist`, `truth.external-support-found`, `truth.external-support-agrees` and `truth.cited-work-agrees`, and the guard fails when one of them loses the mark or another entry gains it

#### Scenario: The entry on cited works reaches a ledger with the default profile

- **WHEN** the entry `truth.cited-work-agrees` is read
- **THEN** it is an obligation decided for each proposition, with `check: gap`, `owner: 50`, `external_source: true` and no `applies`, and the guard fails when it gains `applies`

##### Example: the entries the maintainer reviewed

| Entry | class | on_warning |
| ----- | ----- | ---------- |
| `dependence.cites-backward` | obligation | judge |
| the entry whose `check` is `structure:S6` | obligation | judge |
| `index.arcs-do-not-cross`, `check: structure:S7` | precondition | info |
| `index.proposition-is-cited`, `check: ledger:R3` | precondition | info |
| `consistency.code-symbols-mentioned`, `check: audit:R3` | obligation | info |
| `completeness.bibliography-entries-cited`, `check: audit:R2` | obligation | info |
| the entry whose `check` is `ledger:R1.5` | precondition | judge |
