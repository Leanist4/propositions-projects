## MODIFIED Requirements

### Requirement: Each state has one action

`propositions:prop-all` SHALL act on the state as follows and in no other way: `no-ledger` invokes `propositions:prop-onboard`; `ledger-invalid` stops and points to `propositions:prop-validate`; `ledger-incomplete` invokes `propositions:prop-extract` on one section at a time; `no-structure` invokes `propositions:prop-annotate`, which annotates in batches when the ledger holds 100 or more propositions that are not retired or is not in reading order, and in one pass otherwise; `structure-invalid` stops and points to `propositions:prop-annotate`; `no-moves` invokes `propositions:prop-annotate`, which takes its moves-only path at any length when the tree is in place and moves and types are the only thing missing, and otherwise does everything that is missing by one full annotation; `ready` produces the read-out and the report. After an invoked skill finishes, the skill SHALL determine the state again. The skill SHALL NOT restate the procedure of an invoked skill.

#### Scenario: A long manuscript without sidecars

- **WHEN** the state is `no-structure` and the ledger holds 300 propositions
- **THEN** the skill invokes `propositions:prop-annotate`, which annotates in batches

#### Scenario: A short manuscript without sidecars

- **WHEN** the state is `no-structure` and the ledger holds 40 propositions in reading order
- **THEN** the skill invokes `propositions:prop-annotate`, which annotates in one pass

##### Example: short ledgers without sidecars

| Ledger | `propositions:prop-annotate` annotates |
| ------ | -------------------------------------- |
| 40 propositions in reading order | in one pass |
| 40 propositions, two of them out of reading order | in batches |

#### Scenario: A short manuscript without moves

- **WHEN** the state is `no-moves`, the ledger holds 40 propositions and the tree is in place
- **THEN** the skill invokes `propositions:prop-annotate`, which takes the moves-only path when the tree is in place and leaves the dependency tree alone

##### Example: no-moves and the tree

| The sidecars | `propositions:prop-annotate` does |
| ------------ | --------------------------------- |
| the tree is in place; moves and types are missing | the moves-only path; the tree is left alone |

#### Scenario: A manuscript without moves whose tree has a pending head

- **WHEN** the state is `no-moves` and a head of the tree is still `pending`
- **THEN** the skill invokes `propositions:prop-annotate`, which does everything that is missing by one full annotation

##### Example: no-moves and a pending head

| The sidecars | `propositions:prop-annotate` does |
| ------------ | --------------------------------- |
| a head is still `pending`; moves and types are missing | one full annotation |

#### Scenario: An invalid ledger is not repaired

- **WHEN** the state is `ledger-invalid`
- **THEN** the skill reports the validator's failures and invokes no other skill
