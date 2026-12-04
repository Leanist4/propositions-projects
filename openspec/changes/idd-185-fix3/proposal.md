## Problem

這條 branch 的第 3 次驗證（#185 上 2026-12-04 的第三份報告）留下 14 列要修的意見。上一輪的 18 列都已修好；這一輪剩下的集中在兩類：

- 寫入這一段在「有別的程式同時改這個目錄」時，規格承諾得比程式做得到的多：第三步沒有涵蓋到指令開始讀檔到給第二個名字之間的那段時間；清理只認檔名；每一步都重新解析目錄的路徑；規格卻寫「別的程式放在這些名字底下的檔會留著」。
- 規格少寫或寫得不準的幾句：行尾的 carriage return 屬不屬於取出的文字；`flow id` 反查到一半停下時印不印已查到的；對照檔的權限；留下的檔各是什麼；哪些訊息的措辭是固定的；印出時跳脫哪幾類字元；空白行與接續行的定義重疊；`renumber-check` 幾種結束碼 2 的先後。另有移除一個已不存在的檔名被當成失敗、說明文字的結束碼少列一種、幾個缺的測試。

## Root Cause

前兩輪每修一個時間縫隙，就在規格多寫一句保證，審查者再往更小的縫隙找。寫入用的是檔名而不是開著的檔，這類保證在沒有鎖的情形下本來就給不了。規格沒有說清楚這個工具的前提：它是作者自己在自己的目錄裡跑的指令，不防備同時在改同一個目錄的另一個程式。

## Proposed Solution

只修改規格 flow-renumber 既有的 8 條 requirement，不新增 requirement，不動 flow-file 與 flow-skills。

- **寫明前提**：指令假設執行期間沒有別的程式改動這個目錄，不鎖目錄也不鎖檔。它對別的程式做的檢查只有兩處：第一步不蓋掉已被佔用的檔名，第三步確認兩個檔還是開始時的那兩個檔。除此之外它照每一步當下看到的檔名行動。原本說得過頭的句子改掉。行為不變。
- **第三步補上缺的那一段**：指令開始讀檔時記下兩個檔各是哪一個檔（裝置與 inode），第三步確認兩個檔都還是那一個檔、位元組與權限相同；權限改在讀完內容之後取。規格寫明第三步對兩個檔各看一次、先看 `FLOW.md`。
- **對照檔的權限**用 `SOURCES.md` 的權限位元。
- **移除時檔名已不存在**算移除成功，不列進留下的檔。
- **規格補句**：行尾的 carriage return 不屬於取出或印出的文字；對照檔讓 `flow id` 停下時 standard output 不印任何東西；只有空格與 tab 的行一律是空白行；`renumber-check` 先看沒有對照檔、`APPROVALS.md` 讀不到、對照檔讀不到這三種；印出時跳脫 control、format 字元與行、段分隔符；規格或例子給了措辭的訊息才固定措辭；留下的檔的說明改準；寫入前換回去不等於原檔時的訊息寫進規格。
- **說明文字**的結束碼補上「目錄裡有寫入留下的檔」。
- **測試**：開始讀檔之後、第二步之前把 `SOURCES.md` 換成同內容的檔；第二個名字被別的程式移走；新檔建立了但沒寫完；對照檔的權限；`flow id` 遇到最後一行沒有 line feed 的對照檔；把寫死的權限改成測試自己設定。

## Non-Goals

- 不加鎖，不改用目錄的 file descriptor 做每一步：那是另一種設計，這個工具的用途不需要。
- 不在清理前比對檔案的身分：比對與移除之間仍有縫隙，只會把同一類問題再往下推。
- 不測 setuid 之類的特殊權限位元：不同檔案系統處理不一樣，測試會不穩；程式已在寫完後讀回核對整組權限位元。
- 不動 `plugins/`、flow-file 與 flow-skills 兩份規格、`cli.lock`；不發布 binary。

## Success Criteria

- 規格 flow-renumber 每個新增或改過的 Example 都有帶 `spec-example:` 標記的測試，IDD 的規格連結檢查通過。
- `swift test` 與 `python3 -m pytest tests/ -q` 全部通過。
- `git diff origin/main --stat -- plugins openspec/specs/flow-file openspec/specs/flow-skills` 沒有輸出。

## Impact

- Affected specs: flow-renumber（修改 8 條 requirement）
- Affected code:
  - Modified: Sources/PropositionsKit/FlowFile.swift, Sources/PropositionsKit/FlowWrite.swift, Sources/PropositionsKit/FlowRun.swift, Sources/PropositionsKit/CLI.swift, tests/PropositionsKitTests/FlowReadTests.swift, tests/PropositionsKitTests/FlowApprovalTests.swift, tests/PropositionsKitTests/FlowRenumberWriteTests.swift, tests/PropositionsKitTests/FlowWriteStepTests.swift, tests/PropositionsKitTests/FlowIDTests.swift, tests/PropositionsKitTests/FlowCommandTests.swift
  - New: （無）
  - Removed: （無）
