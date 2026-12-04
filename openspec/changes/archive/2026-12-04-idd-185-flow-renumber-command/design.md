## Context

flow 的格式寫在 `plugins/flow/docs/FLOW.md` 與規格 `flow-file`，到目前為止只由 skill 讀檔執行；`Sources/PropositionsKit/` 沒有任何讀 `FLOW.md` 或 `SOURCES.md` 的程式。#184 決定把位置 id 重新排成閱讀順序，維護者在 2026-12-04 定了四件事：舊紀錄不改寫、經對照檔解讀；只在已核准的版本上做，做完由作者再說一次核准，不必重讀；機械的部分做成 `propositions` 的 Swift 子命令；只排位置 id，前綴跟著所在的 idea，idea id 不動。

`docs/RELEASE-FLOW.md` 規定呼叫新指令的 skill 要和鎖定新 binary 的 `cli.lock` 在同一個 plugin release 裡改。所以這個 change 只做子命令，合併之後、binary 發布之前，沒有任何 skill 呼叫它們。介面一旦發布，改動就要再發布一次簽章的 binary，因此這裡把介面一次定完。

現有的 CLI 慣例（`Sources/PropositionsKit/CLI.swift`、`Sources/PropositionsKit/CommandRun.swift`）：引數在 library 裡解析，回傳 `CommandResult`；寫入類的子命令預設 dry run；結束碼 0、1、2；引數錯誤由 64 改成 2；從檔案來的文字用 `CiteOrder.visible` 跳脫；讀一個目錄裡的檔時只讀一般檔案（`Sources/PropositionsKit/Outline.swift`）。

## Goals / Non-Goals

**Goals:**

- 三個子命令 `flow renumber`、`flow renumber-check`、`flow id`，行為照規格 `flow-renumber`。
- 一份照格式文件讀 `FLOW.md`、`SOURCES.md`、`APPROVALS.md` 與對照檔的程式，讀不懂就拒絕並說出是哪一行。
- 寫入只換 id 欄與版本行，其餘位元組不變，而且這一點可以事後重新檢查。

**Non-Goals:**

- 不做 `flow-renumber` skill、flow plugin 的 hook 與 `cli.lock`、`plugins/flow/docs/FLOW.md` 的修改：在 #184。
- 不改規格 `flow-file` 與 `flow-skills`：現有測試把它們和 `plugins/flow/docs/FLOW.md` 綁在一起比對，要和格式文件一起改。
- 不讀也不寫 `DECISIONS.md`、`REMOVED.md`、`readers/`。這些紀錄用哪一套編號，由 #184 的格式規則決定；這裡只提供 `flow id` 讓讀的人換算。
- 不判斷一個版本是否完成（`DECISIONS.md` 的四個條件）：那是 skill 讀檔做的事。指令只判斷核准紀錄的 SHA-256。
- 不轉換舊格式的 flow（#178）；不做獨立的格式檢查指令（#186）。
- 不發布 binary。

沒有採用的做法：

- **只做 skill，改寫由模型讀檔逐行做**：維護者沒有選。一千多個位置逐行改寫，出錯只能靠事後檢查抓。
- **改寫所有舊紀錄裡的 id**：維護者沒有選。讀者報告的原文與作者被引用的原話會被改動。
- **重新編號不升版本**：重新編號之後同一版寫下的紀錄（作者對重排後的 flow 提的意見、再做一次的讀者報告）會和之前的紀錄掛同一個版本號，分不出用哪一套編號。

## Decisions

### 檔案以位元組保存，只在 line feed 切行

`FLOW.md` 與 `SOURCES.md` 以 `Data` 讀入，在位元組 `0x0A` 切成行，行尾的 carriage return 留在行的位元組裡；判斷行的種類時才把它去掉。寫回時把各行原樣接起來，最後一行有沒有 line feed 也照原樣。一行不是合法的 UTF-8 時，是讀不懂的行，照格式問題回報。

理由：這個指令唯一的保證是「除了 id 之外逐字相同」。用字串的行切分會把 CRLF 與 LF 當成同一種行尾，檔尾有沒有換行的差別也會消失，保證就不成立。

沒有採用：以 `String` 讀入、用 `split` 切行再用 `\n` 接回。它對只有 LF 的檔案結果相同，對其他檔案會安靜地改掉行尾。

