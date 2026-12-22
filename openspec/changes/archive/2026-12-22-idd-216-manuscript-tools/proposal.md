## Why

ManuscriptTools/propositions-projects#216：repository 已移到 ManuscriptTools（#215），發布三個 plugin，名稱 `propositions-projects` 只說到其中一個。維護者 2026-12-22 決定 repository 與 marketplace 都改名為 `manuscript-tools`。`umbrella-marketplace-layout` 寫明 marketplace 的名稱，所以規格要一起改。

改之前用獨立的設定目錄實測（Claude Code 2.1.354）：

- marketplace 改名之後，已安裝的 plugin 不會跟著換 id。`marketplace update` 與 `plugin update` 用舊名都照常運作，cache 與資料目錄也留在舊名底下；directory 與 github 兩種來源結果相同。
- 十一個 skill 用 `${CLAUDE_PLUGIN_ROOT:-<cache 路徑>}` 找 plugin 的根目錄。Claude Code 只代換 `${CLAUDE_PLUGIN_ROOT}` 這串字，不代換帶預設值的寫法，執行指令的 shell 也沒有這個變數，所以每次用的都是那條寫著 marketplace 名稱的 cache 路徑。

## What Changes

- `umbrella-marketplace-layout`「Umbrella marketplace manifest」：名稱改成 `manuscript-tools`，並要求 manifest、規格與文件寫同一個名稱。
- `umbrella-marketplace-layout`「Migration notes for installed users」：加上從 `propositions-projects` 搬到新名稱的說明。
- `umbrella-marketplace-layout` 新增「Skills find their plugin without the marketplace name」。
- 不經規格的改動：十一個 skill 的根目錄那一行、`hooks/fetch-cli.sh` 的下載位址、退役提示與 `run-audit.sh` 的網址、README、`docs/RELEASE-FLOW.md`、CHANGELOG；`propositions` 0.24.5（與 #215 同一版）。

## Non-Goals

- 不改 plugin 與 skill 的名稱，也不改 `flow`、`tschema-check` 的版本。
- 不改歷史紀錄：已發布的 CHANGELOG 各節、封存的 change、`docs/MIGRATION-propositions-projects.md` 的檔名與內容、`propositions-projects#24` 這類 issue 引用。

## Impact

- Affected specs: umbrella-marketplace-layout
- Affected code:
  - Modified: .claude-plugin/marketplace.json, README.md, CHANGELOG.md, docs/RELEASE-FLOW.md, plugins/propositions/hooks/fetch-cli.sh, plugins/propositions/docs/skill-setup/README.md, plugins/propositions/skills/, tests/PropositionsKitTests/FetchHookTests.swift
  - New: tests/PropositionsKitTests/MarketplaceNameTests.swift
  - Removed: (none)
