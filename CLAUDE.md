<!-- SPECTRA:START v1.0.2 -->

# Spectra Instructions

This project uses Spectra for Spec-Driven Development(SDD). Specs live in `openspec/specs/`, change proposals in `openspec/changes/`.

## Use `/spectra-*` skills when:

- A discussion needs structure before coding → `/spectra-discuss`
- User wants to plan, propose, or design a change → `/spectra-propose`
- Tasks are ready to implement → `/spectra-apply`
- There's an in-progress change to continue → `/spectra-ingest`
- User asks about specs or how something works → `/spectra-ask`
- Implementation is done → `/spectra-archive`
- Commit only files related to a specific change → `/spectra-commit`

## Workflow

discuss? → propose → apply ⇄ ingest → archive

- `discuss` is optional — skip if requirements are clear
- Requirements change mid-work? Plan mode → `ingest` → resume `apply`

## Parked Changes

Changes can be parked（暫存）— temporarily moved out of `openspec/changes/`. Parked changes won't appear in `spectra list` but can be found with `spectra list --parked`. To restore: `spectra unpark <name>`. The `/spectra-apply` and `/spectra-ingest` skills handle parked changes automatically.

<!-- SPECTRA:END -->

# propositions plugin — author-claim infrastructure for academic LaTeX manuscripts

> 「**確認你在說什麼**」— 把 `main.tex` 每一個 declarative claim 提煉成 author cognitive atom,存進 line-addressable JSONL,配 mechanical validator 確保 manuscript 與 jsonl 之間的雙向對應永遠 falsifiable。

## What this plugin provides

