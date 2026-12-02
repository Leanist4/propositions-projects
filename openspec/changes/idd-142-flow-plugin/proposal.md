## Why

作者從 2026-11-23 起用一套叫 flow 的做法排一篇稿件：先把整篇文章排成一串「讀者在這一步得到什麼」，由沒看過稿件的讀者照順序一步一步讀，作者確認之後才擴寫成句子（#142）。這套做法到現在都是人工帶著跑：格式、角色清單、讀者的派法、一次改一個版本的規則，只記在 issue 與一份稿件的工作筆記裡，沒有任何 skill。#164 另外要一個逐句審 flow 的工具。

#165 定案時作者決定 flow 自成一個 plugin，skill 以 `flow-` 開頭，依賴 `propositions`，並說這個 plugin 現在就要做。這個 change 做第一版。

## What Changes

新增 plugin `flow`（`plugins/flow/`，列在 marketplace `propositions-projects`，`plugin.json` 宣告依賴 `propositions`）。第一版只有 skill、agent、文件與範本，**沒有新的可執行程式**（理由見 Non-Goals 與 design）。

五個 skill，一個請求一個（判準照 #165 與 PsychQuantAgent/claude-code-logos#45）。這張表是協調者的讀法，待作者確認：

| skill | 使用者會說的那一句 | 寫什麼 | 不做什麼 |
|---|---|---|---|
| `flow-draft` | 幫這篇（這一節、這個觀念）排出 flow | flow 檔：觀念、主命題、位置；被移出的位置；要作者決定的事 | 不寫稿件、ledger、綱要；不刪掉原文的主張；不改定理類環境的內文 |
| `flow-proofread` | 找沒看過的讀者把這份 flow 讀一遍／逐句審這份 flow | 讀者報告 | 只判定，不改 flow；不把來源、筆記、對話交給讀者 |
| `flow-revise` | 照我的意見改出下一版 flow | 下一版的 flow、版本紀錄 | 前一版還有沒做完的項目時不開新版；沒被要求改的位置逐字不動 |
| `flow-approve` | 這份 flow 我同意了 | 一筆核可紀錄（只追加） | 作者沒有在當次訊息明說就不記；有未完成項目的版本不記 |
| `flow-status` | 這份 flow 到哪一版、還缺什麼 | 不寫檔 | 不執行任何 skill |

`flow-proofread` 帶兩套判定，都由只能讀檔的 agent 做：照順序的盲讀（#142，agent `flow-reader`）與逐句檢查（#164，agent `flow-sentence-checker`）。這是照 `prop-proofread` 的先例：同一個對象的判定是一個 skill，底下可以有幾套程序。#164 的檢查項還是候選，這裡先照候選的五項寫成封閉清單，改動要改規格。

flow 檔的格式定成一種寫法（`plugins/flow/docs/FLOW.md`）：章節、觀念、主命題、位置各一種行，位置的來源寫在同一行的 ` || ` 之後，節的進出與筆記各寫成一行。實作過的那份檔有三支腳本各用一種讀法；這裡只留一種，而且讓「給讀者看的版本」可以用一行現成指令產生，不必另寫程式。

`umbrella-marketplace-layout` 的規格要改：現在寫「跨領域的內容留在核心 plugin，只有依賴特定工具鏈的才另開 plugin」，flow 是跨領域的寫作方法，卻由作者決定另開。改成明列這一個例外。

## Non-Goals (optional)

- **新的可執行程式**。repo 的規則（`.claude/rules/swift-is-the-implementation-language.md`）要求新的程式一律寫成 Swift、放在根目錄的 package，由 `propositions` 的 binary 提供；而 `flow` 的 skill 目前叫不到那個 binary（它由 `propositions` 自己的 hook 取得，放在 `propositions` 的資料目錄）。要補上的機械檢查（格式、位置編號在兩版之間各出現一次、每個 ledger 句子都有位置引用、主命題清單）與 `flow` 怎麼呼叫它們，另開 change，先由維護者決定兩件事：這些指令是 `propositions` 的子命令還是另一個執行檔；`flow` 經由哪裡呼叫。第一版裡這些檢查由 skill 逐項讀檔來做，並在報告裡寫明「沒有指令檢查」。
- **把定稿的 flow 擴寫成句子**。作者的次序是整篇 flow 確認之後才一段一段擴寫；怎麼擴寫（照 `prop-write` 的寫入路徑，或另一條）與 flow 和綱要的關係都還沒定（#140、#142）。第一版只留下核可紀錄，供日後的擴寫 skill 當閘門。
- **補引用**（對過原文頁面再把引用寫進 flow）。屬於 #145。
- **貢獻清單、圖表、附錄的配置**（#148）。三個待決問題都還開著；第一版在格式文件裡說明這幾樣可以怎麼記，不另立 skill。
- **flow 的性質寫成公理**（#149、PsychQuant/che-axiom-systems#47）。公理在另一個 repo；第一版的讀者與逐句檢查只用這裡明列的判定類別。
- **搬動既有的那份 flow 檔**。那是稿件 repo 的檔，格式與這裡略有不同（節的進出寫成區塊）；轉換不在這個 change。
- 沒有採用的做法：把 flow 的 skill 放進 `propositions`（作者已決定另開）；把逐句檢查做成 `prop-proofread` 的一組檢查（核心 plugin 就得認得 flow 檔的格式，而依賴的方向是 `flow` 依賴 `propositions`）。後一項與 #164 上先前記的讀法不同，列在 design 給作者確認。

## Capabilities

### New Capabilities

- `flow-file`: flow 檔與它旁邊幾個檔的格式：行的種類、編號、角色的封閉清單、被移出的位置、版本與核可紀錄
- `flow-skills`: `flow` plugin 的五個 skill 與兩個 agent 各自做什麼、不做什麼，以及一次改一個版本的規則

### Modified Capabilities

- `umbrella-marketplace-layout`: 什麼時候另開一個 plugin 目錄；marketplace 列出 `flow`

## Impact

- Affected specs: 新增 `flow-file`、`flow-skills`；修改 `umbrella-marketplace-layout`
- Affected code:
  - New:
    - plugins/flow/.claude-plugin/plugin.json
    - plugins/flow/README.md
    - plugins/flow/docs/FLOW.md
    - plugins/flow/docs/SKILLS.md
    - plugins/flow/skills/flow-draft/SKILL.md
    - plugins/flow/skills/flow-proofread/SKILL.md
    - plugins/flow/skills/flow-revise/SKILL.md
    - plugins/flow/skills/flow-approve/SKILL.md
    - plugins/flow/skills/flow-status/SKILL.md
    - plugins/flow/agents/flow-reader.md
    - plugins/flow/agents/flow-sentence-checker.md
    - plugins/flow/templates/flow/FLOW.md
    - plugins/flow/templates/flow/DECISIONS.md
    - tests/PropositionsKitTests/FlowPluginTests.swift
  - Modified:
    - .claude-plugin/marketplace.json
    - README.md
    - CLAUDE.md
    - CHANGELOG.md
    - tests/test_marketplace_entries.py
  - Removed: (none)
