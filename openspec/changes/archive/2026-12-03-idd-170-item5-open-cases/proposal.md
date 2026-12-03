## Why

#170 第 4 輪。維護者 2026-12-03 看過剩下的項目後回覆「沒問題，照著你的方式改就好」。逐句檢查第 5 項還有幾種情形沒有寫：作者對衝突的決定，或撤回一則紀錄，怎麼讓下一次檢查知道；衝突之外又有一則沒做到；衝突中夾著一則沒有作者原話的紀錄；不只一則沒有作者原話。另外，有幾個情境的 Example 給的是確切的報告行，但 WHEN 沒寫「沒有其他項不成立」。這裡的每一條規則都是協調者在那句話之下的讀法。

## What Changes

- A1：`DECISIONS.md` 的紀錄可以帶 `Supersedes:` 行，寫法固定為 `- Supersedes: (<earlier heading>) for <position id | idea id point>`，格式文件附一則例子。`flow:flow-revise` 只在作者的話解決了逐句檢查回報的衝突、或撤回較早一則的要求時寫這一行，而且只依作者的話寫。第 5 項把被後一則取代的紀錄排除在外。紀錄寫下後一律不改、不刪。
- A2–A4：檢查者與規格把第 5 項寫成同一個依序判斷：先排除被取代的紀錄，再找出不能全部做到的那幾則；不在其中的紀錄若有作者原話而句子沒做到，第 5 項不成立；否則只要有衝突，或任何一則沒有作者原話，第 5 項判斷不了；兩者都不是時，句子沒有多做什麼才成立。「其中一則」改成「任何一則」。
- A5：檢查者的例子區塊加三行（K5.1–K5.3），原有五行逐字不變。
- A6：三個給確切報告行的情境，在 WHEN 寫明沒有其他項不成立。
- `propositions:prop-proofread` 第 5 項的摘要提到被取代的紀錄。

## Non-Goals

不改其他項目；不改版本號；版本在本輪最後一個 commit 才升。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-skills`：第 5 項的依序判斷與 `Supersedes:`；修訂寫 `Supersedes:` 的條件。

## Impact

- `plugins/propositions/agents/flow-sentence-checker.md`、`plugins/propositions/skills/prop-proofread/SKILL.md`
- `plugins/flow/docs/FLOW.md`、`plugins/flow/skills/flow-revise/SKILL.md`
- `tests/PropositionsKitTests/FlowItem5OpenCasesTests.swift`、`FlowItem5EveryEntryTests.swift`、`FlowPluginCase.swift`
