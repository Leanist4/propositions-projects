## 1. 測試的基礎

- [x] 1.1 測試能在暫存目錄裡造出一個編造的 flow 目錄（`FLOW.md`、`SOURCES.md`、可選的 `APPROVALS.md` 與對照檔），並以位元組讀回每個檔；`APPROVALS.md` 的 SHA-256 由測試自己從寫下的位元組算出。放在 tests/PropositionsKitTests/FlowRenumberCase.swift。驗證：`swift build --build-tests` 編得過，1.1 之後的每個測試都只經這個產生器建立檔案，測試資料裡沒有任何真實稿件的文字。

## 2. 讀 flow 檔

- [x] 2.1 [after: 1.1] 寫測試：requirement「The flow commands read FLOW.md as the format document writes it」的 Example「lines of FLOW.md and the problem each is reported with」表裡每一列，`flow renumber` 的 standard error、空的 standard output 與結束碼 2 都如表所列。測試帶標記 `spec-example: flow-renumber / lines of FLOW.md and the problem each is reported with`。驗證：這個測試在 2.5 之前失敗、之後通過。
- [x] 2.2 [after: 1.1] 寫測試：Example「an id carried twice and a position under no idea」的兩行訊息與結束碼 2。標記 `spec-example: flow-renumber / an id carried twice and a position under no idea`。驗證：2.5 之前失敗、之後通過。
- [x] 2.3 [after: 1.1] 寫測試：Example「carriage returns and continuation lines are read」，每行以 CRLF 結尾、位置後面隔一個空行接續行的 `FLOW.md` 沒有格式問題。標記 `spec-example: flow-renumber / carriage returns and continuation lines are read`。驗證：2.5 之前失敗、之後通過。
- [x] 2.4 [after: 1.1] 寫測試：requirement「SOURCES.md is read against FLOW.md」的 Example「source lines against the positions K3.1, K3.2 under Section 1 and K4.1 under Section 2」表裡每一列的訊息與結束碼。標記 `spec-example: flow-renumber / source lines against the positions K3.1, K3.2 under Section 1 and K4.1 under Section 2`。驗證：2.5 之前失敗、之後通過。
- [x] 2.5 [after: 2.1, 2.2, 2.3, 2.4] 照設計「檔案以位元組保存，只在 line feed 切行」與「一份讀取程式 FlowFile 給三個子命令共用」實作讀取：`FLOW.md` 與 `SOURCES.md` 的每一行被分到規格列出的種類，每個位置知道自己所在的 idea 與 section，格式問題帶檔名與行號回報，只讀一般檔案。放在 Sources/PropositionsKit/FlowFile.swift。驗證：2.1 到 2.4 的測試通過。
- [x] 2.6 [after: 2.5] 寫測試：requirement「SOURCES.md is read against FLOW.md」的 Example「a section line with no position after it」：`FLOW.md` 最後一行是 section 行、`SOURCES.md` 沒有那一行時回報並以 2 結束，補上之後讀得進去。標記 `spec-example: flow-renumber / a section line with no position after it`。驗證：這個測試通過（Spectra 驗證指出這條錯誤路徑沒有寫進規格與測試之後補的；程式在 2.5 已有這個判斷）。

## 3. 新 id 與 dry run

- [x] 3.1 [after: 2.5] 寫測試：requirement「A position takes the prefix of its idea and the next number of that prefix」的 Example「new ids of a flow whose positions were moved and removed」表裡七個位置各得到所列的新 id（由 `--write` 寫出的對照檔或 `--all` 的報告讀出）。標記 `spec-example: flow-renumber / new ids of a flow whose positions were moved and removed`。驗證：3.5 之前失敗、之後通過。
- [x] 3.2 [after: 2.5] 寫測試：requirement「A dry run lists the positions that are out of order」的 Example「the report of a flow at version 3 with seven positions」，standard output 逐行等於規格的區塊、結束碼 1、目錄裡沒有檔案被改；加 `--all` 多出所列的三行；每個 id 都照順序的 flow 只印一行、結束碼 0。標記 `spec-example: flow-renumber / the report of a flow at version 3 with seven positions`。驗證：3.5 之前失敗、之後通過。
- [x] 3.3 [after: 2.5] 寫測試：requirement「Ids named outside an id field are reported and left as written」的 Example「where an id is and is not found outside an id field」表裡每一列印出或不印出所列的行。標記 `spec-example: flow-renumber / where an id is and is not found outside an id field`。驗證：3.5 之前失敗、之後通過。
- [x] 3.4 [after: 2.5] 寫測試：requirement「The approved state is read from the approval record」的 Example「the approval line of the report」表裡七種狀態各印出所列的 `approval: ` 行。標記 `spec-example: flow-renumber / the approval line of the report`。驗證：3.5 之前失敗、之後通過。
- [x] 3.5 [after: 3.1, 3.2, 3.3, 3.4] 實作新 id 的計算、不照順序的兩種原因、id 欄以外的 id 的掃描、核准狀態的判定與 dry run 的報告，並照設計「三個子命令並列在 flow 底下」把 `flow renumber` 接進 `propositions`（Sources/PropositionsKit/FlowRenumber.swift、Sources/PropositionsKit/FlowRun.swift、Sources/PropositionsKit/CLI.swift）。驗證：3.1 到 3.4 的測試通過（3.1 中靠 `--write` 的部分在 4.3 之後通過），`propositions flow renumber --help` 印出說明與結束碼。

