## 1. 先寫會失敗的測試

- [x] 1.1 新增 `SchemaRangeTests.swift`：表每個版本一列（含 v1.8、v1.9）、兩列說驗證器怎麼處理、三處版本相同、表最後一列就是那個版本。驗證：在目前的文字上執行會失敗，紀錄留在協調者的暫存目錄。

## 2. 改文字

- [x] 2.1 [after: 1.1] README 的表加 v1.8、v1.9 兩列（design「兩列寫的是驗證器做什麼」）並按版本排（design「表按版本排」）、「Supported range」改成 1.9；規格 delta 由腳本從主規格產生，「Supported ledger schema range is declared, not vendored」只把括號裡的 1.5 換成 1.9（design「範圍定為 1.9」）。驗證：`SchemaRangeTests` 通過。

## 3. 收尾

- [x] 3.1 [after: 2.1] 兩套測試全過；analyze 與 validate 沒有 Critical 與 Warning；封存；restore.py；`@trace` 區塊不少於 140。
