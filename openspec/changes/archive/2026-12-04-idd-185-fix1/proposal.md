## Problem

#185 的 verify 第 1 輪（六位審查者，報告在 issue 的 2026-12-04 留言）對 `propositions flow renumber`、`flow renumber-check`、`flow id` 提出 23 項要在這一張修的意見。歸成五類：

- 寫入不夠穩：核准檢查之後、換檔之前沒有確認兩個檔沒被改過；還原 `SOURCES.md` 要在失敗當下再寫一次磁碟，而且放回的是複本；還原失敗時仍刪掉對照檔；唯讀的檔照樣被換掉；暫存檔一開始的權限比原檔寬；被中斷後留下的檔沒有任何指令指出來。
- 讀檔有洞：先 `lstat` 再依路徑開檔，兩步之間可以被換成連結或 FIFO；行首的 BOM 被解碼丟掉；接在 section 行之後的接續行被接受；內容是空的位置行與來源行被接受；section 行用字串相等比較；目錄列不出來時被當成沒有對照檔。
- 核准紀錄讀得太寬：最後一筆的標題有壞掉的位元組時整筆被跳過、退回用上一筆；同一欄位出現兩次時取第一個；`renumber-check` 拿任何一筆同版本的核准來比，不是最後一筆。
- 版本與對照檔的檔名沒有定義清楚：前面補零的版本讀得進去卻寫不出去；`RENUMBER_v0.tsv` 被當成對照檔；比 flow 還新的對照檔被 `flow id` 套用；`flow id` 一次讀完所有對照檔。
- 規格沒寫到程式做的事：版本沒有下一個時拒絕寫入、兩個檔各自符合不同核准時的那一行、格式問題分段回報、同一行同一個 id 只報一次、不照順序的清單會列出 id 沒變的位置、對照檔的行以 CRLF 結尾、目錄引數是連結；最後一條 requirement 沒有 Example，它寫的「沒有可執行檢查」理由不成立。

## Root Cause

第一版把寫入當成三次改名加一次事後補救，沒有把「還原要用的東西在動手前就備好」當成條件；讀檔與核准紀錄的解析先把位元組轉成字串再判斷，轉換時丟掉或改掉的東西（BOM、不是 UTF-8 的行、正規等價的字）就從檢查裡消失；版本只規定是數字，沒有規定寫法與範圍。規格則是照第一版的程式寫的，程式多做的事沒有回頭補進去。

## Proposed Solution

修改規格 flow-renumber（這個 change 只動這一份規格；不新增 capability，不動 flow-file 與 flow-skills），程式照規格改：

