## 1. 改名

- [x] 1.1 requirement「A file left by a write stops every command」改名為「A name that begins with a period and holds .renumber- stops every command」（只改標題）；同名的測試函式改成新標題，它帶的 `spec-example:` 標記不變。放在 tests/PropositionsKitTests/FlowWriteStepTests.swift。驗證：封存後規格用新標題；`swift test` 與 `python3 -m pytest tests/ -q` 都通過；`spectra validate idd-185-fix5-title` 通過。