### 一份讀取程式 FlowFile 給三個子命令共用

`FlowFile` 負責讀一個 flow 目錄：`FLOW.md` 的行與它們的種類、每個位置所在的 idea 與 section、`SOURCES.md` 的行、兩個檔的對應，以及格式問題的清單。`flow renumber`、`flow renumber-check`、`flow id` 都經它讀檔，拒絕同樣的檔、用同樣的訊息（只有開頭的指令名稱不同）。`APPROVALS.md` 與對照檔各有自己的小型讀取函式，放在同一個檔案群裡。

理由：現在就有三個呼叫者，#186（格式檢查）與 #145（引用查核）之後會沿用。格式的讀法只能有一份；兩份會各自漂移。

範圍：只讀重新編號用得到的東西。位置的 role 只檢查是不是九種之一，不做 role 的語意檢查；要點只檢查有沒有緊接在 idea 行之後。

### 三個子命令並列在 flow 底下

根指令加一個 `flow` 群，底下是 `renumber`、`renumber-check`、`id` 三個並列的子命令，和 `outline`、`revise` 一樣是兩層。`renumber` 用 `--write` 切換寫入（和 `ledger-order`、`revise relocate` 相同），不拆成 `plan`、`apply`。`check` 這個名字留給 #186 的格式檢查。

### 重新編號產生下一版，版本號是新舊編號的分界

`--write` 把 `SOURCES.md` 的版本行由 `N` 改成 `N+1`，對照檔叫 `RENUMBER_v<N+1>.tsv`，以它產生的版本命名。對照檔每行是 `舊 id<TAB>新 id`，照 `FLOW.md` 的順序，沒變的位置也列，沒有標頭行，行尾一律 line feed。

這樣一個版本至多有一次重新編號，對照檔的檔名不會衝突；版本 `v` 的紀錄用的是 `v` 當時的編號，要換成現在的 id，就依序套用每一張 `M > v` 的對照檔。`flow id` 做的就是這件事。套用時某一張的舊 id 欄沒有那個 id，就停下：那個位置在那次重新編號之前已經離開 flow，之後同名的 id 是別的位置。

沒變的位置也列，是為了分得出「id 沒變」與「當時不在 flow 裡」。

### 檢查用對照檔重建核准時的檔，不留備份

`flow renumber-check` 把現在的 `FLOW.md`、`SOURCES.md` 照最新的對照檔換回舊 id、版本行換回 `M-1`，算兩個 SHA-256，在 `APPROVALS.md` 裡找版本 `M-1` 而且兩個值都相同的一筆。找到，就證明現在的檔是那次核准的檔，只有位置 id 與版本行不同。

理由：核准紀錄本來就存著核准當時兩個檔的 SHA-256，是現成的「之前」。不必留備份檔，檢查可以重跑，也不依賴 git。作者重新核准之後 `APPROVALS.md` 多了一筆版本 `M` 的紀錄，檢查找的是版本 `M-1` 的紀錄，所以仍然成立；兩個檔之後再被改過，檢查就不成立，並照實回報。

另外檢查現在的 id 已經照順序（重新算一次，沒有 id 會變）。

### 先在記憶體裡驗證，再以改名寫入，失敗時還原

`--write` 的順序：算出新內容與對照表；在記憶體裡把新內容照對照表換回去，確認與讀進來的兩個檔逐位元組相同；把三個新檔各寫成同目錄的暫存檔；依序改名成 `RENUMBER_v<N+1>.tsv`、`SOURCES.md`、`FLOW.md`。任一步失敗，就把已經換掉的檔用記憶體裡的原內容寫回、刪掉對照檔與暫存檔，在 standard error 說明，結束碼 2。

沒有採用 `write prepare`／`commit` 那套暫存目錄與 `backup/restore.jsonl`：那是為跨目錄、多份文件設計的；這裡三個檔在同一個目錄，還原只需要記憶體裡的兩份原內容。

## Implementation Contract

**行為**（細節與每一行輸出的字句以規格 `flow-renumber` 的 Example 為準）：

