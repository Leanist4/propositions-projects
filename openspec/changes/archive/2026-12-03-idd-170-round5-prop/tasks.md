## 1. 先寫會失敗的測試

- [x] 1.1 新增 `Round5PropositionsTests.swift`，並把 `AnnotationPathFindingsTests.swift` 的邊界列與 L3-6、`UncoveredTextAcceptanceTests.swift` 的 Example 最後一欄改成新的期待。驗證：在目前的文字上執行，新斷言都失敗，紀錄留在協調者的暫存目錄。

## 2. 改文字

- [x] 2.1 [after: 1.1] 規格 delta 由腳本從主規格產生，每個替換只對到一處：「Each construction request is its own skill」（design「邊界列寫成紀錄數（N3）」）、「Each state has one action」（design「`no-moves` 的樹（N4）」）、「Coverage is judged from the uncovered text」（design「沒有不算的段落（N5）」）。驗證：P3、P4、P5 與改過的兩個斷言通過。

## 3. 收尾

- [x] 3.1 [after: 2.1] 兩套測試除了 #176 的 `SchemaRangeTests`（它等 `idd-176-schema-range`）以外全過；analyze 與 validate 沒有 Critical 與 Warning；封存；restore.py；`@trace` 區塊不少於 140。
