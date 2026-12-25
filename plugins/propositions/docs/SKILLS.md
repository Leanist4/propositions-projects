# The skills of the propositions plugin, by what they work on

Each skill answers one request. The table below lists, for each thing the plugin works on, what you
can ask about it and the skill that answers. A skill that works on several things appears in
several rows.

Starting from a manuscript, when you do not know which skill comes next, use
`propositions:prop-status` first: it says how far the manuscript has got and which skill does the
next thing, and it changes nothing. `propositions:prop-all` then runs the next steps for you.

The change log of the repository (`CHANGELOG.md`, at its root) says which of these skills replace
the names used before version 0.23.0.

A flow, the plan of an article written as the steps a reader takes, is judged here, by
`propositions:prop-proofread`, and so is whether a manuscript written from it still says what it
says; it is laid out, revised, approved, reported on, turned into sentences and brought into line with its manuscript by
the skills of the `flow` plugin, `flow:flow-draft`, `flow:flow-revise`, `flow:flow-approve`,
`flow:flow-status`, `flow:flow-write` and `flow:flow-sync`, which its own skill table lists.

`propositions:prop-audit` compares the keys of the citations with the bibliography and does not read
the cited works. Checking the citations against the works themselves is `cite-check:cite-check`, the
skill of the `cite-check` plugin, which needs no ledger.

| Works on | What you ask | Skill |
|---|---|---|
| the manuscript | start using propositions on it (it has no ledger yet) | `propositions:prop-onboard` |
| the manuscript | split this passage into propositions | `propositions:prop-extract` |
| the manuscript | annotate how its sentences relate | `propositions:prop-annotate` |
| the manuscript | say how the sentences of this paragraph relate | `propositions:prop-structure` |
| the manuscript | say what the next sentence is to do | `propositions:prop-next` |
| the manuscript | write the next paragraph | `propositions:prop-write` |
| the manuscript | rewrite the whole manuscript from its approved outline | `propositions:prop-reorganize` |
| the manuscript | read this section and list where a reader stalls | `propositions:prop-proofread` |
| the manuscript | this passage is hard to read; rewrite it | `propositions:prop-clarify` |
| the manuscript | fix the stalls or findings I name | `propositions:prop-fix` |
| the manuscript | join the one-sentence paragraphs I list to the paragraphs they belong to | `propositions:prop-fix` |
| the ledger | check that its files are well formed | `propositions:prop-validate` |
| the ledger | the manuscript changed; bring the ledger up to it | `propositions:prop-sync` |
| the ledger | examine each proposition and record a judgment for each | `propositions:prop-proofread` |
| the ledger | fix the findings of that examination that I name | `propositions:prop-fix` |
| the structure sidecars | annotate them for the whole manuscript, or only their moves and paragraph types | `propositions:prop-annotate` |
| the structure sidecars | read out how the sentences of a paragraph relate | `propositions:prop-structure` |
| the structure sidecars | check that they are well formed | `propositions:prop-validate` |
| the structure sidecars | read whether they say what the text does | `propositions:prop-proofread` |
| the outline | make an outline: derive it from a manuscript, or draft one for an article not yet written | `propositions:prop-outline-draft` |
| the outline | change the outline | `propositions:prop-outline-revise` |
| the outline | examine the outline before I read it | `propositions:prop-proofread` |
| the outline | record that I approve this outline, or some of its sections | `propositions:prop-approve` |
| the outline | which sections stand as approved, and what changed since | `propositions:prop-status` |
| the outline | write the next paragraph from it | `propositions:prop-write` |
| the outline | rewrite the whole manuscript from it, once it is approved | `propositions:prop-reorganize` |
| the outline | check that its files are well formed | `propositions:prop-validate` |
| the outline | fix the findings of the premise check that I name | `propositions:prop-fix` |
| a flow | have it read from the top by someone who has not seen it, check it sentence by sentence, or check whether the manuscript written from it still says what it says | `propositions:prop-proofread` |
| verification records | check that they are well formed | `propositions:prop-validate` |
| verification records | record the verdicts of the walk over the ledger as verification records | `propositions:prop-proofread` |
| the whole article | say how far this manuscript has got | `propositions:prop-status` |
| the whole article | run the next steps for me, until it is `ready` or something stops the run | `propositions:prop-all` |
| the whole article | read whether it contradicts itself, whether its ledger is marked as reporting data when it does, or whether a method section interprets results | `propositions:prop-proofread` |
| the whole article | audit the whole manuscript before submission | `propositions:prop-audit` |
| the whole article | fix the items of the audit report that I name | `propositions:prop-fix` |
