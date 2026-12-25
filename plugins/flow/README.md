# flow

A flow is the plan of an article written as the sequence of steps a reader takes: the ideas in reading order, each with one point and the positions that carry it. The author has the flow read by readers who have not seen it, revises it one version at a time, and approves it. A flow can be laid out before the sentences are written or from a draft that already exists; the section "When to lay out the flow first" says which order fits.

This plugin lays out, revises, approves and reports on a flow, writes the sentences of the article from it, and brings it into line with its manuscript after the text was edited. It depends on the `propositions` plugin and changes none of its files.

## Install

Install, in one step on Claude Code 2.1.275 or later:

```
/plugin install flow --marketplace ManuscriptTools/manuscript-tools
```

This also installs `propositions`, which the plugin depends on.

## Skills

| Skill | The request it answers | What it writes |
|---|---|---|
| `flow:flow-draft` | lay out the flow of an article, a section or one idea | the files of a new flow |
| `flow:flow-revise` | make the next version of a flow from the author's comments | the next version, and the record of the comments |
| `flow:flow-approve` | record that the author approves a flow | one entry appended to the approval record |
| `flow:flow-status` | say which version a flow is at and what is missing | nothing |
| `flow:flow-sync` | bring the flow into line with its manuscript after the text of the manuscript was edited | the changes the author agrees to, and the record of them |
| `flow:flow-write` | write the sentences of an article from its flow, or rewrite a manuscript to follow its flow | the text of the manuscript, and the record of the writing |

`docs/SKILLS.md` gives, for each request about a flow, the skill that answers it.

Judging a flow is not a skill of this plugin. A sequential reading by a reader who has not seen the flow, a check of every sentence, and the agreement check of a manuscript written from the flow are done by `propositions:prop-proofread`, which dispatches agents that can only read and saves their reports beside the flow. `flow:flow-sync` works from an agreement report and judges nothing itself.

The skills use the `propositions` plugin only by naming its skills: `propositions:prop-onboard` and `propositions:prop-extract` for a manuscript that has no ledger yet, `propositions:prop-validate` for checking a ledger, and `propositions:prop-proofread` for judging a flow. They do not write a ledger, a structure sidecar, an outline file or a verification record. Only `flow:flow-write` writes the manuscript, one section at a time, each shown first.

## When to lay out the flow first

Two questions decide the order: whether the content of the article is settled, and whether a reader who had not seen it has read its order from start to finish.

- The content is settled and such a reader has read its order, as in an approved flow: write the sentences with `flow:flow-write`.
- The content is settled but no such reader has read its order, as in a draft written in one pass or a manuscript that already exists: take the draft as the base text. Lay out the flow from it with `flow:flow-draft`, have it read in order with `propositions:prop-proofread`, and revise it with `flow:flow-revise`, each new version read in order and each correction made after a reading read again with `propositions:prop-proofread`, until the author approves it with `flow:flow-approve`. Then revise the draft from the flow with `flow:flow-write`.
- There is no draft yet, whether or not the content is settled: lay out the flow first, from the author's plan; have it read in order with `propositions:prop-proofread` and revised with `flow:flow-revise` as in the second case; and approve the whole flow with `flow:flow-approve` before its sentences are written.

To tell whether the content is settled, lay out the flow from the draft with `flow:flow-draft`. The positions it marks `author to decide`, and the claims it lists for the author as a claim with no support given, are the content that is not yet settled; when it gives neither, the content is settled. Either way, the flow laid out to tell is the flow the author goes on with: it is not laid out a second time. When a flow laid out from a draft holds content that is not yet settled, the author settles that content before the flow is read: with `flow:flow-revise`, as a change within version 1 that the author says to apply at once. When the author's word changes no position, as when a claim is a result of the article itself and stays as it is, `flow:flow-revise` records the word and changes nothing. While version 1 holds such content and has had no reading, `flow:flow-draft` and `flow:flow-status` name `flow:flow-revise` as the next step. The flow is then read in order, revised and approved as in the second case, and is not laid out again from the author's plan.

