## Why

`tschema-check` 的驗證只有 Python 版，Swift 的 executable 只是佔位（#96）。Python 版要到 Swift 版發布、呼叫端換過去之後才能刪。

## What Changes

- `tschema-check` executable 做得到 `validate-tschema.py` 的全部檢查，輸出逐位元組相同。
- 刻意的差異列在規格裡，是封閉清單。

## Non-Goals

- 不發布 binary，也不換 plugin 的呼叫端（移植的第 3 到 5 步，另開 issue）。
- 不刪 Python 版。

## Impact

- Affected specs: citation-order, tschema-check
- Affected code:
  - New: Sources/PropositionsKit/TschemaCheck.swift, Sources/PropositionsKit/PythonText.swift, Sources/PropositionsKit/TschemaCheckCLI.swift, tests/PropositionsKitTests/TschemaCheckTests.swift
  - Modified: Sources/tschema-check/main.swift, Sources/PropositionsKit/CommandRun.swift, tests/PropositionsKitTests/CiteOrderTests.swift, .claude/rules/swift-is-the-implementation-language.md, CHANGELOG.md
  - Removed: (none)
