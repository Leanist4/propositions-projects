## Why

規格裡每一條 requirement 後面的 trace 註記，要讓人找得到實作它的檔。62 個註記只列了編輯器的 workspace 檔（#67）。

## What Changes

- 註記改列實作的檔，並由測試守住。
- `CLAUDE.md` 規定封存之前以 `spectra task done --file` 記下每個 task 的檔，紀錄留到封存之後。

## 決定與理由

- 不忽略 workspace 檔：忽略之後 Spectra 就不寫註記，IDD 的 `archive-settle` 也沒有東西可以改成正確的清單。
- 不改 `.agents/skills/` 裡的 Spectra skill：它們由 Spectra 產生，更新時會被蓋掉。

## Non-Goals

- 不替沒有註記的 requirement 補註記。
- 工具端的修正是 PsychQuant/issue-driven-development#915。

## Impact

- Affected specs: umbrella-marketplace-layout
- Affected code:
  - New: tests/PropositionsKitTests/TraceNotesTests.swift
  - Modified: CLAUDE.md, .gitignore
  - Removed: (none)
