## Why

#170 第 4 輪合併之後，一位檢查者再讀 flow 這一側，回報幾處仍然沒有寫完或互相對不上的地方。協調者對照檔案後確認成立，在維護者 2026-12-03 那句一般性的回答「沒問題，照著你的方式改就好」之下定了讀法；下面每一條都是協調者的讀法，不是維護者在選項之間的選擇。

- 同一段話既化解衝突（或撤回請求）又要求修改，而這次執行沒有任何一則紀錄記下這段話時（例如修改要到下一版、作者不同意記下），化解衝突的那一部分沒有地方記，句子檢查的第 5 項會一直回報那個衝突。
- 「依然有效的請求」沒有被位置滿足時，那段話算不算要求修改，沒有寫。「什麼都沒套用」那一列只在 `K4.2` 已經沒有票價時才成立，列裡沒有說。
- `HIGH` 發現可以落在 `<idea id> point`，但「由修改回應」只寫了位置。
- 「完成」只定義了 `flow:flow-revise` 一次執行裡開始又完成的紀錄；`flow:flow-draft` 寫的第一則與一步寫下的待辦紀錄沒有說何時算完成。
- 一則紀錄可以對同一位置有兩個項目，一行 `Supersedes:` 撤回其中哪一個沒有寫。
- 規格裡「再讀一次修正過的 idea」那一句只排除被釋放的報告，沒有用「仍欠的閱讀」的定義；對應情境的 WHEN 也沒有排除被釋放的那一行。
- 兩列關於「沒有 idea 的附錄」的 Example 放在 WHEN 不合的情境底下。
- `flow:flow-approve` 第 8 步把執行送回第 2 步之後，若第 3 步發現版本不完整，回覆會說「沒有請求核可」，而這次其實問過。

## What Changes

- `flow:flow-revise` 第 3 步、`plugins/flow/docs/FLOW.md`（`Supersedes:` 那一段）與規格「A flow is revised one version at a time」：同一段話也要求修改、而這次執行沒有紀錄記下它時，化解衝突或撤回請求的那一部分立刻記在當前版本的一則紀錄裡；只有這一部分這樣記，修改的要求照它自己那一條處理，作者沒有同意記下的意見仍然不記。Example「what a version accepts」加一列。
- `flow:flow-revise` 第 3 步：位置沒有滿足依然有效的請求時，那段話就是要求修改，走適合它的那一條。「recorded in version 3; nothing applied」那一列的第一格補上 `K4.2` 已經沒有票價（skill 與規格兩處）。
- `FLOW.md` 兩處與規格「Decisions, reader reports and approvals are kept beside the flow」：一個 point 的項目包含 `Read as:` 裡點名那個 point 的子句；最後一節寫明 point 的發現也可以由修改回應。
- `FLOW.md` 與規格「A flow is revised one version at a time」：`flow:flow-draft` 寫的紀錄，以及 `flow:flow-revise` 一步寫下意見的紀錄，寫好就算完成。
- `FLOW.md` 與同一條規格：一行 `Supersedes:` 取代並撤回較早那則紀錄中該位置或 point 的每一個項目。
- 規格「Judging a flow belongs to prop-proofread and is done by agents that can only read」：再讀修正的範圍改成「仍欠的閱讀，依 `FLOW.md` 的定義」；規格「What no command checks is said in the output」的情境 WHEN 補上「沒有較後紀錄的 `Releases:` 點名」。
- 兩列關於沒有 idea 的附錄的 Example 搬到新的情境底下：「An appendix with no idea gets no reader」（判定）與「An appendix with no idea needs no reading」（狀態）。
- `flow:flow-approve` 第 3 步、第 9 步與規格「Only the author's statement in the current message approves a flow」：第 8 步送回第 2 步之後第 3 步發現版本不完整時，回覆說這次問過核可、沒有記錄，以及哪些條件不成立，不說「沒有請求核可」。Example「what is computed again before recording」加一列。

## Impact

- Affected specs: `flow-skills`（五條 requirement 修改）、`flow-file`（一條 requirement 修改）
- Affected code: plugins/flow/docs/FLOW.md、plugins/flow/skills/flow-revise/SKILL.md、plugins/flow/skills/flow-approve/SKILL.md、tests/PropositionsKitTests/FlowRound5Tests.swift、tests/PropositionsKitTests/FlowRound4FixFlowTests.swift、tests/PropositionsKitTests/FlowSecondReadingTests.swift、tests/PropositionsKitTests/FlowMainFindingsTests.swift
- 不動：`CHANGELOG.md`、版本號、marketplace，以及 propositions 這一側的 skill 與 agent。
