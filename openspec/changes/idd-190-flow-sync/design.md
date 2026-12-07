## Context

issue #190 的 Clarity Surface 有三個問題；下面三個 Decision 依序回答。所有例子都是編的。

## Goals / Non-Goals

- Goals：稿件改過之後有一個 skill 把 flow 改回一致；一致與否的判定由判定的 skill 做；標記、刻意差異與判定報告寫進格式文件；列出 skill 的每一處都列五個。
- Non-Goals：機械檢查（另開 issue）；展開成稿件（#189）；寫稿件。

## Decisions

### 獨立的 skill，不是 flow-revise 的一種來源（Clarity Surface 3）

`flow:flow-revise` 的來源是作者對 flow 的意見，它的規則是「一版一版改」：意見原則上到下一版，當前版本只接受更正、欠的項目與作者說立刻套用的意見。同步的來源是稿件：它要先有稿件、先有標記、先有判定報告，沒有標記就拒絕；它的分類（內容變了、只改措辭、刪除、新增、合併、順序、刻意差異）也與意見的處理不同。照 `skill-division` 與 `flow-skills`「一個請求一個 skill」，作者開口的請求是「我改完稿件了，讓 flow 跟上」，與「照我的意見改出下一版」是兩個請求，所以是兩個 skill。作者也明說要加 skill。

同步的修改放在當前版本，照「立刻套用的意見」記錄：作者看過提案、同意，就是要求立刻套用。版本行不動；順讀之後的修改照樣寫 `Read again in:`，所以第 3 個條件照舊要求另一位讀者讀過。沒有採用的寫法：每次同步開新版本。那會讓還沒完成的版本被同步打斷，違反「上一版完成才開下一版」。

### 判定歸 prop-proofread，由只能讀的 agent 判（Clarity Surface 2）

「內容變了還是只改措辭」是內容的判斷。`flow-skills` 規定 flow plugin 不帶判定的 skill，`flow:flow-status` 不派 agent；機械子命令判斷不了內容。所以判定是 `propositions:prop-proofread` 的第六個程序，由新的 agent `propositions:flow-agreement-checker`（只有 Read）判，報告存在 `readers/`。`flow:flow-sync` 讀報告、提出修改，就像 `flow:flow-revise` 讀順讀報告做更正。

模型判，作者不逐處確認：報告每個位置一行，結果是 `same`、`deliberate`、`content`、`added`、`removed`、`merged`、`cannot-tell` 之一。判不定時寫 `cannot-tell`，不猜；`flow:flow-sync` 把 `cannot-tell` 交給作者決定，作者沒說是內容變了就不改。作者在同意提案時看得到每一處的種類與提案，所以模型的判定在寫入前一定經過作者。

`DECISIONS.md` 的 `Author's words:` 要引作者的話，而逐句檢查的第 5 項拿被改的句子對照作者的話。只引一句「好」會讓每個同步過的位置都得到 `cannot-tell 5`。所以同步的紀錄除了作者的同意，也逐字引每個改到的位置在稿件裡的文字，前面寫它在哪個檔、哪一行：那是作者自己留下的文字，第 5 項可以對照它。這是協調者的讀法，回報時列給作者。

### 標記先定在這裡，#189 照它寫（Clarity Surface 1）

#189 還沒有 skill，而同步需要標記才能做事，所以標記在這個 change 定，範圍盡量小：

- 一行註解 `% flow: <position id>`，幾個位置排在一起時 `% flow: <id>, <id>`；`% flow: end` 結束一段文字。第一次展開時實際用的就是 `% flow: <id>`，這裡沿用。
- 一個標記的文字到下一個標記、下一個以分節指令開頭的行、或檔案結尾為止；空行與其他註解行不算文字。所以標題與摘要一定落在標記之外，會被列成「flow 沒有涵蓋」。
- 其他格式要先在格式文件定義自己的註解形式；在那之前 skill 只接受 LaTeX，拒絕時說原因。

#189 要遵守的：標記的兩種形式、文字在哪裡結束、刻意差異只有兩種與它們記在哪裡、展開時寫排版的 note。

刻意差異不另開檔案（格式文件與測試釘住了 flow 目錄的檔案與行的種類），也不在 `FLOW.md`、`SOURCES.md` 加新的行種類：查核用的定位本來就在 flow 裡（位置的內容或來源行），排版的做法寫在既有的 `> note:` 節註，形式 `> note: typeset: <position ids>: <how>`。判定的 agent 不讀 `SOURCES.md`（讀者從來不拿 `SOURCES.md`），所以這兩種差異是用定義排除的：只要差異落在這兩種之內就是 `deliberate`；`flow:flow-sync` 讀 `SOURCES.md`，排版沒有 note 記著時提議補上。

### 核可

`FLOW.md` 或 `SOURCES.md` 一改，核可就不成立（格式文件的定義）。`flow:flow-sync` 寫入之後一律說 flow 不處於核可狀態，並依紀錄指出下一步：有欠的閱讀就是 `propositions:prop-proofread`，沒有就是 `flow:flow-approve`；`flow:flow-status` 說版本還缺什麼。它不算 SHA-256，所以不需要 Bash 權限。

## Risks / Trade-offs

- 判定報告描述的是判定當時的稿件。`flow:flow-sync` 在提出修改前重讀每個要改的位置的文字，與報告不符就把那個位置列為「報告之後又改過」，不改它，請作者重跑判定；報告為 `same` 的位置不重讀，所以報告之後才改的 `same` 位置要等下一次判定才會被看到。這一點寫在 skill 的回報裡。
- 標記的順序、重複與指到不存在的位置，現在由 agent 讀出來報告，不是指令；機械檢查另開 issue。
- 這個 change 只有作者自己讀過差異（自讀），沒有獨立的讀者。
