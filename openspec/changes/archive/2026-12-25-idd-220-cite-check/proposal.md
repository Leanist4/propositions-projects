## Why

稿件投稿或放上預印本之前，要確認每一筆引用站得住：文獻表和作品本身印的相同，作品沒有被撤下，每一處引用的說法在全文裡找得到（#220）。現在每次臨時安排，容易漏掉其中一種。`prop-audit` 的 R2 只比對鍵與標籤，不讀被引用的文獻，也讀不到寫在 `.tex` 裡的 `\bibitem`。

## What Changes

- 新 plugin `cite-check`，一個 skill `cite-check:cite-check`：八個步驟，每一步一個任務；兩個只能讀檔的 agent，一個判定，另一個專門推翻，兩個方向都試。不需要帳冊，不改稿件。
- 新 executable `cite-check`，機械的部分：`list` 列出每一筆文獻與每一處引用；`pages` 把全文加上頁碼給判讀的 agent 讀；`check` 檢查紀錄有沒有涵蓋整份稿件、引文是不是在全文的那一頁、每個判定該附的東西在不在，並列出要作者決定的列。最後一行是 `cite-check: CLEAR` 或 `cite-check: STOP`，公開流程的 skill 照它停下。
- 沒有讀到全文的文獻只能是 `unconfirmed`；`check` 拒絕其他判定。
- R2（`propositions audit citations`）讀 `\bibitem`，`cite-check` 用同一份程式，不另寫。R2 也讀 apacite 的 `<…>`、`\newcite`、csquotes 帶引用的指令與程式清單選項裡的引用，不再把定義裡的名字與 `\bibitem` 的標籤當成引用。
- 稿件裡有檔案、引用或文獻沒有讀到時，`list` 與 `check` 都說出位置，`check` 一律是 `STOP`。

## Non-Goals

- 不自動改稿件或文獻表。
- 命令不連網：撤下與更正由 skill 向來源查，命令只檢查有沒有寫下來源與日期。
- 不發布：plugin 的版本留在 0.0.0，executable 也還沒有取得它的 hook。這兩件跟著第一次發布做。
- 不改 `run-audit.sh` 與任何 `propositions` skill 的步驟，只在說明裡寫明兩邊的分工。

## Impact

- Affected specs: cite-check (new), manuscript-audit, umbrella-marketplace-layout, citation-order, plugin-release-flow
- Affected code:
  - New: plugins/cite-check/, Sources/cite-check/main.swift, Sources/PropositionsKit/CitationPlaces.swift, Sources/PropositionsKit/CiteCheck.swift, Sources/PropositionsKit/CiteCheckCLI.swift, tests/PropositionsKitTests/CiteCheckTests.swift, tests/PropositionsKitTests/CiteCheckNotReadTests.swift, tests/PropositionsKitTests/CiteCheckPluginTests.swift
  - Modified: Package.swift, Sources/PropositionsKit/AuditCitations.swift, Sources/PropositionsKit/AuditSource.swift, Sources/PropositionsKit/LatexReading.swift, Sources/PropositionsKit/Placeholders.swift, Sources/PropositionsKit/TschemaCheck.swift, .claude-plugin/marketplace.json, plugins/propositions/skills/prop-audit/SKILL.md, plugins/propositions/docs/SKILLS.md, docs/RELEASE-FLOW.md, tests/PropositionsKitTests/AuditTests.swift, tests/PropositionsKitTests/MarketplaceNameTests.swift, tests/PropositionsKitTests/ReleaseRecordTests.swift, README.md, CLAUDE.md, .claude/rules/swift-is-the-implementation-language.md, CHANGELOG.md
  - Removed: (none)
