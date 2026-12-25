## Why

發版流程要求的契約聲明與 tag 沒有任何檢查，兩樣都漏過；漏了之後怎麼補也沒有寫（#192）。

## What Changes

- `swift test` 在一節沒有聲明、或前一版沒有 annotated tag 時失敗。
- 第 4 步推送後向遠端查 tag，並寫明漏了聲明或 tag 時各怎麼補。
- 寫明什麼時候需要 `<plugin>--v<版本>` 的 tag。
- flow 的 manifest 有 author。

## Non-Goals

- 不補任何 tag，也不發布。

## Impact

- Affected specs: plugin-release-flow
- Affected code:
  - New: (none)
  - Modified: docs/RELEASE-FLOW.md, plugins/flow/.claude-plugin/plugin.json, tests/PropositionsKitTests/ReleaseDocumentsTests.swift, CHANGELOG.md
  - Removed: (none)
