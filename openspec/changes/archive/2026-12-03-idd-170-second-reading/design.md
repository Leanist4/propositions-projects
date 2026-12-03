## Context

flow plugin 0.1.0 與 `propositions` 0.24.0 的判讀程序已發布。#170 留下兩批要處理的事：維護者 2026-12-03 選定的九項（每項在兩種做法裡選一種），與一位獨立讀者的 17 項發現。flow 沒有可執行的程式，skill、格式文件與範本都是文字；守衛是 `tests/PropositionsKitTests/` 的 Swift 文字測試。

規格方面，`flow-file` 與 `flow-skills` 的 requirement 沒有 `@trace` 區塊；`article-construction` 被改的那一條也沒有；`article-analysis` 的「Each state has one action」有一個，封存後照 repo 的做法還原。

## Goals / Non-Goals

**Goals:**

- 九項照選到的那一種做，不做另一種。
- 17 項發現逐項處理；記錄沒有定下的選擇，取最接近現行規格與已記錄決定的讀法，另一種寫在本文件。
- 每一處改的文字先有會失敗的測試。

**Non-Goals:**

- 不改程式、CLI、hook；不加新的指令。
- 不改版本號：repo 的發布流程（`docs/RELEASE-FLOW.md` 第 1 步）把升版放在發布時，測試也只要求 manifest 與 marketplace 一致、CHANGELOG 有目前版本那一段；#169 改 flow skill 時同樣只寫 `[Unreleased]`。

## Decisions

### 分批門檻含帳冊順序（決定 2-1）

規格照 skill 的行為改：100 條以上，或帳冊不在閱讀順序，就分批；skill 的「大約」改成精確的 100。`article-analysis` 那一句與 `prop-status` 的狀態表同一句也補上順序，否則它們說的比實際少一種情況。既有測試 `The batched path and the moves-only path are in the skill` 斷言「about 100 propositions or more」，與決定相反，改成斷言「100 propositions or more」並拒絕「about 100」。

### flow-status 的回報寫完整條件，與格式文件一字不差（決定 3-1、3-2）

回報的四行改成格式文件最後一節每一項開頭那一句，第 2 項含「沒有一個 idea 在第一個附錄行之前時不需要 main 報告」。為了不讓兩份文字分岔，格式文件最後一節改寫成四個編號項，每項第一句就是回報那一行；測試逐行比對回報裡的條件句出現在格式文件那一節。G6 的守衛（step 3 不另寫一套怎麼判）保留：step 3 仍只說照格式文件判。

### 報告編號是最大編號加一（決定 3-3，第 14 項）

三處（格式文件的 decisions 與 readers 兩節、`flow-revise`、`prop-proofread` 給新報告命名的那段）都改成「該範圍、該版本已有報告的最大編號加一，沒有就是 1」。第 14 項後半說到前一則紀錄已經給了、還沒讀的名稱：照最大編號加一，新紀錄可能給出同一個名稱。實作時取的讀法是：同一個名稱可以再給一次，一次在兩次改動之後做的閱讀回應兩行，因為閱讀讀的是當時的 `FLOW.md`；`prop-proofread` 重讀更正時每個名稱跑一次。沒有採用的做法：把待讀的名稱也算進最大編號。

### 不存檔的情形在通則裡帶出（決定 3-4）

通則一句改成「存檔並回報，下面兩個程序列出的不存檔情況除外」，兩個程序裡的不存檔清單不搬動。

### HIGH 何時算已回應寫在格式文件一處（決定 3-5）

`flow-approve` step 4 現在的兩種情形照原樣搬進格式文件最後一節；`flow-approve` 改成引用那一節，`flow-status` 在點名 `flow:flow-approve` 的那一列引用同一處。行為不變，所以 `flow-status` 不多報一項。原本斷言 `flow-approve` 寫出兩種情形的測試改成斷言格式文件寫出、`flow-approve` 引用。沒有採用的做法：讓 `flow-status` 也列出未回應的 HIGH（決定寫明行為不變）。

### 版本內更正的兩個例子（決定 4-1）

`flow-revise` 的表與規格的 Example 各加兩列（補單位、刪沒有出處的子句，都在本版做），格式文件 decisions 一節加一句同樣的例子，並寫明它們照樣列 `Read again in:`。

### 前景派工（決定 4-2）

兩個程序的派工步驟各加一句：在前景派工，等它回來才存檔，不為它排定喚醒。寫成另一句，不改「task message holds …」那一句（那一句由測試整句比對）。

### 呼叫時就說核可（決定 4-3）

規則不變：那則訊息在作者被問的時候已是「較早的訊息」，屬於五種不算的第一種，不是第六種。表格加一列，表頭改成「The author's message」，表前一句說前五列是展示第 4 版之後的回覆；回覆說明為什麼要再回一次。規格的 Example、skill 的表與測試的常數一起改。

### flow-status 的目錄與點名順序（第 1、15 項）

Step 0 讀格式文件（plugin 的檔），接著才問目錄，在讀 flow 的任何檔之前；沒有 `FLOW.md` 的兩種情形寫明「到此為止」，step 6 加這種情形的回報格式。好幾樣同時缺時，依序取第一個：版本欠的改動或項目、整份順讀、更正的重讀、格式問題、作者的核可。順序是實作時取的：先做欠的改動，順讀之後就不必為這些改動再讀一次。完成而未核可時只點名 `flow:flow-approve`；作者的意見由「What this skill is not for」那張表送到 `flow:flow-revise`。格式問題那一列與「作者的話可以留下」分開：只有欠的項目可以由作者的話留下。

### flow-draft 寫檔前的兩種停法（第 2、10、11 項）

