## MODIFIED Requirements

### Requirement: Onboarding scaffolds a ledger for a manuscript without one

The plugin SHALL provide an onboarding skill, `propositions:prop-onboard`, that, given a manuscript repository containing a target `.tex` main file but no propositions ledger, creates the ledger directory with: a `README.md`, a pinned copy of the canonical `SCHEMA.md`, a pinned copy of `EXTRACTION-PROMPT.md`, a populated `_meta.json`, an empty `main.jsonl`, and a `_smoke_tests/` skeleton. The pinned copies SHALL be taken from the plugin's canonical sources at scaffold time, not from a separately maintained template copy. The onboarding skill SHALL ask the user which ledger profile the manuscript uses, offering exactly `default` and `empirical`, and the populated `_meta.json` SHALL record `schema_version` `1.9` together with the selected `profile`.

The directory the skill proposes SHALL be `propositions` beside the main file, or, when the main file is in a directory whose name marks a version or a date, beside the outermost such directory. The outline skills propose the same directory (specification `article-outline`). Before it proposes, the skill SHALL look in the repository for the files of an outline whose records name files of this manuscript, and offer the directory that holds them as the placement; the user decides. It SHALL NOT move the outline files, and says so when the user chooses another directory.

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

#### Scenario: an outline is found elsewhere

- **WHEN** the repository holds the files of an outline of this manuscript in a directory other than the one the skill would propose
- **THEN** the skill names that directory and offers it, and moves no file

#### Scenario: profile recorded at scaffold time

- **WHEN** the user selects `empirical` when the onboarding skill asks for the ledger profile and confirms the dry-run listing
- **THEN** the created `_meta.json` contains `"schema_version": "1.9"` and `"profile": "empirical"`

#### Scenario: refuse to overwrite an existing ledger

- **WHEN** the onboarding skill runs against a placement layer that already contains a `main.jsonl` or `_meta.json`
- **THEN** the operation aborts with a message identifying the existing ledger and suggesting `propositions:prop-validate`, `propositions:prop-sync` or `propositions:prop-extract` instead, and no file is written

#### Scenario: an empty ledger is ready for extraction

- **WHEN** the onboarding skill has scaffolded a ledger and no proposition has been extracted
- **THEN** `validate-propositions.py` exits 0 on the empty `main.jsonl`, and `check-extraction-coverage.py` reports the manuscript's body as uncovered
