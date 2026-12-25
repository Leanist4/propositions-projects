# Proposal: support by analogy is marked where the field does not accept it

## Why

A step of a flow can carry a citation and still rest on an analogy: the cited study is about another construct,
population or outcome, or the step says that the reasoning is the same as elsewhere. In psychology that is
usually not accepted as support for a hypothesis. Such a step passes every check of a flow, and nothing records
the field of the manuscript (#259).

## What Changes

- `SOURCES.md` can hold a field line on line 2, in the author's words. A flow without it is read and treated as
  before.
- When the field line says that analogy is not accepted, `flow:flow-draft` and `flow:flow-revise` mark each step
  supported only by analogy in its source line, `analogy: <the direct evidence that is missing>`, and list it.
  `flow:flow-status` lists the open marks and `flow:flow-approve` shows them. No step is removed or reworded for it.
- `propositions:prop-proofread` reads the field line and, in the same cases, adds one fixed sentence to the task
  message of the two agents. The reader reports such a step as a `GAP`; the sentence checker has a sixth item.
- The flow commands accept the field line on line 2 and keep it byte for byte.

## Choices

- The field line stands in `SOURCES.md` and not in `FLOW.md`, since a reader of a flow is given `FLOW.md` whole.
- No text of the field line goes into a task message. The sentence is the skill's own, so a file cannot instruct
  an agent through it.
- The kinds of finding stay eight: the direct support is a step that is missing, which is what `GAP` names. The
  sentence check reports by item number, so it needs an item.
- An open mark is not a condition of a complete version: whether to look for direct evidence is the author's decision.

## Impact

- Affected specs: `flow-file`, `flow-renumber`, `flow-skills`. The requirement of `flow-renumber` starts from the text
  of the change `idd-255-flow-check-gaps`, which is open and is to be archived first.
- Affected code: `FlowFile.swift`, the help of `flow check`, the documents and skills of the `flow` plugin,
  `prop-proofread` and its two flow agents.
- The two plugins are to be released together: an earlier `propositions` reads nothing of the field line, and marks
  are then written and not reported by the readers.
- Not changed: `cli.lock`, the templates, and the versions of the plugins.
