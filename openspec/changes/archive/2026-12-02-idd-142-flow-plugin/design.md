## Context

flow 的做法記在 #142（方法）、#144（觀念的主命題）、#148（貢獻清單、圖表、附錄）、#149（flow 要有的性質與「一次改一個版本」）、#164（逐句審），並在一份稿件上實作過十七個版本。實作留下的東西有三類：作者定過的規則；協調者為了執行寫的做法（角色清單的九項、讀者的判定類別、版本的完成條件）；一批只在那份稿件的 repo 裡的 Python 腳本。這個 change 把前兩類寫成 skill，第三類不搬。

四件事限制了第一版的形狀：

- 作者採用的分工表（#165 的決定留言）把「逐筆審這份 flow」放在 `prop-proofread`，並決定 flow 自成 plugin、依賴 `propositions`。
- 一個 plugin 的 skill 讀不到另一個 plugin 的檔：Claude Code 只在 SKILL.md 與 agent 的文字裡代換本 plugin 的路徑。
- repo 的規則要求新的程式一律寫成 Swift，放在根目錄的 package；SKILL.md 與文件裡交給直譯器的程式本體也算程式。只呼叫一個現成工具、帶參數的一行指令不算。
- `propositions` 的 binary 由它自己的 hook 取得，放在它自己的資料目錄；別的 plugin 的 skill 叫不到。

## Goals / Non-Goals

**Goals:**

- 作者說一句話就能叫到 flow 的五件事：起草、審、改版、核可、報狀態。
- flow 的格式只有一種寫法，寫在一份文件裡。
- 作者定過的規則逐條寫進 skill：盲讀者是獨立的、不是寫手；整篇 flow 先確認才擴寫；一次改一個版本；判定與修正分開。
- 每一處是協調者的讀法而不是作者決定的，在這裡寫明。

**Non-Goals:**

- 機械檢查的程式、擴寫成句子、補引用、貢獻清單的 skill、公理、可以換的檢查項設定、搬動既有的 flow 檔（理由見 proposal）。
- 不改 `propositions` 的腳本、CLI 與既有檔案格式；`prop-proofread` 既有的三套程序不動。

## Decisions

### 審 flow 放在 prop-proofread，flow plugin 只有四個 skill

作者採用的分工表第 6 列與名稱表把 flow 列在 `prop-proofread` 的對象裡，所以審 flow 的請求由 `propositions:prop-proofread` 回答，`flow` 不帶審查的 skill。`flow` 的四個 skill 是起草、改版、核可、報狀態；它們要審查時指到 `propositions:prop-proofread`。

`prop-proofread` 為 flow 多兩套程序：照順序的盲讀（#142）與逐句檢查（#164），各由一個只有 Read 的 agent 判定。兩套同屬一個 skill，是照 #165 的先例（同一個對象的判定是一個 skill，底下可以有幾套程序）；#164 把盲讀與逐句檢查的分工列為待決，這一點是協調者的讀法。兩位讀者分開，各有各的輸入。

沒有採用的做法：`flow` 自己帶 `flow-proofread`。它的好處是 flow 的格式只需要 `flow` 一個 plugin 知道；它與作者採用的表相牴觸。作者若改採這個做法，要搬的是兩個 agent 與 `prop-proofread` 裡為 flow 加的那一節，格式與另外四個 skill 不受影響。

### 兩個 agent 放在 propositions，只寫它們用得到的格式

`propositions` 不依賴 `flow`，只裝 `propositions` 時 `prop-proofread` 也要能審一份 flow 檔，所以 `flow-reader` 與 `flow-sentence-checker` 放在 `plugins/propositions/agents/`，寫法照既有的 `outline-checker`（只由指定的 skill 派、只拿路徑）。

它們讀不到 `plugins/flow/docs/FLOW.md`，所以定義裡自己寫明用得到的部分：讀者拿哪個檔、哪個檔永遠不給、`FLOW.md` 的五種行與位置的接續行。五種行的寫法與格式文件逐字相同，由 repo 的守衛比對。其餘的格式（來源檔、編號規則、被移出的位置、核可紀錄）只有 `flow` 的 skill 用得到，只寫在格式文件。

### FLOW.md 只放讀者看得到的，來源另放一份檔

盲讀者不能看到來源、節的說明與版本紀錄。實作的那份檔把來源寫在位置同一行的 ` || ` 之後，再用腳本去掉；照搬的話，審查的 skill 每次都要先跑一段指令產生讀者版本，而 repo 的規則對「把兩個工具接起來、裡面帶一段替換式」的指令算不算程式沒有明文（規則第 4 類例外正是為了綱要的同類指令而設，並寫明不得比照新增）。

