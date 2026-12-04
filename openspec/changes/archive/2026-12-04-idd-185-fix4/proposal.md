## Problem

這條 branch 的第 4 次驗證（#185 上 2026-12-04 的第四份報告）留下 15 列要修的意見，其中 10 列是 LOW 或 INFO。唯一的 Blocking 是規格第一步少列一個失敗條件：新檔的位元組寫完、權限也對，但交給系統寫入或關檔失敗時，指令會拒絕寫入，規格沒有寫，也沒有測試。其餘是規格幾句說得不準（第三步怎麼判斷是同一個檔、指令在哪幾步得知別的程式、留下的檔各是什麼、只留下正式對照檔時指令怎麼反應、對照檔裡的 carriage return、`flow id` 先看什麼），說明文字不完整，以及幾個缺的測試。

## Root Cause

前一輪把寫入這一段的前提寫進規格之後，剩下的是那幾句話彼此之間、以及和例子之間還沒有完全對齊；建立檔案的函式把「寫位元組」「設權限」「交給系統寫入」「關檔」四件事的失敗併成一個結果，規格只點名了前兩件。

## Proposed Solution

只修改規格 flow-renumber 既有的 6 條 requirement，不新增 requirement，不動 flow-file 與 flow-skills。

- 規格第一步的失敗條件補上「不能交給系統寫入並關檔」，例子的表加一列；建立檔案的函式把「交給系統寫入」做成可替換的一步，測試讓它失敗。
- 寫入步驟那一條改準四句：第三步比的是裝置與檔案編號（並說明檔案系統重用編號時兩個檔看起來是同一個）；得知別的程式的地方是第一、二、四步的檔名被佔用與第三步；前四步失敗時指令沒有改動兩個檔；指令建立的每個檔的擁有者與群組是目錄給的。表裡「建立對照檔時用的檔名移不掉」那一列註明是兩次都失敗。
- 留下的檔那一條改準，並寫明只留下正式對照檔時三個指令各自的結果，加一個例子。
- 對照檔裡的 carriage return 那一句改寫，不再和 `FLOW.md` 那一條的句子撞在一起。
- `flow id` 先看位置 id 合不合格式（在讀目錄之前）；反查先看 id 在不在 `FLOW.md`，再看有沒有版本較新的對照檔。寫進規格，例子加一列。
- 一個例子補上它預設的 `SOURCES.md` 內容。
- 程式：`SOURCES.md` 放不回去時只列出還在目錄裡的檔名；`renumber --help` 把拒絕條件列全、核准狀態加上條件，三份說明文字的「留下的檔」改成指 `.renumber-` 檔名；一句註解改準。
- 測試：部分寫入的新檔；交給系統寫入失敗；建立之後檔名被換掉時照檔名清理；每個 id 都照順序時不讀 `APPROVALS.md`；只留下對照檔時三個指令的結果；`flow id` 的兩個先後。

## Non-Goals

- 不改行為的範圍：不加鎖、不保留開著的檔來比對身分、不在清理前比對檔案身分。
- 不測「`FLOW.md` 已重看、`SOURCES.md` 還沒重看時的改動」：兩次讀取之間沒有可以插入的時點，規格已寫明這種改動視同第三步之後的改動。
- section 行會不會結束目前的 idea：格式的決定，記在 #184。
- 不動 `plugins/`、flow-file 與 flow-skills 兩份規格、`cli.lock`；不發布 binary。

## Success Criteria

- 規格 flow-renumber 每個新增或改過的 Example 都有帶 `spec-example:` 標記的測試，IDD 的規格連結檢查通過。
- `swift test` 與 `python3 -m pytest tests/ -q` 全部通過。
- `git diff origin/main --stat -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出。

## Impact

- Affected specs: flow-renumber（修改 6 條 requirement）
- Affected code:
  - Modified: Sources/PropositionsKit/FlowWrite.swift, Sources/PropositionsKit/CLI.swift, tests/PropositionsKitTests/FlowWriteStepTests.swift, tests/PropositionsKitTests/FlowIDTests.swift, tests/PropositionsKitTests/FlowRenumberTests.swift, tests/PropositionsKitTests/FlowCommandTests.swift
  - New: （無）
  - Removed: （無）
