## Why

第一輪審查指出：Python 不認得 `\verb` 與 `\url` 裡引用的文字，也不分辨 `\\` 後面的字。上一個修正讓這兩件事變得更糟：引用的 `\begin{comment}` 會讓檔案其餘的 `\input` 安靜地略過，`\url` 裡的 `%` 會讓同一行的環境開頭看不到（#94）。測試說與 Swift 同案例，其實少抄了會失敗的幾個。

## What Changes

- Python 照 Swift 的規則：先遮掉引用的文字；`\\` 後面的字不是指令；環境清單加上 `BVerbatim` 與 `minted`；同一行有不支援的引入指令時，其他 `\input` 照讀。
- 兩邊讀同一份案例檔 `tests/fixtures/input-tree-cases.json`。
- R15 認得同一行環境之後的 `\section`。
- 規格列出剩下的差異與限制。

## Non-Goals

- 巨集定義與條件式裡的 `\input`：兩邊都照讀，維持不變。
- 不改 Swift 的規則。

## Impact

- Affected specs: multifile-manuscript-support, citation-order
- Affected code:
  - New: tests/fixtures/input-tree-cases.json
  - Modified: plugins/propositions/scripts/_lib/latex_env_parser.py, plugins/propositions/scripts/validate-propositions.py, Sources/PropositionsKit/ReadingOrder.swift, tests/test_multifile_support.py, tests/test_r15_multifile_coverage.py, tests/PropositionsKitTests/ReadingOrderTests.swift, CHANGELOG.md
  - Removed: (none)
