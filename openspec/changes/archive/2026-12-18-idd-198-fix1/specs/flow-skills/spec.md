## ADDED Requirements

### Requirement: The flow README settles a draft's unsettled content before the first reading

The section headed `## When to lay out the flow first` of `plugins/flow/README.md`, up to the next heading of the same level, SHALL say that when a flow laid out from a draft holds content that is not yet settled, the author settles that content with `flow:flow-revise` before the flow is read, as a change within version 1 that the author says to apply at once; the section SHALL hold the words `within version 1` and `at once`, and SHALL NOT hold the words `in the next version`. `flow:flow-revise` starts a new version only when the previous version is complete, and a complete version has had a sequential reading of the whole flow, so content settled in the next version is settled only after the reading.

#### Scenario: The README settles a draft's unsettled content within version 1

- **WHEN** the section headed `## When to lay out the flow first` of `plugins/flow/README.md` is read, up to the next heading of the same level
- **THEN** it holds the words `within version 1` and `at once`, and it does not hold the words `in the next version`

##### Example: READMEs and when they settle unsettled content

| What the section says of content not yet settled | Meets the requirement |
| ------------------------------------------------ | --------------------- |
| `the author settles that content before the flow is read: with flow:flow-revise, as a change within version 1 that the author says to apply at once` | yes |
| `the author settles those positions first, in the next version made with flow:flow-revise; the flow is then read in order` | no |
| `the flow is read in order with propositions:prop-proofread and revised with flow:flow-revise` | no |

### Requirement: The openings of the flow README and of flow-approve give no single order

The first paragraph after the title of `plugins/flow/README.md` SHALL NOT hold the words `before its sentences are written`. The first paragraph after the title of `plugins/flow/skills/flow-approve/SKILL.md`, its front matter skipped, SHALL hold the words `from a draft`.

#### Scenario: The opening paragraphs give both orders

- **WHEN** the first paragraph after the title of `plugins/flow/README.md`, and the first paragraph after the title of `plugins/flow/skills/flow-approve/SKILL.md` with its front matter skipped, are read
- **THEN** the paragraph of the README does not hold the words `before its sentences are written`, and the paragraph of flow-approve holds the words `from a draft`

##### Example: opening paragraphs of the README and of flow-approve

| File | First paragraph after the title | Meets the requirement |
| ---- | ------------------------------- | --------------------- |
| `plugins/flow/README.md` | `A flow is the plan of an article … revises it one version at a time, and approves it. A flow can be laid out before the sentences are written or from a draft that already exists; …` | yes |
| `plugins/flow/README.md` | `A flow is the plan of an article … revises it one version at a time, and approves the whole flow before its sentences are written.` | no |
| `plugins/flow/skills/flow-approve/SKILL.md` | `The author approves the whole flow: before its sentences are written, or, when the flow was laid out from a draft, before the draft is revised from it. This skill records …` | yes |
| `plugins/flow/skills/flow-approve/SKILL.md` | `The whole flow is approved by the author before its sentences are written; a flow laid out by flow:flow-draft is no exception. This skill records …` | no |