- `propositions flow renumber <directory> [--write] [--all]`
  - 格式問題：每個問題一行 `flow renumber: <檔名>[:<行號>]: <問題>` 到 standard error，standard output 空白，結束碼 2，不寫檔。
  - 沒有 id 會變：一行 `flow renumber: version <N>, <P> positions, every id is in order`，結束碼 0，有沒有 `--write` 都不寫檔。
  - dry run 且有 id 會變：報告（標頭行、各 idea 與它不照順序的位置、`renamed, in order already: <R>`、提到舊 id 的行、`approval: …`、`dry run: nothing was written`），結束碼 1。
  - `--write`：同一份報告，最後一行換成 `written: …`，結束碼 0；被拒絕時報告照印，standard error 一行 `flow renumber: not written: <原因>`，結束碼 2。
- `propositions flow renumber-check <directory>`：成立時一行 `ok renumber-check: …`，結束碼 0；不成立時每個發現一行，結束碼 1；沒有對照檔或檔案讀不到，結束碼 2。不寫檔。
- `propositions flow id <directory> <position id> [--from-version <v>]`：一行或數行結果；找到結束碼 0，找不到 1，引數或檔案有問題 2。不寫檔。

**資料形狀**：

- 位置 id：一個大寫字母、數字、句點、數字。idea id：一個大寫字母、數字、至多一個小寫字母。id 照寫的比較；`steps back` 的判斷把整數部分當數值比。
- 新 id：所在 idea 的 id 去掉小寫字母，加句點，加這個前綴從 1 起算的流水號（不補零），流水號跨共用前綴的 idea 連著算。
- `RENUMBER_v<M>.tsv`：如上一節。
- 核准紀錄：`APPROVALS.md` 裡以 `## approval ` 開頭的行起算的一筆，取 `- version: `、`- FLOW.md: `、`- SOURCES.md: ` 三行的值。

**失敗的樣子**：檔案不存在、不是一般檔案、讀不到，都是 `cannot read <檔名>`，結束碼 2。symbolic link 不跟。寫入失敗時還原並回報。任何情況都不猜：讀不懂的行不跳過。

**驗收**：

- 規格的 15 個 Example 各有一個測試，測試檔裡有標記 `spec-example: flow-renumber / <Example 標題>`。
- `swift test` 與 `python3 -m pytest tests/ -q` 全過。
- `git diff --stat origin/main -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出。
- `propositions --version` 印 `0.9.0`。

**範圍**：在範圍內的是上面三個子命令、它們的讀取程式、測試、binary 版本號，以及根目錄 `CLAUDE.md` 與 `.claude/rules/swift-is-the-implementation-language.md` 裡列子命令的兩段。範圍外的見 Non-Goals。

## Risks / Trade-offs

- [格式的讀法比 skill 讀檔時嚴，現有的 flow 被拒絕] → 讀法只依格式文件；拒絕時逐項列出檔名與行號。這是要的行為：讀不準的檔不該被重新編號。
- [內容裡真的需要 ` || ` 這三個字元的位置會被拒絕] → 照格式文件的規定（位置行上 ` || ` 之後的來源是格式問題）。規格寫明；有需要時在 #184 改格式文件，再跟著改。
- [寫到一半被中斷（斷電、行程被終止），目錄裡三個檔不一致] → 先驗證後寫、以改名替換，把窗口縮到三次改名之間；`flow renumber-check` 會回報不一致。不能完全消除。
- [id 欄以外提到的 id 不改寫，重新編號後會指到別的位置] → 報告逐行列出；要不要改由作者決定，改了就是內容的變動，屬於下一版。
- [`flow id` 不檢查對照檔是否涵蓋當時的每個位置] → 對照檔由 `--write` 產生並由 `renumber-check` 檢查；`flow id` 只讀格式。手改過的對照檔可能給出錯的答案，這由 `renumber-check` 的對照檔檢查擋。
- [有三段程式沒有測試] → 寫入失敗之後連還原也失敗時的兩則訊息（要讓還原失敗，得在同一次執行中途改變目錄的狀態）、寫入前「換回去不等於原檔」的保護（正常輸入到不了），以及暫存檔寫不進去以外的中途失敗。它們只決定失敗時印出的字句，不決定寫入什麼；`FLOW.md` 換不掉時的還原有測試。
- [第一份讀 flow 檔的型別，#186 與 #145 之後會擴充] → 型別只放重新編號用得到的欄位；行的種類用列舉，之後加檢查不必改呼叫者。
