## Context

`propositions` plugin 現在有九個 skill 與兩個 agent。盤點以操作為單位（#165 的診斷留言）：`prop-ledger` 有四個操作，`prop-extract` 有抽取與 Revision mode，`prop-proofread` 有兩種模式、走查與 Step 5 的修正，`prop-clarity-audit` 有三種用法，`prop-manuscript-audit` 有三步，`prop-outline` 有六個動作，`prop-construct` 有五種模式，`prop-construct-batch` 有分批與只補 moves 兩條路，`prop-analyze` 判定狀態並執行。作者在討論裡定了判準與十八個 skill 的分工與名稱（proposal 的表）。

限制：

- 規格 `openspec/specs/` 有 21 份，其中三份（`article-analysis`、`article-construction`、`article-outline`）把整個能力綁在一個 skill 上，條文用「the skill」「write mode」「derive」稱呼；逐條掃描，這樣的條文有 35 條、約 1,600 行。
- 測試有九處寫死 skill 的路徑或名稱：`tests/test_plugin_payload_tracked.py`、`tests/test_structure_links.py`、`tests/test_validate_structure.py`、`tests/PropositionsKitTests/FetchHookTests.swift`。
- skill 的內文用 `${CLAUDE_PLUGIN_ROOT}` 叫 `scripts/` 與 CLI 啟動器；每個 `SKILL.md` 開頭都有一段解析路徑的文字。
- 驗證紀錄存 `method` 與 `evidence_ref`，不存 skill 名稱；義務表的 check id 指的是檢查，不是 skill。
- 這個 repo 沒有 `CHANGELOG.md`。

## Goals / Non-Goals

**Goals:**

- 十八個 skill 各做一件使用者會開口要的事，名稱照 proposal 的表。
- 每個現有操作恰好落在一個新 skill，或留在腳本與 agent 層；現有的保證（不寫檔、只寫三個綱要檔、不代使用者回答確認、前五種發現不自己判）各落在恰好一條條文。
- 規格、測試、文件、範本裡不再有消失的名稱。
- 每一批做完，測試都通過。

**Non-Goals:**

- flow 的 plugin 與它怎麼用到 `propositions` 的工具：另一個 change。
- #164 的 flow 逐句檢查與新的判定紀錄格式。
- CLI 子命令、`method` 詞彙、`.proofread/` 目錄名、義務表的 check id。
- 把規格裡的 mode、action 字眼全面改寫成 skill 名稱。
- 改變任何驗證器、腳本或 CLI 的行為。這次只搬動與改寫 skill 的文字；唯一新增的行為是 `prop-validate` 會跑驗證紀錄的驗證器。

## Decisions

下面每一項都是協調者的設計；作者定的是判準、分工與名稱。

### 規格保留 mode 與 action 的用字，各加一條對應

三份綁在單一 skill 上的規格各新增一條 requirement，把每個模式或動作對到新的 skill，並寫明「the skill」在各條文裡指誰。只有點名了消失名稱、或用 `Operation A`–`D` 稱呼操作的條文才逐條改寫。標題點名消失 skill 的四條以「移除舊標題、新增新標題、內容照搬並改名」處理。

不選逐條改寫的理由：那 35 條、約 1,600 行每條都要整塊照抄再改，錯一個字就改掉規範內容，而讀者得到的只是用字一致。代價：規格說「write mode」，skill 叫 `prop-write`，要靠那一條對應才接得上。

### 共用的設定文字只有一份

拆開之後，`prop-construct` 的五個 skill、`prop-outline` 的三個、`prop-analyze` 的兩個各自需要同一段開頭（解析腳本與路徑、每次呼叫前的守衛、狀態判定）。這些文字放在 `plugins/propositions/docs/skill-setup/` 底下各一個檔，skill 的第一步讀它，不各抄一份。`prop-construct/references/vocabulary.md` 被好幾個新 skill 用到，也搬到 `plugins/propositions/docs/`。

不選各抄一份的理由：五份會各自漂移，這正是 #166 那十處過時句子的來源。

