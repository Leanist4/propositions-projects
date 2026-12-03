## Context

維護者 2026-12-03 的話：「沒問題，照著你的方式改就好」。以下是協調者在這句話之下的讀法，可以再改；不是維護者在選項之間的選擇。

## Goals / Non-Goals

**Goals:** brief 第 C 部分：只有作者接受沒涵蓋的文字。

**Non-Goals:** 不新增記錄接受的檔案；`prop-extract`、`prop-write` 已經寫明由作者接受，不改。

## Decisions

### 接受的紀錄放在哪裡

查過 `prop-extract`（第 7、8、11 步）與 `prop-write`（W5）：接受的段落寫進給作者的回報，不寫進檔案；`check-extraction-coverage.py` 也只排除五種結構，沒有讀接受紀錄的選項。所以檔案裡沒有既有的紀錄，照 brief 不另立檔案：接受只在作者給的那一次對話有效。沒採用的讀法：在 `_meta.json` 的 coverage 裡加一個接受欄位（brief 說不另立）。

### 誰問、問幾次

`article-state.md` 判斷哪些段落不算進狀態，這仍是模型的判斷，但它只決定狀態、不代表接受。它把這些段落列給作者、問一次；作者接受的才傳給 `prop-annotate`，並說明是作者在這次對話接受的。

### `prop-annotate` 何時往下做

每個沒涵蓋的段落都是作者在這次對話接受的才往下做。別的 skill 傳來的段落，只有在它說明是作者接受的時候才算；`prop-annotate` 自己不接受任何段落。

## Risks / Trade-offs

- 接受不寫進檔案，換一次對話就要再問一次。這是 brief 要求不另立檔案的結果。
