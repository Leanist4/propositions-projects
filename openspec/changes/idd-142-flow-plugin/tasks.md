## 1. 骨架與守衛

- [ ] 1.1 在 `tests/PropositionsKitTests/` 新增 Swift 守衛（design「測試寫成 Swift 守衛」），先寫出最後要成立的事：`plugins/flow/skills/` 恰好五個目錄且各自宣告名稱（requirement「The flow plugin ships one skill for each request」）；`plugin.json` 宣告依賴 `propositions`、skill 的文字不寫 ledger 與稿件（「The flow plugin depends on propositions and changes none of its files」）；`plugins/flow/` 沒有程式檔、文件裡沒有交給直譯器的程式本體（「The flow plugin ships no executable code」，design「第一版不帶可執行程式」）；每個 skill 與 agent 點名格式文件、不重抄它的表（「The format is written in one document」）。還不成立的斷言用 `withKnownIssue` 包住，成立的那一項拿掉。驗證：`swift test` 通過，這幾項列為已知問題；把一個假的 `.py` 放進暫存的 plugin 目錄時，檢查函式回報它。
- [ ] 1.2 [after: 1.1] 建立 `plugins/flow/` 的外殼：`.claude-plugin/plugin.json`（名稱 `flow`、版本 0.1.0、依賴 `propositions`）、`README.md`（做什麼、五個 skill、已知限制：沒有指令檢查、依賴的安裝行為未實測）、marketplace 的條目。完成時 marketplace 列出三個 plugin，`flow` 的版本與它的 manifest 相同（requirement「Plugins monorepo layout with a single tool implementation」；design「flow 只引用 propositions 的東西，不改它」）。驗證：`claude plugin validate plugins/flow` 沒有錯誤；既有的 marketplace 測試通過（只改讓既有斷言成立的地方）。

## 2. 格式

- [ ] 2.1 [after: 1.2] 寫 `plugins/flow/docs/FLOW.md`，是格式唯一的出處（design「flow 檔只有一種寫法」）：七種行與接續行（requirement「A flow file is made of seven kinds of line」）、編號規則（「Ideas and positions carry identifiers that are never reused」）、九個角色與各自的邊界（「A position has one of nine roles」）、主命題與兩種只有功能的寫法（「Every idea states one point」）、`REMOVED.md`（「A position that leaves the flow moves to the removed file」）、`DECISIONS.md`、讀者報告的檔名、`APPROVALS.md` 的一筆（「Decisions, reader reports and approvals are kept beside the flow」）。例子用虛構的內容。驗證：守衛比對文件裡的七種行、九個角色與規格的表一致；規格的 Example 各列在文件的說明下讀得出同樣的結果。
- [ ] 2.2 [after: 2.1] 加範本 `plugins/flow/templates/flow/`（`FLOW.md`、`DECISIONS.md`）與產生讀者版本的那一行指令（design「給讀者看的版本用一行現成指令產生」；requirement「The reader's copy leaves out sources and section notes」）。完成時對範本的 `FLOW.md` 跑那一行指令，輸出沒有 ` || `、沒有版本行與節的說明。驗證：守衛在暫存目錄對範本跑那一行指令並檢查輸出；文件裡的指令與規格的字串相同。

## 3. skill 與 agent

- [ ] 3.1 [after: 2.2] `flow:flow-draft`：從稿件或從作者的想法排出 flow，原文的主張一條不少、定理類環境的內文不動、多出來的句子標 `new` 並列給作者、先給作者看再寫檔（requirement「Drafting keeps every claim of the base text」）；讀檔時逐項寫明沒有指令檢查（「What no command checks is said in the output」）。驗證：守衛斷言 SKILL.md 寫明這四件事、沒有 ledger 時點名 `propositions:prop-onboard` 與 `propositions:prop-extract`、描述含那一句請求。
- [ ] 3.2 [after: 2.2] `flow:flow-proofread` 與兩個 agent `flow-reader`、`flow-sentence-checker`：只判定、不改 flow；盲讀的八類發現與三級嚴重度、逐句檢查的五項與三種結果都寫成封閉清單（design「判定類別是封閉清單」「逐句檢查放在 flow-proofread」；requirement「Judging a flow is done by agents that can only read」）；讀者是新的 agent、只拿讀者版本、正文與每個附錄分開讀；報告存進 `readers/`。驗證：守衛斷言兩個 agent 的 frontmatter 只有 `Read`、定義裡有「只由 `flow:flow-proofread` 派」；SKILL.md 列出八類與五項、寫明不改 `FLOW.md`。
- [ ] 3.3 [after: 2.2] `flow:flow-revise`：前一版沒做完就不開新版並列出缺什麼；完成條件只有四項；先把作者的話逐字記進 `DECISIONS.md` 再改；沒被要求改的位置逐字不動；改過的位置加版本標記；不要的位置搬到 `REMOVED.md`（design「一次改一個版本」；requirement「A flow is revised one version at a time」）。驗證：守衛斷言 SKILL.md 有四項完成條件、「只收事實、數學與引用的錯誤更正」的條文與規格 Example 的四列。
- [ ] 3.4 [after: 2.2] `flow:flow-approve` 與 `flow:flow-status`：核可只認作者在當次訊息明說、五種情形不算、只追加、記整份檔的雜湊；`HIGH` 的發現列給作者看但不擋；狀態只報告、不叫任何 skill 或 agent、不寫檔（design「核可只記整份 flow，只認作者當次明說」；requirement「Only the author's statement in the current message approves a flow」「Reporting the state runs nothing and writes nothing」）。驗證：守衛斷言 `flow-approve` 列出那五種情形與「只追加」、`flow-status` 的 `allowed-tools` 沒有 Write、Edit、Agent。

## 4. 收尾

- [ ] 4.1 [after: 3.1, 3.2, 3.3, 3.4] 寫 `plugins/flow/docs/SKILLS.md`（請求對 skill 的表，與規格 Example 相同）；根目錄 `README.md`、`CLAUDE.md`、`CHANGELOG.md` 提到 `flow`；拿掉守衛裡已成立各項的 `withKnownIssue`。完成時五個描述各寫了那一句請求、屬於別的 skill 的請求點名那個 skill。驗證：`swift test` 與 `python3 -m pytest tests/ -q` 通過，守衛沒有剩下的已知問題。
- [ ] 4.2 [after: 4.1] 最終驗收：`claude plugin validate plugins/flow` 沒有錯誤；`spectra validate idd-142-flow-plugin` 通過；`plugins/propositions/` 與 Swift package 的原始碼相對於這個 change 開始時沒有改動。驗證：三個指令的輸出；`git diff --stat <開始的 commit> -- plugins/propositions Sources` 是空的。