## 4. 寫入

- [x] 4.1 [after: 3.5] 寫測試：requirement「Writing changes the id fields and the version line and nothing else」的 Example「the three files after writing」：三個位置行的新 id、接續行原樣、`FLOW.md` 檔尾仍無換行、`SOURCES.md` 每行仍以 CRLF 結尾且第一行是 `> version: 4`、`RENUMBER_v4.tsv` 的三行、standard output 的最後一行；並逐位元組比對兩個檔只有 id 欄與版本數字不同。標記 `spec-example: flow-renumber / the three files after writing`。驗證：4.3 之前失敗、之後通過。
- [x] 4.2 [after: 3.5] 寫測試：Example「when --write writes nothing」表裡五種狀態的 standard error、結束碼與哪些檔被改（目錄不可寫的一列用唯讀的目錄）。標記 `spec-example: flow-renumber / when --write writes nothing`。驗證：4.3 之前失敗、之後通過。
- [x] 4.3 [after: 4.1, 4.2] 照設計「重新編號產生下一版，版本號是新舊編號的分界」與「先在記憶體裡驗證，再以改名寫入，失敗時還原」實作 `--write`：只在核准狀態下寫，寫出三個檔，其餘位元組不變，拒絕與失敗時目錄不變。驗證：4.1、4.2 與 3.1 的測試通過。

## 5. 檢查

- [x] 5.1 [after: 4.3] 寫測試：requirement「The check puts the ids back and compares with the approval record」的 Example「what the check reports」表裡九種情形的輸出與結束碼。標記 `spec-example: flow-renumber / what the check reports`。驗證：5.2 之前失敗、之後通過。
- [x] 5.2 [after: 5.1] 照設計「檢查用對照檔重建核准時的檔，不留備份」實作 `flow renumber-check`（Sources/PropositionsKit/FlowMapping.swift），不寫任何檔。驗證：5.1 的測試通過；對 4.1 寫出的目錄執行，印出 `ok renumber-check: …`。

## 6. id 查詢

- [x] 6.1 [after: 2.5] 寫測試：requirement「An id of an earlier version is found through the mapping files」的 Example「ids through two renumberings」表裡九列的輸出與結束碼。標記 `spec-example: flow-renumber / ids through two renumberings`。驗證：6.4 之前失敗、之後通過。
- [x] 6.2 [after: 2.5] 寫測試：requirement「The earlier ids of a position are listed」的 Example「the history of three positions」表裡四列。標記 `spec-example: flow-renumber / the history of three positions`。驗證：6.4 之前失敗、之後通過。
- [x] 6.3 [after: 2.5] 寫測試：Example「a position added between two renumberings」的兩行輸出與結束碼 0。標記 `spec-example: flow-renumber / a position added between two renumberings`。驗證：6.4 之前失敗、之後通過。
- [x] 6.4 [after: 6.1, 6.2, 6.3, 3.5] 實作 `flow id` 的兩個方向（Sources/PropositionsKit/FlowMapping.swift），不寫任何檔。驗證：6.1 到 6.3 的測試通過。

## 7. 指令的共通行為

- [x] 7.1 [after: 6.4, 5.2] 寫測試：requirement「The flow commands use the exit codes and the argument handling of the other commands」的 Example「exit codes of the three commands」表裡九列的結束碼，缺 `FLOW.md` 時的 `flow renumber: cannot read FLOW.md`，以及三個子命令的 `--help` 都寫出結束碼。標記 `spec-example: flow-renumber / exit codes of the three commands`。驗證：這個測試通過；它在 7.2 之前至少有一列失敗。
- [x] 7.2 [after: 7.1] 補齊 help 的分派（`propositions flow --help` 與三個子命令各自的說明）、symbolic link 與缺檔的訊息、引數錯誤的結束碼 2。驗證：7.1 的測試通過，`propositions flow --help` 列出三個子命令。

## 8. 版本、文件與整體驗證

- [x] 8.1 [after: 7.2] binary 版本是 0.9.0：`Sources/PropositionsKit/Version.swift` 的值改成 `0.9.0`，讀這個值的既有測試與文件一起跟上。驗證：`swift run propositions --version` 印 `0.9.0`，`swift test` 裡比對版本的測試通過。
- [x] 8.2 [after: 8.1] 根目錄 `CLAUDE.md` 的 Compatibility 段與 `.claude/rules/swift-is-the-implementation-language.md` 的現況段寫出這三個子命令在 binary 0.9.0 裡、尚未發布、還沒有 skill 呼叫（#184）。驗證：兩段的內容複查；`swift test` 裡比對這些文件的守衛測試通過。
- [x] 8.3 [after: 8.2] requirement「The id rules of the flow format are not changed by these commands」成立：`git diff --stat origin/main -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出。驗證：執行這個指令並確認輸出是空的。
- [x] 8.4 [after: 8.3] 兩套測試全過：`swift test` 與 `python3 -m pytest tests/ -q`。驗證：兩個指令的結束碼都是 0，把通過的數目記在這一項。結果（2026-12-04）：`swift test` 755 個測試、86 組，全過（Spectra 驗證之後補測試，由 748 增加）；`python3 -m pytest tests/ -q` 907 passed、3 skipped。
