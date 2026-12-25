# Proposal: the plugin holds the schema a new ledger starts from

## Why

`prop-onboard` copies `docs/SCHEMA.md` into a new ledger, but the file is at the root of the repository and
is not installed with the plugin (#163, #210).

## What Changes

- `plugins/propositions/docs/SCHEMA.md` is a copy of `docs/SCHEMA.md` with the same bytes; a test compares them.
- The skill links to both files it copies, and says what to do when one is missing.
- A test follows every relative link in the skills, documents and templates of the plugin.
- The maintainer decided this on 2026-12-23. It replaces the rule that the plugin holds no copy.

## Impact

- Affected specs: `umbrella-marketplace-layout`.
- Affected files: the plugin's README, `prop-onboard`, `prop-validate`, the root README and `CLAUDE.md`.
