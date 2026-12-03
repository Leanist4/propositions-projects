## Context

維護者 2026-12-03 對第 5 輪的回答只說照協調者提議的方式改。以下每一項都是協調者在這句話之下的讀法，可以再改；不是維護者的選擇。

## Goals / Non-Goals

**Goals:** 檢查者的 N3、N4、N5 在規格裡各做最小的改動，並讓對應的測試釘住新的寫法。

**Non-Goals:** 不改 skill 的程序；不改 `structure-batch.py`、`validate-structure.py` 的判定；不動 flow 的規格。

## Decisions

### 邊界列寫成紀錄數（N3）

「100 records in reading order, one of them retired」只有一種讀法：100 筆紀錄、其中一筆退役，所以沒有退役的是 99 筆，走一次完成。原來「99 propositions … and one retired」那一列拿掉，不另外保留，因為它可以讀成 98 筆沒有退役的命題，那樣就沒有釘住邊界。「99 propositions in reading order | in one pass」那一列不動。

### `no-moves` 的樹（N4）

WHEN 寫明 sidecar 裡有樹，THEN 原句不動。加的 Example 用兩列對照：樹已完整、只缺 move 與 type 時走 moves-only 路徑；還有頭是 `pending` 時做一次完整標註。第二列寫成 `pending` 而不寫「樹少一節」：`validate-structure.py --partial` 只容許最後一段的 `head: "pending"`，少了一節的紀錄會在 S1 報 missing record（error），狀態就是 `structure-invalid`，不會是 `no-moves`。

### 沒有不算的段落（N5）

新情境的 WHEN 照 requirement 本文的說法「there is no uncovered run that the skill did not count」，THEN 是不問、不傳；那一列移到新情境自己的 Example，原 Example 只留兩列，都在原情境的 WHEN 之內。

## Risks / Trade-offs

- `article-state.md` 的 `grep` 依行判斷：一行若帶有巢狀的 `retired` 鍵，它不會被數到，而 `structure-batch.py` 的 `load` 只看最上層的鍵，會數到它。SCHEMA.md 沒有任何其他物件帶 `retired` 鍵（`retired` 只是命題紀錄最上層的欄位；它自己的鍵與 `scope_qualifiers`、`replaced_by` 的物件都沒有），所以合乎 schema 的帳冊兩者一致；新測試在 SCHEMA.md 加了第二個 `retired` 鍵時會失敗，提醒重讀那段說明。
- 兩份規格的 Example 由測試直接讀表格；改了表頭以外的字，測試會失敗，這是刻意的。
