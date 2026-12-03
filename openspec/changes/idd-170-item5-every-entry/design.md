## Context

PR #173 合併後，`origin/main` 是 `6611167`。`CHANGELOG.md` 的 `[Unreleased]` 把兩件事列為讀法：`flow:flow-status` 點名下一步的順序，以及第 5 項只適用於 `Applied:` 點名的句子。好幾則 `Applied:` 點名同一個句子時哪一則為準，任何文件都沒有寫。維護者在 2026-12-03 從協調者寫的選項中選了兩項，這個 change 把它們寫進去。flow 沒有可執行的程式，守衛是 `tests/PropositionsKitTests/` 的 Swift 文字測試。

## Goals / Non-Goals

**Goals:** 把「每一則都要符合」寫進檢查者與規格；`prop-proofread` 的摘要不再只說一則；CHANGELOG 把兩個選擇記為維護者的選擇。

**Non-Goals:** 不加別的規則；這條規則沒有涵蓋的情形列在回報裡，不在這裡補。

## Decisions

### 每一則點名句子的紀錄都要符合

檢查者在第 5 項的適用說明後面加一句：好幾則紀錄的 `Applied:` 點名同一個句子時，對照每一則的作者原話來判；只有做到每一則要的、沒有多做，第 5 項才成立；兩則不能同時做到時，結果是 `cannot-tell 5`，說明寫出衝突的那幾則的標題，交給作者決定。例子加一行 `K4.2 | cannot-tell 5 | conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)`。規格的 requirement「Judging a flow belongs to prop-proofread and is done by agents that can only read」在第 5 項的適用說明後面寫成 SHALL，加兩個情境：兩則一致（兩則都要符合，照常判）與兩則衝突（`cannot-tell 5`，寫出兩則），各有一個 Example，給兩個標題、句子、每一則要的、報告那一行。衝突那一列的報告行與檢查者的例子逐字相同。delta 由腳本從主規格取出整條 requirement 產生。

### `prop-proofread` 的摘要

那一句是「the sentence does what the author's recorded comment asks of it and no more」，只說一則。測試常數（檢查者與 `prop-proofread` 共用）要求這句原文出現，所以不改原句，只在句末加「for each entry whose `Applied:` names it」。任務訊息不動。

### `flow:flow-status` 的順序

維護者選了維持現在的順序，skill 與規格都不改；CHANGELOG 讀法一組刪掉那一條，改記在維護者的選擇裡。

### CHANGELOG

在維護者九項選擇之後加一小段「維護者在 2026-12-03 的另外兩個選擇」，每一項寫出選項標籤原文、協調者對選項的說明，以及沒有選的選項。讀法一組刪掉 `flow:flow-status` 順序那一條。交代裡說要刪的另一條（哪一則為準沒有寫）在合併後的 `[Unreleased]` 裡找不到；讀法一組裡只有「第 5 項只適用於 `Applied:` 點名的句子」，那是適用範圍，這次的選擇沒有改它，所以留著。

## Implementation Contract

完成時成立的事：

1. 檢查者寫出好幾則紀錄點名同一句時的規則，並有衝突的例子行。
2. 規格有這條 SHALL 與兩個情境、兩個 Example；衝突那一列與檢查者的例子相同。
3. `prop-proofread` 的第 5 項摘要涵蓋每一則點名句子的紀錄。
4. CHANGELOG 把兩個選擇記為維護者的選擇，讀法一組沒有 `flow:flow-status` 的順序。

## Risks / Trade-offs

- [規則沒有涵蓋的情形（撤回的紀錄、衝突同時有別的項目不成立、其中一則沒有作者原話）] → 不加規則，列在回報裡交給維護者。