### prop-proofread 接手三套現有程序，輸出照舊

`prop-proofread` 這次接手三套已經存在的程序：逐命題的走查（Mode A、Mode B）、綱要的前提檢查（前五種由 `outline-checker` 判）、可讀性的整節掃讀（九種卡點）。每套的輸出格式照現在的：走查寫 `.proofread/` 的清單與 verdict，前提檢查回報六種發現，掃讀列出卡點。不引入共用的判定紀錄格式；那是 #164 的事。

前提檢查有兩個呼叫者：作者要求審綱要時由 `prop-proofread` 跑；核可前由 `prop-approve` 自己跑（嵌在核可裡，不是另叫一個 skill）。兩個 agent 檔的「Dispatch only from…」那一行要跟著改：`outline-checker` 由 `prop-proofread` 與 `prop-approve` 派，`outline-point-reader` 由 `prop-write` 與 `prop-reorganize` 派（照綱要寫一段、整份重寫各派一次）。

### 綱要的本文整份搬成一份共用檔，指令只搬一次

`.claude/rules/swift-is-the-implementation-language.md` 的例外第 4 類只准一份檔有綱要的那些 jq 與 shell 指令：`prop-outline/SKILL.md`，並明寫不得在別的 skill 或文件比照新增，要加由維護者決定。這個 change 刪掉那份檔，所以指令一定要換地方，例外也一定要改寫；能選的只有改動多小。

做法：`prop-outline/SKILL.md` 的本文整份搬成 `plugins/propositions/docs/skill-setup/outline-actions.md`（拿掉 frontmatter，改 skill 名稱與「六個 action 各歸哪個 skill」那張表，其餘逐字不動）。`prop-outline-draft`、`prop-outline-revise`、`prop-approve` 以及 `prop-proofread` 的前提檢查、`prop-status` 的綱要狀態，各自在 SKILL.md 寫明那一種請求、自己的保證（只寫哪幾個綱要檔、只有作者明說才算核可等），再讀這份檔照對應的那一節做。例外第 4 類改成點名這一份檔，16 項工作與指令內容不變，沒有新增指令；有一項檢查比對舊檔的每一段指令在新檔逐字出現恰好一次。

這樣指令仍然只在一份檔裡，例外的清單仍然只有一列。沒有採用的做法：把指令分到三個新 skill 與幾份共用檔（清單會變成五到八列，而且前提檢查有兩個呼叫者，勢必有共用檔）。

例外怎麼改寫照那條規則是維護者的決定；這裡寫的是協調者提的最小改法，合併前要維護者確認。

### prop-fix 的輸入是既有的發現

`prop-fix` 不自己找問題。輸入是作者點名的發現，來源只有四種：走查的發現、前提檢查的發現、掃讀的卡點、稽核報告裡要修的項目。每一筆照現在 `prop-proofread` Step 5 的分派表決定改哪裡（改 ledger、改稿件、開 issue），先顯示再等確認。掃讀之後的改寫用 `prop-clarify` 的同一套改寫方法，方法的文字放在共用檔。

### prop-status 與 prop-all 共用一套狀態判定

七種狀態的判定程序（含涵蓋判讀）只寫在一個共用檔，兩個 skill 都讀它。`prop-status` 判定、讀出、報告，不叫任何 skill、不寫檔，並包含原本 `prop-outline` 的 status（綱要哪些節已核可）。`prop-all` 判定之後照「每個狀態一個動作」執行，保留現在的停止條件、「不代使用者回答確認」與前後雜湊比對。原本「只在使用者要求時才跑」的三步在 `prop-all` 裡照舊是要求了才跑。

### 描述寫使用者的說法，不寫消失的名稱

每個新 skill 的描述寫它那一句話，並列出使用者會用的說法，包括它在舊名稱底下的模式字（explain、next、reorganize、onboard、revision）。描述裡不寫消失的 skill 名稱，這樣「全 repo 搜不到舊名稱」可以當成驗收條件；舊名對新名只在 `CHANGELOG.md`。

### 分批搬移，最後才刪舊目錄

