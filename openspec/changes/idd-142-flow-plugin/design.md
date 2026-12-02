## Context

flow 的做法記在 #142（方法）、#144（觀念的主命題）、#148（貢獻清單、圖表、附錄）、#149（flow 要有的性質與「一次改一個版本」）、#164（逐句審），並在一份稿件上實作過十七個版本。實作留下的東西有三類：作者定過的規則；協調者為了執行寫的做法（角色清單的九項、讀者的判定類別、版本的完成條件）；一批只在那份稿件的 repo 裡的 Python 腳本。這個 change 把前兩類寫成 plugin，第三類不搬。

三件事限制了第一版的形狀：

- repo 的規則要求新的程式一律寫成 Swift，放在根目錄的 package；SKILL.md 與文件裡交給直譯器的程式本體也算程式。只呼叫一個現成工具、帶參數、可以接 pipe 的一行指令不算。
- `propositions` 的 binary 由它自己的 SessionStart hook 取得，放在它自己的資料目錄，skill 經由它自己的 `hooks/run-cli.sh` 呼叫。另一個 plugin 的 skill 拿不到那個資料目錄：Claude Code 只在 SKILL.md 的文字裡代換本 plugin 的路徑。
- #165 把 `propositions` 分成十八個 skill，判準是「使用者要做的事」。`flow` 的 skill 用同一個判準。

## Goals / Non-Goals

**Goals:**

- 作者說一句話就能叫到 flow 的五件事：起草、審、改版、核可、報狀態。
- flow 檔只有一種寫法，寫在一份文件裡，skill 與 agent 都照它。
- 作者定過的規則逐條寫進 skill：盲讀者是獨立的、不是寫手；整篇 flow 先確認才擴寫；一次改一個版本。
- 每一處是協調者的讀法而不是作者決定的，在這裡寫明。

**Non-Goals:**

- 機械檢查的程式、擴寫成句子、補引用、貢獻清單的 skill、公理、搬動既有的 flow 檔（理由見 proposal）。
- 不改 `propositions` 的任何 skill、腳本、CLI 或格式。

## Decisions

### 第一版不帶可執行程式

`plugins/flow/` 底下沒有 `.py`、`.sh`、`.swift`，SKILL.md 與文件裡沒有交給 `python3`、`bash`、`jq` 的程式本體。用到的指令只有兩種一行指令：產生讀者看的版本（下一項），以及 `shasum -a 256` 算 flow 檔的雜湊。其餘的檢查由 skill 逐項讀檔，並在輸出裡逐項寫「沒有指令檢查」。

沒有採用的做法：把實作用的 Python 腳本搬進來（規則不准）；現在就在 Swift package 加 `flow` 的子命令（`flow` 的 skill 叫不到 binary，而且「是 `propositions` 的子命令還是另一個執行檔」照規則是維護者要先決定的事）。

### flow 檔只有一種寫法

`FLOW.md` 的每一行是下列七種之一，沒有別的：

| 行 | 寫法 |
|---|---|
| 標題 | `# <文章的稱呼>: the flow`，檔案第一行，只有一行 |
| 版本 | `> version: <整數>`，標題之後，只有一行 |
| 章節 | `# Section <n>. <標題>` 或 `# Appendix <字母>. <標題>` |
| 觀念 | `## <觀念編號> <名稱>`；編號是一個大寫字母加整數，後面可以有一個小寫字母（拆出來或插入的觀念），例如 `K3`、`K3b` |
| 主命題 | `> point: <一個命題>`，緊接在觀念那一行之後；只有功能、沒有命題的觀念寫 `> point: — (function: <road map 或 data availability>)` |
| 位置 | `- <位置編號> | <角色> | <內容> || <來源>`；位置編號是觀念編號去掉小寫字母、加一點、加整數，例如 `K3.4` |
| 節的說明 | `> enters with: …`、`> hands on: …`、`> note: …`、`> displays: …`，各一行，寫在章節那一行與下一個章節之間 |

位置寫成一行。內容太長而換行時，接續的行縮排兩格，來源仍然寫在最後一行的 ` || ` 之後。來源是給寫手與作者看的：ledger 的命題編號或稿件的位置、`new`、版本標記；讀者看不到。

