## Why

檢查只在有問題時指名單位，通過時最多印一個數目，從輸出分不出「檢查過、沒有問題」與「沒有檢查到」（#68）。#47 逐支讀過程式，列出約 340 條沒有指名就略過的路徑。義務表要判斷一條檢查對一筆命題通過了沒有，就要知道它有沒有檢查那一筆。

維護者 2026-12-25 決定把 #68 分成五份。這個 change 是第一份：報告的格式，先用在已經是 Swift 的檢查。帳冊、結構附檔、驗證紀錄、覆蓋與程式比對四份隨各自的移植加上報告。

## What Changes

- 七個子命令多一個選項 `--report <檔>`：`cite-order`、`ledger-order`（只有 dry run）、`overlap`、`placement`、`placeholders`、`audit symbols`、`audit citations`。印出的內容與結束碼不變，另外寫一份 JSON：逐條規則列出檢查過的單位、檢查過而沒有東西要比的單位、略過的單位與原因，以及發現；還有用哪個模式跑、讀了哪些檔與每個檔的 SHA-256。
- 以整篇為單位的規則，單位是 `article`，另以 `scope` 說它讀了稿件的什麼。
- 只判斷了單位的一部分時（例如有一個檔沒有讀到、有一筆引用沒有比對），報告用一筆 `warning` 指名沒有判斷的部分，即使命令沒有印出它。
- 報告寫不出來時，結果照印，標準錯誤說明原因，以 2 結束。報告只取代舊的報告，不蓋掉命令讀的檔，也不蓋掉其他有內容的檔。
- 每個檔在一次執行裡只從磁碟讀一次，摘要值就是被判斷的那些位元組的。
- 文件 `plugins/propositions/docs/CHECK-REPORT.md` 說明格式；義務表的說明文件指到它。

## 決定與理由

- 命令讀不到檔而以 2 結束時，仍寫一份報告，每條規則記 `not_run` 與原因：否則同一個路徑上前一次的報告會被當成這一次的。
- `ledger-order --write` 不收 `--report`：寫入之後，報告裡的摘要值已經不是那份帳冊的。
- `audit citations` 的兩條規則 `R2`、`R2-bis` 分開報告，因為它們讀的範圍不同；義務表的 `audit:R2` 涵蓋兩條，不改。
- 同一行開始的兩筆命題分不出先後。`cite-order` 照舊不印，報告列為沒有比對。
- 已退役的命題列在略過，原因是已退役；它不是義務表的單位，不影響結果。

## Non-Goals

- 不改任何檢查的判準、印出的內容與結束碼。
- 不改 skill：`cli.lock` 鎖定的 0.8.1 沒有這個選項。
- 不算義務表的結果，那是 #71。
- 不替 Python 腳本加報告。

## Impact

- Affected specs: check-report (new), article-obligations
- Affected code:
  - New: Sources/PropositionsKit/CheckReport.swift, Sources/PropositionsKit/CheckReportFile.swift, Sources/PropositionsKit/FilesRead.swift, plugins/propositions/docs/CHECK-REPORT.md, tests/PropositionsKitTests/CheckReportTests.swift, tests/PropositionsKitTests/CheckReportFileTests.swift, tests/PropositionsKitTests/CheckReportCommandTests.swift
  - Modified: Sources/PropositionsKit/CLI.swift, Sources/PropositionsKit/CommandRun.swift, Sources/PropositionsKit/CiteOrder.swift, Sources/PropositionsKit/LedgerReader.swift, Sources/PropositionsKit/LedgerOrder.swift, Sources/PropositionsKit/Overlap.swift, Sources/PropositionsKit/ReviseLedger.swift, Sources/PropositionsKit/Revise.swift, Sources/PropositionsKit/SectionPlacement.swift, Sources/PropositionsKit/Placeholders.swift, Sources/PropositionsKit/AuditSource.swift, Sources/PropositionsKit/AuditRun.swift, Sources/PropositionsKit/AuditSymbols.swift, Sources/PropositionsKit/AuditCitations.swift, plugins/propositions/docs/OBLIGATIONS.md, README.md, CLAUDE.md, .claude/rules/swift-is-the-implementation-language.md, CHANGELOG.md
  - Removed: (none)
