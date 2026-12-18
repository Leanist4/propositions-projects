## Why

flow plugin 的說明只寫一種寫作順序：整份 flow 核可之後才寫句子。這個說法出現在 `plugins/flow/README.md` 開頭的段落、`plugins/flow/.claude-plugin/plugin.json` 與 `.claude-plugin/marketplace.json` 的 `flow` 描述，以及 `plugins/flow/skills/flow-approve/SKILL.md` 開頭那一句。

作者在 Leanist4/propositions-projects#197 決定依情況：內容已定、順序還沒有人照順序讀過時，可以先有稿件（一次產出或既有稿件），再從稿件排出 flow、照順序讀、修改；內容還沒定時，照舊先排整篇 flow、核可後才寫句子。`flow:flow-draft` 本來就接受既有稿件當底稿，#142 的試行與 #189 的展開實際走的也是這條路，但說明沒有寫到（#198）。

## What Changes

- `plugins/flow/README.md`：新增一節（英文）說明什麼時候先排 flow、什麼時候可以先有稿件再排 flow。列三種情況與各自的走法；先有稿件那條路點名 `flow:flow-draft`（以稿件為底稿）、`propositions:prop-proofread`（照順序讀）、`flow:flow-revise`（修改）。寫出判準：從稿件排出的 flow 裡標 `author to decide` 的位置，以及 `flow:flow-draft` 列給作者的 "a claim with no support given"，就是還沒定的內容；兩者都沒有才算已定。標明這是候選規則、尚未檢驗（檢驗排在 #152）。寫明不論哪條路，稿件都要對照 ledger 與來源，檢查有沒有它們沒提供的結果、數字或引用。開頭那段改成不與新一節矛盾。Known limits 補一句：把 flow 展開成稿件（#189）、稿件改了之後讓 flow 跟上（#190），目前都沒有 skill。
- `plugins/flow/docs/SKILLS.md`：加一句指向 README 的新一節。
- `plugins/flow/.claude-plugin/plugin.json` 與 `.claude-plugin/marketplace.json`：`flow` 描述第一個冒號之前的那一句改成同一句，不說 flow 一律先於句子。
- `plugins/flow/skills/flow-approve/SKILL.md`：開頭那一句改成涵蓋從稿件排出的 flow；skill 的步驟、檢查與輸出不變。
- `CHANGELOG.md`：`## [Unreleased]` 記一筆。
- `flow-skills` 規格新增一條 requirement，要求上面三件說明的事，每件一個 Example 與一個 Swift 測試。

## Non-Goals

- 不改任何 skill 的步驟、檢查、輸出或寫入的檔案；`flow-approve` 只改開頭那一句敘述。
- 判準的確切文字不寫成 requirement：它是候選規則，#152 檢驗之後可能調整，調整時只改 README。requirement 只要求 README 有這一節、點名三個 skill、標明未經檢驗。
- 不改 `openspec/specs/flow-skills/spec.md` 的 Purpose：Spectra 對既有 capability 的 delta 不含 Purpose 段，這個 change 改不到它。封存後 Purpose 第一句仍是 "An author plans an article as a flow before its sentences are written"，與新的 requirement 並存；要改它需要另外處理，不在這裡手改主規格。
- 不升 `flow` 或 `propositions` 的版本號；照 `docs/RELEASE-FLOW.md` 在發布時處理。
- 不新增把 flow 展開成稿件、把稿件同步回 flow 的 skill（#189、#190）。
- 不改 `plugins/propositions/docs/OUTLINE.md`：它講的是綱要（outline），不是 flow。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-skills`: 新增一條 requirement：flow plugin 的說明寫出兩種寫作順序，兩份描述一致且不說 flow 一律先於句子，`flow-approve` 開頭那一句涵蓋從稿件排出的 flow。

## Impact

- `plugins/flow/README.md`
- `plugins/flow/docs/SKILLS.md`
- `plugins/flow/.claude-plugin/plugin.json`
- `.claude-plugin/marketplace.json`
- `plugins/flow/skills/flow-approve/SKILL.md`
- `CHANGELOG.md`
- `openspec/specs/flow-skills/spec.md`（封存時加入新的 requirement）
- `tests/PropositionsKitTests/` 底下新增一個 Swift 測試檔
