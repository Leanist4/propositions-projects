## Why

#170 第 4 輪。維護者 2026-12-03 對剩下的項目只說「沒問題，照著你的方式改就好」，這一輪的每一條規則都是協調者在那句話之下的讀法，不是維護者在選項之間的選擇。獨立讀者讀了這一輪的 flow 這一邊，查核後成立的有十八項（L1-1 到 L1-7、L2-1 到 L2-11）：有的是兩份文字對同一件事說法不同，有的是這一輪新加的規則留下沒寫的情形。這個 change 照每一項查核時寫的最小改法處理，改法也都是協調者的讀法。

## What Changes

- 第 5 項（L1-1 到 L1-5、L1-7）：被取代例子的那一則要求改成同時說到出發時間與不要票價，`ok` 那一列與最後一個分支一致；結果那一句寫明 finding 列出每個不成立的項目，第 5 項判斷不了且另一項不成立時才把第 5 項的註記併入；不能全部做到的那一組只算有作者原話的紀錄；每一則都被取代的句子沒有第 5 項；`prop-proofread` 的摘要寫出判斷不了的第二個原因；K3 那一行的註記寫出那一則的標題。
- 修訂（L1-6、L2-7、L2-10）：只解決衝突或撤回要求、不要求改動的話，當下記在目前版本的一則紀錄裡；一則紀錄由同一次執行開始與完成，完成後才不再改；被撤回的待辦項目不套用。
- 範圍與閱讀（L2-1、L2-2、L2-5）：沒有 idea 的附錄不需要閱讀，整份 flow 只派給有 idea 的部分；範圍兩端分到不同部分時也釋放；「還欠的閱讀」寫成一個定義，所有列出缺少的閱讀與釋放的地方都用它。
- 紀錄的項目與回應（L2-3、L2-6）：項目用「找到」而不說唯一；回應 `HIGH` 發現要在 `Read as:` 那個位置的子句寫報告並引出發現的問句；標記不能回應發現。
- 核可（L2-4、L2-8）：記錄前重讀紀錄，用同一次讀到的內容判斷發現與四個條件；條件不再成立時用第 9 步的格式回覆，不再問一次；「沒有請求核可」只用在展示之前就發現版本未完成時。
- 第 1 版（L2-9）與規格裡沒存的回覆（L2-11）。

## Non-Goals

不改版本號、CHANGELOG、README、RELEASE-FLOW、plugin.json、marketplace.json；不改 `article-construction`、`article-analysis` 兩份規格，也不改 `article-state.md` 與 `prop-annotate`（另一位寫手在別的 worktree 處理）。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-skills`：第 5 項、整份 flow 的閱讀、修訂的版本歸屬與完成、被撤回的待辦、核可前重讀、狀態回報的條件 2。
- `flow-file`：紀錄的項目、還欠的閱讀與釋放、回應 `HIGH` 發現的例子。

## Impact

- `plugins/flow/docs/FLOW.md`、`plugins/flow/skills/flow-revise/SKILL.md`、`flow-approve/SKILL.md`、`flow-status/SKILL.md`
- `plugins/propositions/agents/flow-sentence-checker.md`、`plugins/propositions/skills/prop-proofread/SKILL.md`
- `tests/PropositionsKitTests/` 的 flow 測試，新增 `FlowRound4FixFlowTests.swift`
