## 1. 先寫會失敗的測試

- [x] 1.1 新增 `tests/PropositionsKitTests/FlowItem5EveryEntryTests.swift` 的兩個測試（檢查者的規則與例子；規格的 Example 與檢查者的例子對照），並在 `FlowSecondReadingFix1Tests.swift` 的 CHANGELOG 測試加上兩個選擇與讀法一組的斷言（requirement「Judging a flow belongs to prop-proofread and is done by agents that can only read」）。驗證：在目前的文字上執行，失敗的正是這些斷言，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [x] 2.1 [after: 1.1] `propositions:flow-sentence-checker` 的規則與例子；規格的 delta 由腳本從主規格產生（design「每一則點名句子的紀錄都要符合」）。驗證：兩個新測試通過。
- [x] 2.2 [after: 1.1] `propositions:prop-proofread` 的第 5 項摘要（design「`prop-proofread` 的摘要」）；`CHANGELOG.md` 的兩個選擇與讀法一組，版本號不改（design「`flow:flow-status` 的順序」「CHANGELOG」）。驗證：CHANGELOG 的測試與 `prop-proofread` 的既有測試通過。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2] `swift test` 與 `python3 -m pytest tests/ -q` 全過；`spectra analyze` 與 `spectra validate` 沒有 Critical 與 Warning；commit 後封存，用 `restore.py` 以封存前的 commit 還原 `@trace` 區塊。驗證：`grep -rh '^<!-- @trace' openspec/specs | wc -l` 不少於 139；`spectra validate --specs` 通過。
