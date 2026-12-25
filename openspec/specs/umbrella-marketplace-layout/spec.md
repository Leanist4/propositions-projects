# umbrella-marketplace-layout Specification

## Purpose

TBD - created by archiving change 'umbrella-marketplace-migration'. Update Purpose after archive.

## Requirements

### Requirement: Plugins monorepo layout with a single tool implementation

The repository SHALL host all plugin content under `plugins/<name>/` directories, with `plugins/propositions/` as the core plugin (validator scripts, audit chain, and the domain-general manuscript-QA skills). `plugins/flow/` holds the skills, documents and templates for laying out, revising and approving the flow of an article and for reporting its state; it holds no tool script and depends on the core plugin, and judging a flow stays with the core plugin. `plugins/cite-check/` holds the skill, the agents and the record format for checking the citations of a manuscript against the cited works; it holds no tool script and depends on no other plugin, because it needs no ledger. Each tool script SHALL have exactly one implementation, located under `plugins/propositions/scripts/`. Tools written in Swift are the exception to that location: they live in the one Swift package at the repository root (`Package.swift`, `Sources/`, `tests/PropositionsKitTests/`), outside every plugin directory. While the Python validators are not ported, four things the Swift commands need are written in both languages: deciding whether a `retired` block is well formed, reading a `location`, counting the lines of a manuscript file, and reading the `\input` tree. For the first the Swift code follows the ledger validator's `retired_problem`; for the second `parse_location_v16` (one difference is known: a line number too large for a 64-bit integer is refused in Swift); for the third the function `read_tex_lines` of the tool that writes `location`, `refresh-prop-locations.py`. Tests of the Swift package call the first three Python functions themselves, put the same inputs to both languages and compare the answers. Which file a name written in a `location` means is stated in the citation-order specification and follows what that tool writes. The `\input` tree is read by `resolve_input_tree` in Python and by `ReadingOrder` in Swift, by one set of rules with the differences that `multifile-manuscript-support` lists; the tests of both read the cases of `tests/fixtures/input-tree-cases.json`. A change to how that tool counts lines or names files, to `parse_location_v16`, to the validator's `retired_problem`, or to how either reader reads the tree SHALL be made in the other language in the same change. The checks of `tschema-check` are written twice as well, until its plugin calls the binary (specification `tschema-check`). No other logic is written twice. The repository SHALL NOT ship a plugin directory that contains no skills and no scripts.


#### Scenario: Core plugin owns the toolchain

- **WHEN** a maintainer edits a validator or audit script
- **THEN** the edit occurs in exactly one file under `plugins/propositions/scripts/`, and also in the Swift package when it changes one of the three things written in both languages
- **AND** no second copy of that script exists elsewhere in the repository except root-level shims

#### Scenario: Domain-general content stays in the core plugin

- **WHEN** a new skill, rule, or script is proposed for this repository
- **THEN** it is placed in `plugins/propositions/` unless it depends on a domain-specific toolchain (e.g. sympy substitution checking, Lean bridging), or belongs to an object that the maintainer has given a plugin of its own
- **AND** a separate `plugins/<domain>/` directory is created only at the moment such domain-specific content actually lands, never as an empty placeholder

#### Scenario: Checking citations against the works

- **WHEN** a skill is proposed whose request is to check the citations of a manuscript against the cited works
- **THEN** it is placed in `plugins/cite-check/`, which declares no dependency
- **AND** comparing the keys and labels of citations with the bibliography, without reading the works, stays with `propositions:prop-audit`, and the descriptions of both skills say which does what

#### Scenario: An object with a plugin of its own

- **WHEN** a skill is proposed whose request is to lay out, revise or approve the flow of an article, or to report its state
- **THEN** it is placed in `plugins/flow/`, its name begins with `flow-`, and `plugins/flow/` declares its dependency on `propositions`
- **AND** a request to have a flow judged is answered by `propositions:prop-proofread`, not by a skill of `plugins/flow/`
- **AND** the objects that have a plugin of their own are named here one by one: `flow`, and the citations of a manuscript, in `cite-check`. Another is added by changing this requirement, not by analogy

##### Example: the Swift package is at the root and nowhere else

- **GIVEN** the repository
- **WHEN** it is searched for Swift files
- **THEN** `Package.swift` is at the root, and no directory under `plugins/` holds a Swift file

##### Example: a location is read alike in both languages

- **GIVEN** a list of location strings, some written as the schema writes them and some not
- **WHEN** each is given to `parse_location_v16` and to the Swift package
- **THEN** both refuse the same strings and give the same line numbers and file for the others

##### Example: lines are counted alike in both languages

