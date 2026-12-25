## Why

有些作者不要只有一句話的段落：那句話應該跟講同一件事的句子放在一起。現在沒有命令會列出這種段落，skill 補上一句時也常讓它自成一段（#219）。

## What Changes

- 新增唯讀的子命令 `propositions single-sentence-paragraphs --tex <主檔> [--jsonl <帳冊>] [--article <article.json>]`，列出正文裡只有一句的段落。只報告，有沒有找到都以 0 結束。
- `article.json` 新增鍵 `single_sentence_paragraphs`，寫 `false` 就不檢查。
- `docs/skill-setup/rewriting-method.md` 新增一節，說明補上的句子放哪裡；`prop-fix`、`prop-clarify`、`prop-write` 照它做。
- `prop-fix` 多收一種輸入：作者列出的單句段落。

## 決定與理由

- 句數不等於命題數：帳冊有一句拆成幾個命題的，也有幾句寫成一個命題的，`_meta.json` 的 `coverage.phase` 又是自由文字。所以照命題的界線判斷一句在哪裡結束，沒有以句尾結束的命題與下一個合成同一句。
- 帳冊與標點說法不同時不列出，只寫出位置。拿幾份真的帳冊試過，這樣的段落都是好幾句寫成一個命題，列出來只會誤報。
- 比對文字，不用 `location`：帳冊落後稿件時，沒有改的段落仍然照帳冊數；其餘從 TeX 估計並標明。
- 開關放在 `article.json`，不放 `_meta.json`：它本來就由作者寫、對整篇成立，沒有帳冊的稿件也能有，而且不必動帳冊的 schema 版本。
- 手動分頁（`\newpage`）不算段落的結束。TeX 其實會在那裡分段，但那是排草稿頁面用的，前後的文字在原始檔裡是連續的一段。
- 只有一句的證明與摘要不在 issue 列的四種之內，所以照列，並標明所在的環境。

## Non-Goals

- `prop-validate` 還不呼叫這個命令：`cli.lock` 鎖定的 0.8.1 沒有它。照 `docs/RELEASE-FLOW.md`，那一步留到換鎖的那次 plugin release。
- 不自動合併段落，也不判斷該併到哪裡；那是 `prop-fix` 與作者的事。
- 不改 `propositions paragraphs` 的輸出。

## Impact

- Affected specs: single-sentence-paragraphs（新增）、skill-division
- Affected code:
  - New: Sources/PropositionsKit/BodyParagraphs.swift, Sources/PropositionsKit/BodyParagraphNames.swift, Sources/PropositionsKit/LatexReading.swift, Sources/PropositionsKit/SentenceCount.swift, Sources/PropositionsKit/SingleSentenceParagraphs.swift, tests/PropositionsKitTests/SingleSentenceParagraphsTests.swift
  - Modified: Sources/PropositionsKit/Article.swift, Sources/PropositionsKit/CLI.swift, tests/PropositionsKitTests/CheckingSkillsTests.swift, plugins/propositions/docs/skill-setup/rewriting-method.md, plugins/propositions/docs/skill-setup/README.md, plugins/propositions/docs/OUTLINE.md, plugins/propositions/docs/SKILLS.md, plugins/propositions/skills/prop-fix/SKILL.md, plugins/propositions/skills/prop-write/SKILL.md, CHANGELOG.md, CLAUDE.md, .claude/rules/swift-is-the-implementation-language.md
  - Removed: (none)
