## 1. 基底、規格與守衛

- [x] 1.1 把這條分支接到 #165 封存之後的分支上，並讓三份規格對得上當時的主規格：`umbrella-marketplace-layout` 的 MODIFIED 區塊從主規格重新產生並與現在這一版對照（requirement「Plugins monorepo layout with a single tool implementation」）；`skill-division` 的 delta 用腳本從主規格產生，只改兩處（`prop-proofread` 那一列的對象加上 flow；它主持的程序從三套改成五套），其餘逐字不動（design「審 flow 放在 prop-proofread，flow plugin 只有四個 skill」；requirement「The plugin ships one skill for each request」「A skill that judges does not fix」）。完成時這個 change 的每個 MODIFIED 區塊與主規格的差異只有這幾處。驗證：腳本印出的 diff；`spectra analyze idd-142-flow-plugin` 沒有 Critical 與 Warning；`spectra validate idd-142-flow-plugin` 通過。
- [x] 1.2 [after: 1.1] 在 `tests/PropositionsKitTests/` 新增 Swift 守衛（design「測試寫成 Swift 守衛」），先寫出最後要成立的事：`plugins/flow/skills/` 恰好四個目錄、各自宣告名稱、沒有審查的 skill（requirement「The flow plugin ships one skill for each request」）；`plugin.json` 宣告依賴、skill 的文字不寫 ledger 與稿件（「The flow plugin depends on propositions and changes none of its files」）；`plugins/flow/` 沒有程式檔，全部文字裡的指令只有 `shasum -a 256 FLOW.md SOURCES.md`（「The flow plugin ships no executable code」，design「第一版不帶可執行程式」）；`flow` 的 skill 點名格式文件、不重抄它的表，agent 寫的五種行與格式文件逐字相同（「The format is written in one document」）。還不成立的斷言用 `withKnownIssue` 包住，成立的那一項拿掉。驗證：`swift test` 通過，這幾項列為已知問題；把一個假的 `.py` 與一段 `jq '…'` 放進暫存的 plugin 目錄時，檢查函式各回報一則。
- [x] 1.3 [after: 1.2] 建立 `plugins/flow/` 的外殼：`.claude-plugin/plugin.json`（名稱 `flow`、版本 0.1.0、依賴 `propositions`）、`README.md`（做什麼、四個 skill、審查在 `propositions:prop-proofread`、已知限制：沒有指令檢查、依賴的安裝行為未實測）、marketplace 的條目。完成時 marketplace 列出三個 plugin，`flow` 的版本與它的 manifest 相同（design「flow 只引用 propositions 的東西，不改它」）。驗證：`claude plugin validate plugins/flow` 沒有錯誤；既有的 marketplace 測試通過（只改讓既有斷言成立的地方）。

## 2. 格式

- [x] 2.1 [after: 1.3] 寫 `plugins/flow/docs/FLOW.md`，是格式唯一的出處：`FLOW.md` 的五種行與接續行（requirement「A flow file is made of five kinds of line」）、編號規則（「Ideas and positions carry identifiers that are never reused」）、九個角色與各自的邊界（「A position has one of nine roles」）、主命題與兩種只有功能的寫法（「Every idea states one point」）、`SOURCES.md` 的四種行與「每個位置一行來源」（「The flow file holds only what a reader is given」，design「FLOW.md 只放讀者看得到的，來源另放一份檔」）、`REMOVED.md`（「A position that leaves the flow moves to the removed file」）、`DECISIONS.md`、讀者報告的檔名、`APPROVALS.md` 的一筆（「Decisions, reader reports and approvals are kept beside the flow」）。例子用虛構的內容。驗證：守衛比對文件裡的五種行、四種行、九個角色與規格的表一致；規格的 Example 各列在文件的說明下讀得出同樣的結果。
- [x] 2.2 [after: 2.1] 加範本 `plugins/flow/templates/flow/`（`FLOW.md`、`SOURCES.md`、`DECISIONS.md`）。完成時範本的 `FLOW.md` 每一行都是五種行之一，範本的 `SOURCES.md` 對 `FLOW.md` 的每個位置恰好一行、順序相同。驗證：守衛逐行檢查兩個範本檔並比對位置編號。

## 3. flow 的 skill

