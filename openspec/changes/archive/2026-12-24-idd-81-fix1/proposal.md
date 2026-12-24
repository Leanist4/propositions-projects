## Why

第 1 輪審查找到幾種能編譯的稿件，PDF 印得出佔位，命令卻回報零處（#81）。

## What Changes

- 只有確定是註解的文字不算，其餘都算；每一處因為在註解裡而沒有算的佔位印一行。
- 每個引入指令都核對輸入樹有沒有那個檔，沒有就印 `not read:` 並以 1 結束。
- 檔名從主檔所在的目錄寫起，也適用於經由符號連結開啟的稿件。
- 規格寫明輸入樹讀不出來的情形。

## Non-Goals

- 不改兩支稽核與其他命令共用的讀法。

## Impact

- Affected specs: placeholders
- Affected code:
  - New: (none)
  - Modified: Sources/PropositionsKit/Placeholders.swift, Sources/PropositionsKit/CLI.swift, tests/PropositionsKitTests/PlaceholdersTests.swift, plugins/propositions/docs/OBLIGATIONS.md, CHANGELOG.md
  - Removed: (none)
