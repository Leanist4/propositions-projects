## 1. 測試（先寫、先看到失敗）

- [x] 1.1 新增 Swift 測試檔 `tests/PropositionsKitTests/FlowWritingOrderDocsTests.swift`，對 requirement "The flow documentation describes both orders of writing" 的三個 Scenario 各寫一個測試，分別帶標記 `// spec-example: flow-skills / READMEs and whether they describe both orders`、`// spec-example: flow-skills / descriptions of the flow plugin`、`// spec-example: flow-skills / opening paragraphs of flow-approve`；驗證：改說明之前跑 `swift test --filter FlowWritingOrderDocsTests`，三個測試都失敗（新測試在改動前失敗，符合預期）。

## 2. 說明文件

- [x] 2.1 [after: 1.1] `plugins/flow/README.md` 有一節 `## When to lay out the flow first`（英文），列三種情況與走法，先有稿件那條路點名 `flow:flow-draft`、`propositions:prop-proofread`、`flow:flow-revise`，寫出判準（`author to decide` 的位置與 `flow:flow-draft` 列出的 "a claim with no support given"）並標明 `not yet tested`，寫明稿件要對照 ledger 與來源；開頭段落不再說整份 flow 一律在句子之前核可；Known limits 多一句：展開成稿件（#189）與稿件同步回 flow（#190）沒有 skill；驗證：`swift test --filter FlowWritingOrderDocsTests` 的 README 測試通過，加上協調者內容審查（判準與 `flow-draft` 第 5 步的寫法一致、沒有提到 theorem cards）。
- [x] 2.2 [after: 2.1] `plugins/flow/docs/SKILLS.md` 多一句，告訴讀者要決定先排 flow 還是先有稿件時讀 README 的 `When to lay out the flow first`；驗證：協調者內容審查（指向的節名與 README 的標題逐字相同）。
- [x] 2.3 [after: 1.1] `plugins/flow/.claude-plugin/plugin.json` 與 `.claude-plugin/marketplace.json` 的 `flow` 描述，第一個冒號之前是同一句，且都不含 `before its sentences are written`；冒號之後各自原本的內容不變；驗證：描述的測試通過，且 `jq . plugins/flow/.claude-plugin/plugin.json` 與 `jq . .claude-plugin/marketplace.json` 都讀得出有效 JSON。
- [ ] 2.4 [after: 1.1] `plugins/flow/skills/flow-approve/SKILL.md` 標題後第一段改成涵蓋從稿件排出的 flow（含 `draft` 一字），其餘步驟、檢查與輸出的文字不變；驗證：flow-approve 的測試通過，且既有讀這個檔的測試（例如 `Round5ReaderTests`）仍通過。
- [ ] 2.5 [after: 2.1, 2.3, 2.4] `CHANGELOG.md` 的 `## [Unreleased]` 記一筆這次的說明修改（#198）；驗證：協調者內容審查，且 `FlowPluginTests` 的 root documents 測試仍通過。

## 3. 全套驗證

- [ ] 3.1 [after: 2.2, 2.5] 本機 CI 全綠：`python3 -m pytest tests/ -q` 與 `swift test` 都通過；驗證：兩個指令的結束碼都是 0。