實作的那份檔把節的進出寫成 `## enters with` 這樣的區塊，版本紀錄寫在檔頭的段落。這裡改成一行一項、版本紀錄移到 `DECISIONS.md`，為的是下一項。

### 給讀者看的版本用一行現成指令產生

盲讀者不能看到來源、節的說明與版本紀錄。產生讀者看的版本：

`grep -v -E '^> (version|enters with|hands on|note|displays):' "$FLOW" | sed -E 's/ \|\| .*$//' > "$PACKET"`

這是兩個現成工具接一條 pipe，屬於規則說的指令列，不是程式。它成立的前提是上一項的寫法：要拿掉的東西都在自己的一行，或在同一行的 ` || ` 之後。`$PACKET` 放在 repo 之外的暫存目錄。

### 判定類別是封閉清單

盲讀者的每一則發現屬於八類之一：`FORWARD`（用到後面才給的東西）、`GAP`（少一步）、`ORDER`（順序不對）、`RETURN`（講完的事又回來講）、`REPEAT`（重複而沒有新的用處）、`CONTRA`（兩處相牴觸）、`OVERCLAIM`（說得比支持的多）、`WORDING`（措辭讓人讀不懂），各帶 `HIGH`、`MEDIUM`、`LOW`，並寫成讀者在那裡會問的一句話。這八類是實作第十六版時用的那一組。

逐句檢查的五項（#164 的候選）：一句只有一個主要命題；指到的東西在句子裡叫得出名字；批評要說出問題是什麼、結論還成不成立；主命題與它底下的位置一致；句子做到作者留下的意見要求的事，而且沒有多做。每一句的結果是 `ok`、`finding`（附第幾項）或 `cannot-tell`。

兩份清單都寫成「只有這幾項」。#164 的檢查項作者還沒定，這裡照候選寫；要增減就改規格。

### 逐句檢查放在 flow-proofread

#164 上先前記的讀法是「逐句檢查是 `prop-proofread` 的一組檢查項」。那是在作者決定 `flow` 自成 plugin 之前寫的。`flow` 依賴 `propositions`，不是反過來；逐句檢查若放在 `prop-proofread`，核心 plugin 就得認得 flow 檔的格式。所以這裡把它放在 `flow-proofread`，與盲讀並列為這個 skill 的兩套程序，只判定、不修。這是協調者的讀法，與先前記的不同，要作者確認。

盲讀與逐句檢查是不是同一位讀者（#164 的待決問題）：這裡用兩個 agent，各有各的輸入。盲讀者只拿讀者看的版本；逐句檢查另外拿作者在這一版留下的意見，因為第五項要對照它。

### 一次改一個版本

作者的規則（#149）：flow 一次改一個版本，一個版本要做的事全部做完，才改下一個版本。`flow-revise` 開新版之前先看前一版的完成條件，有沒做完的就不開，並列出還缺什麼。完成條件只有四項：

1. 這一版要改的都已經改進 `FLOW.md`；
2. 整份 flow 由一位沒讀過先前任何版本的盲讀者讀過；
3. 讀完之後做的更正，由另一位讀者讀過；
4. `DECISIONS.md` 裡這一版列為要做的每一項，都做了，或有作者說不做的話。

作者對一個版本的意見進下一版；一個版本之內只收事實、數學與引用的錯誤更正，以及上面四項。四項的寫法是協調者的，規則本身是作者的。

改版時沒有被要求改的位置逐字不動；位置改寫或搬到別的觀念時編號不變；新位置用該觀念沒用過的下一個整數；編號不重複使用；不要的位置整行搬到 `REMOVED.md`，不刪。

### 核可只記整份 flow，只認作者當次明說

作者的規則：整篇 flow 確認之後才開始寫。`flow-approve` 只在作者於當次訊息明說同意時記一筆，寫進 `APPROVALS.md`：時間、版本、`shasum -a 256` 算出的雜湊、作者的原話。只追加，不改舊的。下列情形都不算核可，只有這五種：先前的訊息說過；作者只說「繼續」「好」而沒有指這份 flow；skill 自己推斷；讀者沒有發現；用選單問來的答案。

