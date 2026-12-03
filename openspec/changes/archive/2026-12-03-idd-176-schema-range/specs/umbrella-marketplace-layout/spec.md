## MODIFIED Requirements

### Requirement: Supported ledger schema range is declared, not vendored

The core plugin SHALL declare the supported propositions-ledger schema range (currently up to 1.9) in its plugin description and in a "Schema compatibility" section of its README. The repository SHALL NOT vendor a copy of any manuscript's SCHEMA.md.

#### Scenario: User checks schema compatibility

- **WHEN** a user reads the core plugin's README or manifest description
- **THEN** the supported schema range is stated, including version-conditional validator rules (v1.2+ / v1.4+)
- **AND** no SCHEMA.md copy exists in this repository
