## Why

#170 第 4 輪的規則加上之後，一位檢查者對 propositions 這一側留下五點（N1 到 N5），一位讀者對發布程序留下兩點。檢查者的 N3、N4、N5 落在兩份規格的 Example 與情境：

- N3：`article-construction` 的 Example「which path a ledger takes」新加的一列寫成「99 propositions in reading order and one retired」，可以讀成 99 筆紀錄、其中一筆退役，也就是 98 筆沒有退役；這樣讀，這一列就沒有釘住「100 筆紀錄、其中一筆退役，走一次完成」這個邊界。
- N4：`article-analysis` 的情境「A short manuscript without moves」的 WHEN 沒有說樹已完整，THEN 的最後一句因此可以讀成在任何情況都不動依存樹；也沒有 Example 顯示樹未完成的 `no-moves` 會做一次完整標註。
- N5：`article-analysis` 的 Example「uncovered runs and the author's answer」裡「none | no question asked | none」那一列放在情境「Only the runs the author accepts are passed to annotation」底下，而那個情境的 WHEN 把段落固定成 `\vspace{1em}` 與經費聲明；沒有不算的段落這個情況沒有自己的情境。

這一輪的規則都是協調者在維護者 2026-12-03 那句一般性的回答之下的讀法，不是維護者在選項之間的選擇。

## What Changes

- `article-construction`「Each construction request is its own skill」：Example 的那一列改成「100 records in reading order, one of them retired | in one pass」。
- `article-analysis`「Each state has one action」：情境「A short manuscript without moves」的 WHEN 寫明 sidecar 裡有樹；加一個 Example，列出樹已完整與還有頭是 `pending` 兩種 `no-moves`，後者由 `prop-annotate` 做一次完整標註。
- `article-analysis`「Coverage is judged from the uncovered text」：加情境「No run was left out」與它的 Example，把「none | no question asked | none」那一列從原來的 Example 移過去。

同一輪的其他改動不經過規格：`article-state.md` 說明數法為什麼對得上 `structure-batch.py`（N1）、`prop-annotate` 的 description 與 repo 的 `CLAUDE.md`（N2）、`docs/RELEASE-FLOW.md` 的發布前檢查與共用一節（讀者第 6、7 點）、plugin README 的版本行。

## Impact

- 受影響的規格：`article-construction` 1 條、`article-analysis` 2 條 requirement。
- 受影響的測試：`Round5PropositionsTests.swift`（新）、`AnnotationPathFindingsTests.swift` 與 `UncoveredTextAcceptanceTests.swift` 各一個斷言改成新的期待。
- skill 的文字沒有因為這三點改變：`article-state.md` 已經寫明沒有不算的段落時不問、不傳，狀態表的 `no-moves` 動作也已經交給 `prop-annotate` 選路徑。
