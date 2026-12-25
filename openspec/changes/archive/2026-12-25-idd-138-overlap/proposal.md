# Proposal: report two records that take the same words

## Why

R1 of the ledger validator asks only whether each text is in the manuscript. A record whose text runs
into the next sentence, which has a record of its own, passes it (#138).

## What Changes

- `propositions overlap` reports, as an error, two live records whose places in one file overlap.
- A repeated short text is placed by its `location`. One that this does not settle is a warning: the
  ledger may be right.
- One exception, and no other: the text of a footnote beside a text that holds the footnote whole,
  since the schema gives a footnote's sentences records of their own.

## Impact

- New spec: `ledger-overlap`.
- Affected code: `Overlap.swift`, `CLI.swift`; two comments of `validate-propositions.py`.
- The check is in Swift: new code is, and the validator's output is pinned.
- Limit: a text that the validator matches only after it normalises mathematics or macros is not
  compared, and is named.
- Not in this change: no skill calls it. The released tool (`cli.lock`) has no `overlap`.
