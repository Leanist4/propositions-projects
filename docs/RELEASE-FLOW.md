# Release flow — manuscript-tools marketplace

Ordered checklist for releasing any plugin in this marketplace. Every release follows all steps in order; the flow implements the `plugin-release-flow` spec (see `openspec/specs/plugin-release-flow/spec.md` after archive).

## 1. Version bump

- Bump `plugins/<name>/.claude-plugin/plugin.json` → new semver.
- Update the matching entry in `.claude-plugin/marketplace.json` to the **same** version.
- For `propositions`, set the line `Version: <X.Y.Z>` at the top of `plugins/propositions/README.md` to the new version; `swift test` fails while the two differ.

## 2. Manifest drift check (blocking)

```bash
jq -r '.plugins[] | "\(.name) \(.version)"' .claude-plugin/marketplace.json
jq -r '"\(.name) \(.version)"' plugins/*/.claude-plugin/plugin.json
```

The two listings must agree per plugin. **A mismatch blocks the release** — fix before tagging.

## 3. Release notes — pinned entry-point contract statement (required field)

Every release's notes MUST contain exactly one of:

- `Pinned entry-point contract unchanged` — root `scripts/` paths, report format, and exit codes are identical for pinned consumers; **or**
- `Pinned entry-point contract changed:`, followed by an enumerated list of the breaking changes to that contract, each with a migration instruction for pinned consumers (what to change in their workflow before bumping the pin).

This is what lets downstream maintainers decide **deliberately** when to move their pin.

The release notes of a plugin version are its section of `CHANGELOG.md` at the repository root, and the section of each new version MUST carry the statement above. Each release has one section, which carries one statement that covers every plugin the release changes, and its heading is `## [<release>] - <YYYY-MM-DD>`, ending in the date of the release. What stands in the brackets depends on the plugins the release changes:

- `propositions`, alone or with other plugins: the version of `propositions`, as `## [0.24.2] - 2026-12-03`; the text of the section gives the version of each other plugin released with it (that section gives `flow` 0.1.2).
- One plugin other than `propositions`: that plugin's name and version, as `## [flow <X.Y.Z>] - <YYYY-MM-DD>`.
- Two or more plugins, none of them `propositions`: each plugin's name and version, separated by a comma and a space, as `## [flow <X.Y.Z>, tschema-check <X.Y.Z>] - <YYYY-MM-DD>`. That is one section for the release, not one for each plugin.

A plugin version has an annotated tag only, `<plugin>-v<X.Y.Z>` (for example `propositions-v0.24.1` or `flow-v0.1.1`), and is not published as a GitHub release, which this repository now makes for the command-line binary only, under its tags `propositions-cli-v<X.Y.Z>` (see "Releasing the command-line binary"). The one GitHub release of plugin versions, `v0.1.2`, is from before the `<plugin>-v<X.Y.Z>` tags.

## 4. Verification gates

- `python3 -m pytest tests/` — full suite green (includes the root-shim smoke tests that guard the pinned CI entry-point contract).
- `swift test` — green. It holds the checks of the repository itself that pytest does not run: no plugin directory holds a `bin/` directory, the Swift package is at the root only, and this document names the binary's script, version file and tag.
- If the release touches `plugins/propositions/scripts/`, confirm root `scripts/` shims still forward correctly (covered by `tests/test_root_shims.py`).
- `CHANGELOG.md` at the repository root, in the commit to be tagged, has the section of the version being released, headed as step 3 says, and that section carries the contract statement of step 3. A missing section or statement blocks the release: write it before step 5, because the tag that step 5 pushes is what pinned consumers check out. These are two checks. The section's heading is `## [<version of propositions>] - <YYYY-MM-DD>` when the release changes `propositions`, and otherwise names each plugin the release changes with its version, as `## [flow <X.Y.Z>] - <YYYY-MM-DD>`. The section holds exactly one of these: the line `Pinned entry-point contract unchanged`, or a list of the breaking changes to the pinned entry-point contract, each with a migration instruction for pinned consumers. Step 3 gives both rules in full, with examples. `swift test` fails while a section has no statement, or two; a list of breaking changes is recognized by the line `Pinned entry-point contract changed:` before it.
- `swift test` also fails while a version of a plugin is in no release section of `CHANGELOG.md`, and while a version before the newest release has no annotated tag in this clone, also one that was released beside `propositions`. It reads the `version` each manifest has had on the main line and has now, from `propositions` 0.24.0, `flow` 0.1.0, `tschema-check` 0.1.1 and `cite-check` 0.1.0 on; a plugin that has not been released has the version 0.0.0. The newest release is the one whose section comes first, and its tags are not asked for: they are made in step 5. A section names a version in its heading, or, for a plugin other than `propositions`, with the sentence ``The `flow` plugin (`plugins/flow/`) is <X.Y.Z> with this release``. In a shallow clone, and in a copy that is no repository, these two checks are reported as skipped. Fetch the tags first (`git fetch --tags origin`); when the tag is not on the remote either, make it as step 5 says for a release that was left without one.

## 5. Tag + push

