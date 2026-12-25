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

---

<!-- @trace
source: idd-46-fix2
updated: 2026-12-24
code:
  - docs/RELEASE-FLOW.md
  - scripts/release-signed.sh
tests:
  - tests/PropositionsKitTests/CiteOrderTests.swift
-->

---
### Requirement: Downstream pin bumps are deliberate and documented

Consumers that pin this repository by tag (e.g. CI workflows checking out the audit chain) SHALL be bumped deliberately: each release's notes SHALL state whether the pinned entry-point contract (root `scripts/` paths, report format, exit codes) changed, so downstream maintainers can decide when to move their pin.

The release notes of a plugin version are its section of `CHANGELOG.md`. A statement is a line that starts with `Pinned entry-point contract unchanged` or with `Pinned entry-point contract changed:`. The tests of the repository SHALL fail while the section of a release does not have exactly one, except that 0.23.0 and 0.24.1, which are older than this rule, may have none. They SHALL also fail while a version of a plugin is named in no release section, and while a version has no annotated tag `<plugin>-v<X.Y.Z>` in the clone. The versions are those the top-level `version` of each plugin's manifest has had on the main line of the history (the commits reached by first parents, where a pull request is one commit) and has in the working tree, so that one released beside `propositions` is among them, from `propositions` 0.24.0, `flow` 0.1.0, `tschema-check` 0.1.1 and `cite-check` 0.1.0 on; older ones are not checked. A section names a version of `propositions` by its number in the heading, and one of another plugin by name and number in the heading or, white space apart, by ``The `<plugin>` plugin (`plugins/<plugin>/`) is <X.Y.Z> with this release`` or `` `<plugin>` <X.Y.Z> (`plugins/<plugin>/`) `` in its text. The newest release is the one whose section comes first; its versions are not checked for their tags, because the tests run before the tags are made. In a shallow clone and in a copy that is no repository the checks that need the history SHALL be reported as skipped, and in a clone without any plugin tag the check of the tags; a `git` that fails SHALL fail the test.

#### Scenario: Release notes state entry-point compatibility

- **WHEN** a release is published
- **THEN** its notes state either "pinned entry-point contract unchanged" or enumerate the breaking changes with a migration instruction for pinned consumers

##### Example: a changelog section without its statement

- **GIVEN** a `CHANGELOG.md` in which the section of `flow 0.1.4` has no line that starts with `Pinned entry-point contract unchanged` or `Pinned entry-point contract changed:`, or a section has two
- **WHEN** `swift test` runs
- **THEN** it fails and names the section

##### Example: a release that was left without its tag

- **GIVEN** a clone that has plugin tags, in which one tag is missing: `flow-v0.1.4`, whose version has a section of its own, or `flow-v0.1.3`, whose version was released with `propositions` 0.24.3
- **WHEN** `swift test` runs
- **THEN** it fails, names the tag, and says to fetch the tags first

##### Example: a version without its section

- **GIVEN** a `CHANGELOG.md` in which the entries of a new version still stand under `[Unreleased]`, or in which no section names `flow` with 0.1.3
- **WHEN** `swift test` runs
- **THEN** it fails and names the plugin and the version

##### Example: a version range for a dependency is no version of the plugin

- **GIVEN** a manifest whose `dependencies` hold an object with `"version": "^0.25.0"`, over several lines and before the plugin's own `"version": "0.1.5"`
- **WHEN** the tests read the version of the plugin
- **THEN** it is 0.1.5, and no section or tag is asked for `^0.25.0`


<!-- @trace
source: idd-220-cite-check
updated: 2026-12-25
code:
  - docs/RELEASE-FLOW.md
tests:
  - tests/PropositionsKitTests/ReleaseRecordTests.swift
-->

---
