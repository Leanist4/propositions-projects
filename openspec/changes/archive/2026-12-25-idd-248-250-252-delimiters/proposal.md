## Why

The reviews of #156, #157 and #159 left cases in which `refresh-prop-locations.py` still moves or shortens a location that was right, with exit code 0:

- the same text stands nearby earlier, and the script compares the first line of the stored location, a delimiter, with the first line of the printed text (#248);
- the text differs from the manuscript in something else that the normalization ignores, such as `equation*` for `equation`, an optional argument or `\qquad`, or a label has a rare form (#248);
- `\let\quotecs=\string` is read as if `\string` were carried out, and an empty line after `\string` as if TeX did not hand it to `\string` (#250);
- `\nolinkurl` is not known as a literal command (#252).

The first two came from comparing the text as it is written, first line by line and then without white space, while the locator compares normalized text.

## What Changes

- The locator gives every place where the printed text stands. For each, the delimiters around the text are compared with those of the proposition, as the normalization sees them. This one comparison replaces the two that compared the written text.
- A place that holds the delimiters comes before one that does not, and the one that starts nearest the stored line is taken.
- Two places that overlap are told apart.
- The scan knows `\let`, `\nolinkurl` and the paragraph end after `\string`, and does not look for the end of an argument past an empty line, which made it quadratic.
- The specification says which differences still count, and that a difference within the printed text is refused.

## Non-Goals

- The normalization (`_lib/normalize.py`) is not changed: a label between two printed parts of a text is still refused, with a message.
- `\string` or a delimiter as the argument of a command other than `\let` is still read as if it were carried out. The specification names this limit.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `location-refresh`: which place is taken, which differences count, and what the scan knows

## Impact

- Affected specs: `location-refresh`
- Affected code:
  - Modified: plugins/propositions/scripts/refresh-prop-locations.py, tests/test_refresh_prop_locations.py, CHANGELOG.md
