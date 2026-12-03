## Context

fix1 封存在 `6f8fa25`。讀者的報告列了兩項 HIGH、兩項 MEDIUM、兩項 LOW；協調者只交四項給這一輪，逐項寫明要怎麼改。flow 沒有可執行的程式，守衛是 `tests/PropositionsKitTests/` 的 Swift 文字測試。

## Goals / Non-Goals

**Goals:** 改掉 fix1 留下的兩處矛盾（名稱的 kind、缺號情境的前提），把 `Applied:` 欄位寫成與完成條件一樣，修兩處措辭。

**Non-Goals:** 只做這四項，不碰讀者報告裡的其他項目，也不改別的文字。

## Decisions

### 名稱的整數數同一 kind（A）

格式文件「決定紀錄」那一段與 `flow-revise` 第 6 步要給的名稱是 `v<version>-read-…`，但數的範圍寫成「that scope and version」，同一範圍的 `sentences` 報告也會被數進去。改成「of the reports of that kind, scope and version already in `readers/` and of the names of that kind, scope and version that lines `Read again in:` … already give」，與讀者報告一節、規格、`prop-proofread` 一致。`flow-skills` 規格裡查過，沒有這個說法，不改。測試要求兩處都有這句，且都沒有「of that scope and version」。

### 缺號情境的前提（B）

規格情境「The next report of a scope is numbered after the largest」的前提加上「no line `Read again in:` already gives a name of that kind, scope and version with a larger integer」。只改這一行；例子表那一列的表頭已經包含已給出的名稱，不改。delta 由腳本從主規格取出整條 requirement、只替換這一行產生。

### `Applied:` 欄位的寫法（C）

欄位改成「what was changed, by position id; a change of a point is written as `<idea id> point` followed by what was changed and, for a change that an earlier entry recorded as to do, the heading of that entry, one item for each change;」。位置的部分回到 fix1 之前的「what was changed, by position id;」；fix1 加的「an item that an earlier entry recorded as to do names the heading of that entry」原本寫成對每一項都成立，現在只寫在主命題的規則裡，與完成條件一致。測試檢查主命題的規則、拒絕「a point as `<idea id> point`;」，不檢查位置的寫法。

### 兩處措辭（D）

更正定義測試的註解改成只說它檢查的事：格式文件不再把「or of what a reading found」加進更正的定義。CHANGELOG 第一組那一條後面加「Names that lines `Read again in:` already give count as well, as the third group below says.」；讀法仍留在第三組。測試檢查第一組裡有這一句。

## Implementation Contract

完成時成立的事：

1. 格式文件與 `flow-revise` 都數同一 kind、scope 與 version 的報告與已給出的名稱，兩處都沒有「of that scope and version」。
2. 缺號情境的前提排除整數更大的已給出名稱。
3. `Applied:` 欄位對主命題寫出 `<idea id> point` 後接改了什麼、一個改動一項；位置的寫法與 fix1 之前相同。
4. 測試註解只說它檢查的事；CHANGELOG 第一組那一條提到已給出的名稱也算，並指向第三組。

## Risks / Trade-offs

- [只改一個情境，例子表與其他情境照舊] → 例子表那一列已經對，讀者也這樣說。
- [位置的寫法改回之後，「一個改動一項」只寫給主命題] → 這是第 11 項要的範圍；位置的改動由來源行的標記表示。
