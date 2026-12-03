## MODIFIED Requirements

### Requirement: Annotation starts from a validated, fully covered ledger

In annotation mode the skill SHALL first run `validate-propositions.py` on the ledger and `check-extraction-coverage.py` on every range it will annotate. If the validator exits non-zero or any range has uncovered text that the author has not accepted in this conversation, the skill SHALL stop, report the failures, name each uncovered run the author has not accepted, and direct the user to `propositions:prop-extract`, without writing any sidecar. Only the author accepts an uncovered run; no skill accepts one on the author's behalf.

#### Scenario: Uncovered text stops annotation

- **WHEN** the coverage check reports an uncovered run in the introduction
- **THEN** the skill stops before drafting sidecars and names `propositions:prop-extract` as the next step

#### Scenario: Uncovered text the author accepted does not stop annotation

- **WHEN** the only uncovered run is the funding statement, and the author accepted leaving it out in this conversation
- **THEN** the skill goes on to annotate

##### Example: uncovered runs at annotation

| Uncovered runs | Accepted by the author in this conversation | The skill |
| -------------- | ------------------------------------------- | --------- |
| the funding statement | yes | goes on |
| the funding statement and a paragraph of Section 2 | the funding statement only | stops and names the paragraph of Section 2 |
| a paragraph of Section 2, passed by another skill as accepted without saying that the author accepted it | no | stops and names it |
