## 1. 命令

- [x] 1.1 先改測試：What could not be read is not passed 與 Nothing is checked when the sections cannot be read 的新 Example，先看到失敗。
- [x] 1.2 [after: 1.1] `SectionPlacement.swift`。驗證：`swift test --filter SectionPlacement`。

## 2. 義務表

- [x] 2.1 A check is named only when it is implemented 的 Example 改成三列，先看到守衛失敗，再拆那一列並改 `docs/OBLIGATIONS.md`。驗證：`python3 -m pytest tests/test_plugin_payload_tracked.py -q`。
- [x] 2.2 [after: 1.2, 2.1] CHANGELOG 與 CLAUDE.md；兩套測試全過。
