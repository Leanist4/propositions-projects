## Why

The review of #156 found that the first version guessed from the stored location which lines belong to a proposition. It kept the closing line of a list around the proposition, and still wrote a location short when a label stood on the line of a delimiter, when the environment held a blank line, and when the stored location had drifted.

## What Changes

- After the search line by line, the script looks for the text itself, with comments, labels and white space left out, and takes the lines that hold it. The stored location is no longer asked.
- An example that contradicted the first sentence of the requirement is corrected.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `location-refresh`: the location of a text that differs from the manuscript only in what is not printed

## Impact

- Affected specs: `location-refresh`
- Affected code:
  - Modified: plugins/propositions/scripts/refresh-prop-locations.py, tests/test_refresh_prop_locations.py, CHANGELOG.md
