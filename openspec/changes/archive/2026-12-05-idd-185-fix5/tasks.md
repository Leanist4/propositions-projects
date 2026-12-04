## 1. 測試

- [x] 1.1 寫測試：requirement「The flow commands read FLOW.md as the format document writes it」的 Example「an id that is not well formed and is carried twice」，比對 standard error 的三行與結束碼；另測 idea id 不合格式又重複。標記 `spec-example: flow-renumber / an id that is not well formed and is carried twice`。驗證：測試通過；照 2.1 之前的程式會少「already on line」那一行（這一輪沒有另外在修正前的程式上跑）。
- [x] 1.2 寫測試：requirement「A write is prepared in full, checked again, and undone when a step fails」的 Example「the step of a write that cannot be done」新增的三列（寫完整但關不了；建立對照檔時用的檔名第一次移不掉、收尾時移掉了；`SOURCES.md` 放不回去而三個檔名都不在了）。標記 `spec-example: flow-renumber / the step of a write that cannot be done`。驗證：測試通過；關檔那一列在 2.2 之前編不過，三個檔名都不在那一列照 2.2 之前的程式會印成 not written（沒有另外在修正前的程式上跑）。
- [x] 1.3 寫測試：requirement「A file left by a write stops every command」（這個 change 把它改名為「A name that begins with a period and holds .renumber- stops every command」）的 Example「a name in which a combining character follows the mark」。標記 `spec-example: flow-renumber / a name in which a combining character follows the mark`。驗證：測試通過；2.3 之前指令照常執行，上一輪的審查者用 binary 重現過。測試以位元組比對訊息。
- [x] 1.4 寫測試：requirement「The flow commands use the exit codes and the argument handling of the other commands」的 Example「exit codes of the three commands」新增的一列（目錄裡有留下的檔時，`flow id` 仍回報 id 不合格式），以及說明文字的新句子；requirement「The earlier ids of a position are listed」只補了一句先後，既有的 Example「a mapping file the history does not come to」的測試照舊通過。驗證：測試通過；說明文字的斷言找的是 2.4 才有的句子。

## 2. 實作

- [x] 2.1 [after: 1.1] 重複的 idea id 與 position id 不論合不合格式都回報。放在 Sources/PropositionsKit/FlowFile.swift。驗證：1.1 通過。
- [x] 2.2 [after: 1.2] 收尾依 `SOURCES.md` 有沒有放回決定是拒絕還是沒做完，查不到的檔名當成還在；關檔做成可替換的一步；寫入回 0 視為沒寫完整；開目錄時帶不等待與必須是目錄兩個旗標。放在 Sources/PropositionsKit/FlowWrite.swift。驗證：1.2 與原有的寫入測試通過。
- [x] 2.3 [after: 1.3] 留下的檔名用位元組判斷。放在 Sources/PropositionsKit/FlowFile.swift。驗證：1.3 通過。
- [x] 2.4 [after: 1.4] 三份說明文字：結束碼寫成檔名以句點開頭、含 `.renumber-`；`renumber --help` 的 `--write` 一段與留下的檔一句重寫。放在 Sources/PropositionsKit/CLI.swift。驗證：1.4 通過。
- [x] 2.5 [after: 2.1, 2.2, 2.3, 2.4] 兩套測試全部通過，`plugins/` 與另外兩份 flow 規格沒有被改。驗證：`swift test` 與 `python3 -m pytest tests/ -q` 都通過；`git diff origin/main --stat -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出；`spectra validate idd-185-fix5` 通過。
