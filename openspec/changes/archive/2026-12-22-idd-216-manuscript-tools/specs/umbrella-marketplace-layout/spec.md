## MODIFIED Requirements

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

## ADDED Requirements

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
