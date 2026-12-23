## Why

The review of #96 found inputs on which the Swift `tschema-check` and the Python validator answer differently and that the closed list of the specification does not name. On two of them the Swift version passed a record that has an error: a source path with a NUL character, and line numbers too large for an integer. The Python validator stopped with a traceback on the first. The change had also removed three tests of the repository by mistake.

## What Changes

- Both validators report a source path that holds a NUL character as a source that cannot be read.
- The Swift version compares line numbers by their digits, reads pipes and devices, cuts paths at code points, and writes large numbers and a doubled slash as Python does.
- `--version` and `--help` are answered only alone.
- The list of the differences that stay is complete for the inputs the review tried.
- The three tests of the repository are back, and a test states the three messages of the example.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `tschema-check`: the NUL character, and the list of differences
- `citation-order`: the arguments of `tschema-check`

## Impact

- Affected specs: `tschema-check`, `citation-order`
- Affected code:
  - Modified: Sources/PropositionsKit/PythonText.swift, Sources/PropositionsKit/TschemaCheck.swift, Sources/PropositionsKit/TschemaCheckCLI.swift, plugins/tschema-check/scripts/validate-tschema.py, tests/PropositionsKitTests/CiteOrderTests.swift, tests/PropositionsKitTests/TschemaCheckTests.swift, tests/test_tschema_check.py, CHANGELOG.md
