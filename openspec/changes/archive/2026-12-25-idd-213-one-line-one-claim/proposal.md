## Why

`prop-proofread` 有三處沒有規則：命題文字裡的換行會讓清單的一行變成兩行；E6 只比對說法出現的各處，只說一次而超過自己檢定結果的句子不會被找出來；flow 的 `readers/` 是符號連結時，報告會寫到 flow 之外（#213）。

## What Changes

- 走查清單的一行：`prop.text` 的每一段連續空白（含換行）先換成一個空格，再取前 80 個字元。
- `proofread-to-verification.py` 只在檔案的換行處分行；U+2028 這類算空白、不算換行的字元不再把一行切開。舊的清單照樣可以轉。
- E6 先拿每一筆命題和它自己的檢定比，再比對各處的說法，與義務表 `support.strength-matches-test` 的準則一致。
- 判讀 flow 時，`readers/` 本身是符號連結就不派 agent、不寫檔，並告訴作者。
- 義務表說明文件的檢查清單補上 E8 到 E10（#57 漏改的一處）。

## Non-Goals

- 不把舊清單裡被換行切成兩行的項目接回去：第二行可能長得像另一筆，轉換器維持停下。
- 不改 `flow` plugin 的 skill；它們讀 `readers/` 時不看它是不是連結。

## Impact

- Affected specs: proposition-walk, verification-records, flow-skills
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/skills/prop-proofread/SKILL.md, plugins/propositions/scripts/proofread-to-verification.py, plugins/propositions/docs/VERIFICATION.md, plugins/propositions/docs/OBLIGATIONS.md, tests/test_verification_records.py, tests/PropositionsKitTests/PropositionWalkTests.swift, tests/PropositionsKitTests/FlowPluginTests.swift, CHANGELOG.md
  - Removed: (none)
