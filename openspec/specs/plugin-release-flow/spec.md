# plugin-release-flow Specification

## Purpose

TBD - created by archiving change 'umbrella-marketplace-migration'. Update Purpose after archive.

## Requirements

### Requirement: Versioned release with manifest synchronization

Every release of a plugin in this marketplace SHALL bump the plugin's `plugin.json` version, update the corresponding `marketplace.json` entry to the same version, and create a git tag, in one coherent change. A release SHALL NOT leave `marketplace.json` referring to a version that differs from the plugin manifest.

#### Scenario: Release keeps manifests in sync

- **WHEN** a maintainer publishes a new version of the core plugin
- **THEN** `plugins/propositions/.claude-plugin/plugin.json` and the `marketplace.json` entry carry the same new version
- **AND** a git tag exists for the release commit

#### Scenario: Drifted manifests block the release

- **WHEN** the release procedure detects that the marketplace entry version differs from the plugin manifest version
- **THEN** the release is not published until the mismatch is fixed

---
### Requirement: Documented release procedure

The repository SHALL contain a release-flow document (docs/RELEASE-FLOW.md) describing the ordered procedure: version bump, manifest sync, tag, push, and the `claude plugin marketplace update` verification step for installed users. The same document SHALL describe the release of the command-line binary as a separate procedure: the script that performs it, the version it is checked against, its own family of tags (`propositions-cli-v<X.Y.Z>`), the contract statement its release notes carry, and that it is run by the maintainer only.


The document SHALL have the maintainer ask the remote for the tag after the push, and SHALL say what to do when a release was left without its contract statement (it is added in a new commit, and the tag goes there) or without its tag (it goes on the commit that changed the version), and that a tag on the remote is never moved. It SHALL say when a tag of the form `<plugin>--v<X.Y.Z>` is needed: only when a plugin writes a version range for its dependency. The manifest of every plugin SHALL name its author.

#### Scenario: Maintainer follows the documented flow

- **WHEN** a maintainer prepares a release
- **THEN** docs/RELEASE-FLOW.md provides the complete ordered checklist without requiring knowledge from outside this repository

#### Scenario: Maintainer releases the binary

- **WHEN** a maintainer wants to publish the `propositions` binary
- **THEN** docs/RELEASE-FLOW.md names the script, the version file and the tag to use, and says that no plugin downloads the binary yet

##### Example: the release document names the binary's script, version file and tag

- **GIVEN** docs/RELEASE-FLOW.md
- **WHEN** its section on releasing the command-line binary is read
- **THEN** it names `scripts/release-signed.sh`, `Sources/PropositionsKit/Version.swift`, the tag form `propositions-cli-v<X.Y.Z>` and the statement `Pinned entry-point contract unchanged`

---

<!-- @trace
source: idd-46-fix2
updated: 2026-11-19
code:
  - propositions-projects.code-workspace
-->

---
### Requirement: Downstream pin bumps are deliberate and documented

Consumers that pin this repository by tag (e.g. CI workflows checking out the audit chain) SHALL be bumped deliberately: each release's notes SHALL state whether the pinned entry-point contract (root `scripts/` paths, report format, exit codes) changed, so downstream maintainers can decide when to move their pin.

The release notes of a plugin version are its section of `CHANGELOG.md`. A statement is a line that starts with `Pinned entry-point contract unchanged` or with `Pinned entry-point contract changed:`. The tests of the repository SHALL fail while the section of a release does not have exactly one, except for 0.23.0 and 0.24.1, which are older than this rule; and while a release before the newest one has no annotated tag in the clone. The newest release is left out because its section is written before its tag; a clone without any plugin tag is not checked for tags.

#### Scenario: Release notes state entry-point compatibility

- **WHEN** a release is published
- **THEN** its notes state either "pinned entry-point contract unchanged" or enumerate the breaking changes with a migration instruction for pinned consumers

##### Example: a changelog section without its statement

- **GIVEN** a `CHANGELOG.md` in which the section of a release after 0.24.1 has no line that starts with `Pinned entry-point contract unchanged` or `Pinned entry-point contract changed:`, or has two
- **WHEN** `swift test` runs
- **THEN** it fails and names the section

##### Example: a release that was left without its tag

- **GIVEN** a clone that has plugin tags, and a release before the newest one, `flow 0.1.4`, whose tag `flow-v0.1.4` is missing
- **WHEN** `swift test` runs
- **THEN** it fails and names `flow-v0.1.4`
