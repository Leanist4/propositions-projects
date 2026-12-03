## 1. 先寫會失敗的測試

- [x] 1.1 新增 `Round5PropFixTests.swift`，並把 `Round5PropositionsTests.swift` 的 P4 兩個斷言改成新的期待（WHEN 的說法、Example 只剩一列）。驗證：在目前的文字上執行，新斷言都失敗，紀錄留在寫手的暫存目錄。

## 2. 改規格

- [x] 2.1 [after: 1.1] 規格 delta 由腳本從主規格產生，每個替換只對到一處：「Each state has one action」（design「樹還有頭是 `pending` 自成一個情境」、「一個說法：「the tree is in place」」）。驗證：P4 與 Y2 通過。

## 3. 收尾

- [x] 3.1 [after: 2.1] 兩套測試全過；analyze 與 validate 沒有 Critical 與 Warning；封存；還原 `@trace` 區塊，數量不少於封存前。
