## 1. 先寫會失敗的測試

- [x] 1.1 新增 `FlowRound4FixFlowTests.swift`，並照各項發現改既有測試釘住的字句（requirement「Judging a flow belongs to prop-proofread and is done by agents that can only read」、「A flow is revised one version at a time」、「Only the author's statement in the current message approves a flow」、「Reporting the state runs nothing and writes nothing」、「Decisions, reader reports and approvals are kept beside the flow」、「The format is written in one document」）。驗證：在目前的文字上執行，失敗的正是這些測試，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [x] 2.1 [after: 1.1] 檢查者與 `prop-proofread`（design「第 5 項」、「範圍與閱讀」的 L2-1 與 L2-2）。驗證：檢查者與 `prop-proofread` 的測試通過。
- [x] 2.2 [after: 1.1] 格式文件與 `flow-revise`、`flow-status`、`flow-approve`（design「修訂」「範圍與閱讀」「項目與回應」「核可」「其他」）。驗證：對應的測試通過。
- [x] 2.3 [after: 1.1] 規格 delta 由腳本從主規格產生，每一處替換只對到一次（design 全部各節）。驗證：規格的測試通過。

## 3. 收尾

- [ ] 3.1 [after: 2.1, 2.2, 2.3] 兩套測試全過；analyze 與 validate 沒有 Critical 與 Warning；封存；還原 `@trace` 區塊；區塊不少於 140；`validate --specs` 通過。
