## MODIFIED Requirements

### Requirement: A skill that judges does not fix

`propositions:prop-proofread` SHALL examine and record judgments, and SHALL NOT change the manuscript, the ledger, the structure sidecars or the outline files, nor `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` or `APPROVALS.md` of a flow. It SHALL host these seven procedures and no other: the walk over the propositions of a ledger (its derivation and empirical modes); the premise check of an outline, of whose eight kinds of finding the agent `propositions:outline-checker` judges all but the sixth; the readability sweep of a section against the nine stumble categories; the sequential reading of a flow, done by the agent `propositions:flow-reader`; the sentence check of a flow, done by the agent `propositions:flow-sentence-checker`; the agreement check of a manuscript with its flow, done by the agent `propositions:flow-agreement-checker`; the readings for the obligations table, each done by a fresh reader as the specification `obligation-readings` states. Each of the first three procedures SHALL keep the output it had before the division into eighteen skills, apart from the kinds of finding added since. The two procedures for a flow and the agreement check SHALL save their reports under `readers/` of the flow, as the specification `flow-skills` states, and SHALL write no other file of the flow.

`propositions:prop-fix` SHALL change files only for findings that the author names from an examination by `propositions:prop-proofread`, from a report of `propositions:prop-audit`, or from a list of the body paragraphs that hold one sentence (the capability `single-sentence-paragraphs`, or the author's own list). For each finding it SHALL choose the edit (the ledger, the manuscript, or the manuscript's sibling files) by the routes that Step 5 of the proofread walk used, show the change, and write it only after the author confirms. A finding whose repair changes what the article claims SHALL be put to the author with the evidence and the options, and SHALL NOT be decided by the skill. It SHALL NOT produce findings of its own.

`propositions:prop-clarify` SHALL, for a passage the author points at, diagnose what stalls a reader and rewrite the passage in one request. It SHALL run without a ledger.

#### Scenario: An examination leaves the files as they were

- **WHEN** `propositions:prop-proofread` finishes any of its seven procedures
- **THEN** the manuscript, the ledger, the structure sidecars, the outline files and the five files of a flow named above are byte-identical to what they were, and the findings are in the output of that procedure

#### Scenario: Fixing starts from findings the author names

- **WHEN** the author asks `propositions:prop-fix` to fix two findings of a walk
- **THEN** it proposes an edit for each of the two, shows them, writes each only after confirmation, and reports no finding beyond the two

#### Scenario: A passage is rewritten in one request

- **WHEN** the author quotes a paragraph and says it is hard to read
- **THEN** `propositions:prop-clarify` names what stalls the reader and gives the rewritten paragraph, without asking for a ledger

##### Example: who does what after a sweep

| Request | Skill | Files changed |
| ------- | ----- | ------------- |
| read section 3 and tell me where a reader stalls | `propositions:prop-proofread` | none |
| fix the stalls you found in section 3 | `propositions:prop-fix` | the manuscript, after confirmation |
| this paragraph is hard to read | `propositions:prop-clarify` | the passage in the manuscript, rewritten as the rewriting method says (explained first, then edited and compiled) |
