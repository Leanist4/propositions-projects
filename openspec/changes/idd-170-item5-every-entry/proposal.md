## Why

維護者在 2026-12-03 從協調者寫的選項中做了兩個選擇（#170）。第一個是逐句檢查第 5 項在一個句子被不只一則紀錄的 `Applied:` 點名時（後一則改了前一則要的東西）怎麼判；第二個是 `flow:flow-status` 點名下一步的順序。這兩件事原本在 `CHANGELOG.md` 記為「紀錄沒有定下的讀法」。

## What Changes

- 第 5 項：維護者選了「每一則都要符合」，協調者對這個選項的說明是：每一則 `Applied:` 點名這個句子的紀錄都要符合；彼此衝突時，檢查者回報 `cannot-tell`，交給作者。沒有選的選項是「照最後一則」（只看最後一則）與「先不定」。`propositions:flow-sentence-checker` 加上這條規則與一行衝突的例子；`flow-skills` 規格寫成 SHALL，加上兩則紀錄一致與衝突兩個情境，各有一個 Example。
- `propositions:prop-proofread` 摘要第 5 項的那一句只說作者的一則紀錄；在句末補上每一則點名它的紀錄，原句不動。
- `flow:flow-status` 的順序：維護者選了「維持：先點名 flow-revise」，也就是現在的順序（格式問題在作者核准之前）。skill 不改，這個順序不再是讀法。
- `CHANGELOG.md` `[Unreleased]`：兩個選擇記為維護者 2026-12-03 的選擇；讀法一組刪掉 `flow:flow-status` 順序那一條。

## Non-Goals

不加別的規則（例如作者明說撤回的紀錄）；不改 `flow:flow-status`；不改版本號；不改 `prop-proofread` 的任務訊息。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-skills`: 一個句子被不只一則紀錄的 `Applied:` 點名時，逐句檢查的第 5 項對每一則都要符合，衝突時給 `cannot-tell 5` 並寫出那幾則的標題。

## Impact

- `plugins/propositions/agents/flow-sentence-checker.md`、`plugins/propositions/skills/prop-proofread/SKILL.md`
- `CHANGELOG.md` 的 `[Unreleased]`
- `tests/PropositionsKitTests/FlowItem5EveryEntryTests.swift`、`tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift`
