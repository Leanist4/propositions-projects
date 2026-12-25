## Why

摘要先說結果，正文後面才給出，所以摘要裡的引用常常指向後面的命題。摘要裡的命題不能開承諾（S5），`cite-order --discourse` 因此分不出它們，每一筆都是警告（#235）。維護者 2026-12-24 決定：摘要裡的向後引用不算警告，另外計數，義務 `dependence.cites-backward` 的準則把摘要列為第三種例外。

#93 的規格、CHANGELOG、義務表說明與 `Announcers.swift` 的註解都說摘要的引用一定是警告，漏了附檔要通過 S5 這個條件；兩份給維護者的清單沒有列 `--discourse`；測試裡最多只有一筆預告的引用，只印第一筆的版本也會通過（#236）。

## What Changes

- `propositions cite-order` 讀 `structure.json`：第一節的 `role` 是 `abstract` 時，那一節的命題所做的向後引用逐筆印成 `ABSTRACT cite-order: …`，另外計數，`--json` 多一個鍵 `abstract`。
- 新選項 `--structure <檔>`；沒給時讀帳冊旁的 `structure.json`。
- 義務 `dependence.cites-backward` 的準則加上摘要；說明文件的例子跟上。
- 四處關於摘要的說法改成現在的行為，並寫明沒有可用的 `structure.json` 時的條件。
- `CLAUDE.md` 與 Swift 規則檔列出 0.9.0 的 `--discourse` 與 `--structure`。
- 一個測試有兩筆預告的引用與一筆警告，並比對它們的順序。

## 決定與理由

- 預設讀帳冊旁的 `structure.json`，和 `placement` 相同：維護者的決定是摘要的引用不算警告，不是加一個要另外打開的選項。
- 沒有 `structure.json` 時，輸出與結束碼和之前一樣。
- `structure.json` 在、但節的清單不能用時，摘要的引用仍是警告，標準錯誤說明原因，結束碼不變：每一筆向後引用都還列在輸出裡，沒有漏掉，結構附檔的錯由結構驗證器回報。用 `--structure` 指定的檔讀不到時以 2 結束，和 `--discourse` 相同。
- 摘要裡的命題違反 S5 開了 `plan` 時，它的引用只算在摘要，不重複計數。
- 節的清單照 `placement` 已有的讀法讀，不另寫一套。

## Non-Goals

- 不改 skill 呼叫的指令：`cli.lock` 鎖定的 0.8.1 沒有這兩個選項。`prop-validate` 與 `prop-write` 只改判讀結果的字句，兩個版本都適用。
- 不檢查摘要引用的命題說的是不是同一個結果。

## Impact

- Affected specs: citation-order, article-obligations
- Affected code:
  - New: (none)
  - Modified: Sources/PropositionsKit/CiteOrder.swift, Sources/PropositionsKit/Announcers.swift, Sources/PropositionsKit/CommandRun.swift, Sources/PropositionsKit/CLI.swift, Sources/PropositionsKit/SectionPlacement.swift, tests/PropositionsKitTests/CiteOrderTests.swift, tests/test_plugin_payload_tracked.py, plugins/propositions/catalog/obligations.yaml, plugins/propositions/docs/OBLIGATIONS.md, plugins/propositions/skills/prop-validate/SKILL.md, plugins/propositions/skills/prop-write/SKILL.md, CHANGELOG.md, CLAUDE.md, .claude/rules/swift-is-the-implementation-language.md
  - Removed: (none)
