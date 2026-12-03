## Why

#176：propositions plugin 支援的帳冊 schema 範圍寫在三處，說法不一。manifest 的 `description` 寫「up to 1.9」；plugin README 的「Schema compatibility」表只列到 v1.7，表下的「Supported range」寫 1.7；`umbrella-marketplace-layout` 的 requirement 括號裡寫 1.5。表也沒有說 v1.8、v1.9 的帳冊交給驗證器時會怎樣。

這一輪的規則都是協調者在維護者 2026-12-03 那句一般性的回答之下的讀法，不是維護者在選項之間的選擇。

## What Changes

- `umbrella-marketplace-layout`「Supported ledger schema range is declared, not vendored」：括號裡的版本從 1.5 改成 1.9。
- 不經規格的改動：README 的表加 v1.8、v1.9 兩列（v1.6 移到 v1.7 前面，按版本排），「Supported range」改成 1.9。manifest 的 `description` 已寫 1.9，不改。
- 新測試 `SchemaRangeTests.swift`：表每個版本一列、v1.8 與 v1.9 兩列說了驗證器怎麼處理；README、manifest、規格三處的版本相同；表的最後一列就是那個版本。

## 讀過的檔案

兩列的內容依據下列檔案：

- `plugins/propositions/scripts/validate-propositions.py`：依版本開關的規則只有三個門檻：1.2（R7、R11、R12，需要 `--meta`）、1.6（檔案前綴）、1.7（`PROFILE_MIN_SCHEMA`，`profile`）。`retired_problem` 只檢查 `since`、`mechanism`、`match`、`reason` 四個鍵，其他鍵不讀；整份程式與 `scripts/_lib/` 都沒有讀 `replaced_by`。
- `plugins/propositions/templates/ledger/_meta.template.json`：新帳冊的 `schema_version` 是 "1.9"。
- `docs/SCHEMA.md`：`prop-onboard` 建帳冊時拷進去的 schema 文件。版本說明寫 v1.8 新增 `retired.replaced_by`、v1.9 讓 `replaced_by` 的一項可以是 `{"ledger", "id"}`；`replaced_by` 那一列寫明 Python 驗證器不讀它，由 `propositions revise check`（`ledger:replaced-by`）檢查。
- `Sources/PropositionsKit/ReviseLedger.swift`（`check`）與 `Sources/PropositionsKit/ReviseOtherLedger.swift`：`revise check` 檢查每個 `replaced_by`，項目是 `{"ledger", "id"}` 時讀那一份帳冊。
- `plugins/propositions/catalog/obligations.yaml`：`ledger:replaced-by` 是義務表裡這個檢查的名字。

另外實測：同一份帳冊（一筆退役紀錄帶 `replaced_by`）的 `_meta.json` 寫 1.7、1.8、1.9 時，驗證器的輸出相同；`replaced_by` 寫成不是 list 的值也一樣通過，結束碼 0。

## Impact

- 受影響的規格：`umbrella-marketplace-layout` 1 條 requirement。
- 受影響的檔案：`plugins/propositions/README.md`。
- 受影響的測試：`SchemaRangeTests.swift`（新）。沒有既有斷言改動。
