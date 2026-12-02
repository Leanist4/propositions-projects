## ADDED Requirements

### Requirement: Reading the state and running the next step are two skills

`propositions:prop-status` SHALL determine the state, produce the read-out and the report, write nothing to the manuscript, the ledger, the sidecars or the outline files, and invoke no other skill. `propositions:prop-all` SHALL determine the state by the same procedure, act on it as the requirement "Each state has one action" says, and end with the same read-out. The two skills SHALL read the procedure that determines the state from one file of the plugin, so that on the same files they report the same state.

In the other requirements of this specification, "the skill" is `propositions:prop-all` where the requirement is about acting on a state, stopping, or the steps that run only on request. It is both skills where the requirement is about determining the state, judging coverage, what the article owes, writing nothing, or the read-out.

#### Scenario: Asking for the state changes nothing

- **WHEN** `propositions:prop-status` runs on a manuscript whose state is `ledger-incomplete`
- **THEN** it reports that state and names the skill that would run next, invokes no skill, and every file of the manuscript, the ledger, the sidecars and the outline is unchanged

#### Scenario: Both skills report the same state

- **WHEN** `propositions:prop-status` and `propositions:prop-all` each determine the state of the same ledger directory and main file
- **THEN** both name the same state

##### Example: one manuscript, two skills

| Files present | `prop-status` reports | `prop-all` does first |
| ------------- | --------------------- | --------------------- |
| a main file and no `_meta.json` | `no-ledger` | invokes `propositions:prop-onboard` |
| a ledger that fails `validate-propositions.py` | `ledger-invalid` | stops and points to `propositions:prop-validate` |
| a valid, fully covered ledger and no `structure.json` | `no-structure` | invokes `propositions:prop-annotate` |

## MODIFIED Requirements

### Requirement: Each state has one action

`propositions:prop-all` SHALL act on the state as follows and in no other way: `no-ledger` invokes `propositions:prop-onboard`; `ledger-invalid` stops and points to `propositions:prop-validate`; `ledger-incomplete` invokes `propositions:prop-extract` on one section at a time; `no-structure` invokes `propositions:prop-annotate`, which annotates in batches when the ledger holds 100 or more propositions and in one pass otherwise; `structure-invalid` stops and points to `propositions:prop-annotate`; `no-moves` invokes the moves-only path of `propositions:prop-annotate` at any length; `ready` produces the read-out and the report. After an invoked skill finishes, the skill SHALL determine the state again. The skill SHALL NOT restate the procedure of an invoked skill.

#### Scenario: A long manuscript without sidecars

- **WHEN** the state is `no-structure` and the ledger holds 300 propositions
- **THEN** the skill invokes `propositions:prop-annotate`, which annotates in batches

#### Scenario: A short manuscript without sidecars

- **WHEN** the state is `no-structure` and the ledger holds 40 propositions
- **THEN** the skill invokes `propositions:prop-annotate`, which annotates in one pass

#### Scenario: A short manuscript without moves

- **WHEN** the state is `no-moves` and the ledger holds 40 propositions
- **THEN** the skill invokes the moves-only path of `propositions:prop-annotate`, which leaves the dependency tree alone

#### Scenario: An invalid ledger is not repaired

- **WHEN** the state is `ledger-invalid`
- **THEN** the skill reports the validator's failures and invokes no other skill

### Requirement: Coverage is judged from the uncovered text

The skill SHALL run `check-extraction-coverage.py` on the lines between `\begin{document}` and `\end{document}`, on each file of a multi-file manuscript, and SHALL NOT use its exit code as the result. Only uncovered sentences of the body SHALL count as `ledger-incomplete`. LaTeX commands with no sentence, headings, front matter, author statements after the body, appendix instruments and bibliography SHALL NOT count. The skill SHALL list the location of every uncovered run it did not count, and SHALL pass those runs to `propositions:prop-annotate` when it invokes it.

#### Scenario: A complete ledger with uncovered commands

- **WHEN** the coverage check exits 1 and the only uncovered runs are a bare `\vspace{1em}` and back matter
- **THEN** the state is not `ledger-incomplete`, and the report lists those locations

#### Scenario: An unextracted section

- **WHEN** the coverage check reports the sentences of one section as uncovered
- **THEN** the state is `ledger-incomplete`; with `propositions:prop-all`, `propositions:prop-extract` runs on that section, and with `propositions:prop-status`, the state is named and `propositions:prop-extract` is named as the next skill

### Requirement: Three steps run only on request

The default depth SHALL end at the `ready` read-out. `propositions:prop-proofread`, `propositions:prop-audit` and `propositions:prop-clarify` SHALL run only when the user asks for them. The walk over a ledger by `propositions:prop-proofread`, and `propositions:prop-audit`, SHALL require a ledger that passes `validate-propositions.py`; the readability sweep of `propositions:prop-proofread` and `propositions:prop-clarify` SHALL run in any state. The report SHALL say what each step not run would answer.

#### Scenario: Default depth

- **WHEN** the user asks to analyze an article and names no optional step
- **THEN** none of the three steps runs and the report names them

#### Scenario: Readability only on a manuscript with no ledger

- **WHEN** the state is `no-ledger` and the user asks only for a readability sweep of a section or of the manuscript
- **THEN** the readability sweep of `propositions:prop-proofread` runs and no ledger is created

#### Scenario: One passage made readable on a manuscript with no ledger

- **WHEN** the state is `no-ledger` and the user points at one passage and asks only that it be made readable
- **THEN** `propositions:prop-clarify` runs and no ledger is created

### Requirement: Whole-article requests route to the entry point

The description of `propositions:prop-status` SHALL claim requests to analyze a whole article or to say how far it has got, and the description of `propositions:prop-all` SHALL claim requests to go through a whole article or to run its next step. Both SHALL direct requests about one passage, the next sentence, one passage's readability or validating a ledger to `propositions:prop-extract`, `propositions:prop-next`, `propositions:prop-clarify` and `propositions:prop-validate`. Every other skill of the plugin SHALL stay directly invocable.

#### Scenario: A whole-article request

- **WHEN** a user asks to analyze this paper
- **THEN** the request matches `propositions:prop-status`

#### Scenario: A next-sentence request

- **WHEN** a user asks what to write next in a draft section
- **THEN** the request matches `propositions:prop-next` and neither `propositions:prop-status` nor `propositions:prop-all`

#### Scenario: A request to run the next step

- **WHEN** a user asks to go through this paper and do whatever comes next
- **THEN** the request matches `propositions:prop-all`
