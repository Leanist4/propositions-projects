## 1. 先寫會失敗的測試

- [x] 1.1 新增 `FlowMainFindingsTests.swift`，並調整 `FlowSecondReadingTests.swift`、`FlowPluginTests.swift`、`FlowSecondReadingFix1Tests.swift` 釘住的舊句。驗證：在目前的文字上執行，失敗的是新測試與改過的斷言，紀錄存在協調者的暫存目錄。

## 2. 改文字

- [x] 2.1 [after: 1.1] 格式文件與 `docs/SKILLS.md`（design「B1：`Releases:` 行」「B2：第 1 版」「B10、B11：標題與項目」「B12：一份更正清單」「B13：條件的字到哪裡」「B17、B18」）。驗證：B1、B2、B10–B13、B17 的測試通過。
- [x] 2.2 [after: 1.1] 四個 flow skill（design「B4、B7、B8：`flow-status` 與 `flow-approve`」「B5、B6：回覆格式與範圍定案」）。驗證：B4–B8 的測試通過。
- [x] 2.3 [after: 1.1] `prop-proofread`、`prop-annotate`、`article-state.md`（design「B3：沒有 idea 的部分」「B9：報告完成的判準」「B14：`prop-annotate` 的路徑」）。驗證：B3、B9、B14、B18 的測試通過。
- [x] 2.4 [after: 1.1] 規格 delta 由腳本產生（design「B15：沒有例子的情境」），requirement：「Ideas and positions carry identifiers that are never reused」、「A position has one of nine roles」、「Every idea states one point」、「Decisions, reader reports and approvals are kept beside the flow」、「The format is written in one document」、「What no command checks is said in the output」、「Drafting keeps every claim of the base text」、「Judging a flow belongs to prop-proofread and is done by agents that can only read」、「A flow is revised one version at a time」、「Only the author's statement in the current message approves a flow」、「Reporting the state runs nothing and writes nothing」、「Each construction request is its own skill」。驗證：B15 與規格的測試通過。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2, 2.3, 2.4] 兩套測試全過；analyze 與 validate 沒有 Critical 與 Warning；封存；restore.py；區塊不少於 139；`validate --specs` 通過。
