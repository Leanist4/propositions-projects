# Proposal: flow:flow-sync on the current main

## Why

The change `idd-190-flow-sync` of 2026-12-08 (#190) was written, tested and archived on a branch that was never
merged. Since then a flow can record the field of the manuscript and mark support by analogy (#259), and the plugins
have had two releases. The maintainer settled the three open questions of #190 on 2026-12-25 as that change had read
them: the marker is defined here as `% flow: <position id>`, a model sorts the differences and the author confirms
the numbered changes, some of them or all in one answer, before anything is written, and syncing is a skill of its own.

## What Changes

- The change of 2026-12-08 as it stood, on the current text. No plugin changes its version: the entries stand under
  Unreleased.
- `flow:flow-sync` numbers the changes it shows, so that the author can answer for each. When the author gives a
  difference another kind, the proposal follows the author's kind and is shown again.
- Where the field line says that analogy is not accepted, `flow:flow-sync` marks a position it writes or rewords as
  `flow:flow-revise` does.
- A comment line that nearly is a marker is a marker problem and ends the text before it, text that stands outside its
  marker is reported and not taken for a removal, an added sentence is one that no position of the flow says, and
  nothing is proposed for a position whose marker is in doubt or that changed after the report.
- The agreement check gives its agent no sentence on support by analogy: whether the text says what the position
  says does not depend on the field.

## Impact

- Affected specs: `flow-file`, `flow-skills`, `flow-renumber`, `skill-division`.
- No command checks the markers yet; that is #191.
