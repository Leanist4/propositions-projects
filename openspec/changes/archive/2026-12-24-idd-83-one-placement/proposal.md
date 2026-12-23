## Why

沒有帳冊時，綱要的建議位置與之後建帳冊的預設位置不同：稿件在版本目錄裡時，兩者差一層（#83）。

## What Changes

- 沒有東西可以提供時，綱要的 skill 建議 `prop-onboard` 會建議的帳冊位置。
- `prop-onboard` 選位置之前先找這份稿件的綱要檔，找到就把它的目錄提供給使用者。

## Non-Goals

- 不搬任何既有的綱要檔或帳冊。
- 不改「由作者決定目錄」的規則，也不改什麼時候要問。

## Impact

- Affected specs: article-outline, manuscript-onboarding
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/docs/skill-setup/outline-actions.md, plugins/propositions/docs/OUTLINE.md, plugins/propositions/skills/prop-onboard/SKILL.md, tests/PropositionsKitTests/LedgerSkillsTests.swift, CHANGELOG.md
  - Removed: (none)
