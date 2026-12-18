## 1. 測試（先寫、先看到失敗）

- [x] 1.1 在 `tests/PropositionsKitTests/FlowWritingOrderDocsTests.swift` 為 requirement "The flow README settles a draft's unsettled content before the first reading" 加一個判斷函式（一節裡要有 `within version 1` 與 `at once`、不得有 `in the next version`）、一個逐列測試（帶 `// spec-example: flow-skills / READMEs and when they settle unsettled content` 與 `// spectra-scenario: flow-skills / The README settles a draft's unsettled content within version 1 / READMEs and when they settle unsettled content`）與一個讀實際 README 的測試（只帶 Scenario 層級標記）；驗證：改 README 之前跑 `swift test --filter FlowWritingOrderDocsTests`，讀實際 README 的這個測試失敗（新測試在改動前失敗，符合預期），逐列測試通過。
- [x] 1.2 同一檔為 requirement "The openings of the flow README and of flow-approve give no single order" 加判斷函式（README 標題後第一段不得有 `before its sentences are written`、flow-approve 標題後第一段要有 `from a draft`）、一個逐列測試（帶 `// spec-example: flow-skills / opening paragraphs of the README and of flow-approve` 與對應的 Example 層級 `spectra-scenario` 標記）與一個讀實際檔案的測試（只帶 Scenario 層級標記）；驗證：`swift test --filter FlowWritingOrderDocsTests` 的逐列測試四列與實檔測試都通過（現行 README 與 flow-approve 的開頭已符合，這條守住的是將來改回單一順序）。

## 2. 說明與既有測試

- [x] 2.1 [after: 1.1] `plugins/flow/README.md` 的「When to lay out the flow first」一節依 #198 verify 第 1 輪報告第 1 至 5 列改寫：未定內容由作者在 flow 被讀之前、以 `flow:flow-revise` 作為版本 1 之內立即套用的修改定下來；第二種情況用 `flow:flow-revise` 修改、作者用 `flow:flow-approve` 核可之後才依 flow 修稿；第三種情況補上用 `propositions:prop-proofread` 照順序讀；候選句說兩個問題與已定判準都是候選、尚未檢驗，#152 檢驗兩個問題而不檢驗已定判準；第一、二種情況都說「such a reader」；驗證：1.1 的實檔測試轉為通過，既有 README 測試仍通過，加上協調者對照 `flow:flow-revise`（版本規則、第 3 與第 4 步）、`flow:flow-approve` 與 `docs/FLOW.md` 的逐句內容審查。
- [x] 2.2 既有三個讀實際檔案的測試（README、兩份描述、flow-approve）只留 Scenario 層級標記，Example 層級標記只留在逐列測試；`firstParagraphAfterTitle` 判斷空行時把換行也當空白；另加不帶標記的單項案例：技能名與 `not yet tested` 只出現在下一個 `##` 標題底下的 README、冒號前不同而都沒有舊說法的兩份描述、沒有冒號的描述、含 `draft` 卻以舊句開頭的 flow-approve 段落，各自要得到至少一個問題；驗證：`swift test --filter FlowWritingOrderDocsTests` 全部通過，且 `spectra coverage idd-198-fix1 --json` 的兩個新 Scenario 與兩個新 Example 都有標記。
- [x] 2.3 [after: 2.1] `CHANGELOG.md` 的 `## [Unreleased]` 中 #198 那一條補上之後加的內容（未定內容在版本 1 之內定下、第二種情況的核可、每條路都對照 ledger 與來源、Known limits 的 #189 與 #190），並列出 `flow-skills` 的兩條新 requirement；驗證：協調者內容審查，且 `FlowPluginTests` 的 root documents 測試仍通過。

## 3. 全套驗證

- [x] 3.1 [after: 1.2, 2.2, 2.3] 本機 CI 全綠：`python3 -m pytest tests/ -q` 與 `swift test` 都通過；驗證：兩個指令的結束碼都是 0。
