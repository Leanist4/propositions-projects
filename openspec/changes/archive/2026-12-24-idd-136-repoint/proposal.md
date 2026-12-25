## Why

退役時寫下的取代句之後又退役時，沒有命令能改 `replaced_by`，只能手改帳冊（#136）。重寫時 `replaced_by` 不是清單的那一行會被安靜跳過，別的帳冊也沒有大小上限。

## What Changes

- 新的子命令 `propositions revise repoint`，只改既有退役的 `replaced_by`。
- 重寫的 `write check` 回報不是清單的 `replaced_by`。
- 別的帳冊超過 64 MiB 就不讀。

## Non-Goals

- 收到內容的那一份帳冊不會知道誰指到它；由另一份的 `revise check` 發現。

## Impact

- Affected specs: revise, write
- Affected code:
  - New: (none)
  - Modified: Sources/PropositionsKit/CLI.swift, Sources/PropositionsKit/ReviseLedger.swift, Sources/PropositionsKit/ReviseOtherLedger.swift, Sources/PropositionsKit/ReviseRun.swift, Sources/PropositionsKit/WriteRewrite.swift, tests/PropositionsKitTests/ReviseOtherLedgerTests.swift, tests/PropositionsKitTests/WriteRewriteTests.swift, CHANGELOG.md
  - Removed: (none)
