## 1. 先寫會失敗的測試

- [x] 1.1 改 `tests/PropositionsKitTests/FlowItem5EveryEntryTests.swift`：規格的新句子與舊句子不得出現、情境 WHEN、兩列 Example 的報告行逐字；新增 CHANGELOG 的測試（requirement「Judging a flow belongs to prop-proofread and is done by agents that can only read」）。驗證：在目前的文字上執行，失敗的正是這兩個測試，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [x] 2.1 [after: 1.1] 規格的 delta 由腳本從主規格產生（design「一則沒有作者原話：講第 5 項，不講整行」「衝突句：另一項」）。驗證：`FlowItem5EveryEntryTests` 的規格測試通過。
- [x] 2.2 [after: 1.1] `CHANGELOG.md` 兩處（design「CHANGELOG」）。驗證：CHANGELOG 的測試與 `FlowSecondReadingFix1Tests` 通過。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2] `swift test` 與 `python3 -m pytest tests/ -q` 全過；`spectra analyze` 與 `spectra validate` 沒有 Critical 與 Warning；commit 後封存，用 `restore.py` 以封存前的 commit 還原 `@trace` 區塊。驗證：`grep -rh '^<!-- @trace' openspec/specs | wc -l` 不少於 139；`spectra validate --specs` 通過。
