## MODIFIED Requirements

### Requirement: Each construction request is its own skill

What this specification calls annotation mode, next mode, write mode, reorganize mode and explain mode SHALL each be a skill of its own: `propositions:prop-annotate`, `propositions:prop-next`, `propositions:prop-write`, `propositions:prop-reorganize` and `propositions:prop-structure`, in that order. No skill SHALL offer two of them. In a requirement of this specification about one mode, "the skill" is the skill of that mode.

`propositions:prop-annotate` SHALL annotate in batches when the ledger holds 100 or more propositions or is not in reading order, and in one pass otherwise, and SHALL have a moves-only path that changes only `move` and `type`. The batch steps SHALL NOT be a skill of their own.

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

- **WHEN** `propositions:prop-annotate` runs on a ledger that holds 100 or more propositions
- **THEN** it splits the work with `structure-batch.py split`, merges with `structure-batch.py merge`, and invokes no other skill of the plugin for the batches

#### Scenario: A short ledger out of reading order is annotated in batches

- **WHEN** `propositions:prop-annotate` runs on a ledger of 40 propositions, two of which are not in reading order
- **THEN** it takes the batched path, whose first step puts the ledger in reading order after the author confirms

##### Example: which path a ledger takes

| Ledger | Path |
| ------ | ---- |
| 300 propositions in reading order | in batches |
| 100 propositions in reading order | in batches |
| 99 propositions in reading order | in one pass |
| 40 propositions, two of them out of reading order | in batches, after the ledger is put in reading order |
