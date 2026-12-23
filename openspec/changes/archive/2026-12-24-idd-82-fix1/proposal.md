## Why

第 1 輪審查：`prop-reorganize` 是還沒有綱要的重排請求最容易誤入的 skill，它的描述沒有指出去；規格也沒有點名是哪幾個描述（#82）。

## What Changes

- `prop-reorganize` 的描述把還沒有綱要的重排指到 `/propositions:prop-outline-draft`。
- 規格點名五個 skill，不再用「可能誤入」這種說法。
- `prop-annotate` 的描述放回 dependency tree。

## Non-Goals

- 不改任何 skill 的步驟。

## Impact

- Affected specs: skill-division
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/skills/prop-reorganize/SKILL.md, plugins/propositions/skills/prop-annotate/SKILL.md, tests/PropositionsKitTests/OutlineSkillsTests.swift, CHANGELOG.md
  - Removed: (none)
