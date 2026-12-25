## MODIFIED Requirements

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
