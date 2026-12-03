## Why

change `idd-170-second-reading` 封存之後，兩位獨立讀者讀了它的改動。協調者把讀者引的每一句與 main（`3fcb88d`）比對，挑出由那個 change 造成、這一輪要改的十三項（#170）。其餘讀者發現多半是 main 上原有的文字，不在這一輪。

## What Changes

- 1：`flow-skills` 規格裡較早的情境「The next skill is named, not run」加上「不欠任何改動或項目」，與第一個成立的列決定下一步的順序一致，並給一個 Example。順序本身不改。
- 2：「最大編號加一」是給新名稱的規則；回應 `Read again in:` 的閱讀存在那一行給的名稱下，不是新名稱。`flow-file` 規格、格式文件讀者報告一節、`prop-proofread` 三處都寫明。
- 3：一行 `Read again in:` 已經給出的名稱，不論報告在不在 `readers/` 都算已占用：新名稱的整數是 `readers/` 裡的報告與這些已給出的名稱之中最大的整數加一，兩者都沒有時是 1；兩行 `Read again in:` 不給同一個名稱。刪掉格式文件與 `flow-revise` 的「名稱再給一次、一次閱讀回應兩行」，刪掉 `prop-proofread` 依賴兩行同名的字句；每個名稱跑一次照舊。規格與格式文件的例子表各加一列。`prop-proofread` 補回一條：自己算出的名稱在存檔時已被占用，就重算並告訴作者；這條不適用於 `Read again in:` 給的名稱。這是協調者的讀法，不是維護者的決定。
- 4：`flow-skills` 規格寫明兩個更正的例子在版本的順讀之後才要列 `Read again in:`。
- 5：格式文件刪掉上一個 change 加進去的「or of what a reading found」，與規格和 `flow-revise` 的說法一致。
- 6：`prop-proofread` 的揭露句涵蓋給作者的每一個關於 flow 的回覆，包括問缺什麼的那一題；`flow-file` 規格的格式問題由「檢查檔案格式的 skill」回報。
- 7：格式文件與 `flow-file` 規格 id 表裡 `K3.4` 的註記改成「created under K3 or K3b」。
- 8：`flow-revise` 的入口守門回報缺的檔，或 `SOURCES.md` 不是版本行的第一行，看是哪一種。
- 9：`flow-approve` 改成「最後一列示範五種排除中的第一種」。
- 10：sentence checker 與規格的 `cannot-tell 5` 例子改成第 5 項適用而無法判斷的情形：`Applied:` 點名這個主命題改過，卻沒有一則紀錄給出作者對這個改動的原話。
- 11：主命題的改動是 `Applied:` 裡自己的一項，說明改了什麼，早先紀錄記為要做的項目點名那一則的標題；同一主命題兩個改動是兩項。第一個完成條件看的是那一項，不是只看 `<idea id> point` 幾個字。
- 12：範本紀錄的測試檢查每一則，第一則也算。
- 13：CHANGELOG 的 `[Unreleased]` 分開維護者的九項選擇、回應讀者發現的改動、記錄沒有定下的讀法。

## Non-Goals

不改任何程式或 CLI；不改版本號；不加讀者「抓不到」表格要的守衛；不改已發布的 CHANGELOG 段落與封存的 change；不處理只存在於 main 原文的讀者發現；不定「好幾則 `Applied:` 紀錄哪一則管一個句子」，那一題交給維護者。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-file`: 格式問題由檢查格式的 skill 回報；id 表的註記寫建立的位置；新名稱的整數算進已給出的名稱，回應 `Read again in:` 的閱讀存在那一行的名稱下。
- `flow-skills`: `cannot-tell 5` 的例子；更正在順讀之後才列 `Read again in:`；主命題的改動是 `Applied:` 裡自己的一項；沒有順讀時點名 `prop-proofread` 的情境排除欠的項目。

## Impact

- `plugins/flow/docs/FLOW.md`、`plugins/flow/skills/flow-revise/SKILL.md`、`plugins/flow/skills/flow-approve/SKILL.md`
- `plugins/propositions/skills/prop-proofread/SKILL.md`、`plugins/propositions/agents/flow-sentence-checker.md`
- `CHANGELOG.md` 的 `[Unreleased]`
- `tests/PropositionsKitTests/FlowPluginTests.swift`、`FlowSecondReadingTests.swift`，新增 `FlowSecondReadingFix1Tests.swift`
