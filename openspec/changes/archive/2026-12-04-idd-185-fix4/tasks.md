## 1. 測試

- [x] 1.1 寫測試：requirement「A write is prepared in full, checked again, and undone when a step fails」的 Example「the step of a write that cannot be done」新增的一列（新檔寫完整了但不能交給系統寫入），並把「建立了但沒寫完整」那一列改成真的只寫一部分位元組；兩列都比對 standard error、兩個檔的位元組與目錄裡沒有留下檔名。標記 `spec-example: flow-renumber / the step of a write that cannot be done`。驗證：測試通過；2.1 之前沒有可替換的那一步，這個測試編不過。
- [x] 1.2 寫測試：requirement「A file left by a write stops every command」的 Example「a mapping file left without the other files of its write」，四個指令各自的輸出與結束碼。標記 `spec-example: flow-renumber / a mapping file left without the other files of its write`。驗證：測試通過（行為原本就有，這個例子把它釘住）。
- [x] 1.3 寫測試：requirement「The earlier ids of a position are listed」的 Example「a mapping file the history does not come to」新增的一列（目錄裡有版本較新的對照檔時，不在 `FLOW.md` 的 id 仍以 1 結束）；requirement「An id of an earlier version is found through the mapping files」寫的「位置 id 不合格式先於讀目錄」：目錄裡有寫入留下的檔時，`flow id <目錄> k3.1` 回報 id 不合格式。驗證：測試通過（行為原本就有）。
- [x] 1.4 寫測試：requirement「The flow commands read FLOW.md as the format document writes it」的 Example「a byte order mark, a content that holds nothing and a continuation line after a section line」只補了一句說明 `SOURCES.md` 的內容，既有的測試照舊通過；requirement「The check puts the ids back and compares with the approval record」只改寫了 carriage return 那一句，既有的 Example「what the check reports」的測試照舊通過。另加兩個測試：建立之後檔名被別的程式換掉時照檔名清理；每個 id 都照順序時不讀 `APPROVALS.md`。驗證：測試通過。
- [x] 1.5 寫測試：`SOURCES.md` 放不回去而第二個名字已不在目錄裡時，訊息只列出還在的檔名；`renumber --help` 列出沒有下一個版本、較新的對照檔、唯讀三種拒絕。驗證：測試通過；照 2.2、2.3 之前的程式，第一個測試會多列出已不在的檔名、第二個測試找不到那幾句（這一輪沒有另外在修正前的程式上跑）。

## 2. 實作

- [x] 2.1 [after: 1.1] 建立檔案的函式把「交給系統寫入」做成可替換的一步，預設是 fsync。放在 Sources/PropositionsKit/FlowWrite.swift。驗證：1.1 與原有的寫入測試通過。
- [x] 2.2 [after: 1.5] `SOURCES.md` 放不回去時只列出還在目錄裡的檔名；一句註解改成「權限位元相同」。放在 Sources/PropositionsKit/FlowWrite.swift。驗證：1.5 的第一個測試通過。
- [x] 2.3 [after: 1.5] `renumber --help` 把 `--write` 的拒絕條件列全、核准狀態加上「有 id 會變時」；三份說明文字的結束碼把「留下的檔」寫成指 `.renumber-` 檔名。放在 Sources/PropositionsKit/CLI.swift。驗證：1.5 的第二個測試與說明文字的既有測試通過。
- [x] 2.4 [after: 2.1, 2.2, 2.3, 1.2, 1.3, 1.4] 兩套測試全部通過，`plugins/` 與另外兩份 flow 規格沒有被改。驗證：`swift test` 與 `python3 -m pytest tests/ -q` 都通過；`git diff origin/main --stat -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出；`spectra validate idd-185-fix4` 通過。
