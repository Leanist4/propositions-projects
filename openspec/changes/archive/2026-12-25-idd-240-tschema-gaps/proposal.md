## Why

The second review of #96 left small gaps between the two `tschema-check` validators and in their tests (#240). A source path that is a loop of symbolic links stops the Python validator with a traceback before Python 3.13; the Swift version reports T4. The closed list of differences lacks two kinds. Three rules have a Python test and no Swift case, and the Python tests go when the plugin calls the binary (#239). The Swift tests leave a directory in the temporary directory for every case.

## What Changes

- The Python validator reports a source path that is a loop of symbolic links as a source that cannot be read (T4), on every version of Python.
- The list of differences names a records directory written in another letter case, and the arguments `--document -5` and a trailing `--`.
- The shared cases hold the loop, a pair that names a claim with a T1 finding (T6), a source over 50 MB (T4), and evidence of exactly 4 characters, which is long enough.
- The tests remove every file they make.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `tschema-check`: the loop of symbolic links, and the list of differences

## Impact

- Affected specs: `tschema-check`
- Affected code:
  - Modified: plugins/tschema-check/scripts/validate-tschema.py, tests/PropositionsKitTests/TschemaCheckTests.swift, tests/test_tschema_check.py, CHANGELOG.md
