## Why

`refresh-prop-locations.py`, which writes the `location` of every proposition, reads a manuscript with its own list of literal commands and environments (#158). The reader of the input tree and the reader of the audits in the Swift package each had another list, and nothing compared the three. So the tool that writes a location and the checks that read it could read one manuscript in two ways.

## What Changes

- `propositions locations` is the port of `refresh-prop-locations.py`: the same options, output, exit codes and written bytes, but for a closed list of differences. A test runs both on the fixtures and on generated manuscripts.
- The Swift package has one list of literal commands and environments, which the reader of the input tree, the reader of the audits and the new command use. It is what LaTeX does: `\Verb` and `\mintinline` quote text, a token after `\string` is typeset, and the two after `\let` are not carried out. For each reader this adds what its own list lacked.
- `cite-check` therefore lists a citation after `\Verb|50%|`, which it named as not read before, and takes `\string\cite{K}` for no citation.
- In both languages, the word "display" or "environment" in the manuscript is no longer taken for a delimiter that the proposition has at that place. This was found while porting.
- The Python script stays, and the skills go on calling it until a release holds the command and `hooks/cli.lock` names it.

## Non-Goals

- No skill and no rule that ships with the plugin changes.
- The Python readers keep their lists. A new case of theirs would be a change to a script that is to be retired.
- How each reader finds the argument of a literal command is not made one: the input tree is read line by line, and the `\path` of TikZ is no address.
- The comparison of the two versions on the two reference manuscripts is still to do.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `location-refresh`: the Swift command, where it differs from the script, and the one list
- `multifile-manuscript-support`, `citation-order`: an `\input` that `\let` names
- `manuscript-audit`: what `\Verb`, `\mintinline`, `\string` and `\let` quote
- `cite-check`: a citation after `\Verb`, and a citation command after `\string`
- `placeholders`: an `\input` that `\let` names, and a use of the new name

## Impact

- Affected specs: `location-refresh`, `multifile-manuscript-support`, `citation-order`, `manuscript-audit`, `cite-check`, `placeholders`
- Affected code:
  - New: Sources/PropositionsKit/LatexLiteral.swift, Sources/PropositionsKit/LocationScan.swift, Sources/PropositionsKit/LocationDelimiters.swift, Sources/PropositionsKit/LocationFinder.swift, Sources/PropositionsKit/LocationRefresh.swift, Sources/PropositionsKit/TextFinder.swift, Sources/PropositionsKit/MatchText.swift, Sources/PropositionsKit/MappedText.swift, tests/PropositionsKitTests/LocationsTests.swift
  - Modified: Sources/PropositionsKit/AuditSource.swift, Sources/PropositionsKit/ReadingOrder.swift, Sources/PropositionsKit/Placeholders.swift, Sources/PropositionsKit/CLI.swift, plugins/propositions/scripts/refresh-prop-locations.py, tests/PropositionsKitTests/CiteCheckNotReadTests.swift, tests/test_refresh_prop_locations.py, .claude/rules/swift-is-the-implementation-language.md, CHANGELOG.md
