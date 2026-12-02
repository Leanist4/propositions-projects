## MODIFIED Requirements

### Requirement: Extraction ships as its own skill

The propositions plugin SHALL ship a skill whose `SKILL.md` declares `name: prop-extract`, located under the plugin's `skills/prop-extract/` directory. No other skill of the plugin SHALL describe the extraction procedure; a skill that needs text extracted SHALL name `propositions:prop-extract`.

#### Scenario: Skill is present in the published payload

- **WHEN** the plugin payload is inspected
- **THEN** `plugins/propositions/skills/prop-extract/SKILL.md` exists with frontmatter `name: prop-extract`, and no other `SKILL.md` in the repository declares `name: prop-extract`

#### Scenario: Other skills point to the extraction skill

- **WHEN** a reader opens a skill of the plugin that mentions extracting text into propositions, other than `propositions:prop-extract`
- **THEN** that skill names `propositions:prop-extract` as the procedure for extraction and does not restate its steps

### Requirement: A revised manuscript is brought up through the revise commands

The `propositions:prop-sync` skill SHALL bring a ledger up to a manuscript revised after the ledger was extracted. It runs, in this order: `propositions revise relocate`; a look at the missing propositions with the ledger validator, so that one the validator still matches after its normalisation is not retired; extraction of the text the coverage check reports as uncovered, by the steps of `propositions:prop-extract`; `propositions revise retire` with the replacements of each missing proposition, or none for a deletion; `propositions revise redirect`; `propositions ledger-order --tex`; the gates (the validator, the coverage check over the revised ranges, `propositions revise check`); and a second reading of the claim types of the new propositions by a reader who does not see them, whose differences the user decides. The commands run through the plugin's launcher, which runs only the pinned binary; when the launcher runs nothing, the skill stops and says that it needs the tool. Every step that writes the ledger is shown as a dry run first and written only after the user confirms it. An ambiguous proposition is placed by the user before any retirement.

The skill is done when the validator passes, the coverage check reports no uncovered text in the revised ranges, `revise check` reports no problem, and every retirement made in the run has a `replaced_by`. The skill reports the counts of each step.

No executable check: the mode is instructions that a model follows; the commands it runs are tested under the capability `revise`.

#### Scenario: A revised manuscript is brought up

- **WHEN** the user asks to re-extract a revised manuscript
- **THEN** the skill runs the revision procedure and ends with the four conditions of done, or says which one is not met
