# manuscript-onboarding Specification

## Purpose

TBD - created by archiving change 'add-manuscript-onboarding'. Update Purpose after archive.

## Requirements

### Requirement: Scaffold writes are dry-run gated

The onboarding skill SHALL present a dry-run listing of every file it would create (with target paths) and obtain explicit user confirmation before writing anything into the user's repository.

#### Scenario: user declines at confirmation

- **WHEN** the dry-run listing is shown and the user declines
- **THEN** no file is created and the operation reports abort without error


<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - plugins/propositions/skills/prop-onboard/SKILL.md
tests:
  - tests/PropositionsKitTests/LedgerSkillsTests.swift
-->

---
### Requirement: Onboarding hands off to extraction and validation

After scaffolding, the onboarding skill SHALL instruct the user to proceed with the `propositions:prop-extract` skill, which ends with the ledger validator gate, and SHALL NOT itself perform extraction.

#### Scenario: post-scaffold guidance

- **WHEN** scaffolding completes successfully
- **THEN** the completion report names `propositions:prop-extract` as the next step, states that it ends with the ledger validator gate, and gives the resolved `--jsonl` and `--tex` paths for this repo


<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - plugins/propositions/skills/prop-onboard/SKILL.md
tests:
  - tests/PropositionsKitTests/LedgerSkillsTests.swift
-->

---
### Requirement: Onboarding surfaces the lifecycle playbook

The plugin SHALL ship a lifecycle playbook document covering the full adoption arc (onboard, first extraction and validation, day-to-day drift maintenance, pre-submission proofread/audit cadence, new-draft re-anchoring, and line-anchored co-author correspondence as a repo-level convention), using the Hsu case as the worked example. The scaffold README written by the onboarding skill SHALL summarize this lifecycle briefly and link to the playbook rather than copying it.

#### Scenario: scaffolded README points to the playbook

- **WHEN** the onboarding skill completes a scaffold
- **THEN** the created ledger README contains a lifecycle summary and a reference to the plugin's playbook document, and no full playbook copy exists in the user's repository


<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - plugins/propositions/docs/PLAYBOOK.md
  - plugins/propositions/skills/prop-onboard/SKILL.md
  - plugins/propositions/templates/ledger/README.md
tests:
  - tests/PropositionsKitTests/LedgerSkillsTests.swift
-->

---
### Requirement: Onboarding scaffolds a ledger for a manuscript without one

The plugin SHALL provide an onboarding skill, `propositions:prop-onboard`, that, given a manuscript repository containing a target `.tex` main file but no propositions ledger, creates the ledger directory with: a `README.md`, a pinned copy of the canonical `SCHEMA.md`, a pinned copy of `EXTRACTION-PROMPT.md`, a populated `_meta.json`, an empty `main.jsonl`, and a `_smoke_tests/` skeleton. The pinned copies SHALL be taken from the plugin's canonical sources at scaffold time, not from a separately maintained template copy. The onboarding skill SHALL ask the user which ledger profile the manuscript uses, offering exactly `default` and `empirical`, and the populated `_meta.json` SHALL record `schema_version` `1.9` together with the selected `profile`.

The directory the skill proposes SHALL be `propositions` beside the main file, or, when the main file is in a directory that holds one version of the manuscript and is replaced by the next, beside the outermost such directory below the root of the outermost repository; a version directory that is a submodule counts. A date in the name of the paper's own directory makes it no version directory. When that place already holds the ledger or the outline of another manuscript, the skill SHALL say so and SHALL NOT propose it; one that names a file of this paper in another version directory, or a file that is not there any more, may be this manuscript's own, and the skill SHALL ask. The outline skills propose by the same rule, written in the same words (specification `article-outline`).

Before it proposes, the skill SHALL look for the files of an outline in the repository of the main file and, when that is a submodule, in the outermost repository; a `file` in their records is a path from the root of the repository that holds them. It SHALL offer the directory of an outline whose records name a file of this manuscript as the placement. An outline whose records name no file SHALL be named too, with the question whether it is the outline of this manuscript. The user decides. It SHALL NOT move the outline files, and says so when the user chooses another directory.