只補日期的回覆：先前的同意仍然有效（要寫的內容沒有變，只是補上標題的日期），寫檔。這是實作時取的讀法；沒有採用的做法是再展示一次、再問一次同意。寫檔前目錄裡出現的檔，不論幾個，說出全部並照 step 2 從目錄當下的全部檔決定點名哪個 skill；停下時用一個「沒有寫入」的回報格式，不用 step 9 的「Wrote」格式。

### 標記、主命題與位置編號（第 4、6、9、13 項）

- 一個位置在同一版改了兩次：一個標記，改動用「and」接上，各自帶紀錄標題，例如 `v3: reworded (2026-12-02, version 3) and moved to K4 (2026-12-02, version 3 (2))`。分號仍只分開來源行的各部分。
- 標記點名哪一則紀錄的規則寫成一條，對改寫、搬動、新增都適用；作者在這一次又提了一個早先記成「下一版要做」的項目時，標記點名較早那一則（那一項是那一則欠的），這一次的紀錄在 `Read as:` 說明它重複了哪一項。這一點是實作時取的；沒有採用的做法是點名這一次的紀錄。
- 改了主命題：沒有來源行，所以在本版某則紀錄的 `Applied:` 寫 `<idea id> point`，格式文件最後一節把它列為紀錄上看得出來的方式。同一個位置兩個項目：一個標記裡兩筆改動各自點名紀錄。
- 位置編號的前綴在建立時由所在的 idea 定下，之後不改；搬到別的 idea 不是格式問題。規格加一個 Example，格式文件加同一張表。

### 判讀程序讀什麼、派什麼（第 5、16、17 項）

- `prop-proofread` 為了派工只讀：`SOURCES.md` 的版本行；`FLOW.md` 的節、附錄、idea 行；`DECISIONS.md` 的標題與 `Read again in:` 行。讀這些不是格式檢查；「沒有指令檢查格式、本 skill 也沒讀著檢查」這句寫在它給作者的回覆裡，存檔的報告是 agent 回來的原文。
- 逐句檢查的第 5 項只適用於 `Applied:` 點名改過的句子；只在「To do in version N」出現的是還沒套用的意見，第 5 項不適用。這是實作時取的讀法，不改任務訊息；沒有採用的做法是把版本號放進任務訊息（規格寫任務訊息只有兩個路徑與範圍）。
- 「重讀更正的部分」就是順讀，範圍由紀錄給，不問作者範圍；目錄沒有 `FLOW.md` 時不派 agent，沒有 `SOURCES.md` 或第一行不是版本行時也停下。

### 範本補第 2 版的紀錄（第 7、8 項）

範本 `DECISIONS.md` 加一則第 2 版的紀錄，`Applied:` 寫出 A2.3、A2.4 與它們出自哪一則紀錄；來源行的標記仍點名較早那一則（規則如此）。範本測試改名為「dated entries」，並檢查每個標記點名的紀錄提到那個位置、每個「To do in version 2」的項目在第 2 版的紀錄裡有交代。

### 規格的 Example 表與文件的表直接比對（第 12 項）

加一個輔助函式，從 `openspec/specs/<capability>/spec.md`（change 還在時先找 change 的 delta）讀出指定 Example 的表，與文件或 skill 裡的表比對。第 12 項說的「測試只看字句、不看 skill 的判斷」無法在這裡完全做到：skill 是給模型讀的文字，沒有可以執行的判斷；能做的是讓文件裡的表與規格的表不會分岔。

## Implementation Contract

完成時成立的事：

1. `prop-annotate`、`article-state.md`、`CLAUDE.md` 都寫「100 條以上，或帳冊不在閱讀順序，就分批」，沒有「about 100／約 100」。
2. `flow-status` 回報的四行，每行的條件句逐字出現在格式文件最後一節；第 2 項含只有附錄的例外；`prop-proofread` 的「整份 flow」一句含同一個例外。
3. 格式文件、`flow-revise`、`prop-proofread` 都寫最大編號加一；沒有一處寫「one more than the reports of that scope」或「counts the readings」；格式文件有缺號的例子表，與規格的 Example 相同。
4. `prop-proofread` 的通則帶出不存檔的例外；兩個派工步驟寫前景、等回來、不排喚醒。
5. 格式文件最後一節寫出 HIGH 已回應的兩種情形；`flow-approve` 與 `flow-status` 引用它，`flow-approve` 不再自己寫出兩種情形。
6. `flow-revise` 的表與規格的 Example 有補單位、刪子句兩列；格式文件有同樣的例子。
7. `flow-approve` 的表有「呼叫時就說核可」一列，表頭與規格相同；回覆說明為什麼再問。
8. 第 1–17 項各自的文字如上節；範本有第 2 版的紀錄。

不在範圍內：程式、CLI、版本號、已發布的 CHANGELOG 段落、封存的 change。驗收：`swift test` 與 `python3 -m pytest tests/ -q` 全過；`spectra validate --specs` 通過；`@trace` 區塊數不少於 139。

## Risks / Trade-offs

- [回報與格式文件寫兩份同樣的句子] → 測試逐句比對，任一邊改了而另一邊沒改就失敗。
- [點名順序、只補日期的回覆、第 5 項的適用範圍、重複名稱是實作時取的讀法] → 每一項在本文件寫出沒有採用的做法，交維護者判斷。
- [skill 的判斷沒有可執行的測試] → 只能守住文字與表；見「規格的 Example 表與文件的表直接比對」。

## Migration Plan

只有文字；沒有既有資料要轉換。已有的 flow 目錄若報告編號中間缺號，下一份報告照新規則取最大編號加一。

## Open Questions

本文件標明「實作時取的」幾項，待維護者確認。
