## Why

一筆驗證紀錄說不出它做了哪些檢查、讀的是哪個版本、誰讀的，也沒有地方記警告的判定（#62）。義務表的結果規則（#71）要靠這些事，`truth.not-refuted` 也因此是缺口。維護者 2026-12-25 定了三件事：紀錄只要能對照，不防偽造；新的紀錄明寫它取代哪一筆，沒寫就由不利的那一筆算數；兩支 Python 腳本可以先移植，下一次 binary 發布之後 skill 才改用。

## What Changes

- 移植兩支腳本：`propositions validate verification`（`validate-verification.py`）與 `propositions records proofread`（`proofread-to-verification.py`）。舊格式的輸入，兩邊的輸出逐位元組相同；差異的清單在規格裡。
- 紀錄的選填欄位：`read_at`、`reader`、`covers`、`inputs`、`judges`、`supersedes`、`concerns`。沒有這些欄位的紀錄仍然有效。
- 一筆紀錄的身分是它自己的摘要值（正規化的 JSON 的 SHA-256），所以舊的紀錄也指得到，不必補欄位。命題的摘要值是帳冊那一列去掉 `location`、`notes`、`cited_by_inferred`。
- 「哪一個判定算數」寫成 `PropositionsKit` 的一個函式：逐命題、逐方法、逐種閱讀。
- 驗證命令新增 `stale`、`same-model`、`not-refuted` 三種回報，以及 `--report`。`disagreement` 警告併進 `not-refuted`。
- 義務表的 `truth.not-refuted` 由缺口換成檢查 `records:not-refuted`；守衛的清單與說明文件一起改。
- 義務表的說明文件改掉「沒有檢查說得出它檢查了哪些單位」：五份移植都在原始碼裡，`--report` 說得出來，只差發布（#68 Expected 第 5 項）。不算任何結果，那是 #71。
- `docs/VERIFICATION.md`：新欄位、實證模式的 `supported`、上面的規則。

## Non-Goals

- 不防偽造：能改稿件 repo 的人本來就能改任何檔。
- 不做以整篇或一節為單位的紀錄（#70 第 2 項）。`prop_id` 是必填，舊的工具會把那筆判定算在它指名的命題上。等 skill 都改用 Swift 版之後，再讓 `prop_id` 在這種紀錄裡可以不寫。
- 不改 skill 的步驟：`cli.lock` 鎖定的 0.8.1 沒有這兩個命令。
- 結果規則本身（什麼時候算通過、每條檢查要哪些輸入）是 #71。

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `verification-records`: 新欄位、判定的規則、兩個 Swift 命令
- `article-obligations`: `truth.not-refuted` 有了檢查

## Impact

- Affected specs: verification-records, article-obligations
- Affected code:
  - New: Sources/PropositionsKit/VerificationRecords.swift, Sources/PropositionsKit/VerificationVerdicts.swift, Sources/PropositionsKit/VerificationCheck.swift, Sources/PropositionsKit/ProofreadRecords.swift, tests/PropositionsKitTests/VerificationCase.swift, tests/PropositionsKitTests/VerificationRecordsTests.swift, tests/PropositionsKitTests/VerificationParityTests.swift, tests/PropositionsKitTests/ProofreadRecordsTests.swift
  - Modified: Sources/PropositionsKit/CLI.swift, Sources/PropositionsKit/LedgerReader.swift, Sources/PropositionsKit/LedgerInput.swift, Sources/PropositionsKit/PythonText.swift, plugins/propositions/docs/CHECK-REPORT.md, plugins/propositions/docs/VERIFICATION.md, plugins/propositions/docs/OBLIGATIONS.md, plugins/propositions/catalog/obligations.yaml, plugins/propositions/skills/prop-proofread/SKILL.md, tests/test_plugin_payload_tracked.py, CLAUDE.md, .claude/rules/swift-is-the-implementation-language.md, CHANGELOG.md
  - Removed: (none)
