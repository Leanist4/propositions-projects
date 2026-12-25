## Why

`audit-code-manuscript.py` ended in a traceback with exit code 1 at a script or a document that is not UTF-8. `run-audit.sh` reads 1 as "there are findings", so the report showed the code pass with no findings although it had not run to its end (#225). It also knew only a fixed list of BibTeX entry types, so the key of a `@software` or a `@dataset` in a document was reported as a name the code does not define (#226).

## What Changes

- A script or a document that cannot be read stops the pass with one line that names it and exit code 2, which `run-audit.sh` already reports as a tool error.
- A script is read in the encoding it declares, as Python reads it.
- Every entry type counts except `@string`, `@comment` and `@preamble`, by the rules of `propositions audit citations`.

## Non-Goals

- A script that is read but is not valid Python still gives a warning, and the pass goes on.
- `run-audit.sh` is not changed.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `manuscript-audit`: what the code pass does at a file it cannot read, and which bibliography entries it knows

## Impact

- Affected specs: `manuscript-audit`
- Affected code:
  - Modified: plugins/propositions/scripts/audit-code-manuscript.py, plugins/propositions/rules/manuscript-consistency-audit.md, tests/test_audit_code_manuscript.py, CHANGELOG.md
