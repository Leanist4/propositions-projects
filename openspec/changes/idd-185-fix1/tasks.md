## 1. 測試的基礎

- [ ] 1.1 測試能讓寫入的某一步失敗：`FlowRenumberWrite` 的檔案操作（改名、給第二個名字、移除、第二次讀取之前的時點）可以由測試換掉其中一個，其餘照常執行；`FlowBox` 能造出具名管線、連結、指定權限的檔，並讀出一個檔的 inode 與權限位元。放在 tests/PropositionsKitTests/FlowRenumberCase.swift。驗證：`swift build --build-tests` 編得過，第 4 組的測試都只經這個入口讓步驟失敗。

## 2. 版本與讀檔

- [ ] 2.1 [after: 1.1] 寫測試：requirement「A version is written in one way」的 Example「versions as they are and are not written」表裡八列的輸出與結束碼。標記 `spec-example: flow-renumber / versions as they are and are not written`。驗證：2.7 之前失敗、之後通過。
- [ ] 2.2 [after: 1.1] 寫測試：requirement「The flow commands read FLOW.md as the format document writes it」的 Example「a byte order mark, a content that holds nothing and a continuation line after a section line」表裡六列的 standard error。標記 `spec-example: flow-renumber / a byte order mark, a content that holds nothing and a continuation line after a section line`。驗證：2.7 之前失敗、之後通過。
- [ ] 2.3 [after: 1.1] 寫測試：requirement「SOURCES.md is read against FLOW.md」的 Example「a note and a source line that hold nothing, and a byte order mark」表裡三列，standard error 逐行相等。標記 `spec-example: flow-renumber / a note and a source line that hold nothing, and a byte order mark`。驗證：2.7 之前失敗、之後通過。
- [ ] 2.4 [after: 1.1] 寫測試：requirement「SOURCES.md is read against FLOW.md」的 Example「the problems of the lines come before the two files are set against each other」的三次執行，standard error 逐行相等。標記 `spec-example: flow-renumber / the problems of the lines come before the two files are set against each other`。驗證：測試通過（這是第一版就有、規格沒寫的行為）；第一次執行的 standard error 只有兩行，多印一行「no source line」就不相等。
- [ ] 2.5 [after: 1.1] 寫測試：requirement「SOURCES.md is read against FLOW.md」的 Example「two section lines that look alike」，U+00E9 與 `e` 加 U+0301 的兩個 section 行被回報為不同。標記 `spec-example: flow-renumber / two section lines that look alike`。驗證：2.7 之前失敗、之後通過。
- [ ] 2.6 [after: 1.1] 寫測試：requirement「The flow commands use the exit codes and the argument handling of the other commands」的 Example「names that are not regular files, and a directory that cannot be listed」表裡四列（具名管線、目錄、經連結到達的目錄、列不出檔名的目錄），三個指令各自的 standard error 與結束碼；指令在具名管線那一列會返回。列不出檔名的那一列在能繞過目錄權限的執行環境不比對。標記 `spec-example: flow-renumber / names that are not regular files, and a directory that cannot be listed`。驗證：2.7 之前失敗、之後通過。
- [ ] 2.7 [after: 2.1, 2.2, 2.3, 2.4, 2.5, 2.6] 讀檔照修改後的兩條 requirement 與新增的版本 requirement：以不跟隨連結、不等待的方式開檔再確認是一般檔；行逐位元組判斷，BOM 是行的一部分；各種行裡的標題、名稱、要點、內容、註記、來源不能只有空白；接續行要緊跟位置行或接續行；版本是 1 到 18 位、開頭不是 0；section 行逐位元組比較；目錄的檔名只列一次，列不出來時回報 `cannot list the directory`。放在 Sources/PropositionsKit/FlowFile.swift。驗證：2.1 到 2.6 的測試通過，原有的讀檔測試照舊通過。

## 3. 報告

- [ ] 3.1 寫測試（既有測試補上標記）：requirement「A dry run lists the positions that are out of order」的 Example「a position that steps back and keeps its id」的六行輸出與結束碼 1。標記 `spec-example: flow-renumber / a position that steps back and keeps its id`。驗證：測試通過；程式不必改。
- [ ] 3.2 寫測試（既有測試補上標記）：requirement「Ids named outside an id field are reported and left as written」的 Example「an id named twice in one line」的五行。標記 `spec-example: flow-renumber / an id named twice in one line`。驗證：測試通過；程式不必改。

## 4. 核准紀錄與寫入

