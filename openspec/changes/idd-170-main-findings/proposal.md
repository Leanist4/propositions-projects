## Why

#170 留言 7363807730 第二節列了十八項：合併前的 main 上原本就有、上一輪沒有改的問題。維護者 2026-12-03 對剩下的項目說「沒問題，照著你的方式改就好」。這個 change 處理其中十七項；第 16 項（用固定的目錄加一份對話紀錄執行 skill 的測試）不做，原因寫在變更紀錄。

## What Changes

- 格式文件：`Releases:` 行（範圍已不存在的重讀）、第 1 版怎麼讀四個條件、每個條件的字到第一個冒號為止、標題一律唯一（有時刻也加計數）、一則紀錄的一項以標題加位置 id 指出、標記裡 `and` 的位置、一份更正清單、「檢查格式的 skill」。
- `flow-revise`：更正清單、`Releases:`、範圍在紀錄寫成時定案、拒絕開新版之後只記錄意見的回覆、計數標題、標記描述不含標題。
- `flow-status`、`flow-approve`：版本讀不到時停下；`flow-approve` 的未完成回覆、記錄前重算 `HIGH` 清單。
- `flow-draft`：等日期時的回覆。
- `prop-proofread`：沒有 idea 的部分不派工；報告完成的判準；路由讀取多讀位置 id 與 `Releases:`。
- `prop-annotate` 的路徑條件；`article-state.md` 的計數是上界。
- `docs/SKILLS.md` 的更正清單。
- 規格：`flow-file`、`flow-skills`、`article-construction` 的相關 requirement，以及讀者點名沒有例子的情境補例子。

## Impact

- 受影響的規格：`flow-file`（5 條 requirement）、`flow-skills`（6 條）、`article-construction`（1 條）。
- 受影響的檔案：`plugins/flow/docs/FLOW.md`、`plugins/flow/docs/SKILLS.md`、四個 flow skill、`prop-proofread`、`prop-annotate`、`docs/skill-setup/article-state.md`、測試。
- 沒有程式碼、hook 或 CLI 的改動。
