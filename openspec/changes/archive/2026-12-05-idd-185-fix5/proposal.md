## Problem

這條 branch 的第 5 次驗證（#185 上 2026-12-04 的第五份報告）留下 9 列要修的意見。唯一的 Blocking 是規格少一句：`flow id` 不帶 `--from-version` 時，位置 id 不合格式會在讀目錄之前回報，這個先後上一輪只寫進了 `--from-version` 那一條。其餘：`SOURCES.md` 已換上又放不回去時，結果可能被說成「沒寫入」；不合格式的 id 重複時只回報一個問題；留下的檔名用字元而不是位元組判斷；說明文字與一個標題還有幾處說得比正文寬或不完整；兩個加固與兩個缺的測試。

## Root Cause

上一輪把「只列出還在目錄裡的檔名」做進收尾的函式時，沒有把「結果是拒絕還是沒做完」和清單分開。id 的重複檢查只對合格式的 id 做。留下的檔名的判斷沿用了字串比對，而這份規格在別處都用位元組。其餘是規格與說明文字沒有跟上前幾輪改過的正文。

## Proposed Solution

修改規格 flow-renumber 的 5 條 requirement，其中一條改標題；不新增 requirement，不動 flow-file 與 flow-skills。

- 反查那一條寫明位置 id 不合格式在讀目錄之前回報；留下的檔那一條註明這個例外；結束碼的例子加一列。
- 寫入步驟那一條寫明：`SOURCES.md` 放不回去時一律是 `left unfinished:`，沒有檔名還在時這一行到那句話為止，查不到的檔名當成還在。例子的表加三列（關檔失敗；建立對照檔時用的檔名收尾時移掉了；三個檔名都不在了）。
- `FLOW.md` 那一條寫明重複的 id 不論合不合格式都回報，加一個例子。
- 留下的檔那一條改標題，寫明用位元組找句點與 `.renumber-`，加一個例子。
- 規格對說明文字的要求改成「檔名以句點開頭、含 `.renumber-`」。
- 程式：收尾依 `SOURCES.md` 有沒有放回決定結果；重複檢查不看 id 合不合格式；留下的檔名用位元組判斷；寫入回 0 視為失敗；關檔可替換；開目錄的旗標；三份說明文字。

## Non-Goals

- 對照檔的權限位元仍照規格取 `SOURCES.md` 的全部位元（審查者記為符合規格的一點觀察，留給維護者）。
- 不加鎖、不保留開著的檔；section 行會不會結束 idea 記在 #184。
- 不動 `plugins/`、flow-file 與 flow-skills 兩份規格、`cli.lock`；不發布 binary。

## Success Criteria

- 規格 flow-renumber 每個新增或改過的 Example 都有帶 `spec-example:` 標記的測試，IDD 的規格連結檢查通過。
- `swift test` 與 `python3 -m pytest tests/ -q` 全部通過。
- `git diff origin/main --stat -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出。

## Impact

- Affected specs: flow-renumber（修改 5 條 requirement，其中一條改標題）
- Affected code:
  - Modified: Sources/PropositionsKit/FlowFile.swift, Sources/PropositionsKit/FlowWrite.swift, Sources/PropositionsKit/CLI.swift, tests/PropositionsKitTests/FlowWriteStepTests.swift, tests/PropositionsKitTests/FlowFormatTests.swift, tests/PropositionsKitTests/FlowCommandTests.swift
  - New: （無）
  - Removed: （無）
