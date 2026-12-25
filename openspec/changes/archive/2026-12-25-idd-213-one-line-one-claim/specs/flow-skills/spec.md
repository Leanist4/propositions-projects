## ADDED Requirements

### Requirement: A report is not written through a link

Before `propositions:prop-proofread` dispatches an agent for a flow, and again before it saves a report, it SHALL look whether `readers/` of the flow is itself a symbolic link. When it is, the skill SHALL dispatch no agent and save nothing, SHALL leave the link as it is, and SHALL tell the author that `readers/` is a symbolic link, where it points, and that the reading or the check can be run once `readers/` is a directory of the flow. When the link is found only after the agent has returned, the reply SHALL also show the author what the agent returned.

#### Scenario: The readers folder leads out of the flow

- **WHEN** `readers/` of a flow is a symbolic link and the author asks for a sequential reading or a sentence check
- **THEN** no agent is dispatched, no file is written where the link leads or in the flow, and the author is told about the link

##### Example: a readers folder that is a link

| `readers/` | Report saved | The reply says |
| ---------- | ------------ | -------------- |
| a directory | yes | the findings |
| a symbolic link to `../shared/readers`, found before the agent is dispatched | no, and no agent is dispatched | `readers/` is a symbolic link to `../shared/readers` |
| a symbolic link to `../shared/readers`, found before the saving only | no | the same, with what the agent returned |
