## 1. 先寫會失敗的測試

- [x] 1.1 新增 `UncoveredTextAcceptanceTests.swift`。驗證：在目前的文字上執行，三個測試都失敗，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [ ] 2.1 [after: 1.1] `article-state.md` 與 `prop-annotate` 的 A1（design「誰問、問幾次」「`prop-annotate` 何時往下做」「接受的紀錄放在哪裡」）。驗證：前兩個測試通過。
- [ ] 2.2 [after: 1.1] 規格 delta 由腳本產生：requirement「Coverage is judged from the uncovered text」與「Annotation starts from a validated, fully covered ledger」。驗證：第三個測試通過。

## 3. 收尾

- [ ] 3.1 [after: 2.1, 2.2] 兩套測試全過；analyze 與 validate 沒有 Critical 與 Warning；封存；restore.py；區塊不少於 139；`validate --specs` 通過。
