## Why

第一輪審查指出：建議的位置可能在 repository 外、可能是另一篇稿件的帳冊目錄，而且兩份文字寫的規則不一樣（#83）。

## What Changes

- 位置的規則寫成同一句，限定在 repository 的根目錄以下，只看稿件自己輪替的版本目錄。
- 已有別篇稿件的帳冊或綱要的位置不建議。
- `prop-onboard` 說明在哪裡找綱要，沒有指名檔案的綱要也提出來問；已經在的檔保留。

## Non-Goals

- 不搬任何既有的檔。

## Impact

- Affected specs: article-outline, manuscript-onboarding
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/docs/skill-setup/outline-actions.md, plugins/propositions/docs/OUTLINE.md, plugins/propositions/skills/prop-onboard/SKILL.md, tests/PropositionsKitTests/LedgerSkillsTests.swift, CHANGELOG.md
  - Removed: (none)
