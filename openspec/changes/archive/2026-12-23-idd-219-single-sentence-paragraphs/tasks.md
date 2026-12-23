## 1. 子命令

- [x] 1.1 先寫 `SingleSentenceParagraphsTests.swift`，涵蓋規格 `single-sentence-paragraphs` 的每一個 Example。
- [x] 1.2 [after: 1.1] 讀正文段落、數句子、比對帳冊、`article.json` 的鍵與 CLI。驗證：`swift test --filter SingleSentence`。

## 2. Skill 與文件

- [x] 2.1 `rewriting-method.md` 新增一節，`prop-fix`、`prop-write` 照它做；`CheckingSkillsTests.swift` 改成五種輸入並檢查三步的次序。
- [x] 2.2 `docs/OUTLINE.md`、`docs/SKILLS.md`、CHANGELOG、CLAUDE.md 與 Swift 規則檔的現況段。

## 3. 收尾

- [x] 3.1 [after: 1.2, 2.1, 2.2] `swift test` 與 `python3 -m pytest tests/` 全過。
