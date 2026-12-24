# article-analysis Specification

## Purpose

Article analysis is the entry point for a whole LaTeX manuscript, carried out by two skills: `propositions:prop-status` determines how far the manuscript has got and reports it, and `propositions:prop-all` runs the next unfinished step through the existing skills and reports the result, so that a user does not have to remember their order and preconditions. The requirement "Reading the state and running the next step are two skills" says which of the two "the skill" is in each requirement of this specification.

## Requirements

### Requirement: Analysis determines its state from the files

The skill SHALL determine the manuscript's state from the ledger, the manuscript and the sidecars each time it runs, and SHALL keep no progress file. The states SHALL be exactly these seven, evaluated in this order, and the first that holds SHALL be the current state: `no-ledger` when `_meta.json` is missing from the ledger directory; `ledger-invalid` when `validate-propositions.py` exits non-zero; `ledger-incomplete` when the coverage check reports uncovered body text; `no-structure` when `structure.json` or `discourse.jsonl` is missing; `structure-invalid` when `validate-structure.py --partial` exits non-zero; `no-moves` when `structure-metrics.py` reports no `moves` field, or `proposition_share` or `paragraph_share` below 1; and `ready` otherwise. The skill SHALL state the current state and the action it will take before taking it.

#### Scenario: A manuscript with no ledger

- **WHEN** the ledger directory has no `_meta.json`
- **THEN** the state is `no-ledger`

#### Scenario: A freshly scaffolded ledger

- **WHEN** the ledger directory has `_meta.json` and an empty `main.jsonl`
- **THEN** the state is `ledger-incomplete`

#### Scenario: A failing ledger outranks missing sidecars

- **WHEN** `validate-propositions.py` exits non-zero and no sidecars exist
- **THEN** the state is `ledger-invalid`

#### Scenario: Sidecars without moves

- **WHEN** the ledger and sidecars pass and `structure-metrics.py` reports no `moves` field
- **THEN** the state is `no-moves`

#### Scenario: A run after an interruption resumes

- **WHEN** an earlier run stopped after the ledger was completed
- **THEN** the next run determines the state `no-structure` from the files and continues from there


<!-- @trace
source: add-analyze-entry-skill
updated: 2026-12-24
code:
  - plugins/propositions/skills/prop-status/SKILL.md
tests:
  - tests/test_plugin_payload_tracked.py
-->

---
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


<!-- @trace
source: add-analyze-entry-skill
updated: 2026-12-24
code:
  - plugins/propositions/skills/prop-all/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
  - tests/PropositionsKitTests/Round5PropFixTests.swift
  - tests/PropositionsKitTests/Round5PropositionsTests.swift
-->

---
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


<!-- @trace
source: add-analyze-entry-skill
updated: 2026-12-24
code:
  - plugins/propositions/scripts/check-extraction-coverage.py
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
tests:
  - tests/PropositionsKitTests/AnnotationPathFindingsTests.swift
  - tests/PropositionsKitTests/Round5PropositionsTests.swift
  - tests/PropositionsKitTests/UncoveredTextAcceptanceTests.swift
-->


<!-- @trace
source: fix-coverage-bare-commands
updated: 2026-12-24
code:
  - plugins/propositions/scripts/check-extraction-coverage.py
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
tests:
  - tests/PropositionsKitTests/AnnotationPathFindingsTests.swift
  - tests/PropositionsKitTests/Round5PropositionsTests.swift
  - tests/PropositionsKitTests/UncoveredTextAcceptanceTests.swift
-->

---
### Requirement: What the article owes is a finding

The skill SHALL run `validate-structure.py` without `--partial` once the state is `ready`, and SHALL report its failures as findings about the article. Those failures SHALL NOT stop the analysis and SHALL NOT change the state.

#### Scenario: An undischarged commitment

- **WHEN** the check without `--partial` fails because a commitment was never discharged
- **THEN** the report lists that commitment and the analysis still completes


<!-- @trace
source: add-analyze-entry-skill
updated: 2026-12-24
code:
  - plugins/propositions/scripts/validate-structure.py
  - plugins/propositions/skills/prop-status/SKILL.md
tests:
  - tests/test_plugin_payload_tracked.py
-->

---
### Requirement: The entry point writes nothing itself

The skill SHALL NOT write to the manuscript, the ledger or the sidecars, and SHALL NOT answer a confirmation on the user's behalf. Every write SHALL happen inside the invoked skill, under that skill's own dry-run and confirmation. The report SHALL list the files written during the run. When no write was confirmed, the fingerprints of the manuscript, `main.jsonl`, `structure.json` and `discourse.jsonl` SHALL match those taken at the start.

#### Scenario: A run that writes nothing

- **WHEN** the state is `ready` at the start
- **THEN** all four fingerprints are unchanged at the end

#### Scenario: A confirmation stays with the user

- **WHEN** an invoked skill asks to confirm a write to `main.jsonl`
- **THEN** the skill leaves the answer to the user


<!-- @trace
source: add-analyze-entry-skill
updated: 2026-12-24
code:
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
tests:
  - tests/test_plugin_payload_tracked.py
-->

---
### Requirement: Analysis stops rather than works around

The skill SHALL stop and report the current state when the user declines a confirmation, when an invoked skill stops or fails, or when a tool exits with an error. The skill SHALL NOT retry, SHALL NOT work around the failure, and SHALL say that running it again resumes from the files.

#### Scenario: The user declines

- **WHEN** the user declines the write of `extract` for one section
- **THEN** the skill stops and reports the state and that running it again resumes

#### Scenario: A tool error

- **WHEN** `structure-metrics.py` exits 2
- **THEN** the skill stops and reports the error, and no state is assumed


<!-- @trace
source: add-analyze-entry-skill
updated: 2026-12-24
code:
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
tests:
  - tests/test_plugin_payload_tracked.py
-->

---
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


<!-- @trace
source: add-analyze-entry-skill
updated: 2026-12-24
code:
  - plugins/propositions/skills/prop-all/SKILL.md
tests:
  - tests/test_plugin_payload_tracked.py
-->

---
### Requirement: The analysis ends with a read-out and a report

In state `ready` the skill SHALL write the output of `structure-explain.py --all` to a staging file outside the ledger directory and SHALL show the section the user named, or the first section when none was named. The report SHALL contain exactly these items: the state reached and the steps run; the validator result; the uncovered runs not counted, by location; the sections with their roles and the paragraph count; the counts of moves and paragraph types; the findings from the check without `--partial`; the path of the read-out; the files written; the optional steps not run; and the next step.

#### Scenario: The report on a finished analysis

- **WHEN** the state is `ready`
- **THEN** the report contains every listed item and the read-out path exists outside the ledger directory


<!-- @trace
source: add-analyze-entry-skill
updated: 2026-12-24
code:
  - plugins/propositions/scripts/structure-explain.py
  - plugins/propositions/skills/prop-status/SKILL.md
tests:
  - tests/test_plugin_payload_tracked.py
-->

---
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

---

<!-- @trace
source: add-analyze-entry-skill
updated: 2026-12-24
code:
  - plugins/propositions/docs/SKILLS.md
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
tests:
  - tests/test_plugin_payload_tracked.py
-->

---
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

<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
tests:
  - tests/PropositionsKitTests/CompositionSkillsTests.swift
-->
