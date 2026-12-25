## 1. 清單

- [x] 1.1 `SkillPermissionsTests.swift`：每一份 SKILL.md 的 `allowed-tools` 沒有 `Write`、`Edit`、`Agent`，清單的各種寫法都讀得到；`FlowPluginCase`、`ConstructionSkillsTests` 與 `OutlineSkillsTests` 的預期清單跟上；先看到失敗（No skill lists a tool that writes files or starts an agent）。
- [x] 1.2 [after: 1.1] 改 17 個 SKILL.md 的 frontmatter。驗證：Swift 全套。

## 2. 說明

- [x] 2.1 `scripts-and-paths.md` 加「What runs without a question」，`OUTLINE.md`、`outline-actions.md` 指到它；CHANGELOG 的 Changed 寫明沒有人回答的執行會遇到什麼。驗證：讀一次，並跑兩套測試。
