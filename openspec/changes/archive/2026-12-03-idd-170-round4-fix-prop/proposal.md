## Why

#170 第 4 輪的規則加上之後，讀者回報六項，協調者逐項對照檔案確認成立（L3-1 到 L3-6）：`article-state.md` 用 `grep -c '"retired"'` 扣除退役命題，會把字串值剛好是 `retired` 的行也扣掉；100 的門檻只在 `article-state.md` 說明要數沒有退役的命題，`prop-annotate` 與兩份規格沒說；`article-construction` 依閱讀順序分路的情境與 Example 沒寫明是沒有 sidecar 的帳冊，與「只缺 move 與 type 時走 moves-only 路徑」相撞；`no-moves` 在狀態表與 `article-analysis` 直接指定 moves-only 路徑，與 `article-construction` 的條件（樹已完整才走）不一致；「Uncovered text stops annotation」情境沒有寫作者未接受；沒有不算的段落時，`article-state.md` 與規格沒說要不要問作者。

這一輪的規則都是協調者在維護者那句一般性的回答之下的讀法，不是維護者在選項之間的選擇。

## What Changes

- `article-state.md`：用一個 grep 依鍵直接數沒有退役的命題（取代相減）；`no-moves` 的動作改成呼叫 `prop-annotate`，由它在樹已完整時走 moves-only 路徑、否則做一次完整標註；沒有不算的段落時不問、不傳。
- `prop-annotate` 的 A1：說明 100 數的是沒有退役的命題。
- 規格：`article-construction`「Annotation starts from a validated, fully covered ledger」與「Each construction request is its own skill」；`article-analysis`「Each state has one action」與「Coverage is judged from the uncovered text」。

## Impact

- 受影響的規格：`article-construction` 2 條、`article-analysis` 2 條 requirement。
- 受影響的檔案：`plugins/propositions/docs/skill-setup/article-state.md`、`plugins/propositions/skills/prop-annotate/SKILL.md`、測試。
- `prop-status` 與 `prop-all` 的 SKILL.md 沒有提到門檻或 moves-only 路徑，不改。
