## Why

flow 的位置 id 是穩定的：位置改寫、搬到別的 idea 都不換 id。改過幾版之後，同一個 idea 底下的編號會往回跳，作者讀到的順序和編號對不起來。#184 決定把 id 重新排成閱讀順序，機械的部分做成 `propositions` 的子命令；一份實際使用中的 flow 有一千多個位置，對照表與「除了 id 之外逐字相同」的檢查不能靠模型讀檔做。

`docs/RELEASE-FLOW.md` 規定 skill 不能比它呼叫的 binary 早上線，所以這個 change 只做子命令（#185），skill 與格式文件留在 #184 的第二段。

## What Changes

- 新增子命令 `propositions flow renumber <directory> [--write] [--all]`：照格式文件讀 `FLOW.md` 與 `SOURCES.md`，有格式問題就逐項列出並拒絕；算出新 id；列出每個 idea 裡不照順序的位置；列出 id 欄以外提到會改掉的 id 的行；回報 flow 是否處於核准狀態。預設不寫檔。`--write` 只在核准狀態下寫：兩個檔只換 id 欄、`SOURCES.md` 的版本行加一，另寫對照檔 `RENUMBER_v<新版本>.tsv`。
- 新增子命令 `propositions flow renumber-check <directory>`：把兩個檔照最新的對照檔換回舊 id 與前一個版本，算出的 SHA-256 要等於 `APPROVALS.md` 裡前一版的某一筆核准紀錄。
- 新增子命令 `propositions flow id <directory> <position id> [--from-version <v>]`：舊紀錄裡的 id 與現在的 id 互查，經過幾次重新編號也能一路對過去。
- PropositionsKit 新增讀 flow 檔的型別，三個子命令共用。
- binary 版本改成 0.9.0。發布是維護者的動作，不在這個 change。
- 根目錄 `CLAUDE.md` 的 Compatibility 段與 `.claude/rules/swift-is-the-implementation-language.md` 的現況段補上這三個子命令。

沒有 **BREAKING** 的改動：既有子命令的引數、輸出與結束碼都不變。

既有的兩份 flow 規格（flow-file 與 flow-skills）在這個 change 不修改：「id 不重複使用」「前綴不變」、skill 清單與「no executable code」幾條，在 #184 的第二段才改。這個 change 合併後、那一段完成前，沒有 skill 呼叫這些子命令。

## Non-Goals (optional)

（寫在 design.md 的 Goals / Non-Goals。）

## Capabilities

### New Capabilities

- `flow-renumber`: `propositions` 的三個子命令：重新編號 flow 的位置 id、證明重新編號只改了 id、在新舊 id 之間互查；以及它們怎麼讀 flow 目錄裡的檔。

### Modified Capabilities

（無）

## Impact

- 新增的程式：Sources/PropositionsKit/FlowFile.swift、Sources/PropositionsKit/FlowRenumber.swift、Sources/PropositionsKit/FlowRenumberCheck.swift、Sources/PropositionsKit/FlowID.swift、Sources/PropositionsKit/FlowRun.swift
- 修改的程式：Sources/PropositionsKit/CLI.swift（根指令加 `flow`、分派與 help）、Sources/PropositionsKit/Version.swift
- 新增的測試：tests/PropositionsKitTests/FlowRenumberCase.swift、tests/PropositionsKitTests/FlowFormatTests.swift、tests/PropositionsKitTests/FlowRenumberTests.swift、tests/PropositionsKitTests/FlowRenumberWriteTests.swift、tests/PropositionsKitTests/FlowRenumberCheckTests.swift、tests/PropositionsKitTests/FlowIDTests.swift、tests/PropositionsKitTests/FlowCommandTests.swift
- 修改的文件：CLAUDE.md、.claude/rules/swift-is-the-implementation-language.md
- 新增的規格：openspec/specs/flow-renumber/spec.md（封存時）
- 不改：plugins/ 底下的任何檔、openspec/specs/flow-file/spec.md、openspec/specs/flow-skills/spec.md、plugins/propositions/hooks/cli.lock
- 相依：不新增套件；SHA-256 用既有的 CryptoKit
