## 1. 先寫會失敗的測試

- [x] 1.1 改 `tests/PropositionsKitTests/FlowItem5EveryEntryTests.swift`：檢查者與規格的新說法、舊說法不得出現、衝突 Example 的句子、兩則一致的 Example 逐列結果、兩個新 Example；`FlowPluginCase.swift` 加 `prop-proofread` 用的第 5 項常數，`FlowPluginTests.swift` 的 `prop-proofread` 測試改用它（requirement「Judging a flow belongs to prop-proofread and is done by agents that can only read」）。驗證：在目前的文字上執行，失敗的正是這三個測試，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [x] 2.1 [after: 1.1] `propositions:flow-sentence-checker` 的第 5 項規則（design「「沒有多做」以合起來的那幾則為準」「衝突是「不能全部做到」」「衝突時另一項不成立」「其中一則沒有作者原話」）；規格的 delta 由腳本從主規格產生。驗證：`FlowItem5EveryEntryTests` 通過。
- [x] 2.2 [after: 1.1] `propositions:prop-proofread` 的第 5 項摘要（design「「沒有多做」以合起來的那幾則為準」）。驗證：`prop-proofread` 的既有測試通過。

## 3. 收尾

- [ ] 3.1 [after: 2.1, 2.2] `swift test` 與 `python3 -m pytest tests/ -q` 全過；`spectra analyze` 與 `spectra validate` 沒有 Critical 與 Warning；commit 後封存，用 `restore.py` 以封存前的 commit 還原 `@trace` 區塊。驗證：`grep -rh '^<!-- @trace' openspec/specs | wc -l` 不少於 139；`spectra validate --specs` 通過。
