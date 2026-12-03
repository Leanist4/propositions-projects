## Context

`idd-170-second-reading` 已封存。兩位獨立讀者讀了它的改動（12 項與 29 項發現）；協調者把每一句引文與 main 比對，只把那個 change 造成的十三項交給這一輪，並逐項寫明要怎麼改。flow 沒有可執行的程式，守衛是 `tests/PropositionsKitTests/` 的 Swift 文字測試。

規格方面，這一輪改的 `flow-file` 三條、`flow-skills` 三條 requirement 都沒有 `@trace` 區塊；封存後照 repo 的做法跑一次還原，區塊數不得少於 139。

## Goals / Non-Goals

**Goals:**

- 十三項照協調者寫的做，不另立新規則；做不到的寫明原因。
- 每一處改的文字先有會失敗的測試；第 12 項的測試改動用一次植入的刪除證明它會失敗。

**Non-Goals:**

- 不改程式、CLI、版本號；不處理 main 原有的文字；不定好幾則 `Applied:` 紀錄哪一則管一個句子。

## Decisions

### 下一步的情境與第一個成立的列一致（第 1 項）

較早的情境改成「不欠任何改動或項目，且還沒有順讀」才點名 `propositions:prop-proofread`，並加一個兩列的 Example（不欠時點名 `prop-proofread`，欠一項時點名 `flow:flow-revise`）。順序沒有改。

### 已給出的名稱算已占用；回應那一行的閱讀不是新名稱（第 2、3 項）

這是協調者的讀法，不是維護者的決定；它取代上一個 change 的第 3 個選擇（同一個名稱可以再給一次）。

- 新名稱的整數是 `readers/` 裡同種類、同範圍、同版本的報告，與該版本各則紀錄的 `Read again in:` 已給出的同種類、同範圍、同版本名稱，兩者之中最大的整數加一；都沒有時是 1。所以兩行 `Read again in:` 不會給同一個名稱。缺號的例子（只有 `-2`，下一個是 `-3`）仍成立，例子表加一列：`-1` 在 `readers/`、一行已給出 `-2` 而報告不在，下一個是 `-3`。
- 回應一行 `Read again in:` 的閱讀存在那一行給的名稱下；那不是新名稱，給新名稱的規則不適用。`flow-file` 規格、格式文件讀者報告一節、`prop-proofread` 三處都寫明；規格另加一個情境與 Example（`-1` 待讀、`readers/` 有 `-2`，回應那一行的閱讀存成 `-1`）。
- `prop-proofread` 補回上一個 change 刪掉的情形：自己算出的名稱在要存檔時已被占用，就重算並告訴作者；`readers/` 裡已有的報告永不覆寫；這條不適用於 `Read again in:` 給的名稱。
- 刪掉格式文件與 `flow-revise` 的「名稱再給一次」，刪掉 `prop-proofread` 的「兩行給同一個名稱也只跑一次」；每個名稱跑一次照舊。

### 規格寫出更正重讀的條件（第 4 項）

`flow-skills` 那一句改成「在版本的順讀之後才做的，才和那之後的其他改動一樣列 `Read again in:`」。

### 格式文件不多說（第 5 項）

「or of what a reading found」是上一個 change 加進格式文件的；九項決定與十七項發現都沒有要這幾個字（決定 4-1 只說補單位、刪無出處子句算版本內的更正）。所以刪掉，格式文件與規格、`flow-revise` 的「What a version accepts」說法一致。main 上那份清單不改。

### 揭露句涵蓋每一個回覆；格式問題由檢查格式的 skill 回報（第 6 項）

`prop-proofread` 改成「這個 skill 給作者的每一個關於 flow 的回覆，包括問缺什麼的那一題」。`flow-file` 規格「由讀這個檔的 skill 回報」改成「由檢查這個檔格式的 skill 回報」，與 `prop-proofread` 為了派工的閱讀（不是格式檢查）不衝突。格式文件同一句的說法（「the skill that reads the file」）不在這一項的範圍，沒有改。

