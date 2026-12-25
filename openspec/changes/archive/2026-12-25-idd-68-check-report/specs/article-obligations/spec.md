## MODIFIED Requirements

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
7. Today no outcome is `passed`, because nothing shows that a check examined a unit: no released mechanical check reports which units it examined (issue 68; the report is that of the specification `check-report`, and comes with a later binary), and a verification record does not show which reading produced it or which version it read (issue 62).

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
