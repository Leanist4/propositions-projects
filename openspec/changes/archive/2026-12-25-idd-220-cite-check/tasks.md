## 1. 命令

- [x] 1.1 `CiteCheckTests.swift`：issue 的驗收條件（五種問題各一處、沒有全文不得判定）、紀錄的形狀與涵蓋、引文與頁碼、作者的決定、`list`。
- [x] 1.2 `AuditCitations.swift` 讀 `\bibitem`，`AuditTests.swift` 加案例；`CitationPlaces.swift`、`CiteCheck.swift`、`CiteCheckCLI.swift` 與 executable `cite-check`。

## 2. Plugin

- [x] 2.1 `plugins/cite-check/`：manifest、README、`docs/RECORDS.md`、skill、兩個 agent；marketplace 的條目。
- [x] 2.2 `CiteCheckPluginTests.swift`：agent 的工具、文件與命令用同一套詞彙、文件的命令照寫的跑得動、兩邊的說明寫明分工。
- [x] 2.3 `prop-audit`、`SKILLS.md`、README、`CLAUDE.md`、語言規則、`RELEASE-FLOW.md`、CHANGELOG。驗證：兩套測試。

## 3. 發布之後

這兩項留給 #220，這個 change 封存之後 #220 仍然開著。

- [ ] 3.1 發布 executable，plugin 用 hook 取得鎖定的版本，skill 改成經由它呼叫；plugin 的版本改成 0.1.0。
- [ ] 3.2 在一台有 Akashic 的 Mac 上對一篇真的稿件跑一次 skill。
