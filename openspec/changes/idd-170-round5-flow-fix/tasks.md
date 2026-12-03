## 1. 先寫會失敗的測試

- [x] 1.1 新增 `FlowRound5FixTests.swift`（X1 到 X6），並改五處既有斷言（design「Risks / Trade-offs」）；涵蓋 requirement「Judging a flow belongs to prop-proofread and is done by agents that can only read」、「A flow is revised one version at a time」、「Only the author's statement in the current message approves a flow」、「Reporting the state runs nothing and writes nothing」。驗證：改文字之前，新的六個測試與改過的五個測試失敗、其餘 Flow 測試通過。

## 2. 改文字

- [x] 2.1 [after: 1.1] `flow-revise` 第 4 步、第 5 步與第 9 步（design「被拒的新版本與立刻記下的那則紀錄」、「point 的回應」）。驗證：X1、X5 的 skill 斷言通過，既有測試釘住的句子仍在。
- [x] 2.2 [after: 1.1] `flow-approve` 第 3 步與保證（design「送回之後的第 3 步」、「為了再給作者看而重讀時版本不完整」）。驗證：X2、X3 的 skill 斷言通過。
- [x] 2.3 [after: 1.1] `FLOW.md` 兩處（design「point 的回應」）。驗證：X5 的格式文件斷言通過。
- [x] 2.4 [after: 1.1] 規格 delta 由腳本從主規格產生，八處替換各只對到一次，只有四條 requirement 改變，delta 不含 `@trace` 區塊：「Judging a flow belongs to prop-proofread and is done by agents that can only read」（design「再讀修正的範圍」、「Example 的位置」）、「A flow is revised one version at a time」（design「被拒的新版本與立刻記下的那則紀錄」）、「Only the author's statement in the current message approves a flow」（design「為了再給作者看而重讀時版本不完整」）、「Reporting the state runs nothing and writes nothing」（design「Example 的位置」）。驗證：讀規格的斷言在 delta 上通過。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2, 2.3, 2.4] analyze 與 validate 沒有 Critical 與 Warning；封存；用還原腳本放回 `@trace` 區塊；主規格與腳本預期的內容逐字相同；`@trace` 區塊數與封存前相同（171）；兩套測試全過。
