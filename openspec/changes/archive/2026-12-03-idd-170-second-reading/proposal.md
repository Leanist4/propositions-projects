## Why

#170 記了 flow plugin 與 `prop-proofread` 判讀 flow 那一部分第一版之後的兩批事。第一批是九個要選做法的項目，維護者在 2026-12-03 的問答裡逐項選定（#170 的決定留言）。第二批是一位獨立讀者重讀 flow plugin 與判讀程序之後的 17 項發現（#170 留言 7350871864），其中第 14 項與決定 3-3 是同一件事。這個 change 照選定的做法實作那九項，並處理 17 項發現。

## What Changes

維護者選定的九項（只做選到的那一種）：

- 2-1：`article-construction` 規格改成「100 條以上，或帳冊不在閱讀順序，就分批」，並加一個不照順序的小帳冊的 Example；`prop-annotate` 的「大約 100」改成 100；`prop-status` 的狀態表（`article-state.md`）與 `article-analysis` 規格同一句補上順序這個條件。
- 3-1：`flow-status` 回報的四行改成格式文件最後一節的完整條件，含只有附錄時不需要正文報告的例外。
- 3-2：`prop-proofread` 的「整份 flow 是正文加每個附錄」與 `flow-status` 的第 2 項各補只有附錄的例外，加一個只有附錄的 flow 的測試。
- 3-3：報告的編號在三處改成「該範圍已有報告的最大編號加一」，加一個中間缺號的測試。
- 3-4：`prop-proofread` 的通則改成「存檔並回報，下面兩個程序列出的不存檔情況除外」。
- 3-5：`flow-approve` 現在對「`HIGH` 何時算已回應」的讀法照原樣寫進格式文件最後一節，`flow-approve` 與 `flow-status` 引用那一處；行為不變。
- 4-1：補上漏寫的單位、刪掉沒有出處的子句都算版本內的更正，仍要列 `Read again in:`；`flow-revise` 與格式文件各舉一例。
- 4-2：`prop-proofread` 的兩個派工步驟寫明在前景派工、等它回來再存檔，不為它排定喚醒。
- 4-3：`flow-approve` 的規則不變；「呼叫時就說我核可」寫成那一節表格的一列，回覆裡說明為什麼要再回一次。

獨立讀者的 17 項發現（各項的做法見 design；沒有被記錄決定的選擇也列在 design，標明是實作時取的）：

- `flow-status` 先讀格式文件、再問目錄，沒有 `FLOW.md` 的兩種情形明寫停下並給回報格式；同時缺好幾樣時依固定順序只點名一個 skill；完成而未核可時只點名 `flow:flow-approve`。
- `flow-draft` 只補日期的回覆怎麼接、寫檔前目錄裡出現的檔不論幾個都從全部的檔決定、停下時不給「已寫入」的回報。
- 格式文件：一個位置在同一版改了兩次時一個標記怎麼寫兩筆；改了主命題的位置怎麼在紀錄上看得出來；位置編號的前綴在建立時定下、搬動不改。
- `flow-revise`：標記點名哪一則紀錄的規則對所有改動一次寫清楚；目錄裡沒有 `FLOW.md` 或讀不到版本時停下。
- `prop-proofread`：寫明它為了派工讀 `FLOW.md`、`DECISIONS.md` 的哪幾行（不是格式檢查）；「重讀更正的部分」不再問範圍；目錄沒有 `FLOW.md` 時不派任何 agent。
- 逐句檢查的第 5 項只適用於 `Applied:` 點名改過的句子，留到下一版的意見不算。
- 範本補上第 2 版套用時的紀錄。
- 測試：標記點名的紀錄要真的提到那個位置；規格裡的 Example 表與文件裡的表直接比對。

## Non-Goals

不改任何指令、程式或 CLI；`flow` 仍然沒有可執行的程式。不開新版、不改版本號（理由見 design）。不改已發布的 CHANGELOG 段落與封存的 change。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-file`: 位置編號的前綴在建立時定下；新報告的編號是最大編號加一；格式文件寫明「`HIGH` 何時算已回應」。
- `flow-skills`: `prop-proofread` 為了派工讀哪幾行；`flow-draft` 寫檔前出現的檔；判讀程序的附錄例外、前景派工、第 5 項的適用範圍與重讀更正的範圍；版本內更正的兩個例子與沒有 flow 的目錄；呼叫時就說核可的那一列；`flow-status` 的完整條件、點名順序與沒有 flow 的目錄。
- `article-construction`: `prop-annotate` 的分批門檻含帳冊順序。
- `article-analysis`: `prop-all` 描述 `prop-annotate` 的那一句含帳冊順序。

## Impact

- `plugins/flow/docs/FLOW.md`、`plugins/flow/skills/*/SKILL.md`、`plugins/flow/templates/flow/DECISIONS.md`
- `plugins/propositions/skills/prop-proofread/SKILL.md`、`plugins/propositions/skills/prop-annotate/SKILL.md`、`plugins/propositions/docs/skill-setup/article-state.md`、`plugins/propositions/agents/flow-sentence-checker.md`
- `CLAUDE.md` 一句、`CHANGELOG.md` 的 `[Unreleased]`
- `tests/PropositionsKitTests/FlowPluginTests.swift`、`ConstructionSkillsTests.swift`、`CompositionSkillsTests.swift`，新增 `FlowSecondReadingTests.swift`
