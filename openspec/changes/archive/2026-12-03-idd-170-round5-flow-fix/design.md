## Context

這個 change 只處理檢查者在第 5 輪 flow 這一側之後回報、協調者確認的六項（X1 到 X6）。每一項都盡量用檢查者或協調者給的句子；那句會改掉既有測試釘住的句子時，保留原句，把新的子句接在後面，或在旁邊另加一句。

## Goals / Non-Goals

- Goals：六項各在 skill、格式文件與規格裡說法一致；每一項有測試釘住新寫法；搬動的 Example 列有測試確認它們只在新的位置。
- Non-Goals：不新增六項以外的規則。下列五點照現況留著，另開 issue：F1 新加的那一列由標籤還是內容來讀；那一列「not recorded」指的是什麼；立刻記下的那則紀錄何時寫；「What a version accepts」列出的例外；核可第 5 列兩次重讀之間改了什麼。相鄰而沒有列在這次範圍的地方也照現況留著：`flow:flow-approve` 第 4 步「另有原因被改的位置」那一句只寫位置；規格裡「found incomplete before the flow is shown」那一句不動。

## Decisions

### 被拒的新版本與立刻記下的那則紀錄

第 3 步規定：同一段話也要求修改、而這次執行沒有紀錄記下它時，化解衝突或撤回請求的那一部分立刻記在當前版本的一則紀錄裡。新版本被拒時，第 4 步原本說「不改流程的任何檔案」，第 9 步的停止回覆也這樣說，兩者與第 3 步相撞。第 4 步改成「除了第 3 步立刻記下的那則紀錄，不改流程的任何檔案」；第 9 步加一個第一行的寫法，照 `flow:flow-approve` 第 9 步「the first line is instead」的格式，其餘各行照原來的停止回覆。第一行用 `<The settlement | The withdrawal>` 兩個寫法，因為那段話可能是化解衝突，也可能是撤回請求。規格在記下意見的那一句後面加一句停止回覆的要求，並加一個情境與一列 Example；情境只寫被拒與已經立刻記下，不寫那則紀錄何時寫。沒有採用的寫法：把新的一列加進「a refused version 4」，那會讓一列的結果不在那個情境的 THEN 裡。

### 送回之後的第 3 步

第 3 步原本的第一句不分情況地說「沒有請求核可」，理由是「第 4、5 步沒有跑」。那一句有測試釘住，所以不在句中插入條件，而是在整句前面加「Unless step 8 sent the run back to step 2,」。這樣送回的情況也被排除在「給第 2 步的檢查、不給 SHA-256 值與發現清單」之外，所以在送回的那一句後面補上：其餘各行照不完整版本的回覆，照樣給第 2 步的檢查，不給值與清單，不帶「第 4、5 步沒有跑」的理由。

### 為了再給作者看而重讀時版本不完整

規格最後一句與 `flow:flow-approve` 的保證都在原句後面接上例外：為了再給作者看而重讀時發現版本不完整，什麼都不再給看、什麼都不再問。送回後不完整的回覆那一句補上不給 SHA-256 值與發現清單。原本第 5 到 7 列描述的都是「條件不再成立、不再給作者看」，搬到新的情境底下；新情境的 WHEN 同時涵蓋兩個時點：記錄前重讀時條件已不成立（第 6、7 列），以及記錄前條件仍成立、但為了再給作者看而重讀時不成立（第 5 列）。三列逐字搬動，順序不變。

### 再讀修正的範圍

情境 THEN 的「not yet in `readers/`」後面接上「and that no line `Releases:` of a later entry names」，與 requirement 用的「仍欠的閱讀」一致。

### point 的回應

`FLOW.md` 對更正寫 `Read as:` 子句的那一句、`flow:flow-revise` 第 5 步的同一句，都在原句後面接上 point 的寫法：point 的子句點名同一份報告，引用 `<idea id> point` 上的 `HIGH` 發現。最後一節「另有原因被改的位置不算回應」那一句後面另加一句：point 也一樣。這兩處原句都有測試釘住，所以只接不改。

### Example 的位置

判定與狀態兩條 requirement 都沒有涵蓋「有正文」的流程的一般情境，所以各加一個，放在「只有附錄」的情境之前。判定的新情境 WHEN 寫「有 idea 在正文、每個附錄都有 idea」，不寫「第一個附錄行之前」，因為「沒有附錄」那一列沒有附錄行。狀態的新情境兩列結果相反，THEN 寫成依 `readers/` 有沒有 `v3-read-main-1.md` 而定。

## Risks / Trade-offs

- 這個 change 只有寫手自己讀過差異，沒有別的讀者。
- 既有測試改了五處斷言，列在 tasks 1.1：`FlowRound5Tests` 的 F8（七列、第五列）、`FlowMainFindingsTests` 的 B7／B8（七個結果）、`FlowRound4AgreementTests`（第三條件那一列改讀新的 Example）、`FlowRound4FixFlowTests` 的 L2-4／L2-8（最後一列）、`FlowSecondReadingTests`（「the readers of the whole flow」列數由 3 改 1）。
- 封存會整條取代被修改的 requirement，連帶拿掉它們的 `@trace` 區塊；封存後用還原腳本從封存前的 commit 放回，數量要與封存前相同。放回的區塊仍是原來的內容，不會列出這次新加的測試檔。
