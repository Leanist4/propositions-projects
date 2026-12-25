## ADDED Requirements

### Requirement: The vocabulary covers objections and worked examples

The vocabulary SHALL have the move `raise-objection`, for a sentence that states an objection to the article's own claim for the text to answer, and the paragraph type `illustration`, for a paragraph that works through a concrete example or a constructed case to show what an earlier claim or distinction amounts to. The definition of the move `rule-out` SHALL cover setting aside an objection as well as a competing explanation, and there SHALL be no separate move for a reply. The definition of the paragraph type `discussion` SHALL cover a paragraph that raises an objection and answers it, and there SHALL be no paragraph type for objections and replies. The `not` hint of `raise-objection` SHALL name `rule-out` and `qualify`; that of `illustration` SHALL name `setup` and `give-example`.

#### Scenario: An objection and its reply pass S9

- **WHEN** a paragraph of type `discussion` has a record with the move `raise-objection` and one with the move `rule-out`, the next paragraph has the type `illustration`, and `validate-structure.py` runs with the shipped vocabulary
- **THEN** S9 is marked PASS

#### Scenario: The link catalog takes the new values

- **WHEN** `build-link-catalog.py` reads those sidecars with the shipped vocabulary
- **THEN** the catalog has a `next` row from `raise-objection` to `rule-out` and a `paragraph` row from `illustration` to `discussion`
