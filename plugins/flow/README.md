# flow

A flow is the plan of an article written as the sequence of steps a reader takes: the ideas in reading order, each with one point and the positions that carry it. The author has the flow read by readers who have not seen it, revises it one version at a time, and approves the whole flow before its sentences are written.

This plugin lays out, revises, approves and reports on a flow, and brings it into line with its manuscript after the text was edited. It depends on the `propositions` plugin and changes none of its files.

## Skills

| Skill | The request it answers | What it writes |
|---|---|---|
| `flow:flow-draft` | lay out the flow of an article, a section or one idea | the files of a new flow |
| `flow:flow-revise` | make the next version of a flow from the author's comments | the next version, and the record of the comments |
| `flow:flow-approve` | record that the author approves a flow | one entry appended to the approval record |
| `flow:flow-status` | say which version a flow is at and what is missing | nothing |
| `flow:flow-sync` | bring the flow into line with its manuscript after the text of the manuscript was edited | the changes the author agrees to, and the record of them |

`docs/SKILLS.md` gives, for each request about a flow, the skill that answers it.

Judging a flow is not a skill of this plugin. A sequential reading by a reader who has not seen the flow, a check of every sentence, and the agreement check of a manuscript written from the flow are done by `propositions:prop-proofread`, which dispatches agents that can only read and saves their reports beside the flow. `flow:flow-sync` works from an agreement report and judges nothing itself.

The skills use the `propositions` plugin only by naming its skills: `propositions:prop-onboard` and `propositions:prop-extract` for a manuscript that has no ledger yet, `propositions:prop-validate` for checking a ledger, and `propositions:prop-proofread` for judging a flow. They do not write a ledger, a structure sidecar, an outline file, a verification record or the manuscript.

## Files

The format of a flow is written in one place, `docs/FLOW.md`: the flow file a reader is given, the sources file beside it, the file of positions that left the flow, the record of the author's decisions, the readers' reports and the approval record. `templates/flow/` holds a small fictional flow in that format. The same document defines the markers a manuscript written from a flow carries, one comment line before the text of each position, and the two deliberate differences between the text and the flow; `flow:flow-sync` refuses a manuscript without markers.

## Known limits

- No command checks the files of a flow. The skills check the format, the ids and the source lines by reading the files, and each says in its output, check by check, that no command checked it. Commands for these checks are left to a later change.
- The plugin declares its dependency on `propositions` in its manifest. What Claude Code does with that declaration when the plugin is installed from this marketplace has not been tried.
- No command checks the markers of a manuscript either: the agreement checker reads them, and a command for it is left to a later change.
- The plugin holds no executable code. The one command its text gives computes the SHA-256 of the two files of a flow, to record an approval and to compare a flow with its last approval.
