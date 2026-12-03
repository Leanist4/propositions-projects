## 1. 先寫會失敗的測試

- [x] 1.1 新增 `FlowItem5OpenCasesTests.swift`，並調整 `FlowItem5EveryEntryTests.swift` 與 `FlowPluginCase.swift`（requirement「Judging a flow belongs to prop-proofread and is done by agents that can only read」、「A flow is revised one version at a time」）。驗證：在目前的文字上執行，失敗的正是新測試，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [x] 2.1 [after: 1.1] 檢查者、`prop-proofread` 摘要（design「A2–A4：一個依序判斷」「A5：例子區塊」）。驗證：檢查者的測試通過。
- [x] 2.2 [after: 1.1] 格式文件與 `flow-revise`（design「A1：`Supersedes:` 行」）。驗證：`Supersedes:` 的測試通過。
- [x] 2.3 [after: 1.1] 規格 delta 由腳本產生（design「A6：WHEN」「範圍之外補上的一處」）。驗證：規格的測試通過。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2, 2.3] 兩套測試全過；analyze 與 validate 沒有 Critical 與 Warning；封存；restore.py；區塊不少於 139；`validate --specs` 通過。
