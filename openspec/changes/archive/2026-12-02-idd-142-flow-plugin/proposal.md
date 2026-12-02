## Why

作者從 2026-11-23 起用一套叫 flow 的做法排一篇稿件：先把整篇文章排成一串「讀者在這一步得到什麼」，由沒看過稿件的讀者照順序一步一步讀，作者確認之後才擴寫成句子（#142）。這套做法到現在都是人工帶著跑：格式、角色清單、讀者的派法、一次改一個版本的規則，只記在 issue 與一份稿件的工作筆記裡，沒有任何 skill。#164 另外要一個逐句審 flow 的檢查。

作者在 #165 的討論裡定了三件事：

- flow 自成一個 plugin，放在同一個 marketplace，skill 以 `flow-` 開頭，依賴 `propositions`。
- 判定與修正分開。採用的分工表第 6 列是「逐筆審這一節／這份綱要／這份 flow（只判定、留紀錄）」，名稱表寫 `prop-proofread`「對象擴及綱要與 flow」。這兩張表都是在決定 flow 自成 plugin 之後採用的。
- 先後：「flow 的 plugin 隨 #142 做，不在這次範圍」，#164 接在 #165 後面。

這個 change 做 flow plugin 的第一版，並把審 flow 接進 `prop-proofread`。**現在做，是協調者對作者「把討論到的事都做完」的讀法，不是作者指定的時程**；它疊在 #165 的分支上，合併的先後由作者決定。

## What Changes

**新增 plugin `flow`**（`plugins/flow/`，列在 marketplace `propositions-projects`，`plugin.json` 宣告依賴 `propositions`）。只有 skill、文件與範本，沒有新的可執行程式。四個 skill，一個請求一個（判準照 #165 與 PsychQuantAgent/claude-code-logos#45）：

| skill | 使用者會說的那一句 | 寫什麼 | 不做什麼 |
|---|---|---|---|
| `flow-draft` | 幫這篇（這一節、這個觀念）排出 flow | flow 的四個檔 | 不寫稿件、ledger、綱要；不刪掉原文的主張；不改定理類環境的內文；已有 flow 時不覆寫 |
| `flow-revise` | 照我的意見改出下一版 flow | 下一版與版本紀錄 | 前一版還有沒做完的項目時不開新版；沒被要求改的位置逐字不動 |
| `flow-approve` | 這份 flow 我同意了 | 一筆核可紀錄（只追加） | 作者沒有在當次訊息明說就不記；有未完成項目的版本不記 |
| `flow-status` | 這份 flow 到哪一版、還缺什麼 | 不寫檔 | 不執行任何 skill |

這四個名稱與分法是協調者的讀法，待作者確認。

**審 flow 放在 `propositions:prop-proofread`**，照作者採用的分工表。它多兩套程序，都只判定、不改 flow：

- 照順序的盲讀（#142）：agent `propositions:flow-reader`；
- 逐句檢查（#164）：agent `propositions:flow-sentence-checker`。

兩個 agent 都只有 Read，放在 `propositions`（`propositions` 不依賴 `flow`，只裝 `propositions` 時 `prop-proofread` 也要能跑）。盲讀與逐句檢查都算「審這份 flow」、所以同屬一個 skill，是協調者的讀法：#164 把兩者怎麼分工列為待決。

**flow 的格式定成一種寫法**（`plugins/flow/docs/FLOW.md`）。`FLOW.md` 只放讀者看得到的東西，五種行：標題、章節、觀念、主命題、位置，以及位置的接續行。來源、版本與節的說明放在旁邊的 `SOURCES.md`，每個位置一行。讀者拿到的就是 `FLOW.md` 本身，不需要任何指令去產生「讀者版本」。實作過的那份檔把來源寫在位置同一行、另用腳本去掉；這裡分成兩個檔。

**規格**：新增 `flow-file`、`flow-skills`；修改 `umbrella-marketplace-layout`（另開 plugin 的條件明列 flow 這一個例外）。#165 新增的 `skill-division` 有兩條也要跟著改（`prop-proofread` 那一列的對象加上 flow；「三套程序」改成五套）；#165 封存之後，這份 delta 用腳本從封存後的主規格產生，只改這兩處（工作單第 1.1 項）。

## Non-Goals (optional)

