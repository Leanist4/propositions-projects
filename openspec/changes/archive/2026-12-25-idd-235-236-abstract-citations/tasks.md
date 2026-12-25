## 1. 摘要的引用

- [x] 1.1 `CiteOrderTests.swift`：摘要的引用、`--structure`、只有摘要的文章、不能用的結構檔、`--json`，以及兩筆預告加一筆警告的順序（A citation of a later proposition is reported as a warning、The command states its interface）；先看到失敗。
- [x] 1.2 [after: 1.1] `SectionPlacement.abstract`，接上 `CiteOrder`、`CommandRun`、`CLI`。驗證：`swift test`。

## 2. 義務表與文件

- [x] 2.1 `test_obligations_forward_citation_entry` 加上準則的三種例外與說明文件的例子，先看到失敗；再改 `obligations.yaml` 與 `OBLIGATIONS.md`（A check is named only when it is implemented）。驗證：`python3 -m pytest tests/test_plugin_payload_tracked.py -q`。
- [x] 2.2 [after: 1.2] `prop-validate`、`prop-write` 判讀結果的字句、CHANGELOG、`CLAUDE.md` 與 Swift 規則檔。驗證：兩套測試，並讀一次。
