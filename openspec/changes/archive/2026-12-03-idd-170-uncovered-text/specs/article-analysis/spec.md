## MODIFIED Requirements

### Requirement: Coverage is judged from the uncovered text

The skill SHALL run `check-extraction-coverage.py` on the lines between `\begin{document}` and `\end{document}`, on each file of a multi-file manuscript, and SHALL NOT use its exit code as the result. Only uncovered sentences of the body SHALL count as `ledger-incomplete`. LaTeX commands with no sentence, headings, front matter, author statements after the body, appendix instruments and bibliography SHALL NOT count. The skill SHALL list the location of every uncovered run it did not count, SHALL ask the author once which of them the author accepts leaving out, SHALL NOT accept one on the author's behalf, and SHALL pass to `propositions:prop-annotate` only the runs the author accepted, saying that the author accepted them in this conversation. No file records an acceptance.

#### Scenario: A complete ledger with uncovered commands

- **WHEN** the coverage check exits 1 and the only uncovered runs are a bare `\vspace{1em}` and back matter
- **THEN** the state is not `ledger-incomplete`, and the report lists those locations

#### Scenario: An unextracted section

- **WHEN** the coverage check reports the sentences of one section as uncovered
- **THEN** the state is `ledger-incomplete`; with `propositions:prop-all`, `propositions:prop-extract` runs on that section, and with `propositions:prop-status`, the state is named and `propositions:prop-extract` is named as the next skill

#### Scenario: Only the runs the author accepts are passed to annotation

- **WHEN** the runs not counted are a bare `\vspace{1em}` and the funding statement, and the author answers that both may be left out
- **THEN** the skill passes both to `propositions:prop-annotate` as accepted by the author in this conversation; had the author accepted neither, it would pass none

##### Example: uncovered runs and the author's answer

| Runs not counted | The author's answer | Runs passed as accepted |
| ---------------- | ------------------- | ----------------------- |
| `\vspace{1em}` and the funding statement | "Both may be left out." | `\vspace{1em}` and the funding statement |
| `\vspace{1em}` and the funding statement | no answer yet | none |
