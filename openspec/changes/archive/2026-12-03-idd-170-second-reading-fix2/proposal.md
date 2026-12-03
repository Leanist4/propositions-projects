## Why

change `idd-170-second-reading-fix1` 封存之後，一位讀者確認了它的十三項（十一項完成、兩項部分完成），並發現 fix1 自己留下兩處矛盾、一處欄位定義寫得不清楚、兩處措辭（#170）。協調者從中挑出四項交給這一輪，其餘不在這一輪。

## What Changes

- A：格式文件「決定紀錄」那一段與 `flow-revise` 第 6 步算新名稱的整數時，數的是「同一 scope 與 version」的報告與已給出的名稱；讀者報告一節、`flow-file` 規格與 `prop-proofread` 數的是「同一 kind、scope 與 version」。兩處改成 kind、scope 與 version，`readers/` 裡的報告與已給出的名稱都一樣。`flow-skills` 規格沒有這個說法。接受 `flow-revise` 寫「that scope and version」的測試改成要求 kind。
- B：`flow-file` 規格中間缺號的情境：前提是 `readers/` 有 `-2`、沒有 `-1`，結論是 `-3`；在已占用名稱的規則下，這只在沒有一行 `Read again in:` 已給出同一 kind、scope 與 version 而整數更大的名稱時成立。把這個條件加進前提；例子表那一列本來就對，不改。
- C：格式文件 `Applied:` 欄位的定義寫「a point as `<idea id> point`」，可以讀成只寫記號就夠。改成與完成條件同樣的說法：主命題的一個改動寫成 `<idea id> point` 後面接改了什麼，一個改動一項。fix1 把「one item for each change」擴到位置，第 11 項沒有要；位置的寫法改回 fix1 之前的樣子，測試改成檢查主命題的規則、不釘位置的寫法。
- D：更正定義那個測試的註解說格式文件現在「as the specification and flow-revise do」，但 `flow-revise` 仍有一步是更正讀者找到的問題，所以註解只寫測試檢查的事。`CHANGELOG.md` `[Unreleased]` 第一組裡新報告整數那一條讀起來像目前完整的規則；補一句已給出的名稱也算，照第三組的說法，讀法不搬進第一組。

## Non-Goals

只做這四項，不改別的文字；不改版本號；不加讀者「抓不到」表格要的守衛；不改已發布的 CHANGELOG 段落與封存的 change。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-file`: 中間缺號的情境的前提加上「沒有一行 `Read again in:` 已給出同一 kind、scope 與 version 而整數更大的名稱」。

## Impact

- `plugins/flow/docs/FLOW.md`、`plugins/flow/skills/flow-revise/SKILL.md`
- `tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift`
- `CHANGELOG.md` 的 `[Unreleased]`