所以分成兩個檔：`FLOW.md` 只有標題、章節、觀念、主命題、位置五種行，以及位置的接續行；`SOURCES.md` 放版本、節的說明、每個位置的一行來源。讀者拿到的是 `FLOW.md` 本身，不需要指令。另外的好處：兩版之間 `FLOW.md` 的差異只有內容的改動，版本標記都在來源檔；位置的內容裡可以出現任何字元。

代價是兩個檔要一起改。「每個位置恰好一行來源、順序相同」寫成規格，第一版由 skill 讀檔核對並寫明沒有指令檢查，機械檢查列為下一個 change。既有的那份檔要轉一次才能用（把每行 ` || ` 之後的部分搬到來源檔），轉換不在這裡。

### 第一版不帶可執行程式

`plugins/flow/` 底下沒有 `.py`、`.sh`、`.swift`，SKILL.md 與文件裡沒有交給 `python3`、`bash`、`jq` 的程式本體。全部文字裡只有一行指令：`shasum -a 256 FLOW.md SOURCES.md`，一個現成工具帶兩個參數，屬於規則〈不適用〉第 1 類。其餘的檢查由 skill 逐項讀檔，並在輸出裡逐項寫「沒有指令檢查」。

沒有採用的做法：把實作用的 Python 腳本搬進來（規則不准）；現在就在 Swift package 加 flow 的子命令（`flow` 的 skill 叫不到 binary，而且「是 `propositions` 的子命令還是另一個執行檔」是維護者要先決定的事）。

### 判定類別是封閉清單

盲讀者的每一則發現屬於八類之一：`FORWARD`（用到後面才給的東西）、`GAP`（少一步）、`ORDER`（順序不對）、`RETURN`（講完的事又回來講）、`REPEAT`（重複而沒有新的用處）、`CONTRA`（兩處相牴觸）、`OVERCLAIM`（說得比支持的多）、`WORDING`（措辭讓人讀不懂），各帶 `HIGH`、`MEDIUM`、`LOW`，並寫成讀者在那裡會問的一句話。這八類是實作第十六版時用的那一組，是協調者的做法，不是作者定的清單。

逐句檢查的五項照 #164 正文的候選：一句只有一個主要命題；指涉在這一句與它之前的句子裡說得出名字；指出缺口或批評時，說出問題是什麼、原來的結論受不受影響；位置裡的每一條線索不是寫在主命題裡、就是有紀錄說明不放；句子照作者留下的意見做了、而且沒有多做。每一句的結果是 `ok`、`finding`（附第幾項）或 `cannot-tell`，報告為每個主命題與每個位置各列一行，沒列到的就是沒看過（#164 要看得出哪些句子還沒看過、可以分段跑）。

作者定的是「由 agent 逐句判定、審的是 flow 的每一句話」。主命題與位置兩層都走、五項寫在 agent 裡而不是設定檔，是協調者的讀法。

### 一次改一個版本

作者的規則（#149）：flow 一次改一個版本，一個版本要做的事全部做完，才改下一個版本。`flow-revise` 開新版之前先看前一版的完成條件，有沒做完的就不開，並列出還缺什麼。完成條件只有四項：

1. 這一版要改的都已經改進檔案；
2. 整份 flow 由沒讀過先前任何版本的讀者照順序讀過：正文由一位讀，每個附錄各由另一位讀；
3. 讀完之後做的更正，由另一位讀者讀過；
4. `DECISIONS.md` 裡這一版列為要做的每一項，都做了，或有作者說不做的話。

作者對一個版本的意見進下一版；一個版本之內只收事實、數學與引用的錯誤更正，以及上面四項。四項的寫法是協調者的，規則本身是作者的。

改版時沒有被要求改的位置逐字不動；位置改寫或搬到別的觀念時編號不變；新位置用該觀念沒用過的下一個整數；編號不重複使用；不要的位置連同它的來源行搬到 `REMOVED.md`，不刪。

### 核可只記整份 flow，只認作者當次明說

作者的規則：整篇 flow 確認之後才開始寫。`flow-approve` 只在作者於當次訊息明說同意時記一筆，寫進 `APPROVALS.md`：時間、版本、兩個檔的 SHA-256、作者的原話。只追加，不改舊的。下列情形都不算核可，只有這五種：先前的訊息說過；作者只說「繼續」「好」而沒有指這份 flow；skill 自己推斷；讀者沒有發現；用選單問來的答案。

