## 1. 先寫會失敗的測試

- [x] 1.1 新增 `AnnotationPathFindingsTests.swift`，並把 `UncoveredTextAcceptanceTests.swift` 的 Example 最後一欄改成三列。驗證：在目前的文字上執行，新測試全部失敗，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [x] 2.1 [after: 1.1] `article-state.md`（design「數沒有退役的命題（L3-1）」「`no-moves` 由 `prop-annotate` 選路徑（L3-4）」「情境與接受（L3-5）、沒有不算的段落（L3-6）」）與 `prop-annotate` 的 A1（design「100 數什麼（L3-2）」）。驗證：L3-1、L3-2 的 skill 部分、L3-4 的狀態表、L3-6 的 `article-state.md` 部分通過。
- [x] 2.2 [after: 1.1] 規格 delta 由腳本產生：requirement「Annotation starts from a validated, fully covered ledger」（L3-5）、「Each construction request is its own skill」（L3-2；design「閱讀順序只在沒有 sidecar 時決定路徑（L3-3）」）、「Each state has one action」（L3-2、L3-4）、「Coverage is judged from the uncovered text」（L3-6）。驗證：其餘斷言通過。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2] 兩套測試全過；analyze 與 validate 沒有 Critical 與 Warning；封存；restore.py；區塊不少於 140；`validate --specs` 通過。
