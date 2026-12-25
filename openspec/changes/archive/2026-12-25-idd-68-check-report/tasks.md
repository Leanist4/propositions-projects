## 1. 報告

- [x] 1.1 `CheckReport`：格式、三份清單互斥的自我檢查。
- [x] 1.2 `CheckReportFile.swift`：寫檔（不蓋掉輸入與不是報告的檔）、命題的名稱、停下的執行；`FilesRead.swift`：每個檔只讀一次。`CheckReportFileTests.swift`。

## 2. 已經是 Swift 的檢查

- [x] 2.1 `cite-order`、`ledger-order`、`overlap`、`placement`：帳冊的每一行都在每條規則的一份清單裡。
- [x] 2.2 `placeholders`、`audit symbols`、`audit citations`：`scope`、沒有讀到的部分。
- [x] 2.3 `CheckReportCommandTests.swift`：有沒有 `--report`，印出的都相同；摘要值是檔案的；停下與寫不出來的情形。

## 3. 文件

- [x] 3.1 `CHECK-REPORT.md`，`OBLIGATIONS.md` 指到它；README、`CLAUDE.md`、語言規則、CHANGELOG。驗證：兩套測試。

## 4. 之後

- [ ] 4.1 其餘四份（帳冊、結構附檔、驗證紀錄、覆蓋與程式比對）隨移植加上報告。
- [ ] 4.2 發布 binary 並換 `cli.lock` 之後，skill 才傳 `--report`。
