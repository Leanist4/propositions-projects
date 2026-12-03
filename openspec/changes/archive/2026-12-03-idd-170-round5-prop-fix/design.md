## Context

維護者 2026-12-03 對第 5 輪的回答只說照協調者提議的方式改。以下每一項都是協調者在這句話之下的讀法，可以再改；不是維護者的選擇。

## Goals / Non-Goals

**Goals:** 讓 `article-analysis`「Each state has one action」裡每一列 Example 都落在它所屬情境的 WHEN 之內，並且對樹已完整只用一個說法。

**Non-Goals:** 不定義「the tree is in place」的判定方式；不改 `prop-annotate` 的程序、`structure-batch.py` 或 `validate-structure.py`；不動 `article-construction` 與 flow 的規格。

## Decisions

### 樹還有頭是 `pending` 自成一個情境

第一個情境的 WHEN 說樹已完整，所以「還有頭是 `pending`」那一列不能留在它的 Example 裡。新情境的 WHEN 只寫狀態與 `pending` 的頭，THEN 照 requirement 本文「otherwise does everything that is missing by one full annotation」寫；它的 Example 只有這一列。原情境與它的 Example 留在原位，新情境放在它們之後。

### 一個說法：「the tree is in place」

requirement 本文、原情境的 THEN 與 Example 的欄位都已經寫「the tree is in place」，所以原情境的 WHEN 改成這個說法，不另造新詞。這個說法在 `prop-annotate`、`article-state.md` 與結構腳本裡都沒有可以操作的定義；那是另一個問題，留給另開的 issue。

## Risks / Trade-offs

- 兩個 Example 由測試直接讀表格；改了表頭以外的字，測試會失敗，這是刻意的。
- 封存會整條取代被修改的 requirement，連同它的 `@trace` 區塊；封存後要用還原腳本把區塊放回去，並確認數量沒有變少。
