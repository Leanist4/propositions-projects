## MODIFIED Requirements

### Requirement: The flow documentation describes both orders of writing

The README of the plugin, `plugins/flow/README.md`, SHALL hold a section headed `## When to lay out the flow first` that says when the flow is laid out before the sentences are written and when a draft comes first. The section SHALL say that without a draft the flow is laid out first, from the author's plan, whether or not the content is settled, and SHALL say what the sources are that the sentences are checked against. For the order in which a draft comes first, the section SHALL name `flow:flow-draft`, `propositions:prop-proofread` and `flow:flow-revise`, and the section SHALL say, with the words `not yet tested`, that the rule it gives is a candidate. The `description` of `plugins/flow/.claude-plugin/plugin.json` and the `description` of the `flow` entry of `.claude-plugin/marketplace.json` SHALL have the same text before their first colon, and neither SHALL contain the words `before its sentences are written`. The first paragraph after the title of `plugins/flow/skills/flow-approve/SKILL.md` SHALL speak of a flow laid out from a draft, and SHALL NOT be the sentence `The whole flow is approved by the author before its sentences are written.` followed by the rest of that paragraph. The checks of this requirement and of the two after it compare words, not meaning: each run of white space counts as one space, and the first paragraph after a title is the first text that is not a heading. A text that gives a single order in other words passes them, and one that uses a refused phrase for something else fails them; whoever changes these texts reads them against the requirement.

#### Scenario: The README names both orders of writing

- **WHEN** `plugins/flow/README.md` is read
- **THEN** it holds a section headed `## When to lay out the flow first`, and that section, up to the next heading of the same level, names `flow:flow-draft`, `propositions:prop-proofread` and `flow:flow-revise` and holds the words `not yet tested`

##### Example: READMEs and whether they describe both orders

| What the README holds | Meets the requirement |
| --------------------- | --------------------- |
| a section `## When to lay out the flow first` naming `flow:flow-draft`, `propositions:prop-proofread` and `flow:flow-revise`, with the words `not yet tested` | yes |
| that section without `propositions:prop-proofread` | no |
| that section without the words `not yet tested` | no |
| no section headed `## When to lay out the flow first` | no |

#### Scenario: The two descriptions of the plugin agree and give no single order

- **WHEN** the `description` of `plugins/flow/.claude-plugin/plugin.json` and the `description` of the `flow` entry of `.claude-plugin/marketplace.json` are read
- **THEN** the text before the first colon is the same in both, and neither contains the words `before its sentences are written`

##### Example: descriptions of the flow plugin

| `plugin.json` begins | `marketplace.json` begins | Meets the requirement |
| -------------------- | ------------------------- | --------------------- |
| `Plan an article as a flow, before its sentences or from a draft: ` | `Plan an article as a flow, before its sentences or from a draft: ` | yes |
| `Plan an article as a flow before its sentences are written: ` | `Plan an article as a flow before its sentences are written: ` | no |
| `Plan an article as a flow, before its sentences or from a draft: ` | `Plan an article as a flow before its sentences are written: ` | no |

#### Scenario: flow-approve speaks of a flow laid out from a draft

- **WHEN** the first paragraph after the title of `plugins/flow/skills/flow-approve/SKILL.md` is read
- **THEN** it holds the word `draft`, and it does not begin with `The whole flow is approved by the author before its sentences are written.`

##### Example: opening paragraphs of flow-approve

| First paragraph after the title | Meets the requirement |
| ------------------------------- | --------------------- |
| `The author approves the whole flow: before its sentences are written, or, when the flow was laid out from a draft, before the draft is revised from it. This skill records …` | yes |
| `The whole flow is approved by the author before its sentences are written. This skill records …` | no |

##### Example: wrapped phrases and a heading after the title

- **GIVEN** a README whose section holds `in the next` at the end of a line and `version` at the beginning of the following one, and a README whose title is followed at once by `## Skills` and then by a paragraph that holds `before its sentences are written`
- **WHEN** the two are checked
- **THEN** the phrase is found in both
