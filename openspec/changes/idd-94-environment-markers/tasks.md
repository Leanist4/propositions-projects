## 1. 兩次走樹用同一套規則

- [ ] 1.1 `test_multifile_support.py`：與 `ReadingOrderTests.swift` 相同的案例；`test_r15_multifile_coverage.py`：環境裡的 `%`、別的環境的 `\end`。先看到失敗。
- [ ] 1.2 `_visible_text`，`resolve_input_tree` 與 R15 的 `walk` 都改用它。驗證：兩套測試。
- [ ] 1.3 CHANGELOG 寫明可能多出 finding。驗證：讀一次。
