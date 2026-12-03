## Context

這個 change 只處理兩處互相矛盾的句子，改法照複核代理回報的最小改動。沒有新的行為種類：兩種結果（重新給作者看、說明哪個條件不成立）原本都有，這裡只定兩者同時成立時的先後。

## Goals / Non-Goals

- Goals：兩處的句子不再互相矛盾；每一處有測試釘住新寫法，並確認舊寫法不在。
- Non-Goals：不新增規則。下列各項留著不改，列在 PR 與 #170：混合情況下 `Supersedes:` 寫在哪一則、`point` 的發現怎麼由修改回應、「completed」對 `flow-draft` 寫的紀錄怎麼算、一行 `Supersedes:` 撤回同一位置的幾個項目，以及幾處 Example 的位置與措辭。

## Decisions

### 條件先於值與清單

有條件不再成立時，版本已經不完整，重新給作者看也不能核可，所以先判定條件。這與「版本不完整就不請求核可」一致，也讓回覆不會說成「沒有請求核可」。沒有採用的寫法：先看值、值不同就回第 2 步（現行第 8 步的順序），它在兩件事同時發生時會給出與規格相反的回覆。

既有測試釘住的句子都保留原樣，新的子句接在後面，所以只有一處既有斷言要改：Example「what is computed again before recording」的最後一欄從五列變六列。

### 只有附錄的 flow

THEN 加上「that holds an idea」。Example 的列不動。

## Risks / Trade-offs

- 這個 change 沒有別的讀者讀過，只有協調者讀過差異。
- 兩列 Example（「main sections, Appendix A, and Appendix B with no idea」等）仍放在 WHEN 與它們不合的情境底下，這次沒有搬。
