## Why

`propositions phrasing --help` 印的是整個工具的說明，`propositions outline length --help` 印的是 `outline` 的說明（#230）。說明由一張手寫的對照表選出，新增命令時漏了一列就會這樣。

## What Changes

- `--help`、`-h` 與 `help <命令>` 印哪一頁，改由命令樹（`subcommands`）找出，不再有手寫的表。
- 一個測試走過命令樹的每一個命令，三種寫法都要印出那個命令自己的說明。

其他命令的說明頁與結束碼不變：改之前與改之後各跑一次，只有這兩個命令的輸出不同。

## Impact

- Affected specs: citation-order
- Affected code:
  - New: tests/PropositionsKitTests/HelpTests.swift
  - Modified: Sources/PropositionsKit/CLI.swift, CHANGELOG.md
  - Removed: (none)
