## Context

#176 的 Expected 要三處說同一個版本，表也要說到那個版本。維護者 2026-12-03 對第 5 輪的回答只說照協調者提議的方式改；以下是協調者在這句話之下的讀法，可以再改。

## Goals / Non-Goals

**Goals:** 三處版本一致；表的 v1.8、v1.9 兩列照驗證器的原始碼與實測寫。

**Non-Goals:** 不改驗證器；不讓驗證器開始讀 `replaced_by`；不改 manifest 的 `version`。

## Decisions

### 範圍定為 1.9

帳冊範本寫 1.9，`docs/SCHEMA.md` 說到 1.9，manifest 的 `description` 也寫 1.9，所以三處都寫 1.9。規格的括號原本寫 1.5，比 README 還舊，一起改。

### 兩列寫的是驗證器做什麼

表頭是「Validator behavior」，所以兩列先說驗證器不讀 `replaced_by`、沒有規則依 1.8 或 1.9 開關，因此這兩版的帳冊得到的檢查與 v1.7 相同；再說檢查 `replaced_by` 的是 `propositions revise check`。這樣讀者不會以為驗證器通過就代表 `replaced_by` 也對。

### 表按版本排

原表 v1.7 排在 v1.6 前面。加兩列時改成按版本排，測試也照這個順序釘住每一列。

## Risks / Trade-offs

- 測試用正規表示式抓三處的版本；有人改了句型（例如不再寫「currently up to」），測試會失敗，要回頭看三處是否仍一致。這是刻意的。
