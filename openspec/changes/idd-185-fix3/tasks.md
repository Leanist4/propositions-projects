## 1. 測試

- [ ] 1.1 寫測試：requirement「A write is prepared in full, checked again, and undone when a step fails」的 Example「the step of a write that cannot be done」新增的三列（新檔建立了但沒寫完、建立新檔期間 `SOURCES.md` 被換成同內容的另一個檔、第二個名字在第三步之前被移走），各比對 standard error、兩個檔的位元組與目錄裡的檔名；Example「permissions and names of the files of a write」加上對照檔與它建立時的檔名的權限位元。標記 `spec-example: flow-renumber / the step of a write that cannot be done` 與 `spec-example: flow-renumber / permissions and names of the files of a write`。驗證：2.2 之前「建立新檔期間被換掉」「第二個名字被移走」與對照檔權限失敗、之後通過。
- [ ] 1.2 寫測試：requirement「The approved state is read from the approval record」的 Example「an approval record whose lines end with a carriage return」（既有測試補上標記）。標記 `spec-example: flow-renumber / an approval record whose lines end with a carriage return`。驗證：測試通過（行為原本就有）。
- [ ] 1.3 寫測試：requirement「The flow commands read FLOW.md as the format document writes it」的 Example「a byte order mark, a content that holds nothing and a continuation line after a section line」新增的一列（section 行之後一行三個空格是空白行）。標記照舊。驗證：測試通過（行為原本就有，這一列把它釘住）。
- [ ] 1.4 寫測試：requirement「The earlier ids of a position are listed」的 Example「a mapping file the history does not come to」的 `K3.2` 那一列 standard output 是空的（既有斷言）；另加一個測試：`flow id` 遇到最後一行沒有 line feed 的對照檔時以 2 結束並指名那一行。驗證：測試通過。
- [ ] 1.5 寫測試：requirement「The flow commands use the exit codes and the argument handling of the other commands」要求三個指令的說明文字在結束碼 2 的情形裡列出「目錄裡有寫入留下的檔」；requirement「Writing changes the id fields and the version line and nothing else」的 Example「when --write writes nothing」的測試不再把 `FLOW.md` 的權限寫死，由測試自己設定。驗證：說明文字的測試在 2.3 之前失敗、之後通過；寫入的測試在任何 umask 下通過。
- [ ] 1.6 requirement「A file left by a write stops every command」與「The check puts the ids back and compares with the approval record」只改了說明的句子（留下的檔各是什麼；先看哪三種結束碼 2 的情形），既有的 Example「a directory with a file left by a write」與「what the check reports」的測試照舊通過；另加一個測試：對照檔的行有問題、同時 `APPROVALS.md` 讀不到時，`renumber-check` 以 2 結束。驗證：測試通過。

## 2. 實作

- [ ] 2.1 [after: 1.1] 讀檔時記下兩個檔各是哪一個檔，權限在讀完內容之後取。放在 Sources/PropositionsKit/FlowFile.swift。驗證：原有的讀檔測試通過。
- [ ] 2.2 [after: 2.1] 第三步確認兩個檔都還是開始時的那個檔；對照檔用 `SOURCES.md` 的權限位元；移除時檔名已不存在算移除成功。放在 Sources/PropositionsKit/FlowWrite.swift 與 Sources/PropositionsKit/FlowRun.swift。驗證：1.1 與原有的寫入測試通過。
- [ ] 2.3 [after: 1.5] 三個指令說明文字的結束碼補上「目錄裡有寫入留下的檔」。放在 Sources/PropositionsKit/CLI.swift。驗證：1.5 的說明文字測試通過。
- [ ] 2.4 [after: 2.1, 2.2, 2.3, 1.2, 1.3, 1.4, 1.6] 兩套測試全部通過，`plugins/` 與另外兩份 flow 規格沒有被改。驗證：`swift test` 與 `python3 -m pytest tests/ -q` 都通過；`git diff origin/main --stat -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出；`spectra validate idd-185-fix3` 通過。
