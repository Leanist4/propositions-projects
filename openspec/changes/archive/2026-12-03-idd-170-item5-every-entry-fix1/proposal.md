## Why

上一個 change（`idd-170-item5-every-entry`）把維護者選的「每一則都要符合」寫進逐句檢查的第 5 項。一位讀者讀了那個 change，指出四處（#170）：「沒有多做」可以逐則讀，於是兩則一致的要求會互相算成多做；衝突只寫了「兩則不能同時做到」，三則兩兩相容、合起來做不到的情形不算；衝突時另一項不成立，`cannot-tell` 的定義（沒有任何一項不成立）與衝突的結果互相牴觸；好幾則之中有一則沒有作者原話時，沒有寫結果。

## What Changes

- 第 5 項對照點名句子的那幾則紀錄合起來判：做到每一則要的，而且沒有做任何一則都沒有要的事，才成立。檢查者、規格的 SHALL、`propositions:prop-proofread` 的摘要都這樣寫；摘要另寫明那幾則不能全部做到時給 `cannot-tell 5`，除非另一項不成立。
- 衝突的條件改成「那幾則不能全部做到」，說明寫出這幾則的標題。
- 衝突而沒有任何一項不成立時給 `cannot-tell 5`；另一項不成立時給那一項的 finding，說明也寫出不能全部做到的那幾則。`cannot-tell <n>` 的定義不改。規格加一個情境與一個 Example。原有衝突 Example 的句子改成只有一個陳述，報告那一行不變。
- 好幾則之中有一則沒有作者原話：句子沒做到另一則要的，給 `finding 5`；否則 `cannot-tell 5`。規格加一個情境與一個 Example（兩列）。
- 兩則一致的 Example 的測試改成逐列檢查結果（`ok` 與 `finding 5`）。

## Non-Goals

不寫作者對衝突的決定、或撤回的紀錄，怎麼讓下一次檢查看得到（交給維護者）；不改版本號；不改 `CHANGELOG.md`；不改 `prop-proofread` 的任務訊息。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-skills`: 第 5 項對照點名句子的紀錄合起來判；衝突改為「不能全部做到」，另一項不成立時給那一項的 finding；其中一則沒有作者原話時的結果。

## Impact

- `plugins/propositions/agents/flow-sentence-checker.md`、`plugins/propositions/skills/prop-proofread/SKILL.md`
- `tests/PropositionsKitTests/FlowItem5EveryEntryTests.swift`、`tests/PropositionsKitTests/FlowPluginCase.swift`、`tests/PropositionsKitTests/FlowPluginTests.swift`
