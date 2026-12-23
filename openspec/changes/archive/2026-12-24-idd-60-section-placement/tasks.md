## 1. 子命令

- [x] 1.1 先寫 `SectionPlacementTests.swift`，涵蓋規格 `section-placement` 的每一個 Example（Propositions that break a section's obligation are reported、What could not be read is not passed、Nothing is checked when the sections cannot be read、The vocabularies are those of the validators）；詞彙那一個照 `ParityTests` 讀 Python 驗證器。
- [x] 1.2 [after: 1.1] `SectionPlacement.swift` 與 CLI。驗證：`swift test --filter SectionPlacement`。

## 2. 義務表

- [x] 2.1 守衛的檢查清單與來源加上 `placement`，並加 `article-obligations` 那個新 Example 的案例，先看到失敗。
- [x] 2.2 [after: 2.1] 義務表兩列、`docs/OBLIGATIONS.md` 的清單（A check is named only when it is implemented、Each entry states how it is verified）。驗證：`python3 -m pytest tests/test_plugin_payload_tracked.py -q`。

## 3. 收尾

- [x] 3.1 [after: 1.2, 2.2] CHANGELOG、CLAUDE.md 與 Swift 規則檔的現況段；`swift test` 與 `python3 -m pytest tests/` 全過。