- **新的可執行程式**。repo 的規則（`.claude/rules/swift-is-the-implementation-language.md`）要求新的程式一律寫成 Swift、放在根目錄的 package。要補上的機械檢查（兩個檔的格式、位置與來源一行對一行、位置編號在兩版之間各出現一次、主命題清單）另開 change，先由維護者決定：這些指令是 `propositions` 的子命令還是另一個執行檔；`flow` 的 skill 經由哪裡呼叫（`propositions` 的 binary 放在它自己的資料目錄，別的 plugin 拿不到）。第一版裡這些檢查由 skill 逐項讀檔來做，並在輸出裡寫明「沒有指令檢查」。
- **把定稿的 flow 擴寫成句子**。作者的次序是整篇 flow 確認之後才一段一段擴寫；怎麼擴寫與 flow 和綱要的關係都還沒定（#140、#142）。第一版只留下核可紀錄，供日後的擴寫 skill 當閘門。
- **補引用**（對過原文頁面再把引用寫進來源）。屬於 #145。
- **貢獻清單、圖表、附錄的配置**（#148）。三個待決問題都還開著；第一版只留 `> displays:` 這一種節的說明。
- **flow 的性質寫成公理**（#149、PsychQuant/che-axiom-systems#47）。公理在另一個 repo；第一版的兩套判定只用這裡明列的類別。
- **逐句檢查的檢查項做成可以換的設定檔**。#164 把「寫在 skill 裡還是讀一份設定」列為待決；第一版寫在 agent 的定義裡，五項是 #164 的候選，照原文寫成封閉清單，增減要改規格。
- **搬動既有的那份 flow 檔**。那是稿件 repo 的檔，格式與這裡不同（來源寫在同一行、節的進出寫成區塊）；轉換不在這個 change。
- 沒有採用的做法：把審 flow 做成 flow plugin 自己的 skill（`flow-proofread`）。協調者在這個 change 的第一版草稿裡這樣寫過（commit 631aef8），理由是核心 plugin 不必認得 flow 的格式；它與作者採用的分工表第 6 列相牴觸，已撤回。兩種做法的差別列在 design，供作者改變主意時用。

## Capabilities

### New Capabilities

- `flow-file`: flow 的兩個檔與旁邊幾個檔的格式：行的種類、編號、角色的封閉清單、來源檔、被移出的位置、版本與核可紀錄
- `flow-skills`: 哪個 skill 回答 flow 的哪個請求（`flow` 的四個 skill，以及 `propositions:prop-proofread` 的兩套程序與兩個 agent），各自做什麼、不做什麼

### Modified Capabilities

- `umbrella-marketplace-layout`: 什麼時候另開一個 plugin 目錄
- `skill-division`: `prop-proofread` 審的對象加上 flow，它主持的程序從三套改成五套

## Impact

- Affected specs: 新增 `flow-file`、`flow-skills`；修改 `umbrella-marketplace-layout`、`skill-division`（#165 封存後產生的 delta）
- Affected code:
  - New:
    - plugins/flow/.claude-plugin/plugin.json
    - plugins/flow/README.md
    - plugins/flow/docs/FLOW.md
    - plugins/flow/docs/SKILLS.md
    - plugins/flow/skills/flow-draft/SKILL.md
    - plugins/flow/skills/flow-revise/SKILL.md
    - plugins/flow/skills/flow-approve/SKILL.md
    - plugins/flow/skills/flow-status/SKILL.md
    - plugins/flow/templates/flow/FLOW.md
    - plugins/flow/templates/flow/SOURCES.md
    - plugins/flow/templates/flow/DECISIONS.md
    - plugins/propositions/agents/flow-reader.md
    - plugins/propositions/agents/flow-sentence-checker.md
    - tests/PropositionsKitTests/FlowPluginCase.swift
    - tests/PropositionsKitTests/FlowPluginTests.swift
  - Modified:
    - plugins/propositions/skills/prop-proofread/SKILL.md
    - plugins/propositions/docs/SKILLS.md
    - plugins/propositions/.claude-plugin/plugin.json
    - .claude-plugin/marketplace.json
    - README.md
    - CLAUDE.md
    - CHANGELOG.md
    - tests/PropositionsKitTests/CheckingSkillsTests.swift
    - tests/PropositionsKitTests/OutlineSkillsTests.swift
  - Removed: (none)
