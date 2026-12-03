## 1. 先寫會失敗的測試

- [ ] 1.1 在 `tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift` 為第 1–11、13 項各寫一個測試，並改寫與這些項目相反的既有斷言（`FlowSecondReadingTests.swift` 四處、`FlowPluginTests.swift` 五處），第 12 項改 `FlowPluginTests` 的範本紀錄測試（requirement「Reporting the state runs nothing and writes nothing」「Decisions, reader reports and approvals are kept beside the flow」「A flow is revised one version at a time」「Judging a flow belongs to prop-proofread and is done by agents that can only read」「A flow file is made of five kinds of line」「Ideas and positions carry identifiers that are never reused」）。驗證：在目前的文字上執行，失敗的正是這些測試，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [ ] 2.1 [after: 1.1] 格式文件 `plugins/flow/docs/FLOW.md`：id 表的註記、`Applied:` 欄位、更正的定義、`Read again in:` 的名稱、讀者報告一節的規則與例子表、最後一節的第一個條件（design「已給出的名稱算已占用；回應那一行的閱讀不是新名稱（第 2、3 項）」「格式文件不多說（第 5 項）」「其餘四項（第 7–10 項）」「主命題的改動是 `Applied:` 裡自己的一項（第 11 項）」）。規格的 delta 由腳本從主規格產生，涵蓋「下一步的情境與第一個成立的列一致（第 1 項）」與「規格寫出更正重讀的條件（第 4 項）」。驗證：第 2、3、5、7、11 項的測試通過，例子表與規格相同。
- [ ] 2.2 [after: 1.1] `flow-revise`（守門的回報、主命題的項目、名稱規則）、`flow-approve`（最後一列的說明）、`prop-proofread`（名稱規則、重算名稱、每個名稱跑一次、揭露句）、`flow-sentence-checker`（`cannot-tell 5` 的例子）（design「揭露句涵蓋每一個回覆；格式問題由檢查格式的 skill 回報（第 6 項）」「其餘四項（第 7–10 項）」）。驗證：第 3、6、8、9、10、11 項的測試通過，任務訊息那一句的整句比對仍通過。
- [ ] 2.3 [after: 1.1] `CHANGELOG.md` 的 `[Unreleased]` 分成三組，版本號不改（design「CHANGELOG 分三組（第 13 項）」）。驗證：第 13 項的測試通過。

## 3. 收尾

- [ ] 3.1 [after: 2.1, 2.2, 2.3] 第 12 項：在暫存的 clone 刪掉範本第一則的 `- Not applied, and why:`，新測試失敗。驗證：失敗的紀錄存在協調者的暫存目錄。
- [ ] 3.2 [after: 3.1] `swift test` 與 `python3 -m pytest tests/ -q` 全過；`spectra analyze` 與 `spectra validate` 沒有 Critical 與 Warning；commit 後封存，照 repo 的做法還原 `@trace` 區塊。驗證：`grep -rh '^<!-- @trace' openspec/specs | wc -l` 不少於 139；`spectra validate --specs` 通過。
