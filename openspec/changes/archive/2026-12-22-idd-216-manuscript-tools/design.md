## Context

marketplace 的名稱是 plugin id 的後半（`propositions@<marketplace>`），也是 cache 與資料目錄路徑的一部分。改名因此碰得到已安裝的使用者，不只是文件。

## Goals / Non-Goals

**Goals:** 新安裝用新名稱；用舊名稱安裝的人更新之後，skill 照常運作；下次改名不會再弄壞 skill。

**Non-Goals:** 不替使用者自動搬移安裝。

## Decisions

### Skill 只寫 Claude Code 會代換的那一種寫法

`PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"` 由 Claude Code 在載入 SKILL.md 時換成正在執行的那一份 plugin。考慮過兩種做法而不採用：把 cache 路徑裡的名稱換成新的，會讓舊 id 的安裝在更新後找不到 plugin；兩個名稱都找，仍然可能挑到不是正在執行的那一份，而且下次改名還要再改。同一批 skill 開頭讀共用檔時已經依賴這種代換，所以沒有增加新的前提。

### 先改 repository 的名稱，再合併

GitHub 會把舊網址轉到新網址，所以先改名時，已發布的 hook 照常下載。反過來先合併的話，新的 hook 會向還不存在的網址下載。

### 遷移說明寫實測到的行為

README 在 2026-08 寫過「顯示的名稱會跟著 manifest 更新」，現在的版本不會。說明改寫成這次量到的行為，並註明 Claude Code 的版本與日期。

## Risks / Trade-offs

- 舊網址的轉址只在舊名稱沒有被別的 repository 使用時有效。README 與 CHANGELOG 都寫明。
- 移除舊 marketplace 會刪掉 plugin 的資料目錄，裡面的 binary 要再下載一次。README 寫明。
