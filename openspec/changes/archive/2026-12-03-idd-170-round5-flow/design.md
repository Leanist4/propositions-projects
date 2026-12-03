## Context

這個 change 只處理檢查者回報、協調者確認的八項（F1 到 F8）。每一項都用檢查者提出的句子，除非那句會改掉既有測試釘住的句子；那時保留原句，把新的子句接在後面。

## Goals / Non-Goals

- Goals：八項各在 skill、格式文件與規格裡說法一致；每一項有測試釘住新寫法，搬動的 Example 列有測試確認不在原處。
- Non-Goals：不新增八項以外的規則。下列相鄰的地方照現況留著，列在回報裡：`FLOW.md` 對更正寫 `Read as:` 子句的那一段（只寫位置）、`flow:flow-revise` 第 5 步同樣的那一句、最後一節「A finding whose position was changed」那一句、情境「Reading the corrected ideas again takes its ranges from the records」的 THEN。

## Decisions

### 化解衝突的部分在沒有紀錄時立刻記下

同一段話也要求修改時，原本 `Supersedes:` 寫在記下這段話的那則紀錄。修改要到下一版而作者不同意記下、或新版本被拒而作者不記意見時，沒有那則紀錄。這時化解衝突或撤回請求的那一部分照「不要求修改」的寫法記在當前版本，修改的要求仍照它自己那一條：作者沒有同意記下的意見不會因此被記下。沒有採用的寫法：把整段話都記在當前版本，那會記下作者沒有同意記的意見。

### 沒有被滿足的請求就是要求修改

位置沒有滿足依然有效的請求時，那段話要求位置改變，所以走要求修改的那一條。原本那一列「什麼都沒套用」只在 `K4.2` 已經沒有票價時成立，列裡補上這個條件。

### point 的發現

檢查者的句子會把「the item of a position includes the clause of Read as: that names that position」與「the position it names was changed after the reading in answer to it」改掉，這兩句都有測試釘住。這裡保留兩句原文：在第一句後面接上 point 的子句，在最後一節的第一句之後加一句「第一種情況對 point 一樣成立」。意思與檢查者的句子相同。

### 完成與 Supersedes 的範圍

兩句都照檢查者的句子加在 `FLOW.md` 與規格的修訂 requirement。

### 仍欠的閱讀

規格裡再讀修正的那一句改用 `FLOW.md` 對「仍欠的閱讀」的定義，它同時排除被釋放的與已經在 `readers/` 的報告。情境的 WHEN 補上被釋放的那一條。

### Example 的位置

兩列各搬到一個新的情境底下，WHEN 是「main sections 之前有 idea、兩個附錄、其中一個沒有 idea」。原來的 Example 各少一列，釘住列數的測試跟著改。

### 送回之後的不完整版本

第 8 步先判定四個條件；條件都成立而值或清單不同時，送回第 2 步。第 3 步若這時發現版本不完整，這次執行其實問過核可，所以回覆不能說「沒有請求核可」。第 9 步加一個第一行的寫法，其餘各行照不完整版本的回覆。Example 新列放在「重新給作者看」那四列之後，最後兩列不動。

## Risks / Trade-offs

- 這個 change 只有寫手自己讀過差異，沒有別的讀者。
- 既有測試改了四處斷言：「what a version accepts」那一列的第一格、兩個 Example 改讀新的標題、「the readers of the whole flow」的列數從 4 變 3、「what is computed again before recording」最後一欄從六列變七列。
