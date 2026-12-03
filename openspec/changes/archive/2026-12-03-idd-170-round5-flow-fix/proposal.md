## Why

#170 第 5 輪的 flow 這一側改完之後，一位檢查者再讀一次，回報四處互相矛盾的句子，以及幾處只寫了位置、沒寫 point 的地方。協調者對照檔案後確認成立，在維護者 2026-12-03 那句一般性的回答「沒問題，照著你的方式改就好」之下定了讀法；下面每一條都是協調者的讀法，不是維護者在選項之間的選擇。

- `flow:flow-revise` 第 3 步會在新版本被拒時立刻記下化解衝突（或撤回請求）的那段話，但第 4 步與第 9 步的停止回覆仍說流程的檔案一個都沒有改。
- `flow:flow-approve` 第 3 步的第一句不分情況地說「沒有請求核可」，理由是「第 4、5 步沒有跑」；第 8 步把執行送回第 2 步時兩者都不成立。
- 規格與 `flow:flow-approve` 的保證都說：四個條件成立而值或清單不同時，再給作者看一次、再問一次；但為了再給作者看而重讀時發現版本不完整，這兩處沒有例外。「what is computed again before recording」的第 5 到 7 列也放在「再給作者看」的情境底下，而這三列都不再給作者看。
- 規格情境「Reading the corrected ideas again takes its ranges from the records」的 THEN 沒有排除被較後的 `Releases:` 釋放的報告。
- 寫 `Read as:` 的那一側只寫了位置：`FLOW.md` 對更正寫子句的那一句、最後一節「另有原因被改的位置」那一句，以及 `flow:flow-revise` 第 5 步。
- 判定與狀態兩條 requirement 裡，描述「有正文」的流程的列，放在「只有附錄」的情境底下。

## What Changes

- `flow:flow-revise` 第 4 步：新版本被拒時，除了第 3 步立刻記下的那則紀錄，不改流程的其他檔案。第 9 步：停止回覆的說明補上這個情況，並加一個第一行的寫法（`<The settlement | The withdrawal> was recorded in DECISIONS.md, in the entry <heading>; no other file of the flow was changed.`），其餘各行照原來的停止回覆。規格「A flow is revised one version at a time」加一句停止回覆的要求，並加一個情境與一列 Example。
- `flow:flow-approve` 第 3 步：第一句改成只在第 8 步沒有把執行送回第 2 步時成立，「第 4、5 步沒有跑」的理由也只在這時成立；送回的那句補上它照樣給第 2 步的檢查、不給 SHA-256 值與發現清單。
- 規格「Only the author's statement in the current message approves a flow」與 `flow:flow-approve` 的保證：再給作者看、再問一次，加上「為了再給作者看而重讀時發現版本不完整」的例外。送回後版本不完整的回覆不給 SHA-256 值與發現清單。第 5 到 7 列搬到新的情境「A condition that no longer holds after the showing is said, and nothing is shown again」底下。
- 規格情境「Reading the corrected ideas again takes its ranges from the records」的 THEN 補上「沒有較後紀錄的 `Releases:` 點名」。
- `FLOW.md` 兩處與 `flow:flow-revise` 第 5 步：point 也照位置的寫法，在 `Read as:` 裡 point 的子句點名報告並引用 `<idea id> point` 上的 `HIGH` 發現；另有原因被改的 point 也不算回應。既有測試釘住的句子都保留，新的子句接在後面或另成一句。
- 判定與狀態兩條 requirement：描述有正文的流程的列，搬到新的情境「A flow with main sections is read by one reader for each part」與「A flow with main sections needs a reading of the main sections」底下。

## Impact

- Affected specs: `flow-skills`（四條 requirement 修改）
- Affected code: plugins/flow/docs/FLOW.md、plugins/flow/skills/flow-revise/SKILL.md、plugins/flow/skills/flow-approve/SKILL.md、tests/PropositionsKitTests/FlowRound5FixTests.swift、tests/PropositionsKitTests/FlowRound5Tests.swift、tests/PropositionsKitTests/FlowMainFindingsTests.swift、tests/PropositionsKitTests/FlowRound4AgreementTests.swift、tests/PropositionsKitTests/FlowRound4FixFlowTests.swift、tests/PropositionsKitTests/FlowSecondReadingTests.swift
- 不動：`CHANGELOG.md`、版本號、marketplace、`flow-file` 規格，以及 propositions 這一側的 skill 與 agent。
