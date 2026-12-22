## 1. 先寫會失敗的測試

- [x] 1.1 新增 `MarketplaceNameTests.swift`，涵蓋 "Umbrella marketplace manifest"（三處名稱一致）、"Skills find their plugin without the marketplace name"（逐列與實際檔案）與 "Migration notes for installed users"（搬移的指令）。驗證：改動之前執行，三條都失敗。

## 2. 改名

- [x] 2.1 [after: 1.1] 十一個 skill 與 `docs/skill-setup/README.md` 改用 design「Skill 只寫 Claude Code 會代換的那一種寫法」的那一行。驗證：`swift test --filter MarketplaceNameTests`。
- [x] 2.2 [after: 1.1] manifest、README、`docs/RELEASE-FLOW.md`、`hooks/fetch-cli.sh`、退役提示與 `run-audit.sh` 改成新名稱；README 的遷移說明照 design「遷移說明寫實測到的行為」；CHANGELOG 0.24.5。驗證：同上，加上 `FetchHookTests`。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2] `python3 -m pytest tests/` 與 `swift test` 全過；用新的 manifest 在獨立的設定目錄實際安裝三個 plugin。repository 的改名與合併照 design「先改 repository 的名稱，再合併」，由維護者確認後執行。