兩個檔的雜湊都與最後一筆核可相同時，這份 flow 算是核可的；任一個改過就不算。這由 `flow-status` 讀出來。第一版不記「某幾節核可」：那需要切出一節的文字來算雜湊，是程式。

讀者的發現擋不擋核可，#142 還沒定。第一版不擋：`flow-approve` 把還沒處理的 `HIGH` 發現列給作者看，由作者決定；擋的只有上一項的完成條件。

### flow 只引用 propositions 的東西，不改它

`plugin.json` 宣告 `"dependencies": ["propositions"]`。`flow` 的 skill 用到 `propositions` 的地方只有這幾種：來源寫 ledger 的命題編號；稿件還沒有 ledger 時指到 `propositions:prop-onboard` 與 `propositions:prop-extract`；檢查 ledger 本身時指到 `propositions:prop-validate`；審 flow 時指到 `propositions:prop-proofread`。`flow` 的 skill 不寫 ledger、附檔、綱要與稿件。

### 測試寫成 Swift 守衛

照 repo 的規則，新的測試放在 `tests/PropositionsKitTests/`。守衛檢查：marketplace 列出 `flow` 且版本與 `plugin.json` 相同；`plugin.json` 宣告依賴；四個 skill 目錄各宣告自己的名稱、沒有審查的 skill；`plugins/flow/` 沒有程式檔，全部文字裡的指令只有那一行；兩個 agent 只有 Read、放在 `propositions`、寫的五種行與格式文件逐字相同；`prop-proofread` 列出兩套 flow 程序、八類與五項；每個檔都被 git 追蹤。既有的 pytest 檔只改讓既有斷言繼續成立的地方。

## Implementation Contract

- `plugins/flow/docs/FLOW.md` 是格式的唯一出處：`FLOW.md` 的五種行與接續行、`SOURCES.md` 的四種行、編號規則、九個角色、`REMOVED.md`、`DECISIONS.md`、`APPROVALS.md`、讀者報告的檔名。`flow` 的 skill 引用它，不重抄表格。
- `flow` 的每個 SKILL.md：frontmatter 的 `name` 等於目錄名；描述寫那一句請求與使用者會說的字；本文寫它讀什麼、寫什麼、不做什麼、下一步是哪個 skill。`flow-status` 的 `allowed-tools` 沒有 Write、Edit、Agent。
- `flow-reader` 與 `flow-sentence-checker`：frontmatter 的工具只有 `Read`；定義裡寫明只由 `propositions:prop-proofread` 派、只拿哪幾個檔、輸出的格式。
- `prop-proofread`：加一節「審一份 flow」，列兩套程序、各派哪個 agent、任務訊息只給哪些路徑、報告存在哪裡；描述加上這個請求的字；既有三套程序的文字不動。`propositions` 的版本照 repo 的慣例升一級。
- `flow-draft`、`flow-revise` 改 `FLOW.md`、`SOURCES.md`、`REMOVED.md`、`DECISIONS.md`；`prop-proofread` 只寫 `readers/` 底下的報告；`flow-approve` 只追加 `APPROVALS.md`；`flow-status` 不寫檔。
- 完成的判定：`swift test` 與 `python3 -m pytest tests/ -q` 通過；`claude plugin validate` 對兩個 plugin 沒有錯誤；`spectra validate idd-142-flow-plugin` 通過；範本的 `FLOW.md` 每一行都是五種行之一、位置的接續行或空行，範本的 `SOURCES.md` 對每個位置恰好一行。
- 範圍內：`plugins/flow/`、`plugins/propositions/` 的兩個 agent、`prop-proofread`、技能對照表與版本、marketplace 的條目、根目錄的 README、CLAUDE.md、CHANGELOG、Swift 守衛。範圍外：`propositions` 的腳本、hook、其他 skill、Swift package 的原始碼、既有的 flow 檔。

## Risks / Trade-offs

