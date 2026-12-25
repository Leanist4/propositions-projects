## Why

`allowed-tools` 讓啟動 skill 的那一輪不必詢問就能用列出的工具，不限制任何工具。這個 repo 有 17 個 skill 列了 `Write`、`Edit` 或 `Agent`，而同一輪會讀稿件與別人寫的檔；藏在裡面的指示被照做一次時，寫檔不會先問作者（#85）。

## What Changes

- 所有 plugin 的 SKILL.md 從 `allowed-tools` 拿掉 `Write`、`Edit`、`Agent`，留下 `Bash` 與其他工具。
- `docs/skill-setup/scripts-and-paths.md` 加一節，寫明 `allowed-tools` 只省去詢問、不限制工具，以及 `Bash` 本身能寫檔。`OUTLINE.md` 與 `outline-actions.md` 指到這一節。
- 一個測試檢查每一份 SKILL.md。

## 決定與理由

維護者 2026-12-25 同意 #85 診斷的建議：

- 寫檔在一次執行裡次數少，多半緊接在確認之後，多問幾次的代價小。
- `Bash` 幾乎每一步都要用。全部拿掉會多出幾十次詢問，使用者會改成全部允許，反而更不安全。
- 這只是縮小範圍，不是擋住：`Bash` 指令能寫檔，說明文件照實寫。

實作時查了官方文件（2026-12-25）：

- 啟動 agent 在預設的權限模式下本來就不詢問，所以拿掉 `Agent` 多半不會多出詢問。
- `claude -p` 這種沒有人回答的執行，要詢問的呼叫會被拒絕，不會停下來等。CHANGELOG 與說明寫明要先在權限設定允許 `Write` 與 `Edit`。

共用的說明放在 `scripts-and-paths.md`：`docs/SKILLS.md` 沒有 skill 指到，這一份有七個 skill 會先讀。

## Non-Goals

- 不用路徑樣式限縮範圍：那要先在會詢問的權限模式下實測。
- 不拿掉 `Bash`、`Skill`、`WebFetch` 等其他工具。
- 不改任何 skill 的步驟。

## Impact

- Affected specs: skill-division
- Affected code:
  - New: tests/PropositionsKitTests/SkillPermissionsTests.swift
  - Modified: plugins/propositions/skills/（12 個 SKILL.md）, plugins/flow/skills/（4 個 SKILL.md）, plugins/cite-check/skills/cite-check/SKILL.md, plugins/propositions/docs/OUTLINE.md, plugins/propositions/docs/skill-setup/README.md, plugins/propositions/docs/skill-setup/outline-actions.md, plugins/propositions/docs/skill-setup/scripts-and-paths.md, tests/PropositionsKitTests/ConstructionSkillsTests.swift, tests/PropositionsKitTests/FlowPluginCase.swift, tests/PropositionsKitTests/OutlineSkillsTests.swift, CHANGELOG.md
  - Removed: (none)
