## Why

#170 檢查表的第 4 項：三份文件對「沒有命題涵蓋的文字由誰接受」說法不同。`prop-extract` 第 7 步與 `prop-write` 的 W5 說由作者接受或送回抽取，skill 不代使用者接受；`article-state.md`（`prop-status` 與 `prop-all` 用）讓模型決定哪些段落不算，並把它們當成已讀、已接受的傳給 `prop-annotate`；`prop-annotate` 的 A1 遇到任何沒涵蓋的文字就停，也沒有辦法得知某段已被接受。維護者 2026-12-03 說「沒問題，照著你的方式改就好」。

## What Changes

- `article-state.md`：沒算進去的段落列給作者、問一次；只把作者接受的傳給 `prop-annotate`，並說明是作者在這次對話接受的。
- `prop-annotate` 的 A1：每個沒涵蓋的段落都是作者在這次對話接受的才往下做；否則停下，點名沒被接受的段落。
- 規格：`article-analysis`「Coverage is judged from the uncovered text」、`article-construction`「Annotation starts from a validated, fully covered ledger」。

## Impact

- 受影響的規格：`article-analysis`、`article-construction` 各 1 條 requirement。
- 受影響的檔案：`plugins/propositions/docs/skill-setup/article-state.md`、`plugins/propositions/skills/prop-annotate/SKILL.md`、測試。
- 不新增檔案格式：檔案裡沒有既有的接受紀錄，所以接受只在作者給的那一次對話有效。
