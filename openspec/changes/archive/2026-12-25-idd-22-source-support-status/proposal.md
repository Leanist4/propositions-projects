## Why

`tschema-check` 的 `source_support` 四級和驗證紀錄的 `status` 怎麼對應沒有定（#22）。維護者 2026-12-25 決定了對應。

## What Changes

- `attested` 與 `doc` 都對到 `supported`，兩者的差別留在 `evidence_ref` 與 `notes`；`inferred` 對到 `partial`；`unsupported` 對到 `unresolved`，因為來源沒有說不等於已證明為假。
- 對應寫進 `docs/VERIFICATION.md` 與 tschema-check 的 `docs/SCHEMA.md`。

## Non-Goals

- 不做匯出工具。驗證紀錄以帳冊的完整 id 指名命題，`tschema.jsonl` 的陳述沒有這個 id：它的 `id` 是陳述自己的，`text` 與 `location` 屬於受檢文件。以文字比對會把判定交給別的命題（#12 證實過三次）。陳述將來多一個指到帳冊命題的欄位時，再做匯出。

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `verification-records`: `source_support` 對到的 `status`

## Impact

- Affected specs: verification-records
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/docs/VERIFICATION.md, plugins/tschema-check/docs/SCHEMA.md, tests/PropositionsKitTests/VerificationRecordsTests.swift, CHANGELOG.md
  - Removed: (none)
