## Why

Two places still told files apart by the letters a location writes (#246). `outline length` counted a paragraph twice when two propositions in it wrote the file as `Part.tex` and `part.tex`. A location in `MAIN.tex` was placed in an included `main.tex` that the `\input` writes as `Main`, though the specification says that a file of that name is not matched by letter case.

## What Changes

- `outline length` names a file as the input tree does, links followed and in the letter case of the disk, so each paragraph is counted once.
- An included file whose name is `main.tex` in some letter case is not matched in another letter case. The name that the tree gives it, when it is not `main.tex` itself, still names it: the tool that writes locations writes that name.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `citation-order`: an included `main.tex` written in another letter case
- `article-outline`: one paragraph whose file is written in two ways

## Impact

- Affected specs: citation-order, article-outline
- Affected code:
  - New: (none)
  - Modified: Sources/PropositionsKit/OutlineLength.swift, Sources/PropositionsKit/ReadingOrder.swift, tests/PropositionsKitTests/OutlineLengthTests.swift, tests/PropositionsKitTests/ReadingOrderTests.swift, CHANGELOG.md
  - Removed: (none)
