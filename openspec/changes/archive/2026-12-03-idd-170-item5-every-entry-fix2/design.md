## Context

分支 `idd/170-item5-every-entry` 上，`idd-170-item5-every-entry-fix1` 已封存。確認讀者的報告列出 H1 與 M1，協調者交代只做三件事。守衛是 `tests/PropositionsKitTests/` 的 Swift 文字測試。

## Goals / Non-Goals

**Goals:** 規格的兩句與檢查者一致；CHANGELOG 把兩條規則記為協調者的讀法，並照現行文字描述維護者的選擇。

**Non-Goals:** 衝突加上另一則沒做到；作者的決定或撤回怎麼讓下一次檢查知道。兩者都不寫。

## Decisions

### 一則沒有作者原話：講第 5 項，不講整行

規格那句改成：沒做到另一則要的，第 5 項不成立；否則第 5 項判斷不了；整行照三種結果給（只有沒有任何一項不成立時才是 `cannot-tell 5`，finding 列出每一個不成立的項）。情境「An entry without the author's words among several」的 WHEN 加上「and no other item fails for `K4.2`」，與衝突情境相同。兩列 Example 不動。檢查者那句已經用「item 5 does not hold」「item 5 cannot be told」講第 5 項，括號只是標出第 5 項的結果，整行仍照它對三種結果的定義給，所以與新的規格句不相撞，不改。

### 衝突句：另一項

規格的衝突句改成「沒有任何一項不成立給 `cannot-tell 5`，另一項不成立給那一項的 finding」，與檢查者的「if another item fails, the line is that finding」相同。

### CHANGELOG

讀法一組加一條：第 5 項的兩條規則是協調者的，不是維護者的選擇；作者對衝突的決定、或撤回一則，怎麼讓下一次檢查知道，沒有寫。維護者選擇一組的第 5 項那一條，原本說檢查者與規格「say so」、摘要「names each entry」，改成照現在的文字：合起來判、做到每一則要的且沒做任何一則都沒要的事、不能全部做到時由作者決定、沒有任何一項不成立時給 `cannot-tell 5`；摘要的短句與「除非另一項不成立」。測試釘住的句子都留著。

## Implementation Contract

完成時成立的事：

1. 規格那句講第 5 項，並寫明整行照三種結果給；情境 WHEN 有「沒有其他項不成立」；兩列 Example 逐字不變。
2. 規格的衝突句說「另一項」。
3. CHANGELOG 讀法一組有那一條；選擇一組的第 5 項那一條照現行文字。

## Risks / Trade-offs

- [衝突之外又有一則沒做到] → 維持未定，不寫規則。
