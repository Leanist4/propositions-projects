## Why

#170 第 4 輪的修正（change `idd-170-round4-fix-flow`）加上之後，複核的代理回報兩處會一起出貨、卻說法相反的句子，協調者對照檔案後確認成立：

- 核可前重新計算時，規格說「值或清單與給作者看的不同，就重新給作者看並再問一次」，又說「有條件不再成立，就不再問，並說明已經問過」。兩件事同時發生時（例如給作者看之後又做了一次更正），兩句話給出相反的結果；`flow-approve` 第 8 步先看值，會回到第 2 步，第 3 步接著回覆「沒有請求核可」，而這次執行其實問過。
- 「沒有 idea 的附錄不派讀者」已寫進 requirement，但「只有附錄的 flow」那個情境的 THEN 仍寫「每個附錄派一位讀者」。

這兩處的讀法都是協調者在維護者那句一般性的回答之下定的，不是維護者在選項之間的選擇。

## What Changes

- `flow-approve` 第 8 步與規格「Only the author's statement in the current message approves a flow」：先判定四個條件；有條件不再成立時，不論值或清單有沒有變，都不寫紀錄、不再問、不重新給作者看；四個條件仍成立時，值或清單不同才重新給作者看並再問。Example「what is computed again before recording」加一列兩件事同時發生的情況。
- 規格「Judging a flow belongs to prop-proofread and is done by agents that can only read」：情境「A flow of appendices only is read without a reading of the main sections」的 THEN 改成「每個有 idea 的附錄派一位讀者」。

## Impact

- Affected specs: `flow-skills`（兩條 requirement 修改）
- Affected code: plugins/flow/skills/flow-approve/SKILL.md、tests/PropositionsKitTests/FlowRound4AgreementTests.swift、tests/PropositionsKitTests/FlowMainFindingsTests.swift
- 不動：`CHANGELOG.md`、版本號、其他 skill 與格式文件。複核回報的其餘各項（都會新增規則，或只是措辭）不在這個 change 裡，列在 PR 與 #170。
