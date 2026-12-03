## 1. 先寫會失敗的測試

- [x] 1.1 新增 `FlowRound4AgreementTests.swift`（requirement「Only the author's statement in the current message approves a flow」與「Judging a flow belongs to prop-proofread and is done by agents that can only read」），並把 `FlowMainFindingsTests` 裡 Example「what is computed again before recording」最後一欄的期望從五列改成六列。驗證：改文字之前，這三個測試失敗、其餘通過。

## 2. 改文字

- [x] 2.1 [after: 1.1] `flow-approve` 第 8 步改成先判定四個條件（design「條件先於值與清單」）。驗證：`FlowRound4AgreementTests` 的第一個測試裡讀 skill 的斷言通過，`FlowRound4FixFlowTests` 釘住的句子仍在。
- [x] 2.2 [after: 1.1] 規格 delta 由腳本從主規格產生，三處替換各只對到一次（design「條件先於值與清單」與「只有附錄的 flow」）。驗證：封存後規格的斷言通過。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2] 兩套測試全過；analyze 與 validate 沒有 Critical 與 Warning；封存；`@trace` 區塊不少於 140；`validate --specs` 通過。