```bash
git tag -a <plugin>-v<X.Y.Z> -m "<plugin> <X.Y.Z>"
git push origin main <plugin>-v<X.Y.Z>
git ls-remote --tags origin '<plugin>-v<X.Y.Z>'
```

The last command has to print the tag. A release is not finished before it does.

One tag for each plugin whose version the release commit changes (for example `propositions-v0.24.1` and `flow-v0.1.1` on one commit); the tag is what pinned consumers (CI workflows) check out. Push the tag by name, not with `--tags`: the binary has its own tags (see "Releasing the command-line binary"), and `--tags` would publish any of them that is still local.

**A release that was left without its statement or its tag.** Step 4 decides: a tag goes on a commit whose `CHANGELOG.md` already carries the statement. When the statement was forgotten, add it in a new commit and put the tag there, not on the commit that changed the version (`propositions-v0.24.4` was made this way, #208). When only the tag was forgotten, put it on the commit that changed the version. In both cases name the commit, because without one the tag goes on the commit you are at:

```bash
git tag -a <plugin>-v<X.Y.Z> <commit> -m "<plugin> <X.Y.Z>"
git push origin <plugin>-v<X.Y.Z>
git ls-remote --tags origin '<plugin>-v<X.Y.Z>'
```

The tag in your clone is enough for `swift test`, not for the people who pin it: the last command has to print it.

A tag that is on the remote is never moved. When the statement was forgotten and the tag is already there, add the statement in a new commit and leave the tag where it is.

**Tags for version ranges.** Claude Code resolves a version range that one plugin writes for another from tags of the form `<plugin>--v<X.Y.Z>`, with two hyphens, and only for a range written in the `plugin.json` of the plugin that depends. No plugin known to us writes one (`research-submission` decided against it, Academic-Toolkit/research-workflow#49), so a release does not need such a tag; the ones for `propositions` 0.24.3 to 0.24.5 and `flow` 0.1.3 and 0.1.4 were made before this was settled, and stay. When a plugin does write a range, make the tag in this step too, from that release on: at the commit of the release, run `claude plugin tag --push` in the directory of the plugin, and ask the remote for it with `git ls-remote --tags origin '<plugin>--v<X.Y.Z>'`.

## 6. Marketplace propagation check

```bash
claude plugin marketplace update manuscript-tools
claude plugin update <plugin>@manuscript-tools
```

Run on a machine with the marketplace registered; confirm the new version is listed and installs.

## 7. Downstream pin bump (coordinated, not automatic)

Pinned consumers are bumped in their own repos, on their own schedule, after reading step 3's statement. Do not treat a release as deployed until known pinned consumers have either bumped or explicitly deferred.

## Releasing the command-line binary

The Swift package at the repository root builds the `propositions` binary. Its release is separate from a plugin release and is the maintainer's action: it publishes a file signed with their Developer ID, so no skill and no automated step runs it.

- **Script**: `scripts/release-signed.sh`, with `VERSION`, `DEVELOPER_ID` and `NOTARY_PROFILE` set. It runs `swift test`, builds the universal binary, signs it, submits it for notarization and stops unless the result is `Accepted`, then tags and creates the GitHub release with the binary and its SHA-256.
- **Version**: `Sources/PropositionsKit/Version.swift`. The script refuses a `VERSION` that differs from it. This version is not the plugin's: a plugin version is bumped for changes that have no binary behind them.
- **Tag**: `propositions-cli-v<X.Y.Z>`. This is a second family of tags beside the plugin tags of step 5; a binary tag and a plugin tag can name the same commit. Pinned consumers check out plugin tags only.
- **Release notes**: the script writes the contract statement of step 3 (`Pinned entry-point contract unchanged`): a binary release changes no root `scripts/` path, report format or exit code.
- **How a plugin obtains it**: the `propositions` plugin has a SessionStart hook, `plugins/propositions/hooks/fetch-cli.sh`. On macOS it downloads the release that `plugins/propositions/hooks/cli.lock` names into the plugin's data directory (`bin/propositions-<sha256>` under `CLAUDE_PLUGIN_DATA`, one path for each pin; binaries of earlier pins stay there until the user removes them), and installs it only when the file has the SHA-256 in the lock and a valid Developer ID signature of the team in the lock. A skill calls the binary through `plugins/propositions/hooks/run-cli.sh`, which compares the SHA-256 with the lock again each time and runs nothing but the pinned binary; where that binary is not there, the check that needs it is reported as not run. The binary is not put in a `bin/` directory of the plugin: a plugin directory that holds one is not installed by claude.ai or Cowork, and what it holds is put on the Bash tool's `PATH`.
- **After a binary release**: a plugin keeps the version its lock names. To move a plugin to the new binary, set `version` and `sha256` in `cli.lock` to the new release (the SHA-256 is in the release's `propositions.sha256`; download the file and check it, and run the hook once with `CLAUDE_PLUGIN_DATA` set to an empty directory named `propositions-check` to see that the release passes the Developer ID requirement), and release the plugin by steps 1 to 7 above. A skill that calls a command the older binary lacks is changed in that same plugin release, not before.