十八個 skill,每個回答使用者會開口要的一件事(#165)。依對象(稿件、帳冊、結構附檔、綱要、flow、驗證紀錄、整篇文章)查 skill 的表在 [`plugins/propositions/docs/SKILLS.md`](plugins/propositions/docs/SKILLS.md);舊名稱(到 0.22.2)對到哪個 skill 見 [`CHANGELOG.md`](CHANGELOG.md)。

| Skill | What |
|-------|------|
| `/propositions:prop-status` | 整篇文章做到哪裡:從檔案判斷七種狀態之一,報告下一步由哪個 skill 做;到 `ready` 時讀出句子之間的關係並報告;有綱要時也報告哪些節仍照通過時的內容。不呼叫任何 skill、不寫入 repository 的任何檔案(它的暫存檔寫在暫存目錄);從稿件出發、不知道下一步時先用它(#40) |
| `/propositions:prop-all` | 整篇跑下一步:用同一套判定找出狀態,呼叫對應的 skill 跑下一個還沒完成的步驟,再判斷一次,直到 `ready` 或停下,最後報告(不存進度檔,重跑就接續)。`prop-proofread`、`prop-audit`、`prop-clarify` 要明確要求才跑。本身不寫任何檔案,寫入都在被呼叫的 skill 裡確認,不代使用者回答確認(#40) |
| `/propositions:prop-onboard` | onboard 無 ledger 的新稿:scaffold 釘版 SCHEMA/EXTRACTION-PROMPT + `_meta.json` + 空的 `main.jsonl`,dry-run gated;之後交給 `/propositions:prop-extract` |
| `/propositions:prop-validate` | 機械軸,只檢查、不改檔:對存在的檔依序跑 R1-R13 validator 確認 jsonl ↔ tex bijection(v1.6 起 file-aware,支援 multi-file `\input` 樹)與引用方向(`propositions cite-order`)、結構附檔的 S1–S9、綱要檔的格式檢查(`propositions outline check`)、驗證紀錄的 V1–V6(`validate-verification.py`) |
| `/propositions:prop-sync` | 稿件改過之後讓帳冊跟上:windowed locator 修 `prop.location` 行號漂移(dry-run gated);改版之後經 `propositions revise` 的子命令重抽,每一步寫入前先 dry run、確認後才寫 |
| `/propositions:prop-extract` | 拆解軸,段落／區段／定理 → propositions:LLM 用暫時 id 寫到帳冊外暫存,`assign-prop-ids.py` 換 UUID v7,`check-extraction-coverage.py` 確認範圍內沒有漏掉的文字(只有列舉的排版指令不算文字,全由控制字組成的公式算),對合併後的副本跑 validator,確認 diff 才寫入帳冊;依帳冊 profile 載入數學或實證的 reference |
| `/propositions:prop-proofread` | 逐項判定、記下結果,不修任何檔。七套程序:語意軸的 per-prop walk(Mode A 推導鏈 L1-L5:分解是否忠實、claim_type 是否合身、cite 是否完整且成立、evidence_class 是否一致;Mode B 實證 E1-E10);可讀性軸的整節掃讀,列出讀者卡住的地方與類別,不改寫;綱要的前提檢查(八類發現,第六類由指令判斷,其餘七類由只有 Read 工具的 agent `propositions:outline-checker` 判斷,定義在 `plugins/propositions/agents/outline-checker.md`);flow 的順讀,由沒看過的讀者 agent `propositions:flow-reader` 從頭讀,報告八類發現;flow 的逐句檢查,由 agent `propositions:flow-sentence-checker` 對一段範圍的每個要點與位置對照六項判定;稿件與 flow 的一致性檢查,由 agent `propositions:flow-agreement-checker` 依稿件裡的標記逐個位置判定七種結果之一(#190);義務表的四種閱讀,逐筆命題問一件走查沒問的事:有沒有和別的命題矛盾(#61)、附檔是否忠實於稿件(#66)、有沒有回報自己的資料(#70)、方法章節有沒有解讀結果(#222),由沒看過的讀者判定、另一個模型複查,做法在 `docs/READINGS.md`。三個 flow agent 都只有 Read 工具,報告存在 flow 的 `readers/`,flow 的其他檔與稿件一概不改(#142) |
| `/propositions:prop-fix` | 修作者點名的發現,而且只修這些:走查的發現、前提檢查的發現、掃讀列出的卡點、稽核報告裡要修的項目、作者列出的單句段落(#219)。每一筆照分派表決定改哪裡(帳冊、稿件與它旁邊的檔,或開 issue),先顯示、確認後才寫;不自己找問題 |
| `/propositions:prop-audit` | 跨檔案軸,cross-artifact drift audit (R1 symbols / R2 citations / R3 code-manuscript / R4 prop-iso);報告裡要修的項目交給 `/propositions:prop-fix` |
| `/propositions:prop-clarify` | 可讀性軸,作者指出的一段:說出讀者卡在哪裡並改寫(不需要 JSONL) |
| `/propositions:prop-annotate` | 建構軸,整篇文章的層次:標註承諾(研究問題、目的、假設、章節計畫、近距離承諾)、章節角色與三層依存樹(句在段內的頭、段在節內的頭、節的 parent),存成帳冊旁的 `structure.json`／`discourse.jsonl`(格式 2.0,S1–S9 檢查)。長稿(沒有退役的命題 100 筆以上,或帳冊不在閱讀順序)先把帳冊排成閱讀順序(`propositions ledger-order`,dry-run gated),再依段落切批、分給 subagent、合併回暫存附檔(`structure-batch.py`);依存樹已有時用 `--moves-only` 只標 `move`、`type`。審查與寫入都在同一個 skill(#26、#30) |
| `/propositions:prop-structure` | 解釋一段裡句子之間的關係(`structure-explain.py`,#33),不寫檔 |
| `/propositions:prop-next` | 寫到一半的稿件:依右邊緣與未兌現的承諾提出下一句的候選,每個候選寫出預期的 `move`,並參考連結清單的走法(提示不是規則,不改候選順序,#36);不寫檔 |
| `/propositions:prop-write` | 在作者確認一次之後,把下一段連同它的命題與附檔紀錄寫進稿件(`propositions write`,佔位寫成 `{PENDING: …}`,#49);也能照通過確認的綱要一筆一筆寫,寫完由只有 Read 工具的 agent `propositions:outline-point-reader` 比對段落有沒有說到每一句要點,對應記在綱要目錄的 `outline-trace.jsonl`(#51) |
| `/propositions:prop-reorganize` | 照改過、整份通過確認的綱要重寫寫完的稿件,帳冊經改版重抽跟上、附檔重建、確認一次後寫入(`write prepare --rewrite`,#115) |
| `/propositions:prop-outline-draft` | 綱要軸,動筆之前的計畫:文章層每節一句、段落層每段至少一句要點,存成帳冊旁的 `outline-sections.jsonl`、`outline-paragraphs.jsonl`;從寫完的稿反推,或從題目起草(#75) |
| `/propositions:prop-outline-revise` | 依作者指示修改綱要(合併與刪除都不丟來源) |
| `/propositions:prop-approve` | 先跑綱要的前提檢查,再記錄作者當次明說的確認,存成 `outline-approvals.jsonl` |

綱要的動作只寫這三個檔,不寫稿件與帳冊,也不需要先有帳冊;作者要求審綱要時由 `prop-proofread` 跑前提檢查,哪些節仍照通過時的內容由 `prop-status` 回報(#75)。

| Rule (shipped) | When applies |
|----------------|--------------|
| `plugins/propositions/rules/manuscript-jsonl-sync.md` | PR-time prevention: 改一邊 main.tex 該同步 jsonl |
| `plugins/propositions/rules/manuscript-consistency-audit.md` | Audit-time detection SOP + 觸發時機 |
| `plugins/propositions/rules/code-and-manuscript-sync.md` | Per-PR hook/CI discipline，`prop-audit` 的姊妹規則 |

| Doc (shipped) | What |
|---------------|------|
| `plugins/propositions/docs/EXTRACTION-PROMPT.md` | LLM extraction discipline (餵給 Claude / GPT 抽 prop 用) |
| `plugins/propositions/scripts/validate-structure.py`、`structure-state.py`、`structure-metrics.py`、`propositions paragraphs`、`migrate-structure-v2.py` + `docs/STRUCTURE.md` | 文章結構 sidecar（`structure.json`、`discourse.jsonl`，格式 2.0）：不改帳冊 schema，S1–S9 檢查承諾先開後兌現、完整文章不欠帳、章節與段落計畫、每段是一棵依存樹（交叉弧與帳冊沒 cite 的 `basis` 只警告）；狀態查詢列出右邊緣、等頭的子句與依緊迫程度（`--order kind|scope`）排序的未兌現承諾；量測報告樹合不合用；1.0 附檔經遷移工具轉換（#26、#30）。S1–S9 的 Swift 版是 `propositions validate structure`（#68），輸出與 Python 版相同，另有 `--report` 逐條規則列出檢查過、沒有東西要比與略過的單位；還沒有發布，skill 仍呼叫 Python 版 |
| `plugins/propositions/catalog/vocabulary.yaml`、`plugins/propositions/scripts/structure-explain.py`、`build-link-catalog.py`、`structure-links.py` | 每一句「在做什麼」的封閉詞彙（手寫，帶 `move`／`type` 的附檔由 S9 檢查，需要 PyYAML）；讀法工具把一段讀成「第幾句、在做什麼、掛在第幾句、什麼關係」；`catalog/links.csv` 由工具從附檔產生：六種連結（下一句、頭、`also`、引用、承諾兌現、段落頭）一種一列，只含次數，是觀察到的走法不是規則，可以有環；`structure-links.py` 列出一句的所有連結，以及某個步驟看過與沒看過的走法（沒看過的由詞彙算出，不儲存）；`structure-batch.py --moves-only` 只標步驟不動依存樹，`structure-metrics.py --compare-moves` 報告兩份標註的 Cohen's κ（#33）|
| `plugins/propositions/scripts/validate-verification.py`、`proofread-to-verification.py` + `docs/VERIFICATION.md` | 驗證紀錄 sidecar（`verification.jsonl`）：帳冊只當索引，proofread／Lean／CAS 等方法的判定記在旁邊；轉換只認完整 proposition id（#12） |
| `plugins/propositions/catalog/obligations.yaml` + `docs/OBLIGATIONS.md` | 義務表：一列一條，寫明帳冊與附檔要對什麼（前提）、文章欠讀者什麼（義務，依原則分八組），以及驗證它的檢查；還沒有檢查的標成缺口並指到 issue。說明文件定義每一列對一個單位（一筆命題或整篇文章）的四種結果，以及「完全合理」＝每一列都是通過或不適用。`propositions obligations`（#71，規格 `obligation-outcomes`）從檢查的報告與驗證紀錄算出每一列的結果；它不跑檢查，還沒有發布。格式與完整性由 `tests/PropositionsKitTests/ObligationGuard.swift` 守住，每一種拒絕都有一個案例（#47、#95） |
| `plugins/propositions/docs/READINGS.md` | 義務表的四種閱讀(五個檢查編號,`proofread:contradiction` 等):給讀者看什麼、不告訴他什麼、照抄的任務訊息、每種回答對到哪個判定、紀錄怎麼手寫。矛盾的閱讀要先由 `propositions comparison-groups` 列出值得比對的命題組,它還沒有發布,所以這一種現在不能做;其餘三種可以(#61、#66、#70、#222) |
| `plugins/propositions/docs/CHECK-REPORT.md` | 檢查的報告（`--report <檔>`，JSON）：每一個鍵、檢查過／沒有東西要比／略過三份清單的分別、模式、每個檔的摘要值，以及哪些命令有它。隨 0.8.1 之後的 binary 提供（#68） |
| `plugins/propositions/docs/OUTLINE.md` | 綱要的三個檔：每一個鍵、來源指標（label 或開頭文字）、確認紀錄，以及「一節仍照通過時的內容」的判定。綱要的 skill 不跑驗證器，只有寫入後自己跑的幾項檢查；格式檢查 `propositions outline check`（#78）由 `/propositions:prop-validate` 跑；照綱要把文字寫進稿件是 #51（#75） |

同一個 marketplace 另有第二個 plugin `plugins/tschema-check/`（#4）：文件對外部來源的忠實度查核，validator 自帶、不 import 本 plugin（安裝後 plugin 彼此隔離）。

第三個 plugin 是 `plugins/flow/`（#142）：文章的 flow，也就是把文章的計畫寫成讀者依序走的步驟（照閱讀順序排的想法，每個想法一個要點與承載它的位置）。六個 skill：`flow:flow-draft` 排出 flow，`flow:flow-revise` 依作者的意見做下一版，`flow:flow-approve` 記錄作者的確認，`flow:flow-status` 報告 flow 在第幾版、還缺什麼，`flow:flow-sync` 在稿件改過之後依一致性檢查的報告把 flow 改回與稿件一致，作者同意後才寫（#190），`flow:flow-write` 從 flow 寫出稿件的句子，每一節先給作者看、同意才寫（#189）。判讀 flow（順讀與逐句檢查）與稿件是否仍說 flow 說的話（一致性檢查）不在這個 plugin，由本 plugin 的 `prop-proofread` 做；flow 在 manifest 宣告依賴 `propositions`，不寫本 plugin 的任何檔。flow 不帶可執行的程式碼，唯一的指令是計算 `FLOW.md` 與 `SOURCES.md` 的 SHA-256；格式、ID 與來源行都靠讀檔檢查，每個 skill 在輸出裡逐項說明哪些檢查沒有指令驗過。格式在 `plugins/flow/docs/FLOW.md`，含稿件裡連結文字與位置的標記（LaTeX 的 `% flow: <position id>` 註解行）與兩種刻意差異；請求對應 skill 的表在 `plugins/flow/docs/SKILLS.md`。標記的機械檢查是 `propositions flow markers`（#191），還沒有隨 binary 發布，所以一致性檢查仍由 agent 讀標記。flow 引用查核的機械步驟是 `propositions flow cite-split`、`cite-works`、`cite-quotes`、`cite-apply`、`cite-report`（#145，規格 `flow-citations`），也還沒有隨 binary 發布，沒有 skill 呼叫。

第四個 plugin 是 `plugins/cite-check/`（#220）：投稿或放上預印本之前，把稿件的引用逐處對照被引用的文獻全文。一個 skill `cite-check:cite-check`，兩個只有 Read 與 Grep 的 agent（`cite-check:source-reader` 判定、`cite-check:verdict-challenger` 推翻）。它不需要帳冊，不改稿件，只列問題；沒有讀到全文的一律是 `unconfirmed`。和 `prop-audit` 的分工：R2 只比對鍵與標籤，不讀被引用的文獻，這個 skill 讀文獻本身；鍵的比對兩邊用同一份程式。機械的部分是同一個 Swift package 的 executable `cite-check`（規格 `cite-check`）：`list` 列出每一筆文獻與每一處引用，`pages` 把全文加上頁碼給 agent 讀，`check` 檢查紀錄有沒有涵蓋整份稿件、引文在不在全文的那一頁、哪些要作者決定；稿件裡有檔案、引用或文獻沒有讀到時說出位置，結果一律是 `STOP`。它還沒有發布，沒有它時 skill 靠讀檔檢查並在報告裡說明。plugin 的版本在第一次發布之前是 0.0.0。紀錄的格式在 `plugins/cite-check/docs/RECORDS.md`。

`docs/SCHEMA.md`(repo 根層)是 canonical schema contract。`plugins/propositions/docs/SCHEMA.md` 是它的副本,
逐位元組相同,給 `prop-onboard` 複製進新帳冊用(#163、#210);兩份要在同一個 commit 改,有測試比對。
每個 manuscript 的 ledger 自帶一份釘住自己 schema 版本的副本,spec 跟著資料走;既有的帳冊以自己那一份為準。

## Architecture (three layers)

```
┌─ Layer 3: Discipline ─────────────────────────────────────┐
│  rules/manuscript-jsonl-sync.md       (per-commit)        │
│  rules/manuscript-consistency-audit.md (audit-time SOP)   │
│  rules/code-and-manuscript-sync.md    (per-PR hook/CI)    │
│  (all three under plugins/propositions/ — they ship)      │
└───────────────────────────────────────────────────────────┘
                      ↑ enforces
┌─ Layer 2: Validator + Tooling ────────────────────────────┐
│  scripts/validate-propositions.py   (R1-R13 gates)        │
│  scripts/refresh-prop-locations.py  (location refresh)    │
│  scripts/audit-theorem-boundaries.py (LaTeX env CI gate)  │
│  scripts/audit-{citations,symbols,code-manuscript}.py     │
│  scripts/run-audit.sh               (orchestrator)        │
│  scripts/migrate-*.py               (historical tools)    │
│  scripts/_lib/latex_env_parser.py   (shared parser)       │
│  scripts/_lib/normalize.py          (R1 + coverage steps) │
│  scripts/assign-prop-ids.py         (tmp id → UUID v7)    │
│  scripts/check-extraction-coverage.py (no-omission gate)  │
│  scripts/validate-structure.py      (S1-S9 sidecars)      │
│  scripts/structure-state.py         (what is still owed)  │
│  scripts/structure-explain.py       (how sentences relate)│
│  scripts/structure-links.py         (every link, catalog) │
└───────────────────────────────────────────────────────────┘
                      ↑ verifies
┌─ Layer 1: Data Artifacts (user's manuscript repo) ────────┐
│  manuscript/propositions/main.jsonl     (per-paper)       │
│  manuscript/propositions/_meta.json     (per-paper)       │
│  manuscript/main.tex                    (per-paper)       │
└───────────────────────────────────────────────────────────┘
```

Layer 1 lives in the **user's manuscript repo** (data, paper-specific).
Layer 2 另有一部分不在 plugin 裡：repo 根目錄的 Swift package（`Sources/PropositionsKit`：引用方向檢查，以及綱要三個檔的格式、狀態與來源指標檢查），不隨 plugin 出貨，見下方 Compatibility。
Layers 2 + 3 are this plugin (reusable across any prop-iso manuscript).

## Quick start (in a user's manuscript repo)

```bash
# 整篇做到哪裡 — 判斷狀態、指出下一步的 skill(不寫檔、不呼叫 skill)
/propositions:prop-status

# 整篇跑下一步 — 呼叫下面的 skill、最後報告(遇到寫入就停下問)
/propositions:prop-all

# 0. 新稿第一次採用 — scaffold ledger(會問 profile;之後 /propositions:prop-extract 抽取)
/propositions:prop-onboard

# 1. 拆解軸 — 段落／區段 → propositions(暫存 + 覆蓋檢查 + validator,確認後寫入)
/propositions:prop-extract

# 1b. 機械軸 — 驗 bijection 與其他附檔(不改檔);稿件改過之後修 location 漂移、改版重抽
/propositions:prop-validate
/propositions:prop-sync

# 2. 語意軸 — per-prop L1-L5 walk(claim 是否為真、是否被 cite 蘊涵);修作者點名的發現
/propositions:prop-proofread
/propositions:prop-fix

# 3. 跨檔案軸 — 送出前跑完整 cross-artifact drift audit
/propositions:prop-audit

# 4. 可讀性軸 — 作者指出的一段:診斷並改寫(不需要 JSONL)
/propositions:prop-clarify
```

沒給路徑時,`prop-validate` 與 `prop-sync` 先試 `manuscript/propositions/` + `manuscript/main.tex` 再問,`prop-audit` 的稿件根目錄預設是 `manuscript/`,`prop-proofread` 的清單從 `manuscript/propositions/main.jsonl` 產生;`prop-extract` 一次問齊帳冊、主檔與範圍。`prop-clarify` 只需要 tex。layout 不同時傳明確路徑。

## Validator rules (R1-R13)

See `docs/SCHEMA.md` for the full contract. Summary:

| Rule | Invariant | Failure mode |
|------|-----------|--------------|
| R1 | `prop.text` ⊆ `main.tex` (normalize-aware) | Silent drift between jsonl and tex |
| R1.5 | each `\section{}` has ≥1 prop | Coverage gap (informational) |
| R2 | every `cites` UUID resolves | Dangling reference |
| R3 | no cite cycles + orphan detection | Circular reasoning / isolated claim |
| R4 | mechanical-contradiction patterns | Two props contradict |
| R7 | UUID v7 ID format (schema v1.2+) | Stable identity broken |
| R8 | unique IDs | Duplicate prop |
| R9 | `containing_block` ⊆ env line range（env 清單由稿件自己的 `\newtheorem` 宣告解析,非硬編碼;無宣告時 fallback 預設集）| Theorem boundary misjudged |
| R10 | `connective`/`reference` empty `asserts` | LLM claim_type mistag |
| R11 | `evidence_class` ∈ 帳冊 profile 的詞彙(default 5 值;empirical 再加 5 值,v1.7+)(v1.2+) | LLM hallucinated value |
| R12 | `claim_type` ∈ 帳冊 profile 的詞彙(default 12 值;empirical 再加 result / interpretation,v1.7+)(v1.2+) | LLM hallucinated value |
| R13 | single-line `location` anchors to actual start | location field drift |

## Originally developed as

The "Locke project" for `PsychQuantHsu/psychophysical_representations` — a manuscript on psychophysical representation theory. The project name references John Locke's epistemological "clarity of ideas" discipline (every declarative claim must be authoritatively addressable). Packaged here as a plugin so other LaTeX-heavy manuscript projects can adopt the same prop-iso infrastructure without copying scripts repo-by-repo.

The umbrella narrative doc (philosophy + lifecycle + concrete state of the source project) lives at `docs/locke-project.md` in `PsychQuantHsu/psychophysical_representations`, not in this plugin.

## Compatibility

- Python 3.10+ (uses 3.10+ type hints + `match` statements in some scripts)
- Swift 6.2 以上的 toolchain，只在開發這個 repo 時需要。根目錄有一個 Swift package（`Package.swift`、`Sources/`、`tests/PropositionsKitTests/`），不在 plugin 的目錄裡、不隨 plugin 出貨：`PropositionsKit`、`propositions`、`tschema-check`、`cite-check`。它有引用方向檢查 `propositions cite-order`（#46，規格 `citation-order`）與綱要的三個子命令 `propositions outline check`、`status`、`locators`（#78，規格 `article-outline`）；這些子命令都在 binary 0.2.0 裡。propositions plugin 在 session 開始時用 hook（`plugins/propositions/hooks/fetch-cli.sh`）把 `hooks/cli.lock` 鎖定的那一版下載到 plugin 的資料目錄，雜湊與簽章都符合才安裝，只有 macOS；`/propositions:prop-validate` 在驗證器之後經由 `hooks/run-cli.sh` 呼叫 `cite-order`（它每次執行前再比對一次雜湊，只執行鎖定的那一版），沒有那一版時回報這一項沒有檢查。綱要的三個子命令中，`outline check` 由 `prop-validate` 呼叫，`outline status` 由 `prop-write` 與 `prop-reorganize` 呼叫；工具是 0.9.0 以上時，綱要的動作也用這三個做寫入檢查、來源指標與狀態，並用 `propositions outline edit` 照一份純文字的修改檔寫紀錄（#281，JSON 的跳脫由工具寫，寫入前先跑 `outline check` 並留副本），其餘找路徑、列帳冊、比對、保留副本與追加確認紀錄的工作也由 `propositions outline` 的子命令做（#282，對照表在 `docs/skill-setup/outline-actions.md`），其他情形用自己的 `jq` 指令並直接寫檔（#102）。package 另有 `propositions ledger-order`（#59，`reorder-ledger.py` 的移植，給 `--tex` 時支援多檔稿件），與 `propositions paragraphs`（#77，`derive-paragraphs.py` 的移植，location 可以指到輸入樹裡的任何檔），與兩支稽核 `propositions audit symbols`、`citations`（#69，讀整棵輸入樹與宣告的文獻檔；每個檔照 TeX 的讀法當一整串字元讀，`\verb`、`\lstinline`、verbatim 類環境與 `\url` 的內容是字面文字。這些子命令共用的輸入樹也因此不把 `\verb`、`\url` 裡的 `\input` 當成真的，並認得 `BVerbatim`、`minted`），在 binary 0.2.0（2026-11-21 發布，`cli.lock` 鎖定這一版）裡，`prop-annotate`（`paragraphs`，分批時 `ledger-order`）、`prop-sync`（`ledger-order`）與 `prop-audit`（兩支稽核）經 `run-cli.sh` 呼叫（現在鎖定 0.8.1）；`run-audit.sh` 用 `PROPOSITIONS_CLI`、`PROPOSITIONS_PLUGIN_DATA` 或 PATH 上的 `propositions`。package 另有改版重抽的 `propositions revise relocate`、`retire`、`check`、`redirect`（#56，schema v1.8 的 `retired.replaced_by`），在 binary 0.3.0 裡（`cli.lock` 鎖定這一版），由 `/propositions:prop-sync` 在改版之後呼叫。內容搬到另一份文件時，`revise retire` 的取代句可以寫 `<帳冊>#<id>`，記成 `{"ledger", "id"}`（schema v1.9，#133），`revise check` 讀那份帳冊確認，對暫存副本用 `--ledger-dir` 指定原帳冊的目錄；`revise redirect` 不把引用帶到另一份帳冊。`redirect` 也收 `--ledger-dir`，而且只判斷被引用的退役。這部分在 binary 0.8.1 裡（`cli.lock` 鎖定這一版；0.8.0 的 `redirect` 沒有 `--ledger-dir`），`prop-reorganize` 與 `prop-sync` 照兩次重組的順序使用。package 另有寫入一段的 `propositions write prepare`、`check`、`commit`（#49，佔位寫成 `{PENDING: …}`），在 binary 0.4.0 裡（`cli.lock` 鎖定這一版），由 `/propositions:prop-write` 呼叫。package 另有照綱要寫的部分（#51）：`write prepare` 可從空白稿件開始、加 `--heading`、加 `--outline` 與 `--outline-paragraph`（那一節要仍照通過時的內容），`write commit` 在綱要目錄追加 `outline-trace.jsonl`，`propositions outline trace` 檢查它；`write prepare --rewrite --outline` 照整份通過確認的綱要重寫整份稿件（#115，帳冊每一筆命題都要留著，只有 `location`、`cites`、`retired` 能變，`outline-map.jsonl` 列出每一筆寫出的綱要紀錄，各指到從一段開頭開始的現役命題；綱要與對照檔在 commit 時只讀一次，只寫內容變了的檔，原檔連同舊的對應紀錄備份並附 `backup/restore.jsonl`，對應紀錄整份重寫），在 binary 0.6.0 裡，由 `prop-reorganize` 呼叫；加 `--preview` 時不要求綱要通過確認，只產生給作者先讀的副本，`write check` 列出原文不在裡面的命題，`write commit` 一律拒絕（#134，在 0.9.0 的原始碼裡）；其餘在 binary 0.5.0 裡（`cli.lock` 鎖定這一版），由 `prop-write` 呼叫。package 另有全文的禁用說法（#118）：帳冊或綱要目錄的 `article.json` 的 `banned` 鍵列出不得出現的說法，`write check` 在新增的文字命中時回報並讓 `commit` 拒絕，`propositions phrasing` 對整份稿件比對（逐字比對：不分大小寫、空白連續算一個、註解不比、不跨空行；最後一行之後只算寫在行內的空白）；綱要的段落紀錄可以用 `opens`、`discharges` 規劃承諾（#116）：`outline check` 檢查格式與先開後兌現，`write check` 把寫出的段落在 discourse 附檔裡開啟與兌現的承諾和計畫比對，不符就讓 `commit` 拒絕（整份綱要都沒有規劃時不比對）。段落紀錄還可以用 `enters_with`、`hands_on` 記這一段的用途與承接，用 `order` 記要點的順序可以調換（#140，都選填）：`outline check` 檢查格式，相鄰兩段接不接得上由前提檢查的第八類判斷，照有填的紀錄寫的段落可以多一句主題句與承接句；這三個鍵的格式檢查在 0.9.0 的原始碼裡。作者還沒決定哪一段留下時，綱要目錄多一個檔 `outline-choices.jsonl`（#99）：一行一組，記各個選項與選定的那一個；哪些段落在文章裡由它算出來，還沒選或沒選上的段落不寫成文字，讀它的部分也在 0.9.0 的原始碼裡。節紀錄可以用 `length` 記字數目標，`article.json` 的 `length` 記全文上限（#119）：`propositions outline length` 回報各節的目標、照綱要寫出的字數（由 `outline-trace.jsonl` 找段落）與各 part、全文的加總，只報告、不擋寫入。節紀錄可以用 `unread` 列出反推時沒讀的被引入檔（#117）：`outline check` 檢查格式，`outline status` 多一行 `sections that carry unread`，`write prepare` 在寫進那一節之前印出缺口。`article.json` 的 `destinations` 記每個 part（正文、附錄、補充材料）寫進哪一份文件的主檔與帳冊（#120）：`write prepare --outline` 只接受那一節的去處的那一份文件，對應紀錄多一個 `part`，`--rewrite` 一次重組一份文件，`outline trace` 與 `outline length --written` 依去處讀各份文件；重組時跨文件搬移分兩次做（#133，見下）。這五項都在 binary 0.7.0 裡（2026-11-22 發布）：`/propositions:prop-outline-draft` 反推時把沒讀的檔寫進 `unread`，`/propositions:prop-outline-revise` 與起草的 `prop-outline-draft` 在作者要求時寫 `opens`、`discharges`、`length`；`/propositions:prop-write`（含照綱要寫）與 `/propositions:prop-reorganize` 讀禁用清單、照計畫標承諾、轉述缺口、依去處換文件，寫完回報長度。綱要的三個檔只讀一次，判斷、副本、雜湊都用同一份；commit 前再用綱要判斷一次，對應的命題要剛好一筆、從新段落開始，節標題要整行都是一個節指令。被取代的 `reorder-ledger.py`、`derive-paragraphs.py`、`audit-symbols.py`、`audit-citations.py`（含根目錄轉接層）已退役，只印出改用哪個子命令並以 2 結束。package 另有 flow 的位置 id 重新編號（#185，規格 `flow-renumber`）：`propositions flow renumber` 照格式文件讀 `FLOW.md` 與 `SOURCES.md`（讀不懂的行連同行號回報並拒絕），列出每個 idea 裡不照順序的位置，預設不寫檔；`--write` 只在 flow 處於核准狀態時寫，只換兩個檔的 id 欄與 `SOURCES.md` 的版本行，並寫對照檔 `RENUMBER_v<新版本>.tsv`。`propositions flow renumber-check` 把 id 與版本換回去，和 `APPROVALS.md` 的核准紀錄比對 SHA-256；`propositions flow id` 讓舊紀錄裡的 id 與現在的 id 互查。`propositions flow check`（#186，規格 `flow-check`）用同一個讀取程式列出這兩個檔裡每一行不合格式的地方，不寫檔，有問題時以 1 結束。這四個子命令在 binary 0.9.0 裡；0.9.0 還沒有發布，`cli.lock` 仍鎖定 0.8.1，還沒有 skill 呼叫它們，flow 的格式文件與兩份 flow 規格也還沒有提到這些指令（#184）。同一版另有 `propositions flow markers`（#191，規格 `flow-markers`）：從主檔照閱讀順序讀稿件，檢查把文字連到 flow 位置的標記（`% flow: <position id>`）：形式、`FLOW.md` 沒有的 id、重複的 id、最少要移開哪幾個位置其餘才照 flow 的順序、（給 `--ideas` 時）沒有標記的位置，並列出不在任何標記文字裡的行；不判斷內容，不寫檔。同一版另有 `propositions placeholders`（#81，規格 `placeholders`）：讀整棵輸入樹，列出每一處 `{PENDING: …}` 的檔名、行號與要補什麼；註解不算，有佔位或有讀不到的引入檔時以 1 結束，義務表的 `completeness.no-placeholder` 由它檢查。同一版另有 `propositions revise repoint`（#136，規格 `revise`）：改一筆已退役命題的 `replaced_by`，用在取代句後來不再現役的時候。同一版另有 `propositions single-sentence-paragraphs`（#219，規格 `single-sentence-paragraphs`）：讀整棵輸入樹，列出正文裡只有一句的段落（檔名、行號、文字），只報告、不算失敗；定理類環境的陳述、清單的項目、圖表標題、句子接展示式而式子後還有文字的段落不列。給 `--jsonl` 時，文字由帳冊的命題接滿的段落照命題的界線數句子，其餘從 TeX 估計並標明 `estimate`；`article.json` 的 `single_sentence_paragraphs` 寫 `false` 就不檢查。`prop-validate` 呼叫它的那一步，留到 `cli.lock` 換到 0.9.0 的那次 release。再有 `propositions placement`（#60，規格 `section-placement`）：由 `structure.json` 的章節角色找出兩種違反，討論裡的命題開了 `hypothesis` 承諾，方法裡的命題 `claim_type` 是 `interpretation`；違反是警告，讀不出來的列成 `NOT CHECKED` 並以 1 結束（default profile 沒有 `interpretation`，方法章節要靠閱讀）。它也在 0.9.0 的原始碼裡，`prop-validate` 同樣要等換鎖才呼叫。同一版的 `cite-order` 把兩種向後的引用另外計數、不算警告：給 `--discourse <檔>` 時，由開了 `plan` 或 `announcement` 承諾的命題所做的（#93）；以及摘要裡的（#235），摘要由 `structure.json` 的 `role: abstract` 認出，檔案預設在帳冊旁，`--structure <檔>` 可以另外指定。還沒有 skill 傳這兩個選項。七個檢查（`cite-order`、`ledger-order` 的 dry run、`overlap`、`placement`、`placeholders`、`audit symbols`、`audit citations`）多一個選項 `--report <檔>`（#68，規格 `check-report`）：印出的內容不變，另外寫一份 JSON，逐條規則列出檢查過、沒有東西要比與略過的單位，也還沒有 skill 傳它。同一版另有 `propositions validate coverage` 與 `propositions audit code`（#68，`check-extraction-coverage.py` 與 `audit-code-manuscript.py` 的移植）：印出的內容與 Python 版相同，`--report <檔>` 另外寫一份 JSON，列出每條規則檢查過、沒有東西要比與略過的單位（略過的附原因），以及讀過的每個檔的 SHA-256；skill 與 `run-audit.sh` 仍呼叫 Python 版。同一版另有兩支 Python 的移植（#62，規格 `verification-records`）：`propositions validate verification`（`validate-verification.py`）與 `propositions records proofread`（`proofread-to-verification.py`）。紀錄多了選填欄位（`covers`、`inputs`、`reader`、`read_at`、`judges`、`supersedes`、`concerns`），前一個命令重算 `inputs` 的 SHA-256，過時的標 `stale`，照「逐方法、逐種閱讀，沒寫取代就由不利的那一筆算數」列出 `not-refuted`（義務表的 `truth.not-refuted` 由它檢查）；`--report` 寫出每條規則檢查了哪些、略過哪些。skill 仍呼叫 Python 版，等換鎖才改。同一版另有 `propositions obligations`（#71，規格 `obligation-outcomes`）：讀義務表（`--table`）、各檢查用 `--report` 寫出的報告與驗證紀錄，逐列逐單位給出 `passed`、`failed`、`unverified`、`not_applicable` 之一，說出文章合不合理；它不跑檢查、不寫檔，報告只有在讀過的檔都沒變、判定的是這篇文章的檔、模式沒有放寬時才算數；合理以 0 結束，不合理以 1，算不出來以 2。檢查 id 對到命令與規則的表在 `ObligationChecks.swift`，新增檢查時加一行。`propositions revise check` 也因此多了 `--report`。還沒有 skill 呼叫它，之後可以由 `prop-status` 呼叫。同一版另有 `propositions comparison-groups`（#61，規格 `obligation-readings`）：列出值得比對有沒有矛盾的命題組與理由（共用 `mathematical_objects`、`introduces` 的一項，被引用的命題與引用它的，`artifacts` 同一個檔），超過 `--largest`（預設 20）筆的組與沒有比對到的命題逐一列名，不判定；還沒有 skill 呼叫。`swift test` 跑它的測試
- pytest 7+ for test suite
- 綱要動作的指令（`plugins/propositions/docs/skill-setup/outline-actions.md`，由 `/propositions:prop-outline-draft`、`/propositions:prop-outline-revise`、`/propositions:prop-approve`、`/propositions:prop-proofread` 的前提檢查與 `/propositions:prop-status` 的綱要狀態使用）另外需要 `jq` 與 `realpath`，其他程序不需要；它們也需要 `git`，`/propositions:prop-audit` 與 `/propositions:prop-onboard` 原本就用 git（實跑過 jq 1.7.1 與 1.8.2、git 2.54 與 2.55；綱要的指令開頭會先確認三個工具都在，jq 分得出兩個不同的長整數，1.7 之前的版本分不出來，git 是 2.38 以上，而且系統的 `pwd` 在 `/usr/bin` 或 `/bin`；少一樣就停下）
- LaTeX manuscript with `manuscript/main.tex` + `manuscript/propositions/main.jsonl` convention(可自訂 path via skill args)
- Schema versions: v1.0 – v1.9 — validator handles all with backward-compat skip for v1.2+-only rules (R7 / R11 / R12)；v1.4 = `retired`、v1.5 = `retired.superseded_mechanism`、v1.6 = multi-file（file-qualified location + `source.parts`）、v1.7 = `_meta.json` `profile`（`default` / `empirical`，決定 R11／R12 詞彙）、v1.8 = `retired.replaced_by`（改版重抽的取代句，`propositions revise` 寫入與檢查）、v1.9 = `replaced_by` 的一項可以指到另一份帳冊的命題（`{"ledger", "id"}`，內容搬到另一份文件時，#133）、v1.10 = 每個命題必填 `claim_type`，`evidence_class` 除四種不主張內容的類別外也必填（#70，只有還沒發布的 `propositions validate ledger` 檢查）。完整版本史見 `docs/SCHEMA.md` §Versioning

## Hard rules for contributors

- **不修 user 的 main.jsonl 不問**:任何會 write jsonl 的 skill (e.g., refresh-locations) 必須先 dry-run + AskUserQuestion 確認再寫。綱要的三個檔(`outline-*.jsonl`)除外:什麼時候寫、寫之前問什麼,照綱要的 skill(`/propositions:prop-outline-draft`、`/propositions:prop-outline-revise`、`/propositions:prop-approve`)與它們共用的 `plugins/propositions/docs/skill-setup/outline-actions.md`
- **Loud failure over silent fix**:寧可 anchor_failed 不要亂猜 line number
- **Schema 升級走 spec 流程**:不要 ad-hoc 加 enum 值;先改 `docs/SCHEMA.md` 確定新 canonical set,再更 validator + tests
- **Test 覆蓋每條 rule**:R1-R13 各自有獨立 fixture;改 normalize_for_match 等 shared helper 必跑全 R-rule test suite
- **新程式一律寫 Swift**:工具的目標是像 Akashic-Library 一樣完全用 Swift;既有 Python 只修不長,要加功能先移植那個模組。哪裡放什麼、例外與既有檔清單見 [`.claude/rules/swift-is-the-implementation-language.md`](.claude/rules/swift-is-the-implementation-language.md)
- **封存 Spectra change 之前,先記下每個 task 的檔**:`spectra task done --change <change> <task> --file <檔>`,一個檔一個 `--file`(只列實作與測試,不列 `openspec/`);封存跑完之前不要刪 `.spectra/touched/<change>.json`(`.agents/skills/spectra-archive` 的第 5 步要刪它,這裡不照做)。沒有這份紀錄時,`spectra archive` 把當時 `git status` 列出的檔寫進規格的 trace 註記,實作已經 commit 的話,那些都不是實作的檔(#67)

## Test suite

```bash
pytest tests/  # 期待全部通過（不寫數目，數目會過期）
swift test     # Swift package 的測試
```

`tests/` 含 each rule 的 fixture + edge cases。Smoke tests live in the user's manuscript repo under `propositions/_smoke_tests/`(per-paper),不在 plugin。