- [x] 3.1 [after: 2.2] `flow:flow-draft`：從稿件或從作者的想法排出 flow，原文的主張一條不少、定理類環境的內文不動、多出來的句子在來源寫 `new` 並列給作者、先給作者看再寫檔、已有 flow 時不覆寫而指到 `flow:flow-revise`（requirement「Drafting keeps every claim of the base text」）；讀檔時逐項寫明沒有指令檢查（「What no command checks is said in the output」）。驗證：守衛斷言 SKILL.md 寫明這五件事、沒有 ledger 時點名 `propositions:prop-onboard` 與 `propositions:prop-extract`、描述含那一句請求。
- [x] 3.2 [after: 2.2] `flow:flow-revise`：前一版沒做完就不開新版並列出缺什麼；完成條件只有四項；先把作者的話逐字記進 `DECISIONS.md` 再改；沒被要求改的位置逐字不動；改過的位置在來源行加版本標記；不要的位置連同來源行搬到 `REMOVED.md`（design「一次改一個版本」；requirement「A flow is revised one version at a time」）。驗證：守衛斷言 SKILL.md 有四項完成條件、「只收事實、數學與引用的錯誤更正」的條文與規格 Example 的四列，缺讀者時指到 `propositions:prop-proofread`。
- [x] 3.3 [after: 2.2] `flow:flow-approve` 與 `flow:flow-status`：核可只認作者在當次訊息明說、五種情形不算、只追加、記兩個檔的雜湊；`HIGH` 的發現列給作者看但不擋；狀態只報告、不叫任何 skill 或 agent、不寫檔（design「核可只記整份 flow，只認作者當次明說」；requirement「Only the author's statement in the current message approves a flow」「Reporting the state runs nothing and writes nothing」）。驗證：守衛斷言 `flow-approve` 列出那五種情形與「只追加」、`flow-status` 的 `allowed-tools` 沒有 Write、Edit、Agent。

## 4. 審 flow

- [ ] 4.1 [after: 2.1] 在 `plugins/propositions/agents/` 新增 `flow-reader` 與 `flow-sentence-checker`，並在 `prop-proofread` 加一節「審一份 flow」：兩套程序、各派哪個 agent、任務訊息只給哪些路徑、讀者是新的 agent、正文與每個附錄分開讀、報告存進 `readers/`、不改 flow 的任何檔；盲讀的八類與三級嚴重度、逐句檢查的五項與三種結果都寫成封閉清單，逐句報告逐句列出（design「兩個 agent 放在 propositions，只寫它們用得到的格式」「判定類別是封閉清單」；requirement「Judging a flow belongs to prop-proofread and is done by agents that can only read」）。`prop-proofread` 既有三套程序的文字不動；描述與 `plugins/propositions/docs/SKILLS.md` 加上這個請求；`propositions` 的版本升一級。驗證：守衛斷言兩個 agent 的工具只有 `Read`、定義裡有「只由 `propositions:prop-proofread` 派」、五種行與格式文件逐字相同；`prop-proofread` 列出八類與五項、寫明不改 flow 的檔；`git diff` 顯示既有三套程序的行沒有被改。

## 5. 收尾

- [ ] 5.1 [after: 3.1, 3.2, 3.3, 4.1] 寫 `plugins/flow/docs/SKILLS.md`（請求對 skill 的表，與規格 Example 相同，含指到 `propositions:prop-proofread` 的兩列）；根目錄 `README.md`、`CLAUDE.md`、`CHANGELOG.md` 提到 `flow`；拿掉守衛裡已成立各項的 `withKnownIssue`。完成時四個描述各寫了那一句請求、審查的請求點名 `propositions:prop-proofread`。驗證：`swift test` 與 `python3 -m pytest tests/ -q` 通過，守衛沒有剩下的已知問題。
- [ ] 5.2 [after: 5.1] 最終驗收：`claude plugin validate` 對 `plugins/flow` 與 `plugins/propositions` 沒有錯誤；`spectra validate idd-142-flow-plugin` 通過；`plugins/propositions/` 相對於這個 change 開始時只改了兩個 agent、`prop-proofread`、技能對照表與版本，Swift package 的原始碼沒有改動。驗證：三個指令的輸出；`git diff --stat <開始的 commit> -- plugins/propositions Sources` 只列出那幾個檔。
