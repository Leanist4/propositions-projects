## Why

義務表有兩條只適用某一種章節的義務：討論不開新的假設、方法不解讀結果。沒有任何檢查拿它們去看寫完的稿，兩列都是缺口（#60）。

## What Changes

- 新增唯讀的子命令 `propositions placement [--jsonl <帳冊>] [--structure <檔>] [--discourse <檔>]`，回報兩種違反：`placement:hypothesis`（討論裡的命題開了 `hypothesis` 承諾）與 `placement:interpretation`（方法裡的命題 `claim_type` 是 `interpretation`）。
- 義務表那兩列的檢查欄從缺口改成這兩個編號，編號加進已實作檢查的清單，並多一個來源 `placement`。

## 決定與理由

- 違反是警告，不影響結束碼：兩列的 `on_warning` 都是 `judge`，由作者判斷。
- 讀不出來的不算通過：列成 `NOT CHECKED`，結束碼 1，與 `cite-order` 相同。
- default profile 沒有 `interpretation` 這個 `claim_type`，讀不出方法有沒有解讀結果。這些命題一次列成一行，寫明要靠閱讀。
- 不讀 `move`：它是選填的，沒有標註的命題會因此被當成沒有解讀；issue 指名的欄位也沒有它。
- 命題屬於哪一節，照 `docs/OBLIGATIONS.md` 已經寫定的條件讀，不另立一套。

## Non-Goals

- 不判斷 `claim_type` 標得對不對；那是走查的 L2。
- `prop-validate` 還不呼叫這個命令：`cli.lock` 鎖定的 0.8.1 沒有它。那一步留到換鎖的那次 plugin release，與 `single-sentence-paragraphs` 相同。
- 不檢查其他章節角色。

## Impact

- Affected specs: section-placement（新增）、article-obligations
- Affected code:
  - New: Sources/PropositionsKit/SectionPlacement.swift, tests/PropositionsKitTests/SectionPlacementTests.swift
  - Modified: Sources/PropositionsKit/CLI.swift, plugins/propositions/catalog/obligations.yaml, plugins/propositions/docs/OBLIGATIONS.md, tests/test_plugin_payload_tracked.py, CHANGELOG.md, CLAUDE.md, .claude/rules/swift-is-the-implementation-language.md
  - Removed: (none)
