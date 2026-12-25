## ADDED Requirements

### Requirement: A comment line inside a sentence is left out of its text

The `text` of a proposition SHALL leave out a line of the manuscript that is all comment (the first character after its white space is an unescaped `%`) and stands between two lines of the text, as LaTeX reads it. The rule SHALL be stated in `docs/SCHEMA.md`, field `text`, and the extraction prompt and the extraction skill point to it. R1 of the ledger validator, the coverage check and `propositions revise relocate` SHALL find a text in this form, and a text from before the rule that holds the line.

The rule covers no other comment. A comment at the end of a line of text, and a comment line before the first line of the text or after its last, are not inside this rule.

#### Scenario: A sentence with a comment line in it is extracted

- **WHEN** a sentence stands on two lines of the manuscript with a line that is all comment between them
- **THEN** the `text` of its proposition holds the two lines and not the comment, and the coverage check and R1 find it

#### Scenario: A ledger from before the rule

- **WHEN** the `text` of a proposition holds the comment line
- **THEN** the coverage check counts the sentence as covered, and R1 passes
