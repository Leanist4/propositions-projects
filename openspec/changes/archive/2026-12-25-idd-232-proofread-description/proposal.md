## Why

`prop-proofread` 的描述有 2,138 個字元，skill 清單只顯示前 1,536 個。指到 `prop-fix`、`prop-clarify` 與 flow 的 skill 的幾句在後面，選 skill 時看不到（#232）。

## What Changes

- 描述縮到 1,536 個字元以內。使用者說的觸發語與指到別的 skill 的幾句都保留；各層逐項的說明留在 SKILL.md 的本文。
- 測試守著整份描述的長度，以及指到別的 skill 的三句。

## Non-Goals

- 不改其他 skill 的描述，也不改任何步驟。其他 skill 的描述都在 1,536 個字元以內。

## Impact

- Affected specs: skill-division
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/skills/prop-proofread/SKILL.md, tests/PropositionsKitTests/CheckingSkillsTests.swift, CHANGELOG.md
  - Removed: (none)
