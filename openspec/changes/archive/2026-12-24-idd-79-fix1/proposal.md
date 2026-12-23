## Why

第 1 輪審查：照新寫的順序執行，兩個 skill 的路徑是空的；寫稿途中的抽取會蓋掉寫稿的暫存目錄名稱；`prop-annotate` 的比對在兩邊都讀不到時通過（#79）。

## What Changes

- 每次呼叫的開頭先寫路徑，再寫 skill 的區塊，最後是先前印出的值，值一律加單引號。
- `prop-write` 與 `prop-reorganize` 的暫存目錄改名 `WRITE_STAGE`。
- `prop-annotate` 的比對改用 `diff`。
- `article-state.md` 把需要前一個輸出的佔位放到下一段指令。

## Non-Goals

- 不改任何步驟、確認或輸出。

## Impact

- Affected specs: skill-division
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/docs/skill-setup/scripts-and-paths.md, plugins/propositions/docs/skill-setup/article-state.md, plugins/propositions/skills/prop-annotate/SKILL.md, plugins/propositions/skills/prop-write/SKILL.md, plugins/propositions/skills/prop-reorganize/SKILL.md, plugins/propositions/skills/prop-audit/SKILL.md, plugins/propositions/skills/prop-sync/SKILL.md, plugins/propositions/skills/prop-validate/SKILL.md, tests/PropositionsKitTests/SkillShellTests.swift, tests/PropositionsKitTests/ConstructionSkillsTests.swift, CHANGELOG.md
  - Removed: (none)
