## MODIFIED Requirements

### Requirement: The id rules of the flow format are not changed by these commands

The requirements of the capability `flow-file` on identifiers (an id is not given to another position; the prefix of a position id does not change) SHALL stand as they are while no skill calls these commands, the list of skills of the capability `flow-skills` SHALL hold no skill that calls them, and no file under `plugins/` SHALL name one of the three commands or a mapping file until the change that adds the skill that calls them. The change of those requirements, the meaning of a mapping file for the records of a flow, and the skill that calls `propositions flow renumber` belong to that change.

#### Scenario: The plugin directories are untouched

- **WHEN** this capability is added
- **THEN** no file under `plugins/` names one of the three commands or a mapping file, and the requirements of `openspec/specs/flow-file/spec.md` on identifiers are unchanged

##### Example: what stands while no skill calls the commands

| Where | What a test of this repository finds there |
| ----- | ------------------------------------------ |
| `openspec/specs/flow-file/spec.md` | the sentence `The prefix of a position id SHALL NOT change afterwards` and the sentence `An id that has left the flow SHALL NOT be given to another position.` |
| `openspec/specs/flow-skills/spec.md` | the words `SHALL ship exactly these six skills, each in` |
| `plugins/flow/skills/` | the six directories `flow-approve`, `flow-draft`, `flow-revise`, `flow-status`, `flow-sync` and `flow-write`, none of which calls the commands, and no other |
| every file under `plugins/` | none of `flow renumber`, `renumber-check`, `propositions flow id` and `RENUMBER_v` |
