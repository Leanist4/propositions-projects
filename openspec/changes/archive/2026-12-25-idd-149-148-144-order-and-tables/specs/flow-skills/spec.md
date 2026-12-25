## ADDED Requirements

### Requirement: The flow skills arrange the order and check the tables beside the flow

`flow:flow-draft` SHALL arrange the ideas of a base text by the properties of the order that `plugins/flow/docs/FLOW.md` gives, SHALL move an idea only by one of the three operations, and SHALL show the author each idea moved with its operation and each place where a property would need another move. `flow:flow-revise` SHALL use the same operations when a comment asks for an order, SHALL name the operation in the tag, and SHALL make another move of an idea only when the author's words name that move, as a request to correct a finding that asks for it does. `flow:flow-draft` SHALL offer, for each of `CONTRIBUTIONS.md` and `DISPLAYS.md` that is not there, the rows that the base text gives, and SHALL write either file only when the author asks for it. The first entry of `DECISIONS.md` SHALL name the ideas moved and the places that would need another move. For a flow that exists, `flow:flow-revise` SHALL write or change either table when the author asks for it, after the author has agreed to the rows shown, and SHALL record it in an entry of the current version with `Applied: none`, since no table is a part of the flow. `flow:flow-status` SHALL list what does not agree between the flow and the tables and notes beside it; such a difference is not one of the four conditions and does not change the next skill. When `flow:flow-revise` merges or splits an idea that a table or a note `> note: takes over:` names, it SHALL change the id there, and SHALL change nothing else in the tables without the author's word.

`propositions:flow-reader` SHALL report the properties with the eight kinds it has and with no new kind: cases that are not named, not treated or do not cover the claim as `GAP`, except that a case the range read does not treat, or that the text says an appendix gives, SHALL be listed as a question open at the end; cases in another order than named, and a simple case before the general case it stands for, as `ORDER`; a topic taken up again as `RETURN`, a discussion section that does something else with a result being no finding; and an announcement of a later example or analysis SHALL NOT be reported as `FORWARD` while no step before that place needs it.

#### Scenario: A later analysis is announced

- **WHEN** a position of Section 1 says that Section 5 works through one winter timetable, and nothing before Section 5 uses its result
- **THEN** the sequential reader reports no finding of kind `FORWARD` for it

##### Example: the order and the kind of finding

| What the reader met | Finding |
| ------------------- | ------- |
| `K2` names three cases and the flow treats two | `GAP` |
| the cases are treated in another order than named | `ORDER` |
| one ferry is treated, and then any number of ferries, with no difference in kind | `ORDER` |
| the fare is closed in `K3` and taken up again in `K5` | `RETURN` |
| the discussion compares the change of the fare with an earlier study | none |
| `K1` announces the analysis of Section 5 | none |
| `K1` uses a number that only Section 5 derives | `FORWARD` |

## MODIFIED Requirements

### Requirement: The flow plugin ships one skill for each request

The plugin `flow` SHALL ship exactly these five skills, each in `plugins/flow/skills/<name>/SKILL.md` declaring that name, and no other skill:

| Skill | The request it answers | What it writes |
| --- | --- | --- |
| `flow-draft` | lay out the flow of an article, a section or one idea | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md`; on the author's word `CONTRIBUTIONS.md`, `DISPLAYS.md` |
| `flow-revise` | make the next version of a flow from the author's comments | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md`; on the author's word `CONTRIBUTIONS.md`, `DISPLAYS.md` |
| `flow-approve` | record that the author approves a flow | one entry appended to `APPROVALS.md` |
| `flow-status` | say which version a flow is at and what is missing | nothing |
| `flow-sync` | bring the flow into line with its manuscript after the text of the manuscript was edited | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |

Each description SHALL state the request, and SHALL name `propositions:prop-proofread` for the request to have a flow judged. The plugin SHALL ship no skill that judges a flow.

#### Scenario: The skills directory holds the five names

- **WHEN** `plugins/flow/skills/` is listed
- **THEN** it holds the directories `flow-approve`, `flow-draft`, `flow-revise`, `flow-status` and `flow-sync` and no other, and each `SKILL.md` declares the name of its directory

##### Example: which skill a request goes to

| Request | Skill |
| ------- | ----- |
| lay out the flow of the Introduction | `flow:flow-draft` |
| get someone who has not seen it to read this flow from the top | `propositions:prop-proofread` |
| check every sentence of Section 2 of the flow | `propositions:prop-proofread` |
| apply my comments and give me the next version | `flow:flow-revise` |
| I approve this flow | `flow:flow-approve` |
| which version is this, and what is still missing | `flow:flow-status` |
| I edited the manuscript; bring the flow into line with it | `flow:flow-sync` |
| does the manuscript still say what the flow says | `propositions:prop-proofread` |
