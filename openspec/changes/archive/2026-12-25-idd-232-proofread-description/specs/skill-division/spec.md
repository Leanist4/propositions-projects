## ADDED Requirements

### Requirement: The description of prop-proofread is shown whole

The skill listing of Claude Code shows the first 1,536 characters of a description. The whole description of `prop-proofread` SHALL be at most that long. It SHALL hold the phrases a user says for each of its six procedures, and SHALL send each request of the table below to the skills named there.

#### Scenario: A passage that is hard to read is not a sweep

- **WHEN** a user points at one passage, says that it is hard to read and asks to have it changed
- **THEN** the part of the description of `prop-proofread` that the listing shows names `/propositions:prop-clarify` for it

##### Example: what the description of prop-proofread sends away

| Request it sends away | Named skill |
|---|---|
| fixing the findings | `/propositions:prop-fix` |
| rewriting one passage the author points at | `/propositions:prop-clarify` |
| laying out, revising, approving or reporting on a flow | `/flow:flow-draft`, `/flow:flow-revise`, `/flow:flow-approve` or `/flow:flow-status` |
| bringing a flow into line with its manuscript | `/flow:flow-sync` |
