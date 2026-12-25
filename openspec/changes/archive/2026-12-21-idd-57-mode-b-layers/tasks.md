## 1. Tests

- [x] 1.1 `tests/PropositionsKitTests/PropositionWalkTests.swift` checks the Mode B layers and the pass that reads each (Example "layers and the pass that reads them") and the classes under L5 (Example "the classes with a test"); it fails on the skill as it was.
- [x] 1.2 The obligations guard pins the entries for E8, E9 and E10 to their checks (Example "the entry for E9 pointed at E10").

## 2. The walk

- [x] 2.1 Step 3 of `plugins/propositions/skills/prop-proofread/SKILL.md` has the two passes, the meaning of the marks, and a test for each evidence class under L5.

## 3. The obligations table

- [x] 3.1 The three entries in `plugins/propositions/catalog/obligations.yaml` name `proofread:E8`, `proofread:E9` and `proofread:E10`; `docs/OBLIGATIONS.md` no longer calls them gaps.

## 4. Whole suite

- [x] 4.1 `python3 -m pytest tests/ -q` and `swift test` pass.