- **GIVEN** texts that hold line feeds, carriage returns, the two together, a form feed and a line separator
- **WHEN** each is split into lines as `refresh-prop-locations.py` splits it and as the Swift package splits it
- **THEN** the lines are the same

##### Example: a retired block is judged alike in both languages

- **GIVEN** `retired` values that are well formed and values that are not
- **WHEN** each is given to the validator's `retired_problem` and to the Swift package
- **THEN** both take the same values for a block that retires its proposition


<!-- @trace
source: idd-220-cite-check
updated: 2026-12-25
code:
  - .claude-plugin/marketplace.json
  - plugins/cite-check/.claude-plugin/plugin.json
  - plugins/cite-check/README.md
  - plugins/propositions/docs/SKILLS.md
  - plugins/propositions/skills/prop-audit/SKILL.md
tests:
  - tests/PropositionsKitTests/CiteCheckPluginTests.swift
  - tests/PropositionsKitTests/MarketplaceNameTests.swift
-->

<!-- @trace
source: idd-46-fix4
updated: 2026-12-24
code:
  - .claude-plugin/marketplace.json
  - Package.swift
tests:
  - tests/PropositionsKitTests/CiteOrderTests.swift
  - tests/PropositionsKitTests/ParityTests.swift
-->

---
### Requirement: Root-level CI entry shims preserve the pinned path contract

The repository SHALL keep root-level `scripts/` entries (at minimum `run-audit.sh` and `validate-propositions.py`) as forwarding shims that delegate to the implementations under `plugins/propositions/scripts/`, forwarding argv, stdout/stderr, and exit codes byte-for-byte. The root-level `scripts/` directory MAY also hold `release-signed.sh`, the maintainer's script for releasing the Swift binary; it is not an entry point for downstream CI and forwards to nothing. The root-level `tests/` invocation (`pytest tests/`) SHALL remain green.

#### Scenario: Pinned CI checkout keeps working across tags

- **WHEN** a downstream workflow checks out any tag of this repository and runs `propositions-plugin/scripts/run-audit.sh <target>`
- **THEN** the audit chain executes identically to invoking the implementation under `plugins/propositions/scripts/` directly
- **AND** the exit code and report output are unchanged by the shim layer

#### Scenario: Shim transparency verified by smoke test

- **WHEN** the test suite runs
- **THEN** a shim smoke test asserts that root-level invocation and core-plugin invocation produce identical exit codes and equivalent output for a fixture input

##### Example: the validator shim forwards its exit code and output

- **GIVEN** the fixture ledger of the shim smoke test
- **WHEN** `scripts/validate-propositions.py` at the root and the implementation under `plugins/propositions/scripts/` are each run on it
- **THEN** both exit with the same code and print the same output


<!-- @trace
source: idd-46-fix1-links
updated: 2026-12-24
code:
  - scripts/audit-citations.py
  - scripts/audit-code-manuscript.py
  - scripts/audit-symbols.py
  - scripts/audit-theorem-boundaries.py
  - scripts/migrate-json-to-jsonl.py
  - scripts/migrate-prop-id-to-uuid.py
  - scripts/refresh-prop-locations.py
  - scripts/run-audit.sh
  - scripts/validate-propositions.py
tests:
  - tests/test_root_shims.py
-->

---
### Requirement: Umbrella marketplace manifest

The `.claude-plugin/marketplace.json` SHALL declare the marketplace name `manuscript-tools` and SHALL list one entry per plugin directory that exists under `plugins/`, with `source` values pointing at `./plugins/<name>`. The manifest SHALL NOT retain the legacy single `"./"` entry, and SHALL NOT list an entry whose target directory contains no skills and no scripts. The install commands of the README and the commands of `docs/RELEASE-FLOW.md` SHALL use the same marketplace name as the manifest.

#### Scenario: Marketplace lists the core plugin

- **WHEN** a user registers the marketplace and lists available plugins
- **THEN** `propositions` appears and is installable from its `./plugins/propositions` source
- **AND** no entry resolves to a directory without installable content

#### Scenario: The manifest, the specification and the documents name one marketplace

- **WHEN** the manifest, this requirement, the "Install" section of the README and `docs/RELEASE-FLOW.md` are read
- **THEN** each names the marketplace `manuscript-tools`
- **AND** neither the "Install" section nor `docs/RELEASE-FLOW.md` names `propositions-projects`

---
### Requirement: Supported ledger schema range is declared, not vendored

The core plugin SHALL declare the supported propositions-ledger schema range (currently up to 1.9) in its plugin description and in a "Schema compatibility" section of its README. The repository SHALL NOT hold a copy of any manuscript's SCHEMA.md. The canonical contract is `docs/SCHEMA.md`; `plugins/propositions/docs/SCHEMA.md` SHALL be a copy of it with the same bytes, which `propositions:prop-onboard` copies into a new ledger, because an installed plugin holds nothing from outside its directory. A ledger that exists goes by its own copy.

