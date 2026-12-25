# Which skill answers a request about a flow

Each request about a flow goes to one skill. Six are skills of this plugin; the requests to have a
flow judged, and to judge whether a manuscript written from it still says what it says, go to
`propositions:prop-proofread`, a skill of the `propositions` plugin, which this plugin depends on.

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
| write the article from this flow; the flow changed, update the manuscript | `flow:flow-write` |
| does the manuscript still say what the flow says | `propositions:prop-proofread` |
| list what this article contributes, or its figures and tables, and check the flow against the list | `flow:flow-draft` for a new flow; for one that exists, `flow:flow-revise` to write or change the list, and `flow:flow-status` to check the flow against it |
| I edited the manuscript; bring the flow into line with it | `flow:flow-sync` |

A correction within the current version is also `flow:flow-revise`; the corrections are the correction of an error of fact, of mathematics or of citation, the addition of a unit that a number lacks, the removal of a clause that no source supports, and a change that answers a finding of a reading of this version. `flow:flow-revise` also applies within the current version an item the version still owes and a comment the author says to apply at once. It also records the field of the manuscript, or its conventions, when the author names them, and marks the steps supported only by analogy in a field that does not accept them.

Whether to lay out the flow before the sentences are written or from a draft that already exists is said in the section "When to lay out the flow first" of the plugin's `README.md`.

After the manuscript was edited, the agreement check of `propositions:prop-proofread` comes first: it saves the report that `flow:flow-sync` works from, and `flow:flow-sync` changes nothing without one.

Which side a change begins on once there is text, the flow or the manuscript, is said in the section "What follows the flow, and what follows the manuscript" of `docs/FLOW.md`.

After `flow:flow-write` rewrote a manuscript that has a ledger, `propositions:prop-sync` brings the ledger up to the new text.

The format of the files these skills read and write is in `docs/FLOW.md`, which also defines the markers that link the text of a manuscript to the positions of its flow.
