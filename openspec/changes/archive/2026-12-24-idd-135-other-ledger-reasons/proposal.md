## Why

取代句指到別的帳冊時，讀不到那份帳冊的原因只有一種說法；暫存檔在讀完之後被換成捷徑時，會改讀別的內容（#135）。

## What Changes

- 找不到與解析不了分開說，解析不了時寫出行號。
- 暫存檔依它的位置找，不跟隨之後才出現的捷徑。
- 規格寫明別的帳冊每一步各讀一次。

## Non-Goals

- 不記別的帳冊的 SHA-256：這個工具不寫它，記了反而會擋下照順序做的兩步搬移。

## Impact

- Affected specs: revise, write
- Affected code:
  - New: (none)
  - Modified: Sources/PropositionsKit/ReviseLedger.swift, Sources/PropositionsKit/ReviseOtherLedger.swift, Sources/PropositionsKit/WriteParagraph.swift, tests/PropositionsKitTests/ReviseOtherLedgerTests.swift, tests/PropositionsKitTests/WriteRewriteTests.swift, CHANGELOG.md
  - Removed: (none)
