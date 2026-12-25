## MODIFIED Requirements

### Requirement: Documented release procedure

The repository SHALL contain a release-flow document (docs/RELEASE-FLOW.md) describing the ordered procedure: version bump, manifest sync, the section of `CHANGELOG.md`, verification, tag, push, and the `claude plugin marketplace update` verification step for installed users. The same document SHALL describe the release of the command-line binary as a separate procedure: the script that performs it, the version it is checked against, its own family of tags (`propositions-cli-v<X.Y.Z>`), the contract statement its release notes carry, and that it is run by the maintainer only.

The rules for the section of `CHANGELOG.md`, with the statement it carries, SHALL stand before the verification step that asks for the section and before the step that makes the tag. A release has one section, whatever number of plugins it changes. The document SHALL have the maintainer ask the remote for the tag after the push, and SHALL say what to do when a release was left without its contract statement (it is added in a new commit, and the tag goes there) or without its tag (it goes on the commit that changed the version), with the commands that name the commit, push the tag and ask the remote for it, and that a tag on the remote is never moved: when the statement was forgotten and the tag is already there, only the statement is added. It SHALL say when a tag of the form `<plugin>--v<X.Y.Z>` is needed: only when a plugin writes a version range for its dependency. The manifest of every plugin SHALL name its author.

#### Scenario: Maintainer follows the documented flow

- **WHEN** a maintainer prepares a release
- **THEN** docs/RELEASE-FLOW.md provides the complete ordered checklist without requiring knowledge from outside this repository

#### Scenario: Maintainer releases the binary

- **WHEN** a maintainer wants to publish the `propositions` binary
- **THEN** docs/RELEASE-FLOW.md names the script, the version file and the tag to use, and says how the `propositions` plugin comes to the new binary

##### Example: the release document names the binary's script, version file and tag

- **GIVEN** docs/RELEASE-FLOW.md
- **WHEN** its section on releasing the command-line binary is read
- **THEN** it names `scripts/release-signed.sh`, `Sources/PropositionsKit/Version.swift`, the tag form `propositions-cli-v<X.Y.Z>` and the statement `Pinned entry-point contract unchanged`