The two questions, and this way of telling whether the content is settled, are a candidate and are not yet tested. The comparison planned in issue #152 tests the two questions; it does not test this way of telling whether the content is settled.

In every order, the sentences are checked against the ledger and the sources: they state no result, number or citation that those do not give. The sources are the works the article cites and the data it reports, not the file `SOURCES.md`. When there is no ledger, the source line of a position laid out from a draft names a place in that draft: it shows that the flow follows the draft, and the claim is still checked against the work or the data it rests on.

## Files

The format of a flow is written in one place, `docs/FLOW.md`: the flow file a reader is given, the sources file beside it, the file of positions that left the flow, the record of the author's decisions, the readers' reports, the approval record and the record of the writing. `templates/flow/` holds a small fictional flow in that format. The same document defines the markers a manuscript written from a flow carries, one comment line before the text of each position, and the two deliberate differences between the text and the flow; `flow:flow-sync` refuses a manuscript without markers.

The sources file can record the field of the manuscript, or the conventions the author names for it. In a field that does not accept an argument by analogy as support, such as psychology, `flow:flow-draft` and `flow:flow-revise` mark each step supported only by analogy and list it with the direct evidence that is missing, and the readers of `propositions:prop-proofread` report such steps. In other fields, and when no field is recorded, nothing is marked.

## The order, and the tables beside it

`docs/FLOW.md` gives six properties that the order of a flow has: cases are framed, a topic is treated once, the reader is not left with a question, an order is changed only in named ways, the general case comes first, and a complete example that comes later can be announced. The skills arrange a flow by them, and the sequential reading reports where one does not hold.

Three things about an article are not in its reading order. Two are tables the author can keep beside the flow, `CONTRIBUTIONS.md` for what the article claims to have done and `DISPLAYS.md` for its figures and tables; the flow is checked against them. The third, what each appendix takes over from the main sections, is recorded at the beginning of the appendix.

## Why the flow comes before the sentences

An analogy can help here. In Schenker's analysis of tonal music, a piece is heard as a simple structure, the *Ursatz* or fundamental structure, that is unfolded level by level until the notes are reached. Each level only adds events inside those of the level above it and leaves their order as it is.

| In the analysis of music | In an article |
|---|---|
| the fundamental structure, one of a few forms shared by all pieces | the form the kind of article gives, such as Introduction, Method, Results and Discussion for an empirical article |
| the first unfolding of it, by which a piece is this piece | the argument of this article: the points of the flow in order |
| the levels below | the positions of the flow under each point |
| the notes | the sentences |

Two things follow from it. Writing the sentences unfolds the positions of the flow and does not change their order or their claims. And a mistake in the order is easier to see, and cheaper to repair, on the level where the order is made.

The analogy is about structure alone. Music has nothing like the truth of a claim, so nothing in it replaces the check of the claims against the sources. It adds nothing to the format either: a flow has one level of ideas and one of positions, and there is no file for the others.

## A flow written in an earlier format

A flow that was written before this format, with the version and the sources inside `FLOW.md` and no `SOURCES.md`, is not converted. It is a base text: `flow:flow-draft` lays out a new flow from it in a directory of its own, beginning at version 1, and the earlier files stay as they are. The section "A flow in an earlier format" of `docs/FLOW.md` says what is carried over and what is listed for the author.

## Known limits

- No command checks the files of a flow. The skills check the format, the ids and the source lines by reading the files, and each says in its output, check by check, that no command checked it. Commands for these checks are left to a later change.
- The plugin declares its dependency on `propositions` in its manifest. What Claude Code does with that declaration when the plugin is installed from this marketplace has not been tried.
- The markers of a manuscript have a command of their own in the executable of the `propositions` plugin (issue #191). It comes with version 0.9.0, which is not released; until then the agreement checker reads the markers.
- The plugin holds no executable code. The one command its text gives computes the SHA-256 of the two files of a flow, to record an approval and to compare a flow with its last approval.
- `flow:flow-write` has not been tried on a real article.
