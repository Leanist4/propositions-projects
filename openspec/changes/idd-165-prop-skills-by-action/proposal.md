## Summary

把 `propositions` plugin 的九個 skill 重新劃分成十八個，一個 skill 只做一件使用者會開口要的事，名稱照 Practice 9 的語法一次定完（PsychQuantHsu/propositions-projects#165）。

## Motivation

現在的名稱是照「碰哪個東西」或沿用歷史取的，一個名稱底下常有好幾種動作：`prop-construct` 有五種模式（兩種只讀、三種寫檔），`prop-outline` 有六個動作，`prop-ledger` 有四個操作，`prop-analyze` 既報狀態又執行。使用者看名稱分不出該用哪一個，新的檢查也沒有明顯的去處（#164 的 flow 逐句檢查就是這樣提出來的）。檢查其實有兩種：由腳本判定的，與讀過之後由模型或唯讀 agent 判定的，`proofread`、`audit`、`check` 三個字卻跨在兩種上面。`validate-verification.py` 沒有任何 skill 會跑。

作者在 #165 的討論裡定了判準（PsychQuantAgent/claude-code-logos#45）：一個 skill 只做一種動作；動作同不同，看使用者要做的事，以人的角度判斷；前置步驟算不同的動作；判定與修正分開。

## Proposed Solution

十八個 skill，各對應一句人會說的話。名稱由作者採用（#165 決定留言 7330821620）。

| 名稱 | 一句話 | 取代 |
|---|---|---|
| `prop-onboard` | 這份稿件要開始用 propositions | `prop-ledger` 的 Operation D |
| `prop-extract` | 把這一段拆成命題 | 名稱不變；Revision mode 移出 |
| `prop-sync` | 稿件改過了，讓 ledger 跟上 | `prop-extract` 的 Revision mode、`prop-ledger` 的 Operation B |
| `prop-validate` | 檢查這些檔案有沒有壞 | `prop-ledger` 的 Operation A 與引用方向；結構、綱要、驗證紀錄的驗證器 |
| `prop-audit` | 投稿前把整份稿件稽核一遍 | `prop-manuscript-audit` |
| `prop-proofread` | 逐筆審這一節或這份綱要；只判定、留紀錄 | 名稱不變；Step 5 移出；加上綱要的前提檢查與可讀性掃讀 |
| `prop-fix` | 把審出來的問題修掉 | `prop-proofread` 的 Step 5 |
| `prop-clarify` | 這段很難讀，幫我改 | `prop-clarity-audit` 的 Reactive 與「整理」 |
| `prop-annotate` | 標註這份稿件句子之間的關係 | `prop-construct` 的 annotate、`prop-construct-batch` |
| `prop-structure` | 這一段的句子是怎麼接的 | `prop-construct` 的 explain |
| `prop-next` | 下一句該寫什麼 | `prop-construct` 的 next |
| `prop-write` | 把下一段寫出來 | `prop-construct` 的 write |
| `prop-reorganize` | 照核可的綱要把整份重寫 | `prop-construct` 的 reorganize |
| `prop-outline-draft` | 擬一份綱要 | `prop-outline` 的 derive、draft |
| `prop-outline-revise` | 改綱要 | `prop-outline` 的 revise |
| `prop-approve` | 這份綱要我同意了 | `prop-outline` 的 approve |
| `prop-status` | 這份稿件現在到哪一步 | `prop-analyze` 的判定狀態與讀出、`prop-outline` 的 status |
| `prop-all` | 替我把下一步跑完 | `prop-analyze` 的執行 |

**BREAKING**：七個名稱消失，不留轉接：`prop-ledger`、`prop-construct`、`prop-construct-batch`、`prop-outline`、`prop-analyze`、`prop-clarity-audit`、`prop-manuscript-audit`。CHANGELOG 列出舊名（含模式）對新名的對照表。

其他內容：

- 只在別的操作裡被呼叫的檢查（核可前的前提檢查、寫一段之前的閘門、段落寫完後的要點核對）不成為 skill，留在腳本與 agent 層。
- 行為會變的三處：`prop-proofread` 走完不再接著修；可讀性的整節掃讀從「掃完就改」變成掃讀歸 `prop-proofread`、改寫歸 `prop-fix`；報狀態與執行分成 `prop-status` 與 `prop-all`。
- `prop-validate` 開始跑驗證紀錄的驗證器（義務表的 `records:V1`–`V6`），現在沒有 skill 跑它。
- 另做一張「對象 × 動作」的對照表當文件，讓人從對象（ledger、結構、綱要、稿件）查到 skill；`prop-status` 是從稿件出發的唯一入口。
- 併入 #166 的十處與現況不符的句子。

規格的處理方式（協調者的設計，請作者過目）：

- 條文若點名了會消失的 skill，或用 `Operation A`–`D` 稱呼操作，逐條改寫。
- `article-analysis`、`article-construction`、`article-outline` 三份規格把整個能力綁在一個 skill 上，條文多半只說「the skill」「write mode」「derive」。這些條文不逐條改寫，各加一條 requirement，把每個模式、每個動作對到新的 skill。規格裡的 mode 與 action 這些字因此留著，當作那幾個請求的名稱。
- 新增一份規格 `skill-division`，寫明十八個 skill、消失的名稱、判定與修正分開、報狀態與執行分開、對照表。

## Non-Goals (optional)

