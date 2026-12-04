## Problem

#185 的 verify 第 2 輪（issue 上 2026-12-04 的第二份報告）留下 18 列要修的意見。第 1 輪的 23 列裡 18 列已修好，這一輪的意見集中在三處：

- 寫入的步驟還有三條路不符規格：對照檔放到正式檔名後，建立它時用的檔名移不掉仍繼續換檔；第二次讀取只比位元組，`SOURCES.md` 被換成內容相同的另一個檔時偵測不到；建暫存檔失敗後用「檔名在不在」決定要不要清，可能刪到不是自己建的檔。新檔的權限在寫資料之前就設定，寫完沒有核對。
- 讀檔仍用字素比對分隔符：欄位以組合字元開頭的合法行被拒絕，` || ` 後面緊接組合字元的舊格式行被接受。對照檔最後一行沒有 line feed 被接受。核准紀錄的時間被修掉前後的空白。
- 規格有幾處說得不準或彼此對不上：`SOURCES.md` 來源行的 id 不合格式沒有列入；被拒絕的接續行之後的接續行；同一階段沒有全部回報的兩種情形；`renumber-check` 取哪一筆核准的那句有兩種讀法；結束碼的共通條文與對照檔行內問題；核准狀態指哪個時點；「不寫別的檔」；例子裡不屬於那條 requirement 的一列。兩個帶標記的測試案例在不受權限約束的環境直接返回而算通過。

## Root Cause

修正輪把寫入拆成步驟，但「一步做完」的界線有兩處沒有對齊規格（放對照檔那一步、第二次讀取那一步）；清理時沒有區分「這次建立的」與「剛好存在的」。讀檔在第 1 輪後改成保留位元組，分隔符的比對卻還留在 Swift 的 `String` 上，比的是字素。規格的幾句是在程式定案之前寫的，之後沒有逐句對回去。

## Proposed Solution

只修改規格 flow-renumber 既有的 8 條 requirement，不新增 requirement，不動 flow-file 與 flow-skills。這一輪以收窄與寫準為主：

- **寫入**：建立檔案變成可替換的操作之一，回報「建立了」「沒建立」「建立了但沒寫完」，只清前後兩種裡真的建立的；權限在資料寫完後設定並核對。第三步除了位元組，另外確認兩個檔的權限位元沒變、`SOURCES.md` 仍是有第二個名字的那個檔。第四步在建立對照檔時用的檔名移不掉時算失敗、復原。唯讀的判斷改用第一次讀檔時取得的權限，寫入開始前不再另外看一次檔。規格逐步寫出每一步失敗時的訊息，並寫明：新檔的群組是目錄給的、暫存檔可能只寫了一部分、指令不保證斷電後的狀態。
- **讀檔**：兩個檔的行都在位元組上判斷種類與切欄位。接續行跟在任何接續行之後都不再另外回報。位置行同時有兩個問題時兩個都報；`FLOW.md` 沒有的 id 出現兩次時也報第二個來源行。`SOURCES.md` 來源行的 id 不合格式列入規格。
- **核准紀錄與檢查**：核准的時間照原文印出。對照檔最後一行沒有 line feed 時回報。「屬於某個版本的一筆」定義為恰好一行 `- version: ` 且後面是版本；`renumber-check` 取「版本是 M-1 或不屬於任何版本」的最後一筆。規格寫明核准狀態是指令讀 `APPROVALS.md` 那一次的狀態，以及 `APPROVALS.md` 不是一般檔時指令以 2 結束。
- **規格的其他句子**：結束碼的共通條文寫出對照檔行內問題的例外；「不寫別的檔」改成「寫完後目錄裡沒有別的新檔」；「目錄不能寫入」那一列移到寫入步驟的表。
- **測試與說明文字**：「目錄不能寫入」由替換建立檔案的操作來測；「檔名列不出來」加一個由測試替換列目錄操作的測試，靠權限的那一個在不受權限約束的環境標成略過；邊界測試改掃位元組；三個指令的說明文字改準。

## Non-Goals

- 不鎖檔、不支援沒有 hard link 的檔案系統、不自動修復被中斷的寫入：與上一輪相同。
- 不保留原檔的群組、擁有者、xattr、ACL：規格寫明不帶過去。
- 不重新讀 `APPROVALS.md`：核准狀態以開始時讀到的為準，寫進規格。
- 不動 `plugins/`、flow-file 與 flow-skills 兩份規格、`cli.lock`；不發布 binary。

## Success Criteria

- 規格 flow-renumber 每個新增或改過的 Example 都有帶 `spec-example:` 標記的測試，IDD 的規格連結檢查通過。
- `swift test` 與 `python3 -m pytest tests/ -q` 全部通過。
- 新的測試在修正前的程式上失敗（除了只補標記、行為原本就有的那一個）。
- `git diff origin/main --stat -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出。

## Impact

- Affected specs: flow-renumber（修改 8 條 requirement）
- Affected code:
  - Modified: Sources/PropositionsKit/FlowFile.swift, Sources/PropositionsKit/FlowWrite.swift, Sources/PropositionsKit/FlowApprovals.swift, Sources/PropositionsKit/FlowMapping.swift, Sources/PropositionsKit/FlowRun.swift, Sources/PropositionsKit/CLI.swift, tests/PropositionsKitTests/FlowReadTests.swift, tests/PropositionsKitTests/FlowFormatTests.swift, tests/PropositionsKitTests/FlowApprovalTests.swift, tests/PropositionsKitTests/FlowRenumberWriteTests.swift, tests/PropositionsKitTests/FlowWriteStepTests.swift, tests/PropositionsKitTests/FlowRenumberCheckTests.swift, tests/PropositionsKitTests/FlowCommandTests.swift, tests/PropositionsKitTests/FlowBoundaryTests.swift
  - New: （無）
  - Removed: （無）
