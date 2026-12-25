# Which skill answers a request about a flow

Each request about a flow goes to one skill. Four are skills of this plugin; the two requests to
have a flow judged go to `propositions:prop-proofread`, a skill of the `propositions` plugin, which
this plugin depends on.

When you do not know where a flow stands, ask `flow:flow-status` first: it says which version the
flow is at and what the version still lacks, and it changes nothing.

| Request | Skill |
| ------- | ----- |
| lay out the flow of the Introduction | `flow:flow-draft` |
| get someone who has not seen it to read this flow from the top | `propositions:prop-proofread` |
| check every sentence of Section 2 of the flow | `propositions:prop-proofread` |
| apply my comments and give me the next version | `flow:flow-revise` |
| I approve this flow | `flow:flow-approve` |
| which version is this, and what is still missing | `flow:flow-status` |

A correction within the current version is also `flow:flow-revise`; the corrections are the correction of an error of fact, of mathematics or of citation, the addition of a unit that a number lacks, the removal of a clause that no source supports, and a change that answers a finding of a reading of this version. `flow:flow-revise` also applies within the current version an item the version still owes and a comment the author says to apply at once. It also records the field of the manuscript, or its conventions, when the author names them, and marks the steps supported only by analogy in a field that does not accept them.

Whether to lay out the flow before the sentences are written or from a draft that already exists is said in the section "When to lay out the flow first" of the plugin's `README.md`.

The format of the files these skills read and write is in `docs/FLOW.md`.
