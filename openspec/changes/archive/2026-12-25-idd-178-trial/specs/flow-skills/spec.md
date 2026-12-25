## ADDED Requirements

### Requirement: The flow skills settle what a complete run of them meets

These rules SHALL hold where one skill hands a flow on to another:

- `flow:flow-revise` SHALL propose the notes for paragraphs and destinations when the author asks for them, and write them after the author agrees; `flow:flow-approve` SHALL say, before it asks for an approval, which ideas have no paragraph note and that a note recorded afterwards ends the approval. Missing notes SHALL NOT prevent an approval.
- `flow:flow-approve` SHALL say in its question that the reply has to state the approval itself. A bare "yes" does not name the flow and SHALL NOT be recorded.
- `flow:flow-revise` SHALL take each comment of a message on the branch that fits it, whatever branch the others take. A comment that asks for the change that a finding of a reading of this version calls for is a correction, unless the author says that it is for the next version.
- A position that takes over content of another SHALL take over the sources that content comes from.
- When a comment asks for a reason and does not give it, `flow:flow-revise` SHALL write one only when it follows from the positions or the base text, SHALL name what it follows from, and SHALL list it for the author.
- `flow:flow-write` SHALL keep text whose position did not change whole, a locator that it prints included.
- `flow:flow-sync` SHALL list each other position, and the point of each other idea, that still says what a changed position said before, SHALL ask about each environment whose body differs by its name and label, and SHALL add the line under `## Changes of environments` of `WRITING.md` when it changes an environment and that file is there.
- The sentence check SHALL NOT ask item 1, one main proposition, of the body of an environment.

#### Scenario: A claim is weakened in the manuscript

- **WHEN** the author writes "at most two crossings" where `K4.1` says "two crossings", and `K9.2` and the point of `K9` say "two crossings" too
- **THEN** `flow:flow-sync` proposes the change of `K4.1`, and lists `K9.2` and `K9 point` for the author without proposing a change of them

##### Example: replies and comments between two skills

| What the author writes | What the skill does |
| ---------------------- | ------------------- |
| "yes", after `flow:flow-approve` showed version 4 | records nothing, and asks for the approval in the author's own words |
| "The date in K3.4 is wrong; and in the next version put the example first." | corrects `K3.4` in this version, and takes the move of the example to the next |
| "Say why the midday crossing was dropped.", when `K3.4` gives the withdrawal that explains it | writes the reason with `K3.4` as what it follows from, and lists it for the author |
| "Say why the midday crossing was dropped.", when nothing gives a reason | writes `author to decide` in the source line |
| "all of them", after `flow:flow-sync` asked about changes and named the body of `thm:two` | makes the other changes, and leaves the theorem as it is |

## MODIFIED Requirements

### Requirement: The flow plugin ships one skill for each request

The plugin `flow` SHALL ship exactly these six skills, each in `plugins/flow/skills/<name>/SKILL.md` declaring that name, and no other skill:

| Skill | The request it answers | What it writes |
| --- | --- | --- |
| `flow-draft` | lay out the flow of an article, a section or one idea | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md`; on the author's word `CONTRIBUTIONS.md`, `DISPLAYS.md` |
| `flow-revise` | make the next version of a flow from the author's comments | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md`; on the author's word `CONTRIBUTIONS.md`, `DISPLAYS.md` |
| `flow-approve` | record that the author approves a flow | one entry appended to `APPROVALS.md` |
| `flow-status` | say which version a flow is at and what is missing | nothing |
| `flow-sync` | bring the flow into line with its manuscript after the text of the manuscript was edited | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md`; when it changes an environment, a line of `WRITING.md` |
| `flow-write` | write the sentences of an article from its flow | the text of the manuscript, and `WRITING.md` |

Each description SHALL state the request, and SHALL name `propositions:prop-proofread` for the request to have a flow judged. The plugin SHALL ship no skill that judges a flow.

#### Scenario: The skills directory holds the six names

- **WHEN** `plugins/flow/skills/` is listed
- **THEN** it holds the directories `flow-approve`, `flow-draft`, `flow-revise`, `flow-status`, `flow-sync` and `flow-write` and no other, and each `SKILL.md` declares the name of its directory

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
| write the article from this flow; the flow changed, update the manuscript | `flow:flow-write` |
