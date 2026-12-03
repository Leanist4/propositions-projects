## Context

維護者 2026-12-03 對第 4 輪的回答只說照協調者提議的方式改。以下每一項都是協調者在這句話之下的讀法，可以再改；不是維護者的選擇。

## Goals / Non-Goals

**Goals:** 讀者在第 4 輪回報、經協調者對照檔案確認的六項（L3-1 到 L3-6），每項做最小的改動。

**Non-Goals:** 不新增腳本或檔案格式；不改 `prop-status`、`prop-all` 的 SKILL.md；不改 `structure-batch.py` 的判定。

## Decisions

### 數沒有退役的命題（L3-1）

`article-state.md` 不得自帶程式（`test_analyze_holds_no_program_of_its_own` 禁止 `python3 -c`）。查過 plugin 自己的腳本與命令列工具：在 `no-structure` 狀態下，沒有一支不需要 sidecar 就能印出沒有退役命題數的腳本（`structure-batch.py split` 與 `structure-metrics.py` 都要 sidecar；`validate-propositions.py` 印的 `Props:` 含退役的；`check-extraction-coverage.py` 的 `candidates` 只數範圍內的；命令列工具要經 launcher，而 launcher 那一行只能寫在 skill 自己的文字裡）。所以沿用這份檔案已經用的 `grep -c`，改成依 SCHEMA.md 的寫法數：`retired` 是物件鍵，JSON 字串後面不會接冒號，所以 `"retired"` 後接冒號只會是鍵。指令排除空行、`//` 開頭的行與帶 `retired` 鍵的行，剩下的就是 `structure-batch.py` 的 `load` 留下的紀錄。沒採用的讀法：`python3 -c` 解析 JSON（測試禁止）。

### 100 數什麼（L3-2）

在 `prop-annotate` 的 A1 與兩份規格寫明 100 數的是沒有退役的命題（沒有 `retired` 鍵的紀錄），與 `article-state.md` 同一個數法。

### 閱讀順序只在沒有 sidecar 時決定路徑（L3-3）

把依閱讀順序分路的情境與 Example 限定在沒有 sidecar 的帳冊，並在表下說明樹已完整、只缺 move 與 type 的 sidecar 不論長度與順序都走 moves-only 路徑。

### `no-moves` 由 `prop-annotate` 選路徑（L3-4）

`validate-structure.py --partial` 容許 `head: pending`，所以樹未完成的 sidecar 也可能落在 `no-moves`。狀態端改成只呼叫 `prop-annotate`，由它照 `article-construction` 的條件選路徑。

### 情境與接受（L3-5）、沒有不算的段落（L3-6）

「Uncovered text stops annotation」的 WHEN 補上作者未接受；沒有不算的段落時不問、不傳，並在 Example 加一列。

## Risks / Trade-offs

- grep 依行判斷：一行若是 `//` 註解以外的非 JSON 內容，結果與 `load` 不同；但這個狀態之前 `validate-propositions.py` 已經通過，每一行都是紀錄。
