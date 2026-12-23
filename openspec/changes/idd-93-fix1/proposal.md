## Why

第一輪審查指出：規格漏寫附檔的空白行，沒有說明摘要的限制，同一段對 JSON 的鍵說法矛盾；被放行的引用只給筆數（#93）。

前一個 change 的 proposal 說量過的 37 筆向後引用「全部是這兩種」。這句沒有根據：#45 寫明那 37 筆是不是預告還沒驗過。

## What Changes

- 文字輸出逐筆列出被放行的引用，一行一筆，開頭是 `ANNOUNCED cite-order:`。
- 規格寫明附檔的空白行、非空的 `prop_id`、JSON 的鍵與摘要的限制；義務表的說明跟上。

## Non-Goals

- 摘要的向後引用要不要放行（#235）。

## Impact

- Affected specs: citation-order, article-obligations
- Affected code:
  - New: (none)
  - Modified: Sources/PropositionsKit/CiteOrder.swift, Sources/PropositionsKit/Announcers.swift, tests/PropositionsKitTests/CiteOrderTests.swift, plugins/propositions/docs/OBLIGATIONS.md, CHANGELOG.md
  - Removed: (none)
