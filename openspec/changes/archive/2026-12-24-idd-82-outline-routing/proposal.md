## Why

「這篇要重排」與「帳冊順序不對」是兩件事，由兩個 skill 回答，但標註、下一句與整篇狀態的描述都沒有提到綱要，綱要的描述也沒有說帳冊的行序不是它的事（#82）。

## What Changes

- `prop-annotate`、`prop-next`、`prop-status`、`prop-all` 的描述把排綱要、重排整篇的請求指到 `/propositions:prop-outline-draft`。
- `prop-outline-draft`、`prop-outline-revise` 的描述把帳冊的行序指到 `/propositions:prop-annotate`。
- `prop-annotate` 的描述縮短，讓整段留在 skill 清單顯示的長度內。

## Non-Goals

- 不改任何 skill 的步驟，也不改使用者說的觸發語。

## Impact

- Affected specs: skill-division
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/skills/prop-annotate/SKILL.md, plugins/propositions/skills/prop-next/SKILL.md, plugins/propositions/skills/prop-status/SKILL.md, plugins/propositions/skills/prop-all/SKILL.md, plugins/propositions/skills/prop-outline-draft/SKILL.md, plugins/propositions/skills/prop-outline-revise/SKILL.md, tests/PropositionsKitTests/OutlineSkillsTests.swift, CHANGELOG.md
  - Removed: (none)
