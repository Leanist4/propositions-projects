## Why

每一次 Bash 呼叫都是新的 shell。幾個 skill 的指令區塊用前一個區塊設的變數，照字面執行時路徑是空的，「沒有改到檔案」的比對也沒有比到先前的值（#79）。

## What Changes

- `scripts-and-paths.md` 新增一節，說明每次呼叫開頭要寫哪幾行；七個 skill 與 `article-state.md` 指過去。
- 建立暫存目錄的區塊把路徑印成 `NAME=<值>`；要跨呼叫比對的指紋存成暫存目錄裡的檔案。
- 由作者或前一步給的值，在用到它的區塊裡以佔位寫出來。
- `prop-audit` 的稿件目錄改成寫出來的值，不再用永遠是空的 `$1`。

## Non-Goals

- 不改任何步驟、確認或輸出。
- 不改綱要的共用檔 `outline-actions.md`：它已經有自己的一節。

## Impact

- Affected specs: skill-division
- Affected code:
  - New: tests/PropositionsKitTests/SkillShellTests.swift
  - Modified: plugins/propositions/docs/skill-setup/scripts-and-paths.md, plugins/propositions/docs/skill-setup/article-state.md, plugins/propositions/skills/prop-annotate/SKILL.md, plugins/propositions/skills/prop-extract/SKILL.md, plugins/propositions/skills/prop-next/SKILL.md, plugins/propositions/skills/prop-structure/SKILL.md, plugins/propositions/skills/prop-write/SKILL.md, plugins/propositions/skills/prop-reorganize/SKILL.md, plugins/propositions/skills/prop-audit/SKILL.md, plugins/propositions/skills/prop-sync/SKILL.md, plugins/propositions/skills/prop-status/SKILL.md, plugins/propositions/skills/prop-all/SKILL.md, tests/PropositionsKitTests/ConstructionSkillsTests.swift, tests/PropositionsKitTests/CheckingSkillsTests.swift, CHANGELOG.md
  - Removed: (none)
