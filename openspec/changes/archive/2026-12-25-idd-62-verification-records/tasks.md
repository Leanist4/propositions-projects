## 1. 移植

- [x] 1.1 `VerificationParityTests.swift`：兩個驗證器、兩個轉換工具跑同一組案例（手寫的，加上固定起點產生的 400 份紀錄與 200 份清單），比對兩個輸出與結束碼。
- [x] 1.2 `VerificationRecords.swift`、`VerificationCheck.swift`、`ProofreadRecords.swift` 與 `CLI.swift`。
- [ ] 1.3 用兩篇參考稿件的帳冊與紀錄再比對一次。稿件在作者的私有 repo，這次拿不到。

## 2. 欄位與規則

- [x] 2.1 `VerificationRecordsTests.swift`：哪一個判定算數（issue 留言列的每一種情形）、每個欄位的格式、輸入的摘要值、同一個模型、報告的三份清單。
- [x] 2.2 `VerificationVerdicts.swift` 與驗證命令的三種回報、`--report`。
- [x] 2.3 `ProofreadRecordsTests.swift` 與轉換工具填的欄位。

## 3. 義務表與文件

- [x] 3.1 `obligations.yaml`、`OBLIGATIONS.md` 與守衛的清單。驗證：`test_obligations_` 案例。
- [x] 3.2 `docs/VERIFICATION.md`、`prop-proofread` 的一行說明、`CLAUDE.md`、語言規則、CHANGELOG。驗證：兩套測試。

## 4. 發布之後

- [ ] 4.1 `cli.lock` 換到有這兩個命令的 binary 之後：`prop-validate` 改呼叫 `propositions validate verification`，`prop-proofread` 改呼叫 `propositions records proofread` 並在清單寫 `proofread-record` 註記，兩支 Python 腳本退役。
