## Problem

`check-extraction-coverage.py` 把 `\addcontentsline{toc}{section}{標題}` 報成 `UNCOVERED`（#214）。它只把章節標題重複到目錄，正文沒有多排任何字，作者卻每次都要手動接受。

## Root Cause

排除的結構是封閉的五類，這個指令與步驟標題都不在裡面。

## Proposed Solution

加第六類：`\addcontentsline` 與它的三個大括號引數。引數不足三個時不排除，後面的文字照舊檢查。

加第七類（維護者 2026-12-23 決定）：證明裡的步驟標題。整行只有 `\emph{…}` 或 `\textit{…}`、以句點或冒號結尾，而且是一段的開頭。它列在輸出的排除項目裡，作者看得到哪些行被排除。

## Non-Goals

- 證明以外獨立一行的強調文字，以及一句話中間自成一行的強調詞，照舊報 `UNCOVERED`。

## Impact

- Affected specs: proposition-extraction
- Affected code:
  - Modified: plugins/propositions/scripts/check-extraction-coverage.py, plugins/propositions/skills/prop-extract/SKILL.md, tests/test_check_extraction_coverage.py, CHANGELOG.md