- [ ] 4.1 [after: 1.1] 寫測試：requirement「The approved state is read from the approval record」的 Example「a last entry that cannot be read」表裡五列，報告的 `approval:` 行與 `--write` 的拒絕訊息，目錄不變。標記 `spec-example: flow-renumber / a last entry that cannot be read`。驗證：4.5 之前失敗、之後通過。
- [ ] 4.2 [after: 1.1] 寫測試：requirement「Writing changes the id fields and the version line and nothing else」的 Example「when --write writes nothing」表裡九列的 standard error、結束碼與目錄有沒有變；目錄不可寫的那一列在能繞過目錄權限的執行環境不比對。標記 `spec-example: flow-renumber / when --write writes nothing`。驗證：4.6 之前失敗、之後通過。
- [ ] 4.3 [after: 1.1] 寫測試：requirement「A write is prepared in full, checked again, and undone when a step fails」的 Example「the step of a write that cannot be done」表裡九列，各比對 standard error、`FLOW.md` 與 `SOURCES.md` 的位元組、目錄裡的檔名；`FLOW.md` 放不進去的那一列另外比對 `SOURCES.md` 的 inode 與寫入前相同。標記 `spec-example: flow-renumber / the step of a write that cannot be done`。驗證：4.6 之前失敗、之後通過。
- [ ] 4.4 [after: 1.1] 寫測試：requirement「A write is prepared in full, checked again, and undone when a step fails」的 Example「permissions and names of the files of a write」：放對照檔之前兩個暫存檔的權限位元、寫完後兩個檔的權限位元、`sources-link` 仍是舊內容、目錄裡沒有 `.renumber-` 的檔名。標記 `spec-example: flow-renumber / permissions and names of the files of a write`。驗證：4.6 之前失敗、之後通過。
- [ ] 4.5 [after: 4.1] 核准紀錄照修改後的 requirement 解析：一筆以位元組開頭 `## approval ` 的行起算；三個欄位各恰好一行、值合乎格式、標題是 UTF-8 才讀得出來；讀不出來的最後一筆使 flow 不處於核准狀態。放在 Sources/PropositionsKit/FlowApprovals.swift。驗證：4.1 與既有的 Example「the approval line of the report」的測試通過。
- [ ] 4.6 [after: 4.2, 4.3, 4.4, 4.5] `--write` 照 requirement「A write is prepared in full, checked again, and undone when a step fails」的步驟執行，並照修改後的寫入 requirement 拒絕（版本沒有下一版、有版本較新的對照檔、唯讀的檔）。放在 Sources/PropositionsKit/FlowWrite.swift 與 Sources/PropositionsKit/FlowRun.swift。驗證：4.2、4.3、4.4 與既有的 Example「the three files after writing」的測試通過。

## 5. 留下的檔

- [ ] 5.1 [after: 1.1] 寫測試：requirement「A file left by a write stops every command」的 Example「a directory with a file left by a write」，三個指令各印出兩行、standard output 是空的、結束碼 2、目錄不變。標記 `spec-example: flow-renumber / a directory with a file left by a write`。驗證：5.2 之前失敗、之後通過。
- [ ] 5.2 [after: 5.1, 2.7] 目錄裡有以句點開頭且含 `.renumber-` 的檔名時，三個指令都只回報這些檔名並以 2 結束。驗證：5.1 的測試通過。

## 6. 檢查與 id 查詢

- [ ] 6.1 [after: 4.5] 寫測試：requirement「The check puts the ids back and compares with the approval record」的 Example「what the check reports」表裡十列（兩列訊息改了、一列是新的）。標記 `spec-example: flow-renumber / what the check reports`。驗證：6.5 之前失敗、之後通過。
- [ ] 6.2 [after: 4.5] 寫測試：requirement「The check puts the ids back and compares with the approval record」的 Example「which entry of the approval record the check takes」表裡五列。標記 `spec-example: flow-renumber / which entry of the approval record the check takes`。驗證：6.5 之前失敗、之後通過。
- [ ] 6.3 [after: 2.7] 寫測試：requirement「An id of an earlier version is found through the mapping files」的 Example「a mapping file the lookup does not come to」表裡四列。標記 `spec-example: flow-renumber / a mapping file the lookup does not come to`。驗證：6.5 之前失敗、之後通過。
- [ ] 6.4 [after: 2.7] 寫測試：requirement「The earlier ids of a position are listed」的 Example「a mapping file the history does not come to」表裡三列。標記 `spec-example: flow-renumber / a mapping file the history does not come to`。驗證：6.5 之前失敗、之後通過。
- [ ] 6.5 [after: 6.1, 6.2, 6.3, 6.4] `renumber-check` 只取版本是 M-1 或版本讀不出來的最後一筆核准；`flow id` 先看 id 在不在 `FLOW.md`（反查）、拒絕版本比 flow 新的對照檔、對照檔用到才讀。放在 Sources/PropositionsKit/FlowMapping.swift 與 Sources/PropositionsKit/FlowRun.swift。驗證：6.1 到 6.4 與既有的三個 `flow id` Example 的測試通過。

## 7. 邊界與收尾

- [ ] 7.1 寫測試：requirement「The id rules of the flow format are not changed by these commands」的 Example「what stands while no skill calls the commands」表裡四列：`flow-file` 規格的兩句、`flow-skills` 規格的那幾個字、`plugins/flow/skills/` 的四個目錄、`plugins/` 底下沒有檔案提到三個指令或對照檔。標記 `spec-example: flow-renumber / what stands while no skill calls the commands`。放在 tests/PropositionsKitTests/FlowBoundaryTests.swift。驗證：測試通過；把 `flow-file` 規格的其中一句刪掉再跑會失敗（試完還原）。
- [ ] 7.2 [after: 2.7, 4.6, 5.2, 6.5, 7.1] 兩套測試全部通過，而且 `plugins/` 與另外兩份 flow 規格沒有被改。驗證：`swift test` 與 `python3 -m pytest tests/ -q` 都通過；`git diff origin/main --stat -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出；`spectra validate idd-185-fix1` 通過。