### 其餘四項（第 7–10 項）

- id 表 `K3.4` 的註記寫建立的位置：「created under K3 or K3b」，格式文件、規格與測試常數一起改。
- `flow-revise` 的守門回報「缺的檔，或 `SOURCES.md` 不是版本行的第一行，看是哪一種」。
- `flow-approve`：「最後一列示範五種排除中的第一種，也就是較早訊息裡的陳述」。
- `cannot-tell 5` 的例子寫出第 5 項適用而無法判斷的情形：`Applied:` 點名這個主命題改過，沒有一則紀錄給出作者對這個改動的原話。sentence checker、規格例子列、兩個測試常數一起改。好幾則 `Applied:` 哪一則管一個句子，不在這裡定。

### 主命題的改動是 `Applied:` 裡自己的一項（第 11 項）

這取代上一個 change 的第 6 個選擇（`<idea id> point` 幾個字就算數），照標記已經遵守的規則：每個改動一項、說明改了什麼、早先紀錄記為要做的項目點名那一則的標題；同一主命題兩個改動是兩項。第一個完成條件看的是點名那個改動的項目。格式文件的 `Applied:` 欄位說明、最後一節第一個條件、`flow-revise` 第 6 步與第 8 步、`flow-skills` 規格（加一個情境與 Example）都改。這仍是讀法，不是維護者的決定。

### 範本紀錄的測試讀到第一則（第 12 項）

範本以 `## ` 開頭，以 `"\n## "` 切開再丟掉第一段會丟掉第一則。測試改成先在檔前補一個換行，並檢查切出的則數等於標題數。

### CHANGELOG 分三組（第 13 項）

`[Unreleased]` 分成：維護者 2026-12-03 的九項選擇；回應讀者發現的改動；記錄沒有定下的讀法（`flow-status` 點名下一步的順序、第 3 項的已占用名稱規則、第 11 項的主命題項目、逐句檢查的第 5 項只適用於 `Applied:` 點名的句子），並寫明這些是讀法、不是決定。

## Implementation Contract

完成時成立的事：

1. 規格的情境「The next skill is named, not run」排除欠的改動與項目，並有兩列 Example。
2. 三處寫明回應 `Read again in:` 的閱讀不是新名稱；新名稱算進已給出的名稱；沒有一處再寫「given again」或「even when two lines give it」；規格與格式文件的例子表有五列；`prop-proofread` 有重算名稱的規則。
3. 規格寫出更正重讀的條件；格式文件沒有「or of what a reading found」。
4. `prop-proofread` 的揭露句涵蓋每一個回覆；`flow-file` 的格式問題由檢查格式的 skill 回報。
5. id 表寫「created under K3 or K3b」；`flow-revise` 的守門分兩種回報；`flow-approve` 寫「示範五種排除中的第一種」；`cannot-tell 5` 的例子寫出 `Applied:` 點名而沒有原話的情形。
6. 主命題的改動在格式文件、`flow-revise`、規格都是 `Applied:` 裡自己的一項。
7. 範本測試檢查每一則，植入的刪除會讓它失敗。
8. CHANGELOG 分三組。

驗收：`swift test` 與 `python3 -m pytest tests/ -q` 全過；`spectra validate --specs` 通過；`@trace` 區塊數不少於 139。

## Risks / Trade-offs

- [第 3、11 項是讀法] → 文件標明是協調者的讀法，CHANGELOG 列在「讀法」一組。
- [格式文件「the skill that reads the file」一句沒改] → 不在第 6 項的範圍，回報裡列出。

## Migration Plan

只有文字。已有的 flow 若兩行 `Read again in:` 給了同一個名稱，照新規則下一次給名稱時兩者都算已占用；已存的報告不改名。

## Open Questions

好幾則 `Applied:` 紀錄哪一則管一個句子，交維護者。
