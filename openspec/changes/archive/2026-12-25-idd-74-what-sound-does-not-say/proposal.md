## Why

`docs/OBLIGATIONS.md` 把「完全合理」（sound）定義成義務表每一列都是通過或不適用，沒有說這個詞不保證什麼，讀者可能把它讀成「這篇文章好」。表也不記一筆命題對整篇論證有多關鍵，文件沒有說這是刻意的（#74）。

## What Changes

- 說明文件在定義這個詞的地方寫明：它只說文章通過表所要求的，不說文章有沒有意思、有沒有說服力。這是說明，不是表以外的條件。
- 同一處寫明表不記命題的關鍵程度，以及理由。
- 規格 `article-obligations` 要求這兩點。

## 決定與理由

維護者 2026-12-25 同意 #74 診斷的建議：

- 不加欄位，也沒有任何一列隨命題的關鍵程度改變。如果有一列隨它改變，「每一列都通過」在每篇文章的意思就不同。
- 先驗哪些命題是工作順序，不是義務。它可以從現有資料算出：依存樹上掛在它底下的命題數、引用它的命題數、它是不是主旨或假設。

## Non-Goals

- 不寫算出這個順序的工具。
- 不為這兩段加守衛：規格 `article-obligations` 已說明，找字句只看得出句子在，看不出文件有沒有說清楚；守衛檢查的項目不變。

## Impact

- Affected specs: article-obligations
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/docs/OBLIGATIONS.md, CHANGELOG.md
  - Removed: (none)
