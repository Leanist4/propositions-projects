## 1. 先寫會失敗的測試

- [ ] 1.1 在 `tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift` 改三個測試：名稱的整數要求 kind、缺號情境的前提（requirement「Decisions, reader reports and approvals are kept beside the flow」）、`Applied:` 欄位檢查主命題的規則；CHANGELOG 的測試檢查第一組那一句。驗證：在目前的文字上執行，失敗的正是這些斷言，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [ ] 2.1 [after: 1.1] 格式文件 `plugins/flow/docs/FLOW.md` 的「決定紀錄」那一段與 `Applied:` 欄位，`flow-revise` 第 6 步（design「名稱的整數數同一 kind（A）」「`Applied:` 欄位的寫法（C）」）。規格的 delta 由腳本從主規格產生（design「缺號情境的前提（B）」）。驗證：A、B、C 的斷言通過。
- [ ] 2.2 [after: 1.1] 更正定義測試的註解與 `CHANGELOG.md` 第一組那一條，版本號不改（design「兩處措辭（D）」）。驗證：D 的斷言通過。

## 3. 收尾

- [ ] 3.1 [after: 2.1, 2.2] `swift test` 與 `python3 -m pytest tests/ -q` 全過；`spectra analyze` 與 `spectra validate` 沒有 Critical 與 Warning；commit 後封存，用 `restore.py` 以封存前的 commit 還原 `@trace` 區塊。驗證：`grep -rh '^<!-- @trace' openspec/specs | wc -l` 不少於 139；`spectra validate --specs` 通過。
