## Why

`idd-60-section-placement` 的第 1 輪驗證指出：義務表把方法章節那一列標成機械檢查，而 default profile 的帳冊讀不出來，所以那種稿件在這一列永遠是沒檢查，也沒有 issue 負責（#60）。

## What Changes

- 義務表那一列拆成兩列：empirical profile 由 `placement:interpretation` 檢查；default profile 是靠閱讀的缺口，owner 是 #222。
- `propositions placement`：profile 讀不出來時，`claim_type` 明寫 `interpretation` 的命題照樣警告；沒檢查的命題逐筆列出；檔案開頭的 BOM 與 `schema_version` 的寫法照 Python 驗證器讀。

## Non-Goals

- 不做 default profile 的閱讀程序（#222）。
- 不改 `cite-order` 等其他命令讀檔的方式。

## Impact

- Affected specs: section-placement, article-obligations
- Affected code:
  - Modified: Sources/PropositionsKit/SectionPlacement.swift, tests/PropositionsKitTests/SectionPlacementTests.swift, plugins/propositions/catalog/obligations.yaml, plugins/propositions/docs/OBLIGATIONS.md, tests/test_plugin_payload_tracked.py, CHANGELOG.md, CLAUDE.md
