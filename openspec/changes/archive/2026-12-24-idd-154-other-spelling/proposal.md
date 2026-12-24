## Why

稿件寫 `\input{Chapter}`、磁碟上是 `chapter.tex` 時，帳冊驗證器只接受 `Chapter.tex`，Swift 的命令只接受 `chapter.tex`，帳冊怎麼寫都有一個工具不接受（#154）。名稱對不上時，訊息也看不出是哪個檔。

## What Changes

- 被引入的檔以 `\input` 寫的名稱為名，與驗證器相同。
- 名稱對不上、但磁碟上就是樹裡的某一個檔時，訊息寫出樹裡的名稱。

## Non-Goals

- 不接受另一種拼法：帳冊驗證器照字串比對，兩個工具的答案要一致。

## Impact

- Affected specs: citation-order, ledger-order, paragraph-plan, write
- Affected code:
  - New: (none)
  - Modified: Sources/PropositionsKit/CiteOrder.swift, Sources/PropositionsKit/LedgerOrder.swift, Sources/PropositionsKit/Paragraphs.swift, Sources/PropositionsKit/ReadingOrder.swift, Sources/PropositionsKit/WriteParagraph.swift, tests/PropositionsKitTests/ReadingOrderTests.swift, CHANGELOG.md
  - Removed: (none)
