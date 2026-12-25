## MODIFIED Requirements

### Requirement: Each construction request is its own skill

What this specification calls annotation mode, next mode, write mode, reorganize mode and explain mode SHALL each be a skill of its own: `propositions:prop-annotate`, `propositions:prop-next`, `propositions:prop-write`, `propositions:prop-reorganize` and `propositions:prop-structure`, in that order. No skill SHALL offer two of them. In a requirement of this specification about one mode, "the skill" is the skill of that mode.

`propositions:prop-annotate` SHALL take its moves-only path, which changes only `move` and `type`, when the sidecars exist, their tree is in place, and moves and types are the only thing they lack, at any length; otherwise it SHALL do everything that is missing by one full annotation, in batches when the ledger holds 100 or more propositions that are not retired or is not in reading order, and in one pass otherwise. The tree is in place when `validate-structure.py --partial` reports no error of a rule other than S9 on the sidecars, S9 being the rule on the moves and types that this path writes, and `structure-metrics.py` counts no head that is `pending`; the skill SHALL run both before it takes the moves-only path. The batch steps SHALL NOT be a skill of their own.

#### Scenario: A request names one skill

- **WHEN** a request is one of the five in the example
- **THEN** exactly the skill in its row carries it out

##### Example: the five requests

| Request | Mode in this specification | Skill |
| ------- | -------------------------- | ----- |
| annotate the structure of this manuscript | annotation mode | `propositions:prop-annotate` |
| say what the next sentence is to do | next mode | `propositions:prop-next` |
| write the next paragraph | write mode | `propositions:prop-write` |
| rewrite the manuscript from its approved outline | reorganize mode | `propositions:prop-reorganize` |
| how do the sentences of this paragraph relate | explain mode | `propositions:prop-structure` |

#### Scenario: A long ledger is annotated in batches by the same skill

- **WHEN** `propositions:prop-annotate` runs on a ledger that holds 100 or more propositions that are not retired
- **THEN** it splits the work with `structure-batch.py split`, merges with `structure-batch.py merge`, and invokes no other skill of the plugin for the batches

##### Example: the batch steps of a ledger of 300 propositions

| Step | What it does |
| ---- | ------------ |
| `structure-batch.py split` | writes the batches of the ledger in staging |
| one subagent for each batch | annotates that batch in staging |
| `structure-batch.py merge` | merges the batches into the two sidecars in staging |
| the commitments, then moves and types | are labelled in staging over the merged tree |
| A4 of the skill | validates the staged files before they are shown to the author |

#### Scenario: A short ledger out of reading order is annotated in batches

- **WHEN** `propositions:prop-annotate` runs on a ledger of 40 propositions with no sidecars, two of which are not in reading order
- **THEN** it takes the batched path, whose first step puts the ledger in reading order after the author confirms

##### Example: which path a ledger takes

| Ledger (no sidecars) | Path |
| -------------------- | ---- |
| 300 propositions in reading order | in batches |
| 100 propositions in reading order | in batches |
| 99 propositions in reading order | in one pass |
| 100 records in reading order, one of them retired | in one pass |
| 40 propositions, two of them out of reading order | in batches, after the ledger is put in reading order |

Sidecars whose tree is in place and that lack only moves and types take the moves-only path at any length and in any order; see the path of sidecars that exist.

#### Scenario: Sidecars that lack only moves take the moves-only path

- **WHEN** `propositions:prop-annotate` runs on a ledger of 40 propositions whose sidecars lack only moves and types, the tree being in place
- **THEN** it takes the moves-only path, labels moves and types, and leaves the tree alone

##### Example: the path of sidecars that exist

| The sidecars | The ledger | Path |
| ------------ | ---------- | ---- |
| the tree is in place; moves and types are missing | 150 propositions | the moves-only path |
| the tree is in place; moves and types are missing | 40 propositions | the moves-only path |
| none | 150 propositions | one full annotation, in batches |
| none | 40 propositions in reading order | one full annotation, in one pass |
| the tree lacks a section; moves are missing | 40 propositions in reading order | one full annotation, in one pass |
| a head is still `pending`; moves are missing | 40 propositions in reading order | one full annotation, in one pass |
