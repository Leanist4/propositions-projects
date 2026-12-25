## Why

The review of #159 found that skipping a text box whole hides what is in it. A right location inside a `\parbox` was shortened, and the `%` of a `\url` in a box left the box open to the end of the file.

## What Changes

- The scan goes into a text box and reads it by its own rules from text mode on. The mode around the box returns at the closing brace.
- The width of a `\parbox` may be a length without braces, and comments in the width and in the optional arguments are left out.
- After `\lstinline` a `%` starts a comment, as compiling shows.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `location-refresh`: the text of a box in a formula

## Impact

- Affected specs: `location-refresh`
- Affected code:
  - Modified: plugins/propositions/scripts/refresh-prop-locations.py, tests/test_refresh_prop_locations.py, CHANGELOG.md