#### Scenario: User checks schema compatibility

- **WHEN** a user reads the core plugin's README or manifest description
- **THEN** the supported schema range is stated, including version-conditional validator rules (v1.2+ / v1.4+)
- **AND** no manuscript's SCHEMA.md is in this repository

#### Scenario: A ledger is made from the installed plugin alone

- **WHEN** `propositions:prop-onboard` makes a ledger where only the plugin is installed
- **THEN** `SCHEMA.md` and `EXTRACTION-PROMPT.md` are found at the paths the skill names, inside the plugin
- **AND** the `SCHEMA.md` of the plugin has the bytes of `docs/SCHEMA.md` of the repository


<!-- @trace
source: idd-176-schema-range
updated: 2026-12-03
code:
  - plugins/propositions/.claude-plugin/plugin.json
  - plugins/propositions/README.md
tests:
  - tests/PropositionsKitTests/SchemaRangeTests.swift
-->

---
### Requirement: Migration notes for installed users

The repository README SHALL contain a "Migration notes" section describing how existing users move from an earlier name of the marketplace (`propositions`, then `propositions-projects`) and from the deprecated psychquant-claude-plugins math-tools plugin, including the uninstall-before-install guidance that prevents same-name skill collisions during the transition.

#### Scenario: Legacy marketplace registrant migrates

- **WHEN** a user who registered the marketplace under its legacy name reads the Migration notes
- **THEN** the notes state whether `claude plugin marketplace update` follows the rename, and if not, provide the exact remove/re-add command sequence

#### Scenario: An install from propositions-projects moves to the new name

- **WHEN** a user who installed plugins from the marketplace `propositions-projects` reads the Migration notes
- **THEN** the notes state that the install keeps working and keeps updating under its old id
- **AND** they give the commands that remove the old marketplace, add `ManuscriptTools/manuscript-tools` and install the plugins again
- **AND** they state that removing the old marketplace uninstalls its plugins and deletes their data directories

#### Scenario: math-tools user migrates without skill collisions

- **WHEN** a user with the deprecated `math-tools` plugin from the psychquant-claude-plugins marketplace installs the core propositions plugin
- **THEN** the Migration notes instruct removing the old plugin so that same-name skills do not coexist
- **AND** the notes state that `math-tools` is not re-published by this marketplace, so the skills are invoked as `propositions:<skill>` after migration

---
### Requirement: Skills find their plugin without the marketplace name

A skill that needs the root directory of its plugin in a command SHALL take it from the text `${CLAUDE_PLUGIN_ROOT}`, written without a default value, because Claude Code replaces only that exact text when it loads the skill. No SKILL.md SHALL name the plugin cache, whose path holds the name of the marketplace the plugin was installed from.

#### Scenario: An install under another marketplace name runs the skills

- **WHEN** a skill of the `propositions` plugin runs in an install whose marketplace is registered under a name other than the one in the manifest
- **THEN** its commands use the files of the copy of the plugin that is running

##### Example: lines that set the plugin root

| line in a SKILL.md | accepted |
| --- | --- |
| `PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"` | yes |
| `PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT:-$HOME/plugin}"` | no: Claude Code does not replace the form with a default value |
| `PLUGIN_ROOT="$(ls -d "$HOME"/.claude/plugins/cache/manuscript-tools/propositions/*/ \| tail -1)"` | no: it names the cache, and the newest copy need not be the one running |

---
### Requirement: A trace note names files that implement its requirement

A trace note, the comment `<!-- @trace … -->` after a requirement of a main specification, SHALL name at least one file that is in the repository, and SHALL NOT name an editor workspace file (`*.code-workspace`). A requirement may have no trace note.

`spectra archive` fills the note from the files recorded for the tasks of the change; when none are recorded, it takes the files that `git status` lists at that moment, which are not the implementation when that is committed already. `CLAUDE.md` SHALL therefore tell contributors to mark each task done with `spectra task done --change <change> <task> --file <file>`, one `--file` for each file of the task, before the change is archived, and to leave the record of the change under `.spectra/touched/` in place until the archive has run.

#### Scenario: The specifications are checked

- **WHEN** the repository's test suite runs
- **THEN** it fails for a trace note that names no file of the repository, for one that names an editor workspace file, and when `CLAUDE.md` does not hold the instruction

<!-- @trace
source: idd-67-fix1
updated: 2026-12-24
code:
  - CLAUDE.md
  - tests/PropositionsKitTests/TraceNotesTests.swift
-->
