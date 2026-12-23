## Why

引用方向檢查對每一個向後的引用都報警告，路線圖與預告也算在內。一份量過的稿件有 37 筆，全部是這兩種（#93）。

## What Changes

- `propositions cite-order` 加選項 `--discourse <檔>`：引用者的紀錄開了 `plan` 或 `announcement` 承諾時，它的向後引用另外計數，不是警告。
- 沒有給這個選項時，輸出與結束碼不變。

## Non-Goals

- 不看 `claim_type`，也不看步驟 `move`。
- 不改 skill：plugin 鎖定的 binary 還沒有這個選項。

## Impact

- Affected specs: citation-order
- Affected code:
  - New: Sources/PropositionsKit/Announcers.swift
  - Modified: Sources/PropositionsKit/CiteOrder.swift, Sources/PropositionsKit/CommandRun.swift, Sources/PropositionsKit/CLI.swift, tests/PropositionsKitTests/CiteOrderTests.swift, CHANGELOG.md
  - Removed: (none)