- flow 的 plugin（`flow-`，依賴 `propositions`）：作者決定要做，另寫一個 change，排在這個之後。flow 的 skill 怎麼用到 `propositions` 的工具也在那裡定。
- #164 的 flow 逐句檢查：它是 `prop-proofread` 之後要加的一組檢查項，連同新的判定紀錄格式，不在這次。這次 `prop-proofread` 只接手現有的三套程序，各自的輸出照舊。
- CLI 子命令（`propositions revise`、`write`、`outline`、`audit` 等）的分組與名稱不動。
- 驗證紀錄的 `method` 詞彙、`.proofread/` 目錄名、義務表的 check id 不動。
- 把規格裡的 mode、action 字眼全面改寫成 skill 名稱。

## Alternatives Considered (optional)

- **只重劃檢查這一族**：改動小，但 `prop-construct` 的五種模式與名詞形的名稱都留著，之後還要再整批改一次。作者選了全部重劃。
- **依對象分，動作當成模式**：skill 少，但名稱是名詞，還原不出動作。作者定了「動作不一樣的該當不一樣的」之後不成立。
- **每個對象一個 plugin**：作者只對 flow 採用（另一個 change）。ledger、結構、綱要、稿件共用同一本 ledger 與同一張義務表，留在 `propositions`。
- **留舊名稱當轉接**：作者決定不留，與上次整批改名（#123）相同。
- **規格逐條把 the skill 改成新名稱**：三份規格裡提到 the skill 或模式字的條文有 35 條、約 1,600 行（逐條掃描量到的），都要整塊重寫，錯一個字就改掉規範內容。改用一條對應的 requirement，風險小得多；代價是規格的用字與 skill 名稱不完全一致。

## Impact

- Affected specs:
  - New: `skill-division`
  - Modified: `article-analysis`、`article-construction`、`article-obligations`、`article-outline`、`citation-order`、`manuscript-onboarding`、`multifile-manuscript-support`、`proposition-extraction`
  - Purpose 段落要直接改（不經 delta）：`article-analysis`、`article-construction`、`article-outline`、`location-refresh`
- Affected code:
  - Modified:
    - plugins/propositions/skills/prop-extract/SKILL.md
    - plugins/propositions/skills/prop-proofread/SKILL.md
    - plugins/propositions/agents/outline-checker.md
    - plugins/propositions/agents/outline-point-reader.md
    - plugins/propositions/README.md
    - plugins/propositions/docs/OUTLINE.md
    - plugins/propositions/docs/PLAYBOOK.md
    - plugins/propositions/docs/STRUCTURE.md
    - plugins/propositions/templates/ledger/README.md
    - plugins/propositions/templates/ledger/_smoke_tests/README.md
    - plugins/propositions/scripts/validate-propositions.py
    - plugins/propositions/scripts/check-extraction-coverage.py
    - plugins/propositions/.claude-plugin/plugin.json
    - .claude-plugin/marketplace.json
    - .claude/rules/swift-is-the-implementation-language.md
    - README.md
    - CLAUDE.md
    - tests/test_plugin_payload_tracked.py
    - tests/test_structure_links.py
    - tests/test_validate_structure.py
    - tests/test_check_extraction_coverage.py
    - tests/test_multifile_support.py
    - tests/test_validate_propositions.py
    - tests/PropositionsKitTests/FetchHookTests.swift
    - openspec/specs/article-analysis/spec.md
    - openspec/specs/article-construction/spec.md
    - openspec/specs/article-outline/spec.md
    - openspec/specs/location-refresh/spec.md
  - New:
    - plugins/propositions/skills/prop-onboard/SKILL.md
    - plugins/propositions/skills/prop-sync/SKILL.md
    - plugins/propositions/skills/prop-validate/SKILL.md
    - plugins/propositions/skills/prop-audit/SKILL.md
    - plugins/propositions/skills/prop-fix/SKILL.md
    - plugins/propositions/skills/prop-clarify/SKILL.md
    - plugins/propositions/skills/prop-annotate/SKILL.md
    - plugins/propositions/skills/prop-structure/SKILL.md
    - plugins/propositions/skills/prop-next/SKILL.md
    - plugins/propositions/skills/prop-write/SKILL.md
    - plugins/propositions/skills/prop-reorganize/SKILL.md
    - plugins/propositions/skills/prop-outline-draft/SKILL.md
    - plugins/propositions/skills/prop-outline-revise/SKILL.md
    - plugins/propositions/skills/prop-approve/SKILL.md
    - plugins/propositions/skills/prop-status/SKILL.md
    - plugins/propositions/skills/prop-all/SKILL.md
    - plugins/propositions/docs/skill-setup/
    - plugins/propositions/docs/SKILLS.md
    - plugins/propositions/docs/vocabulary.md
    - tests/PropositionsKitTests/SkillDivisionTests.swift
    - tests/PropositionsKitTests/SkillDivisionCase.swift
    - tests/PropositionsKitTests/LedgerSkillsTests.swift
    - CHANGELOG.md
  - Removed:
    - plugins/propositions/skills/prop-ledger/
    - plugins/propositions/skills/prop-construct/
    - plugins/propositions/skills/prop-construct-batch/
    - plugins/propositions/skills/prop-outline/
    - plugins/propositions/skills/prop-analyze/
    - plugins/propositions/skills/prop-clarity-audit/
    - plugins/propositions/skills/prop-manuscript-audit/