`FLOW.md` 的雜湊與最後一筆核可的雜湊相同時，這份 flow 算是核可的；改過一個字就不算。這由 `flow-status` 讀出來。第一版不記「某幾節核可」：那需要切出一節的文字來算雜湊，是程式。

讀者的發現擋不擋核可，#142 還沒定。第一版不擋：`flow-approve` 把還沒處理的 `HIGH` 發現列給作者看，由作者決定；擋的只有上一項的完成條件。

### flow 只引用 propositions 的東西，不改它

`plugin.json` 宣告 `"dependencies": ["propositions"]`。`flow` 用到 `propositions` 的地方只有這三種：位置的來源寫 ledger 的命題編號；稿件還沒有 ledger 時指到 `propositions:prop-onboard` 與 `propositions:prop-extract`；檢查 ledger 本身時指到 `propositions:prop-validate`。`flow` 的 skill 不寫 ledger、附檔、綱要與稿件。

### 測試寫成 Swift 守衛

照 repo 的規則，新的測試放在 `tests/PropositionsKitTests/`。守衛檢查：marketplace 列出 `flow` 且版本與 `plugin.json` 相同；`plugin.json` 宣告依賴；五個 skill 目錄各宣告自己的名稱；兩個 agent 只有 Read；`plugins/flow/` 沒有程式檔，文件裡沒有程式本體；文件裡的格式表與 skill、agent 引用的行的寫法一致；每個檔都被 git 追蹤。既有的 pytest 檔只改讓既有斷言繼續成立的地方。

## Implementation Contract

- `plugins/flow/docs/FLOW.md` 是格式的唯一出處：七種行、編號規則、九個角色、`REMOVED.md`、`DECISIONS.md`、`APPROVALS.md`、讀者報告的檔名、兩份判定清單、產生讀者版本的那一行指令。skill 與 agent 引用它，不重抄表格。
- 每個 skill 的 SKILL.md：frontmatter 的 `name` 等於目錄名；描述寫那一句請求與使用者會說的字；本文寫它讀什麼、寫什麼、不做什麼、下一步是哪個 skill。
- `flow-reader` 與 `flow-sentence-checker` 的 frontmatter 只有 `Read`；定義裡寫明只能由 `flow:flow-proofread` 派、只拿哪幾個檔。
- `flow-draft`、`flow-revise` 改 `FLOW.md`、`REMOVED.md`、`DECISIONS.md`；`flow-proofread` 只寫 `readers/` 底下的報告；`flow-approve` 只追加 `APPROVALS.md`；`flow-status` 不寫檔。
- 完成的判定：`swift test` 與 `python3 -m pytest tests/ -q` 通過；`claude plugin validate plugins/flow` 沒有錯誤；`spectra validate idd-142-flow-plugin` 通過；用範本的 `FLOW.md` 跑那一行指令，輸出裡沒有 ` || `、沒有 `> note:` 這類行。
- 範圍內：`plugins/flow/`、marketplace 的條目、根目錄的 README、CLAUDE.md、CHANGELOG、Swift 守衛。範圍外：`plugins/propositions/` 的任何檔、Swift package 的原始碼、既有的 flow 檔。

## Risks / Trade-offs

- 沒有程式檢查，格式錯了只能靠 skill 讀出來 → 每個 skill 的輸出逐項寫「沒有指令檢查」；格式刻意簡單（一行一項）；機械檢查列為下一個 change。
- 格式與實作的那份檔不同（節的說明、版本紀錄的位置）→ 那份檔要先轉一次才能用這個 plugin；轉換不在這裡，列給作者。
- 五個 skill 與兩份判定清單有幾處是協調者的讀法 → proposal 與本檔逐處標明；合併前由作者確認。
- 依賴宣告的行為（裝 `flow` 時自動裝 `propositions`）沒有在這個 marketplace 實測過 → 這個 change 只跑 `claude plugin validate`，不在任何人的機器上安裝；實際安裝時的行為列為未實測，寫在 README 的已知限制。
- `flow-proofread` 一次派兩種 agent、整篇 flow 可能上千個位置 → skill 讓作者指定範圍（整份、某幾節），預設正文一位讀者、每個附錄另一位。
