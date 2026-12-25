## Why

An annotation of a philosophy paper stops at five sentences and two paragraphs (#126). The vocabulary has no move for a sentence that states an objection to the article's own claim, and no type for a paragraph that works through an example. Both are common in philosophy, and the annotating skill does not let a near value stand in, so such an article cannot be annotated in full.

## What Changes

- A move `raise-objection`: the sentence states an objection to the article's own claim, for the text to answer.
- `rule-out` covers an objection as well as a competing explanation. There is no separate move for a reply.
- A paragraph type `illustration`: the paragraph works through an example or a constructed case.
- `discussion` says that it covers a paragraph that raises an objection and answers it. There is no paragraph type for objections and replies.

The maintainer decided the names and the two questions of the issue on 25 December 2026.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `paragraph-moves`: the vocabulary covers objections and worked examples

## Impact

- Affected specs: `paragraph-moves`
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/catalog/vocabulary.yaml, plugins/propositions/docs/STRUCTURE.md, plugins/propositions/docs/vocabulary.md, docs/REFERENCE-MANUSCRIPTS.md, tests/test_move_vocabulary.py, tests/test_validate_structure.py, tests/test_structure_links.py, tests/test_build_link_catalog.py, CHANGELOG.md
  - Removed: (none)
- Sidecars that are annotated already stay valid: no value is removed. `catalog/links.csv` does not change, because no annotated manuscript has the new values.
