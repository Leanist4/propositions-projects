## Why

The review of #157 found that `\string\` at the end of a line took the line end with it. An empty line after it no longer ended math mode, and a right location lost its closing line.

## What Changes

- Of a `\` at the end of a line, `\string` takes the `\` alone, as the scan does elsewhere.

## Non-Goals

- Other ways to typeset a delimiter than `\string` (`\detokenize`, `\meaning`, `\char`): nobody has met them. The first proposal of #157 named `\verb` here by mistake.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `location-refresh`: the line end after `\string`

## Impact

- Affected specs: `location-refresh`
- Affected code:
  - Modified: plugins/propositions/scripts/refresh-prop-locations.py, tests/test_refresh_prop_locations.py