#### Scenario: scaffold on a bare manuscript repo

- **WHEN** the onboarding skill runs against a repo whose confirmed main file is `manuscript/parametric_bootstrapping_se/05xx-2026/main_new.tex` and no `propositions/` ledger exists at the chosen placement layer
- **THEN** after user confirmation the ledger directory exists with all six scaffold artifacts, and `_meta.json` records `source.file` as the confirmed main-file path relative to the repo root together with the anchoring commit SHA of the manuscript repo's current HEAD

#### Scenario: the outline and the ledger get the same directory

- **WHEN** a manuscript has neither a ledger nor an outline, and an outline is made first and a ledger later, each in the directory proposed
- **THEN** both are in one directory

##### Example: the proposed directory

| Main file | Proposed directory |
|---|---|
| `manuscript/main.tex` | `manuscript/propositions` |
| `manuscript/<paper>/05xx-2026/main_new.tex` | `manuscript/<paper>/propositions` |
| `manuscript/<paper>/v2/05xx-2026/main.tex` | `manuscript/<paper>/propositions` |
| `manuscript/<paper>/v2/main.tex`, where `v2` is a submodule | `manuscript/<paper>/propositions` of the repository above |
| `papers/20260502_A/main.tex` | `papers/20260502_A/propositions` |
| `main.tex` at the root of a repository named `paper-2026` | `propositions` at that root |

#### Scenario: an outline is found elsewhere

- **WHEN** the repository holds the files of an outline of this manuscript in a directory other than the one the skill would propose
- **THEN** the skill names that directory and offers it, and moves no file

#### Scenario: profile recorded at scaffold time

- **WHEN** the user selects `empirical` when the onboarding skill asks for the ledger profile and confirms the dry-run listing
- **THEN** the created `_meta.json` contains `"schema_version": "1.9"` and `"profile": "empirical"`

#### Scenario: refuse to overwrite an existing ledger

- **WHEN** the onboarding skill runs against a placement layer that already contains a `main.jsonl` or `_meta.json`
- **THEN** the operation aborts with a message identifying the existing ledger and suggesting `propositions:prop-validate`, `propositions:prop-sync` or `propositions:prop-extract` instead, and no file is written

#### Scenario: a file of the listing is there already

- **WHEN** the chosen directory holds no `main.jsonl` and no `_meta.json`, and holds a `README.md`
- **THEN** the listing marks `README.md` as kept, and the scaffold does not write it

#### Scenario: an old copy of the schema is there already

- **WHEN** the chosen directory holds no `main.jsonl` and no `_meta.json`, and holds a `SCHEMA.md` or an `EXTRACTION-PROMPT.md` that differs from the copy the scaffold makes
- **THEN** the listing marks it as replaced, and the scaffold writes the new copy, so that the version `_meta.json` names is that of the schema beside it; when git does not hold the old file as it is, the skill stops before it writes anything

#### Scenario: an empty ledger is ready for extraction

- **WHEN** the onboarding skill has scaffolded a ledger and no proposition has been extracted
- **THEN** `validate-propositions.py` exits 0 on the empty `main.jsonl`, and `check-extraction-coverage.py` reports the manuscript's body as uncovered

---

<!-- @trace
source: idd-83-fix1
updated: 2026-12-24
code:
  - CHANGELOG.md
  - plugins/propositions/docs/OUTLINE.md
  - plugins/propositions/docs/skill-setup/outline-actions.md
  - plugins/propositions/skills/prop-onboard/SKILL.md
  - tests/PropositionsKitTests/LedgerSkillsTests.swift
-->

<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - docs/SCHEMA.md
  - plugins/propositions/docs/EXTRACTION-PROMPT.md
  - plugins/propositions/skills/prop-onboard/SKILL.md
  - plugins/propositions/templates/ledger/README.md
tests:
  - tests/PropositionsKitTests/LedgerSkillsTests.swift
-->
