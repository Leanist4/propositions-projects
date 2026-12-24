## Why

跨檔案稽核的程式比對要一個存在的程式目錄。沒有分析程式的稿件跑不了它，義務表用到它的兩列因此永遠是沒檢查（#64）。

## What Changes

- `prop-audit` 在執行之前先決定程式目錄。沒有任何分析程式的稿件，對自己建立的空目錄跑，並在回報裡寫明。
- 分析程式不是 Python 的稿件不算「沒有程式」：稽核只讀 `.py`，這部分回報成沒檢查。
- 義務表的說明文件改掉「剩下的限制」那一段。

## 決定與理由

- 不替義務表加「整篇稿件」的適用條件：空目錄的結果就是兩列要的答案，而且文件提到的程式符號仍會被報出來；標成不適用會漏掉它。

## Non-Goals

- 不改 `audit-code-manuscript.py` 與 `run-audit.sh`。
- 不讓稽核讀 Python 以外的程式。

## Impact

- Affected specs: manuscript-audit、article-obligations
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/skills/prop-audit/SKILL.md, plugins/propositions/docs/OBLIGATIONS.md, tests/PropositionsKitTests/CheckingSkillsTests.swift, tests/test_plugin_payload_tracked.py, CHANGELOG.md
  - Removed: (none)
