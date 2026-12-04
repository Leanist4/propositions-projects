## Problem

change `idd-185-fix5` 要把規格 flow-renumber 一條 requirement 的標題改窄（第 5 次驗證第 4 列：標題「A file left by a write stops every command」比正文寬，正文只認以句點開頭、含 `.renumber-` 的檔名）。封存時改名沒有套用：那份增訂的改名寫成兩個清單項目，Spectra 只認「FROM 一項、TO 縮排接在同一項底下」的寫法，所以內容改了、標題沒變。

## Root Cause

改名的寫法不符合 Spectra 的格式，而 `spectra validate` 對不認得的改名段落不報錯。

## Proposed Solution

只做改名：把那條 requirement 的標題改成「A name that begins with a period and holds .renumber- stops every command」，內容不動。同名的測試函式跟著改名。

## Non-Goals

- 不改任何行為、訊息或其他條文。
- 不動 `plugins/`、flow-file 與 flow-skills 兩份規格。

## Success Criteria

- 封存後 `openspec/specs/flow-renumber/spec.md` 的那條 requirement 用新標題，其餘位元組不變。
- `swift test` 與 `python3 -m pytest tests/ -q` 全部通過；IDD 的規格連結檢查通過。

## Impact

- Affected specs: flow-renumber（一條 requirement 改名）
- Affected code:
  - Modified: tests/PropositionsKitTests/FlowWriteStepTests.swift
  - New: （無）
  - Removed: （無）
