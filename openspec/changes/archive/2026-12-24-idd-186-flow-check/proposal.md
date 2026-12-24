## Why

flow 的格式只能靠模型讀檔檢查，位置多的時候不可靠；讀這兩個檔的程式已經有了，只是沒有獨立的指令（#186）。

## What Changes

- 新的子命令 `propositions flow check <directory>`，回報 `FLOW.md` 與 `SOURCES.md` 的格式問題與行號，不寫檔。

## Non-Goals

- `REMOVED.md`、`DECISIONS.md`、`APPROVALS.md` 與 `readers/` 的檔名。
- skill 改成呼叫它（#184）。

## Impact

- Affected specs: flow-check
- Affected code:
  - New: (none)
  - Modified: Sources/PropositionsKit/FlowRun.swift, Sources/PropositionsKit/FlowFile.swift, Sources/PropositionsKit/CLI.swift, tests/PropositionsKitTests/FlowCommandTests.swift, CHANGELOG.md
  - Removed: (none)
