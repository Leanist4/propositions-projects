## Why

#190：flow 展開成稿件之後，作者逐句改稿；每改一句，flow 裡對應的位置就可能不再說同一件事。現在沒有 skill 負責把 flow 改回與稿件一致，也沒有檢查指出兩邊哪裡不一致。flow 是之後重排、盲讀、再次展開的依據，沒跟上的 flow 會在下一次展開時把改過的句子寫回舊的樣子。

維護者的原話：「記得改完文章也要回去改flow，flow和文章需要同步，這要開程issue, 和在plugin加入skill」。issue 的 Expected 有六點；這個 change 全部處理，下面每一條規則都是協調者照 issue 與 plugin 現行規則定的讀法，不是維護者在選項之間的選擇。

## What Changes

- 格式文件 `plugins/flow/docs/FLOW.md` 新增一節「The manuscript written from a flow」：
  - 標記：LaTeX 稿件在每個位置的文字前面放一行註解 `% flow: <position id>`（幾個位置排在一起時一行列出幾個 id），`% flow: end` 結束一段文字；一個標記的文字到下一個標記、下一個以分節指令開頭的行、或檔案結尾為止。其他格式要先定義自己的註解形式，在那之前 skill 不接受。
  - 不在任何標記文字裡的稿件行是 flow 沒有涵蓋的部分，比對時列出來，不略過。
  - 刻意的差異只有兩種（封閉列舉）：查核用的定位（flow 有、稿件不印），與排版的做法（幾個位置排成條列、表格、展示式或註腳）。前者記在 flow 本身，後者記在該節 `SOURCES.md` 的 `> note: typeset: …`。兩者都不算不一致。
  - 稿件與 flow 是否一致的判定報告存在 `readers/`，檔名 `v<version>-agreement-<first idea>-<last idea>-<integer>.md`，每個位置一行，結果是封閉列舉的七種之一，另有順序、標記問題與未涵蓋文字三種行。
  - 同步造成的修改屬於當前版本，記錄的方式與「立刻套用的意見」相同：`Author's words:` 引作者的同意，以及每個改到的位置在稿件裡的文字與它的位置；讀過順讀之後的修改照樣有 `Read again in:`。
- `flow` plugin 新增第五個 skill `flow:flow-sync`：讀判定報告，把每一處歸到封閉列舉的種類，向作者提出 flow 要怎麼改，作者同意後才寫入，依據記進 `DECISIONS.md`；說明同步之後核可不再成立、接下來用哪個 skill；列出 flow 沒有涵蓋的部分；稿件沒有標記時說它做不了、不猜。
- `propositions:prop-proofread` 新增第六個程序「稿件與 flow 的一致性檢查」，由只有 Read 工具的新 agent `propositions:flow-agreement-checker` 判定，報告存在 flow 的 `readers/`。判定與修改分開：判定在 `prop-proofread`，修改在 `flow:flow-sync`。
- 列出 skill 的每一處改成五個：`plugins/flow/docs/SKILLS.md`、`plugins/flow/README.md`、`plugins/propositions/docs/SKILLS.md`、根目錄的 `README.md`、`CLAUDE.md`、manifest 與 marketplace 的描述。
- 版本：`flow` 0.2.0、`propositions` 0.25.0，`CHANGELOG.md` 一節。

## Non-Goals

- 機械檢查（每個標記指到存在的位置、涵蓋範圍裡的每個位置剛好有一個標記、標記照 flow 的順序）不在這個 change：照 `swift-is-the-implementation-language` 要寫成 Swift 子命令，而 binary 還沒有發布的 0.9.0 也還沒有 skill 呼叫；另開 issue。
- 展開成稿件的那一步（#189）不在這裡。這裡只定標記與刻意差異的記錄方式，#189 要照這裡寫標記。
- `flow:flow-sync` 不寫稿件：要新增標記的地方列給作者。

## Capabilities

### New Capabilities

（無）

### Modified Capabilities

- `flow-file`：新增 requirement「A manuscript written from a flow marks the text of each position」。
- `flow-skills`：修改「The flow plugin ships one skill for each request」（五個 skill）；新增「The agreement of a manuscript with its flow is judged by prop-proofread」與「Syncing brings the flow into line with its manuscript after the author agrees」。
- `skill-division`：修改「A skill that judges does not fix」（六個程序）。
- `flow-renumber`：修改「The id rules of the flow format are not changed by these commands」，那一條原本釘住「四個 skill」；改成 skill 清單裡沒有呼叫這些子命令的 skill，例子改列五個。

## Impact

- Affected specs: `flow-file`、`flow-skills`、`skill-division`、`flow-renumber`
- Affected code: plugins/flow/docs/FLOW.md、plugins/flow/docs/SKILLS.md、plugins/flow/README.md、plugins/flow/.claude-plugin/plugin.json、plugins/flow/skills/flow-sync/SKILL.md（新）、plugins/propositions/skills/prop-proofread/SKILL.md、plugins/propositions/agents/flow-agreement-checker.md（新）、plugins/propositions/docs/SKILLS.md、plugins/propositions/README.md、plugins/propositions/.claude-plugin/plugin.json、.claude-plugin/marketplace.json、README.md、CLAUDE.md、CHANGELOG.md、tests/PropositionsKitTests/FlowSyncTests.swift（新）與既有的 FlowPluginCase.swift、FlowPluginTests.swift、FlowBoundaryTests.swift、CheckingSkillsTests.swift、OutlineSkillsTests.swift、FlowSecondReadingTests.swift、ReleaseDocumentsTests.swift
