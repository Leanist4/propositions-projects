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

- **WHEN** the state is `no-moves`, the ledger holds 40 propositions and its sidecars hold the tree
- **THEN** the skill invokes `propositions:prop-annotate`, which takes the moves-only path when the tree is in place and leaves the dependency tree alone

##### Example: no-moves and the tree

| The sidecars | `propositions:prop-annotate` does |
| ------------ | --------------------------------- |
| the tree is in place; moves and types are missing | the moves-only path; the tree is left alone |
| a head is still `pending`; moves and types are missing | one full annotation |

#### Scenario: An invalid ledger is not repaired

- **WHEN** the state is `ledger-invalid`
- **THEN** the skill reports the validator's failures and invokes no other skill

### Requirement: Coverage is judged from the uncovered text

The skill SHALL run `check-extraction-coverage.py` on the lines between `\begin{document}` and `\end{document}`, on each file of a multi-file manuscript, and SHALL NOT use its exit code as the result. Only uncovered sentences of the body SHALL count as `ledger-incomplete`. LaTeX commands with no sentence, headings, front matter, author statements after the body, appendix instruments and bibliography SHALL NOT count. The skill SHALL list the location of every uncovered run it did not count, SHALL ask the author once which of them the author accepts leaving out, SHALL NOT accept one on the author's behalf, and SHALL pass to `propositions:prop-annotate` only the runs the author accepted, saying that the author accepted them in this conversation. When there is no uncovered run it did not count, the skill SHALL NOT ask the question and SHALL pass none. No file records an acceptance.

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

#### Scenario: No run was left out

- **WHEN** there is no uncovered run that the skill did not count
- **THEN** the skill asks the author no question about runs to leave out and passes no run to `propositions:prop-annotate`

##### Example: no run left out

| Runs not counted | The author's answer | Runs passed as accepted |
| ---------------- | ------------------- | ----------------------- |
| none | no question asked | none |
