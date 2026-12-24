## Why

The review of #182 found that the test of an unknown mark did not run the converter itself, that the specification named one script while others changed with it, and that a mark with a bracket in it, `[[x]]`, was still passed over in silence.

## What Changes

- The mark of a checklist line reaches to the bracket before the number of the claim, so `[[x]]` stops the run too. It is shown without control characters.
- The message for a ledger line that is no object names the line of the file.
- The specification says which scripts stop at such a line, and which dates the converter takes.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `verification-records`: the scripts that share the loader, the marks and the date of the converter

## Impact

- Affected specs: `verification-records`
- Affected code:
  - Modified: plugins/propositions/scripts/validate-propositions.py, plugins/propositions/scripts/proofread-to-verification.py, tests/test_verification_records.py