- **版本的寫法**：1 到 18 位數字、開頭不是 0；對照檔的 `M` 從 2 起。版本行、核准紀錄的版本欄、對照檔的檔名都用同一條。18 個 9 的版本沒有下一版，`--write` 拒絕。
- **寫入的步驟**：先把三個新檔以 `.<檔名>.renumber-<tag>` 寫好（權限從頭到尾不比原檔寬），給原本的 `SOURCES.md` 第二個名字（hard link，不複製），再讀一次兩個檔確認和開始時讀到的逐位元組相同，然後依序放對照檔（不蓋掉已存在的檔）、`SOURCES.md`、`FLOW.md`，最後移除第二個名字。任何一步做不到都把已做的復原：`SOURCES.md` 用改名放回，所以是原來那個檔。復原不了時留下對照檔、新的 `FLOW.md` 與第二個名字，訊息以 `left unfinished:` 開頭並列出留下的檔名。
- **拒絕寫入的條件**：原有的「版本沒有下一版」留著並寫進規格（18 個 9 的版本）；另加兩項：目錄裡有版本比 flow 新的對照檔、`FLOW.md` 或 `SOURCES.md` 唯讀。
- **留下的檔**：目錄裡有 `.…renumber-…` 的檔名時，三個指令都以 2 結束並指名，不回報別的問題。
- **讀檔**：以不跟隨連結、不等待的方式開檔，再問開到的是什麼；行逐位元組判斷，BOM 不丟掉；接續行要緊跟位置行或另一個接續行（中間可以有空行）；各種行裡的標題、名稱、內容、來源不能只有空白；section 行逐位元組比較；目錄只列一次，列不出來就以 2 結束。
- **格式問題分兩段回報**寫進規格：兩個檔各自的行內問題全部回報；兩檔之間的比對只在都沒有行內問題時做，先報對不上的 id，id 都對得上才報順序的第一處。
- **核准紀錄**：一筆核准以位元組開頭 `## approval ` 的行起算；三個欄位各恰好一行、值合乎格式、標題是 UTF-8 才算讀得出來。讀不出來的一筆不當成核准，也不用更早的一筆代替。`renumber-check` 只取「版本是 M-1 或版本讀不出來」的最後一筆。
- **`flow id`**：先檢查 id 在不在 `FLOW.md`（反查）；有版本比 flow 新的對照檔就拒絕且不讀它；對照檔用到才讀，停止點之後的不讀；讀到的對照檔有問題時以 2 結束。
- **規格補句與例子**：不照順序的位置即使 id 不變也列出；同一行同一個 id 只報一次；對照檔的行不含 carriage return；目錄引數是連結時照走；換檔之後舊檔的其他名字、擁有者、xattr、ACL 不會帶過去；指令不鎖檔，第二次讀取到改名之間的改動會被蓋掉。
- **最後一條 requirement** 拿掉「沒有可執行檢查」那一行，改成一個 Example 與一個測試：`flow-file` 的兩句還在、`flow-skills` 的四個 skill 沒變、`plugins/` 底下沒有檔案提到這三個指令或對照檔。

寫入的每一步由一組可替換的檔案操作執行，測試換掉其中一個來讓那一步失敗，所以每條失敗路徑都有測試，不靠檔案系統的偶然狀態。

## Non-Goals

- 不鎖檔。兩次讀取之後到改名之間的空窗寫進規格，不用 `flock` 之類的機制補。
- 不支援沒有 hard link 的檔案系統：給不了第二個名字就拒絕寫入、不動任何檔。不退回用複製，因為那樣放回的就不是原來的檔。
- 被中斷的寫入不自動接續或復原：指令只指出留下了哪些檔，規格說明每個檔名裝的是什麼，由人決定接著做完或放回。
- 每個 id 都照順序時報告沒有 `approval:` 行，維持現狀（規格刻意這樣寫；已記在 #184）。
- 不動 `plugins/`、flow-file 與 flow-skills 兩份規格、`cli.lock`；不發布 binary。

## Success Criteria

- 規格 flow-renumber 的每個新增或修改的 Example 都有一個帶 `spec-example:` 標記的測試，IDD 的規格連結檢查通過。
- `swift test` 與 `python3 -m pytest tests/ -q` 全部通過。
- 寫入失敗的每一列（規格的表「the step of a write that cannot be done」）測試都比對 standard error、兩個檔的位元組與目錄裡的檔名；`SOURCES.md` 放回的那一列比對 inode 沒變。
- `git diff origin/main --stat -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出。

## Impact

- Affected specs: flow-renumber（修改 11 條 requirement，新增 3 條）
- Affected code:
  - Modified: Sources/PropositionsKit/FlowFile.swift, Sources/PropositionsKit/FlowRenumber.swift, Sources/PropositionsKit/FlowMapping.swift, Sources/PropositionsKit/FlowRun.swift, Sources/PropositionsKit/CLI.swift, tests/PropositionsKitTests/FlowRenumberCase.swift, tests/PropositionsKitTests/FlowRenumberTests.swift, tests/PropositionsKitTests/FlowRenumberWriteTests.swift, tests/PropositionsKitTests/FlowRenumberCheckTests.swift, tests/PropositionsKitTests/FlowIDTests.swift
  - New: Sources/PropositionsKit/FlowWrite.swift, Sources/PropositionsKit/FlowApprovals.swift, tests/PropositionsKitTests/FlowReadTests.swift, tests/PropositionsKitTests/FlowApprovalTests.swift, tests/PropositionsKitTests/FlowWriteStepTests.swift, tests/PropositionsKitTests/FlowBoundaryTests.swift
  - Removed: （無）
