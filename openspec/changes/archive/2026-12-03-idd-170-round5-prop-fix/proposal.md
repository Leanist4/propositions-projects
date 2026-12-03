## Why

第 5 輪 propositions 這一側的檢查者讀完 `idd-170-round5-prop` 之後，對 `article-analysis` 的「Each state has one action」留下一點：Example「no-moves and the tree」的第二列（還有頭是 `pending`，做一次完整標註）放在情境「A short manuscript without moves」底下，而那個情境的 WHEN 寫 sidecar 裡有樹，所以第二列不在它所屬情境的 WHEN 之內。同一個情境的 WHEN 寫「its sidecars hold the tree」，Example 的欄位寫「the tree is in place」，同一件事用了兩個說法。

這一輪的規則都是協調者在維護者 2026-12-03 那句一般性的回答之下的讀法，不是維護者在選項之間的選擇。

## What Changes

- `article-analysis`「Each state has one action」：情境「A short manuscript without moves」的 WHEN 改用「the tree is in place」，與 Example 的欄位同一個說法；它的 Example 只留樹已完整的那一列。
- 同一條 requirement 加情境「A manuscript without moves whose tree has a pending head」：WHEN 是狀態為 `no-moves` 而樹還有一個頭是 `pending`，THEN 是 `propositions:prop-annotate` 以一次完整標註做完所有缺的部分；它有自己的 Example「no-moves and a pending head」，只有一列。

同一輪的其他改動不經過規格：`article-state.md` 狀態表 `no-structure` 那一列寫明 100 只數沒有退役的命題；plugin README 的 v1.4 列只說 validator 檢查 `retired` 區塊的四個必要欄位；`docs/RELEASE-FLOW.md` 的標題範例帶日期、列出每一種發布的標題、驗證步驟用自己的話說出它檢查的兩件事；`SchemaRangeTests` 把 marketplace 的說明也納入版本範圍的一致性檢查。

## Impact

- 受影響的規格：`article-analysis` 1 條 requirement。
- 受影響的測試：`Round5PropFixTests.swift`（新）；`Round5PropositionsTests.swift` 的 P4 兩個斷言改成新的期待。
- skill 的文字沒有因為這一點改變：狀態表的 `no-moves` 動作原本就交給 `prop-annotate` 選路徑。
