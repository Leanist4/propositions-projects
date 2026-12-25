## Why

讀 `\input` 樹的 Python 函式在去掉註解之前就判斷 verbatim 類環境，一行只判斷一次，而且任何一個這類環境的 `\end` 都會結束目前的環境。註解掉的 `%\begin{comment}`、同一行開始又結束的 `\begin{verbatim}x\end{verbatim}`，都讓後面的 `\input` 被略過，那些檔的命題因此算在稿件之外（#94）。章節涵蓋檢查（R15）用另一套寫法，環境裡的 `%` 也被當成註解。

## What Changes

- 一個函式回答「這一行在註解與環境之外的文字是什麼」，規則與 Swift 的 `LatexLine.scan` 相同；讀輸入樹與 R15 都用它。
- 規格寫明這些規則，以及兩個已知的限制。

## Non-Goals

- 不在 Python 加 `\verb`、`minted`、巨集定義或條件式的辨識（那是新行為，等驗證器移植成 Swift）。
- 不改寫死的環境清單。

## Impact

- Affected specs: multifile-manuscript-support
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/scripts/_lib/latex_env_parser.py, plugins/propositions/scripts/validate-propositions.py, tests/test_multifile_support.py, tests/test_r15_multifile_coverage.py, CHANGELOG.md
  - Removed: (none)
