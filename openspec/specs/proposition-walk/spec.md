# proposition-walk Specification

## Purpose

Say what the per-proposition walk of `propositions:prop-proofread` reads for each proposition, so that a clean mark means that every layer was read and a record made from it can be counted against the obligations table.

## Requirements

### Requirement: The empirical walk reads every layer it defines

Step 3 of the walk in `plugins/propositions/skills/prop-proofread/SKILL.md` SHALL list, for Mode B, each layer of the skill's Mode B layer table exactly once. The walk SHALL have two passes. The first SHALL read the layers decided for one proposition at a time: E1, E2, E3, E4, E5, E7, E9 and `location`. The second SHALL read, over the propositions of the walk together, the layers whose finding lies between places of the manuscript or between two variables: E6, E8 and E10. For each layer of the second pass the step SHALL say which proposition a finding goes to. No line SHALL be marked before the second pass is done.

The step SHALL say that in Mode B the clean mark `[x]` stands for E1 to E10 and `location`, that a Mode B walk reads none of the layers L1 to L5, and that a proposition resting on data is read for L1, L2, L3 and L5 in a Mode A walk with a checklist of its own.

#### Scenario: A layer of the second pass is not skipped

- **WHEN** a Mode B walk of a Results section reaches the end of its first pass
- **THEN** no line of the checklist is marked yet, and E6, E8 and E10 are read over all of its propositions before the marks are written

##### Example: layers and the pass that reads them

| Layer | Pass |
| ----- | ---- |
| E1 | first |
| E2 | first |
| E3 | first |
| E4 | first |
| E5 | first |
| E6 | second |
| E7 | first |
| E8 | second |
| E9 | first |
| E10 | second |

---
### Requirement: The layer L5 has a test for each evidence class

The step SHALL state, under the layer L5, one test for each value of `evidence_class` that `docs/SCHEMA.md` lists in its taxonomy, for every profile, and none for a value that is not in that taxonomy.

#### Scenario: A class is added to the schema

- **WHEN** the `evidence_class` taxonomy of `docs/SCHEMA.md` gains a value and the step does not
- **THEN** a test of this repository fails and names the value

##### Example: the classes with a test

- **GIVEN** the values in the taxonomy table under the heading "`evidence_class` taxonomy" of `docs/SCHEMA.md`
- **WHEN** they are compared with the values that the step lists under L5
- **THEN** the two lists hold the same values
