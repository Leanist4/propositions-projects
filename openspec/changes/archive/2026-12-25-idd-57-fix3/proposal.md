## Why

A review of the pull request of issue 57 found that the second walk of an empirical section, which has a checklist of its own, can hide an open finding of the first: the converter makes a `supported` record of its `[x]`, a record does not say which walk it came from, and the latest record of a method counts. It also found that neither the output of `prop-proofread` nor the input of `prop-fix` names that checklist, and that a line with a finding stays `[ ]` when another of its layers could not be checked.

## What Changes

- The second checklist is not converted to verification records; the skill and `docs/VERIFICATION.md` say so, and the document says what `supported` means after the empirical walk.
- The output of `prop-proofread` and the input of `prop-fix` name both checklists.
- A finding is marked `[~]` also when another layer of the same proposition could not be checked.
- The inventory table of `docs/OBLIGATIONS.md` lists `proofread:E1` to `E10`, as the specification `article-obligations` already does.

## Non-Goals

- The format of verification records is not changed (issue 62), nor is the converter.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `proposition-walk`: the first three points above.

## Impact

- `plugins/propositions/skills/prop-proofread/SKILL.md`, `plugins/propositions/skills/prop-fix/SKILL.md`, `plugins/propositions/docs/VERIFICATION.md`, `plugins/propositions/docs/OBLIGATIONS.md`, `tests/PropositionsKitTests/PropositionWalkTests.swift`
