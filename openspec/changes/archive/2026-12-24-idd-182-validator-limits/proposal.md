## Why

規格照實記下的三個驗證器行為會讓結果出錯：週日期通過檢查、不是物件的帳冊行以 traceback 結束、不認得的長標記被略過（#182）。

## What Changes

- 日期只收 `YYYY-MM-DD`。
- 帳冊裡不是物件的行一律以 2 結束。
- 標記不論長度，不是四種之一就停下。
- `tschema-check` 的兩處說明改成驗證器的實際行為。

## Non-Goals

- 第 4、5 項（最後一行的分母、分類的計數）維持不變，理由在 issue 的 Diagnosis。

## Impact

- Affected specs: verification-records
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/scripts/validate-verification.py, plugins/propositions/scripts/proofread-to-verification.py, plugins/propositions/scripts/validate-propositions.py, plugins/tschema-check/skills/tschema-check/SKILL.md, plugins/tschema-check/docs/SCHEMA.md, tests/test_verification_records.py, CHANGELOG.md
  - Removed: (none)