照舊 skill 分五批搬：ledger 一族、檢查一族、結構與寫作、綱要、入口。每一批建好新 skill、改掉指向它的引用與測試，再刪那一批的舊目錄，批尾全部測試通過。批與批之間，尚未搬的舊 skill 與新的並存，這不是轉接：最後一批做完就沒有舊名稱。最終狀態的斷言（十八個名稱、搜不到舊名稱、對照表一致）先寫成預期失敗的測試，最後一批拿掉標記。

## Implementation Contract

**行為**

- 安裝這個版本的 plugin 之後，`/propositions:` 底下列出十八個 skill，名稱與 proposal 的表相同；七個舊名稱叫不到。
- 每個新 skill 做的事與它取代的那個模式或操作相同，三處例外：`prop-proofread` 走完不修；可讀性掃讀不改寫，改寫由 `prop-fix` 做；`prop-status` 不執行任何 skill。
- `prop-validate` 多跑 `validate-verification.py`。

**介面與資料**

- 每個 skill：`plugins/propositions/skills/<name>/SKILL.md`，frontmatter 的 `name` 等於目錄名。
- 共用文字：`plugins/propositions/docs/skill-setup/` 底下的檔，由 skill 用 `${CLAUDE_PLUGIN_ROOT}` 讀取。
- `plugins/propositions/docs/SKILLS.md`：一張對象對 skill 的表。
- `CHANGELOG.md`：舊名（含模式與操作）對新名的表。
- 腳本、CLI、驗證紀錄、義務表的格式都不變。

**失敗的樣子**

- 使用者打舊名稱：Claude Code 回報沒有這個 skill；`CHANGELOG.md` 是查對照的地方。沒有轉接。
- 新 skill 的共用檔讀不到：skill 停下並說缺哪個檔，不自行重建那段文字。

**驗收**

- 全部 pytest 與 Swift 測試通過。
- 新測試 `tests/PropositionsKitTests/SkillDivisionTests.swift`（Swift；repo 的規則要求新的測試寫成 Swift）：skill 目錄恰好是十八個名稱且各自宣告自己的名稱；七個舊名稱在允許的三處以外搜不到（`prop-outline-draft` 不算 `prop-outline`）；`SKILLS.md` 的表與 skill 目錄一致；`CHANGELOG.md` 每個舊操作一列；每個描述含它的模式字、不含舊名稱。
- `spectra validate` 通過；封存後 `openspec/specs/` 裡四份規格的 Purpose 段落不再點名舊 skill。
- #166 的十處逐條核對。

**範圍**

- 範圍內：`plugins/propositions/skills/`、`agents/`、`docs/`、`templates/`、`rules/`、`catalog/obligations.yaml` 裡提到 skill 的文字、`README.md`、`CLAUDE.md`、`AGENTS.md`、marketplace 條目與版本、上述測試、規格。
- 範圍外：`plugins/propositions/scripts/` 的行為、Swift 套件、CLI、`plugins/tschema-check/`、flow 的 plugin。

## Risks / Trade-offs

- [拆開時漏掉一條保證，例如「不寫檔」只留在其中一個 skill] → 每一批的工作單列出那一批要帶走的保證與它落腳的條文；`skill-division` 與三條對應的 requirement 把保證寫成可檢查的情境。
- [規格的用字與 skill 名稱不一致，讀者接不上] → 每份規格的對應 requirement 帶一張表；Purpose 段落改寫時指向它。
- [共用檔讓 skill 多讀一個檔，讀不到就不能跑] → payload 測試把 `docs/skill-setup/` 納入必須被 git 追蹤的檔。
- [十八個 skill 讓清單變長，描述可能被省略] → 名稱本身要認得出動作；這是 PsychQuantAgent/claude-code-logos#45 還沒定的一般問題，這次照十八個做。
- [使用者的習慣叫法失效] → `CHANGELOG.md` 的對照表；描述帶模式字。
- [進行中的 #141、#140、#128、#129 動到的 skill 改了名字] → 它們各自 rebase；這個 change 不改它們要改的行為。
