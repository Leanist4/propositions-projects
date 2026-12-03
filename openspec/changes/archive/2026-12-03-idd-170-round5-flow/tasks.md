## 1. 先寫會失敗的測試

- [x] 1.1 新增 `FlowRound5Tests.swift`（F1 到 F8），並改四處既有斷言（design「Risks / Trade-offs」）；涵蓋 requirement「What no command checks is said in the output」、「Judging a flow belongs to prop-proofread and is done by agents that can only read」、「A flow is revised one version at a time」、「Only the author's statement in the current message approves a flow」、「Reporting the state runs nothing and writes nothing」、「Decisions, reader reports and approvals are kept beside the flow」。驗證：改文字之前，新的八個測試與改過的四個測試失敗、其餘 Flow 測試通過。

## 2. 改文字

- [x] 2.1 [after: 1.1] `flow-revise` 第 3 步與表（design「化解衝突的部分在沒有紀錄時立刻記下」、「沒有被滿足的請求就是要求修改」）。驗證：F1、F2 的斷言通過，既有測試釘住的句子仍在。
- [x] 2.2 [after: 1.1] `FLOW.md` 五處（design「化解衝突的部分在沒有紀錄時立刻記下」、「point 的發現」、「完成與 Supersedes 的範圍」）。驗證：F1、F3、F4、F5 的斷言通過。
- [x] 2.3 [after: 1.1] `flow-approve` 第 3 步與第 9 步（design「送回之後的不完整版本」）。驗證：F8 的斷言通過。
- [x] 2.4 [after: 1.1] 規格 delta 由腳本從主規格產生，十處替換各只對到一次，只有六條 requirement 改變：「What no command checks is said in the output」與「Judging a flow belongs to prop-proofread and is done by agents that can only read」（design「仍欠的閱讀」、「Example 的位置」）、「A flow is revised one version at a time」（design「化解衝突的部分在沒有紀錄時立刻記下」、「沒有被滿足的請求就是要求修改」、「完成與 Supersedes 的範圍」）、「Only the author's statement in the current message approves a flow」（design「送回之後的不完整版本」）、「Reporting the state runs nothing and writes nothing」（design「Example 的位置」）、「Decisions, reader reports and approvals are kept beside the flow」（design「point 的發現」）。驗證：讀規格的斷言在 delta 上通過。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2, 2.3, 2.4] analyze 與 validate 沒有 Critical 與 Warning；封存；封存後主規格與腳本預期的內容逐字相同；`@trace` 區塊不少於 140；兩套測試全過。
