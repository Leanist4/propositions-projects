## Why

一位確認讀者讀了 `idd-170-item5-every-entry-fix1`（#170）：五項裡四項做完、一項部分做完，另有兩處要改。規格對「好幾則中有一則沒有作者原話」的規則直接規定整行的結果（`finding 5` 或 `cannot-tell 5`），與檢查者對 `cannot-tell` 與 `finding` 的定義相撞：句子另一項也不成立時，整行應該是那一項的 finding，或把不成立的項都列出（H1）。規格的衝突句寫「否則給不成立那一項的 finding」，檢查者寫「另一項不成立就給那一項的 finding」，兩者在第 5 項本身不成立時分歧（M1）。`CHANGELOG.md` 也還沒說這兩條規則是協調者定的。

## What Changes

- 規格：「一則沒有作者原話」那條改成講第 5 項的狀態：沒做到另一則要的，第 5 項不成立；否則第 5 項判斷不了；整行照三種結果給，所以只有沒有任何一項不成立時才是 `cannot-tell 5`，finding 列出每一個不成立的項。情境的 WHEN 加上 `K4.2` 沒有其他項不成立。兩列 Example 與報告行逐字不變。
- 規格的衝突句改成與檢查者相同：另一項不成立時給那一項的 finding。衝突之外又有一則沒做到的情形不寫規則，維持未定。
- `CHANGELOG.md` `[Unreleased]`：讀法一組加一條，說第 5 項的兩條規則是協調者的、不是維護者的選擇，並說作者對衝突的決定、或撤回一則，怎麼讓下一次檢查知道，沒有寫；維護者選擇一組的第 5 項那一條改成照檢查者與摘要現在的說法。

## Non-Goals

不改檢查者（它的句子與新的規格句不相撞）；不寫衝突加上另一則沒做到時的規則；不改版本號。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-skills`: 一則沒有作者原話時的規則講第 5 項而不是整行；衝突句的 finding 限於另一項。

## Impact

- `openspec/specs/flow-skills/spec.md`（經由 delta）、`CHANGELOG.md`
- `tests/PropositionsKitTests/FlowItem5EveryEntryTests.swift`
