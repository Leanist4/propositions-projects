## Why

One older sentence of `write` still says that every included file is looked up on disk. That holds only for a file that `write prepare` did not copy.

## What Changes

- The sentence says which files are looked up; in the test, the link that replaces the included file names a file that includes another one, as the example says.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `write`

## Impact

- Affected specs: write 
- Affected code: see the commit
