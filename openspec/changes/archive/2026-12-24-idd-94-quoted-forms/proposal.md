## Why

A marker quoted by `\mintinline`, `\Verb` or `\string` still hid the rest of a file without a word, the starred import macros gave no warning in Python, and one specification still said that the two readers follow different rules.

## What Changes

- Both readers take these forms as text; the starred macros are named; the specification says that both follow one set of rules.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `multifile-manuscript-support`
- `citation-order`
- `umbrella-marketplace-layout`

## Impact

- Affected specs: multifile-manuscript-support citation-order umbrella-marketplace-layout 
- Affected code: see the commit
