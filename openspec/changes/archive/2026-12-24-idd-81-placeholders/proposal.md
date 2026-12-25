## Why

稿件裡待補的地方寫成 `{PENDING: …}`，但沒有命令能對整份稿件找出還剩哪些，義務表的 `completeness.no-placeholder` 是缺口（#81）。

## What Changes

- 新命令 `propositions placeholders --tex <主檔>`：讀整棵輸入樹，列出每一處佔位的檔名、行號與要補什麼。
- 義務表的 `completeness.no-placeholder` 由缺口換成檢查 `placeholder:left`；守衛的清單與說明文件一起改。

## Non-Goals

- 不改 `propositions write` 對新寫段落的佔位計數。
- 不加進任何 skill：plugin 鎖定的 binary 還沒有這個命令，要等下一次發布。

## Impact

- Affected specs: placeholders (new), article-obligations
- Affected code:
  - New: Sources/PropositionsKit/Placeholders.swift, tests/PropositionsKitTests/PlaceholdersTests.swift
  - Modified: Sources/PropositionsKit/CLI.swift, plugins/propositions/catalog/obligations.yaml, plugins/propositions/docs/OBLIGATIONS.md, tests/test_plugin_payload_tracked.py, CLAUDE.md, .claude/rules/swift-is-the-implementation-language.md, CHANGELOG.md
  - Removed: (none)
