## Problem

Leanist4/propositions-projects#198 第 1 輪 verify 指出，`plugins/flow/README.md` 的「When to lay out the flow first」一節有一條走法照 flow skill 的規則做不到。從稿件排出的 flow 有未定內容（`author to decide` 的位置、列給作者的「沒有給出支持的主張」）時，README 要作者「在下一版用 `flow:flow-revise` 定下來，再照順序讀」。照做時，`flow:flow-revise` 不開下一版，列出缺少的 `propositions:prop-proofread` 順讀，於是版本 1 帶著未定內容先被讀，與作者的決定（先定內容、再讀）相反。

同一輪還指出：第二種情況沒有核可，與 `flow:flow-approve` 的開頭不一致（作者已選定在 README 補上）；第三種情況少了照順序讀；「候選、未檢驗」一句讀起來掛在 #152 不檢驗的已定判準上；第一、二種情況對「誰讀過」的說法不一致；README 開頭段落沒有任何檢查，改回單一順序也不會被測試發現；flow-approve 的開頭只檢查含不含 `draft` 一字。

## Root Cause

README 那一節描述版本的運作（何時定下、何時讀），卻沒有對照 `flow:flow-revise` 的版本規則：第 4 步只在前一版完整時開新版，而完整的四個條件之一是整份 flow 已被順讀，這對版本 1 一樣適用（`plugins/flow/docs/FLOW.md` 的「What the records say about a version」）。能在讀之前定下內容的，只有版本之內、作者說立即套用（"apply it now"）的修改（`flow:flow-revise` 第 3 步）。測試只檢查這一節有沒有點名三個 skill、有沒有 `not yet tested`，所以這類寫錯的走法與開頭段落都沒有被檢查到。

## Proposed Solution

- `flow-skills` 新增兩條 requirement，把這次要守住的性質寫成可以檢查的規則：README 那一節說未定內容以版本 1 之內立即套用的修改、在 flow 被讀之前定下來，且不說「in the next version」；README 標題後第一段不含 `before its sentences are written`，`flow:flow-approve` 標題後第一段含 `from a draft`。每條一個 Example 與逐列測試，修正前的 README 會讓測試失敗。
- 依第 1 輪報告第 1 至 5 列改寫 README 那一節，各句對照 `flow:flow-revise`、`flow:flow-approve` 與 `docs/FLOW.md` 的原文。第二種情況補上核可，依據是作者確認過的 Diagnosis Strategy「從稿件排出的 flow，核可後再改稿」與 2026-12-18 的 decision；核可仍只記整份 flow、只認作者當次明說（`idd-142-flow-plugin` 的決定「核可只記整份 flow，只認作者當次明說」）。
- 既有測試：讀實際檔案的三個測試只留 Scenario 層級標記；找段落時把換行也當空白；另加各測一個檢查的案例。CHANGELOG 的條目補上之後加的內容。

這直接移除根本原因：README 不再寫出 skill 不允許的版本順序，新的 requirement 讓同類寫法被測試擋下。

## Non-Goals (optional)

- 不改既有 requirement「The flow documentation describes both orders of writing」；新的性質寫成另外兩條 requirement。
- 不改任何 skill 的步驟、檢查、輸出或寫入的檔案（沿用 `idd-198-when-to-lay-out-flow-first` 的 Non-Goal「不改任何 skill 的步驟、檢查、輸出或寫入的檔案；`flow-approve` 只改開頭那一句敘述」）；`flow:flow-approve` 的開頭這次也不改。
- 不改 `flow-skills` 的 Purpose（#200 追蹤）。
- 不處理內容已定而沒有稿件時該怎麼走，以及沒有 ledger 時「the sources」指什麼（#201 追蹤，要作者決定）。
- 不升版本號；照 `docs/RELEASE-FLOW.md` 在發布時處理。

## Success Criteria

- `swift test --filter FlowWritingOrderDocsTests`：兩條新 requirement 的逐列測試與讀實際檔案的測試，在改 README 之前失敗、改完之後通過；既有六個測試與新增的單項案例通過。
- `spectra coverage idd-198-fix1 --json`：兩個新 Scenario 與兩個新 Example 都有測試標記。
- 本機 CI：`python3 -m pytest tests/ -q` 與 `swift test` 結束碼都是 0。
- 協調者對照原文審查 README 那一節：每一句說的步驟，`flow:flow-draft`、`flow:flow-revise`、`flow:flow-approve` 與 `docs/FLOW.md` 都允許。

## Impact

- Affected specs: flow-skills
- Affected code:
  - Modified: plugins/flow/README.md, tests/PropositionsKitTests/FlowWritingOrderDocsTests.swift, CHANGELOG.md
  - New: (none)
  - Removed: (none)
