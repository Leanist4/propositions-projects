## Why

第 1 輪驗證指出，寫下的結果說明比程式比對實際做的多，而且沒讀到的程式會變成假的發現（#64）。

## What Changes

- 規格與文件寫明程式比對認哪些名稱、不讀哪些資料夾、label 與 key 怎麼報。
- 程式目錄的情形改成五種：加上程式分在幾個目錄，並把 notebook 算進「沒有讀到的程式」。
- 文件提到、而在沒讀到的程式裡有定義的名稱，不算發現。
- 義務表的守衛檢查說明文件的兩句新陳述。

## Non-Goals

- 不改 `audit-code-manuscript.py`；它既有的兩個問題是 #225 與 #226。

## Impact

- Affected specs: manuscript-audit、article-obligations
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/skills/prop-audit/SKILL.md, plugins/propositions/docs/OBLIGATIONS.md, tests/PropositionsKitTests/CheckingSkillsTests.swift, tests/test_plugin_payload_tracked.py, CHANGELOG.md
  - Removed: (none)