- 沒有程式檢查，格式錯了、兩個檔對不上，只能靠 skill 讀出來 → 每個 skill 的輸出逐項寫「沒有指令檢查」；格式刻意簡單（一行一項、來源一行對一行）；機械檢查列為下一個 change。
- 格式與實作的那份檔不同 → 那份檔要先轉一次才能用；轉換不在這裡，列給作者。
- 核心 plugin 因此認得 flow 檔（兩個 agent 與 `prop-proofread` 的一節），而 `flow` 是另一個 plugin → 這是照作者採用的分工表的結果；agent 寫的五種行由守衛與格式文件比對，不會各改各的。
- 四個 skill 的分法、兩套判定的清單、完成條件的四項是協調者的讀法 → proposal 與本檔逐處標明；合併前由作者確認。
- 依賴宣告的行為（裝 `flow` 時自動裝 `propositions`）沒有在這個 marketplace 實測過 → 這個 change 只跑 `claude plugin validate`，不在任何人的機器上安裝；實際安裝時的行為列為未實測，寫在 README 的已知限制。
- 這個 change 疊在 #165 的分支上 → #165 封存之後才併進來，`skill-division` 的 delta 用腳本從封存後的主規格產生，只改兩處、其餘逐字不動（工作單第 1.1 項），之後才開始實作。
- 整篇 flow 可能上千個位置 → `prop-proofread` 讓作者指定範圍（整份、某幾節、某幾個觀念）；盲讀預設正文一位讀者、每個附錄另一位。

## 審查後的修正

獨立審查之後，協調者做了下面七項決定，每項一行；它們不是作者定的。

- F5：一個版本照順序讀過之後，對 `FLOW.md` 的任何改動（更正、這一版欠的項目、當場套用的意見）都記在帶 `Read again in:` 的紀錄裡，有改動觀念的每一部分（正文、每個附錄）各一行；第三項完成條件是這些行點名的報告都在 `readers/`。理由是規格要求正文與每個附錄由不同的讀者讀。
- F6：`Author's words:` 一律逐字引作者的話；更正時引作者要求更正的話，所回答的報告寫在 `Read as:`，不再拿報告名稱代替引文。
- F7：plugin 取不到當下的時刻，所以紀錄的標題寫日期、對話給了時刻才寫時刻與 UTC 偏移、再寫版本；同一天同一版本又沒有時刻時，標題末尾加括號裡的序號，讓每個標題只指一筆。不猜時刻，也不跑指令取時刻。
- J1：照順序的盲讀，一個範圍只在一部分之內；作者指定的範圍跨兩部分時，每部分各讀一次、各由一位新讀者讀。「更正後的觀念再讀一次」對報告還不在 `readers/` 的每一行 `Read again in:` 各讀一次，沒有這樣的行就說沒有。逐句檢查不受此限，一個範圍可以跨部分，由一位檢查者做。
- J2：回答一行 `Read again in:` 的讀法，存成那一行給的名字；那個名字已經在 `readers/` 時，表示這次讀法已經做過，說出來，作者要求時才以下一個空著的整數另存一份。
- J3：不是完成報告的回覆不存：讀者的回覆是空的或不以 `Read:` 那一行結尾，檢查者的回覆是空的或沒有一行給出結果；把回來的內容給作者看，並說要重跑。
- J4：兩套判定程序的回覆都說明沒有指令檢查 flow 檔的格式，這個 skill 也沒有讀檔檢查（`SOURCES.md` 只讀版本那一行），這些檢查由 `flow:flow-status` 報告。

確認審查（一位讀者）之後，協調者又定了下面幾項，同樣不是作者定的；這一批修正沒有再由別的讀者讀過。

- G1：`flow:flow-status` 在第 1 步之前先問資料夾；資料夾沒有 `FLOW.md` 時分兩種：完全沒有 flow 的檔，指向 `flow:flow-draft`；沒有 `FLOW.md` 但有別的 flow 檔，說出有哪些、不指向任何 skill，由作者決定怎麼處理那個資料夾。
- G2：`flow:flow-draft` 在徵求寫檔同意時一起問紀錄標題要用的日期；日期還缺就四個檔都不寫。
- G3：`flow:flow-draft` 的保證句補上定理類環境沒有 label 或沒有名稱時的短寫法。
- G4：一行來源每個版本只帶一個 tag，同一版本裡改寫、搬動或兩者都有時都一樣。
- G5：兩套判定程序的每一則回覆，包含提早停下或沒有存檔的，都說明沒有檢查格式。
- G6：`flow:flow-status` 判定四項完成條件時只指向格式文件，不另外重述。
- G7：tag 的例子都寫成以紀錄標題指名意見的寫法；規格裡的兩個例子也跟著改。
- G8：tag 指名的是記下那則意見的紀錄：這一次的意見或更正是第 5 步寫的那一筆，上一版留到這一版才做的項目是當初記下它的那一筆。`flow:flow-revise` 原本只寫第 5 步的那一筆，與格式文件和範本不一致，這裡對齊格式文件。
