## MODIFIED Requirements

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
