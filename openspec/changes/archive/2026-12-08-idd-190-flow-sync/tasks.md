## 1. 先寫會失敗的測試

- [x] 1.1 新增 `FlowSyncTests.swift`，並把列出 flow skill、agent、程序與 task message 的既有測試改成五個 skill、三個 agent、六個程序（design「獨立的 skill，不是 flow-revise 的一種來源（Clarity Surface 3）」「判定歸 prop-proofread，由只能讀的 agent 判（Clarity Surface 2）」）；涵蓋 requirement「The flow plugin ships one skill for each request」、「Syncing brings the flow into line with its manuscript after the author agrees」、「The agreement of a manuscript with its flow is judged by prop-proofread」、「A manuscript written from a flow marks the text of each position」、「A skill that judges does not fix」、「The id rules of the flow format are not changed by these commands」。驗證：改文字之前，新的測試與改過的測試失敗，其餘測試通過。

## 2. 改文字

- [x] 2.1 [after: 1.1] `plugins/flow/docs/FLOW.md` 新增一節「The manuscript written from a flow」（design「標記先定在這裡，#189 照它寫（Clarity Surface 1）」）。驗證：格式文件的斷言通過。
- [x] 2.2 [after: 1.1] 新增 `plugins/flow/skills/flow-sync/SKILL.md`（design「獨立的 skill，不是 flow-revise 的一種來源（Clarity Surface 3）」「核可」）。驗證：flow-sync 的斷言與每個 flow skill 共用的斷言通過。
- [x] 2.3 [after: 1.1] `prop-proofread` 新增「The agreement check」，新增 agent `flow-agreement-checker`（design「判定歸 prop-proofread，由只能讀的 agent 判（Clarity Surface 2）」）。驗證：判定的斷言與 agent 的斷言通過。
- [x] 2.4 [after: 2.2, 2.3] 列出 skill 的文件、manifest、marketplace、版本與 `CHANGELOG.md`。驗證：根目錄文件、manifest drift 與 release 文件的斷言通過。

## 3. 收尾

- [x] 3.1 [after: 2.1, 2.2, 2.3, 2.4] `spectra validate` 與 `spectra analyze` 沒有 Critical；封存；`python3 -m pytest tests/` 與 `swift test` 全過；機械檢查另開 issue。
