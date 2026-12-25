## ADDED Requirements

### Requirement: The article is written from its flow by one procedure

`flow:flow-write` SHALL write the sentences of an article from its flow, and SHALL rewrite a manuscript that exists to follow its flow by the same procedure; the two differ only in what the table of environments holds before the first sentence is written. What is claimed, under which conditions, from which sources and in which order SHALL follow the flow; how a sentence is worded follows the manuscript. It SHALL write only LaTeX files, SHALL write a marker before the text of each position, each position once and in the order of the flow, and SHALL change no file of the flow: what the flow does not hold yet, a paragraph, a destination or a statement that stands twice, it SHALL propose for `flow:flow-revise`.

Before the first sentence it SHALL ask, once, for the style rules as a closed list, and SHALL say in its report when none was given; and it SHALL make the table of environments in `WRITING.md` once. When the table is there it SHALL NOT make it again: later changes are recorded beside it, by `flow:flow-revise` or by this skill. When a manuscript exists, it SHALL write nothing before the author has named its present revision or a copy of it. When the flow does not stand as approved, it SHALL say so, SHALL write only when the author says to go on, and SHALL record the text as a working draft.

It SHALL write one section as a trial before the others, SHALL show each section before writing it, and SHALL write only after the author agrees in the current message. The text of a position that the author has read SHALL be shown as old and new before it is changed, also when only the wording changes. What the source line marks `author to decide` SHALL be printed as `{PENDING: <what is to be supplied>}` and listed. It SHALL check by reading the markers, the environments, the topic sentences, the connections between sentences and paragraphs, the style rules and that nothing is stated twice, and SHALL NOT judge whether its text says what the flow says: for that it SHALL name the agreement check of `propositions:prop-proofread`. It SHALL run no command but the one that computes the two SHA-256 values.

#### Scenario: A manuscript that exists is rewritten

- **WHEN** the author asks for a manuscript of three sections to follow its flow, and names its present revision
- **THEN** the table of environments lists every environment of the manuscript, one section is shown and written after the author agrees, and the other two wait for it

#### Scenario: The table of environments is made once

- **WHEN** `flow:flow-revise` moves the position that holds a theorem after the table was made, and `flow:flow-write` is asked again
- **THEN** a line under `## Changes of environments` records the move, and the table is not made again

##### Example: before the first sentence

| What the author has | The table of environments | Written |
| ------------------- | ------------------------- | ------- |
| a manuscript with 43 environments and a flow | 43 rows, and a row for each environment only the flow has | one section, after the author agrees |
| a flow and no text | a row `new` for each environment of the flow | one section, after the author agrees |
| a manuscript whose revision is not named | none | nothing: the revision is asked for |
| a manuscript in a file `main.docx` | none | nothing: only the LaTeX form of a marker is defined |
| a flow that does not stand as approved, and the author says to go on | made | one section, recorded as a working draft |

#### Scenario: A position the author has read

- **WHEN** `WRITING.md` lists `K3.1` to `K4.6` under `## Read by the author`, and a later correction changes the wording of `K3.4`
- **THEN** the old and the new text of `K3.4` are shown side by side, and nothing is written before the author agrees to that change

##### Example: elements of the flow in the text

| In the flow | In the text |
| ----------- | ----------- |
| the point of `K3` | no sentence of its own |
| `K3.2`, a scope | beside the claim it limits |
| `K5.4`, whose source line holds `author to decide` | `{PENDING: the length of the crossing}` |
| the page of a cited work, for a claim about the whole work | not printed |
| the page of a direct quotation | printed |

## MODIFIED Requirements

### Requirement: The flow plugin ships one skill for each request

The plugin `flow` SHALL ship exactly these six skills, each in `plugins/flow/skills/<name>/SKILL.md` declaring that name, and no other skill:

| Skill | The request it answers | What it writes |
| --- | --- | --- |
| `flow-draft` | lay out the flow of an article, a section or one idea | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-revise` | make the next version of a flow from the author's comments | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-approve` | record that the author approves a flow | one entry appended to `APPROVALS.md` |
| `flow-status` | say which version a flow is at and what is missing | nothing |
| `flow-sync` | bring the flow into line with its manuscript after the text of the manuscript was edited | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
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

### Requirement: The flow plugin depends on propositions and changes none of its files

The manifest `plugins/flow/.claude-plugin/plugin.json` SHALL declare the dependency `propositions`. The skills of `flow` SHALL NOT write a ledger, a structure sidecar, an outline file or a verification record, and no skill of `flow` but `flow:flow-write` SHALL write the manuscript. A skill of `flow` that needs something done to one of these SHALL name the skill of `propositions` that does it: `propositions:prop-onboard` and `propositions:prop-extract` for a manuscript without a ledger, `propositions:prop-validate` for checking the ledger.

#### Scenario: A manuscript without a ledger

- **WHEN** `flow:flow-draft` is asked to lay out the flow of a manuscript that has no ledger
- **THEN** it says that sources cannot cite ledger propositions, names `propositions:prop-onboard` and `propositions:prop-extract`, and writes no ledger file

### Requirement: Reporting the state runs nothing and writes nothing

`flow:flow-status` SHALL report the version, which of the four conditions of the version hold and which do not, each condition given in the words of the last section of `plugins/flow/docs/FLOW.md`, the text of its numbered item up to the first colon, followed by the first sentence after the colon, including that a flow with no idea before its first appendix line needs no reading of main sections and that an appendix with no idea needs no reading, the positions whose source line holds `author to decide`, for version 1 the claims with no support given that no later entry settles, whether the flow stands as approved, and the one skill that does the next thing. When more than one thing is missing, it SHALL name the skill for the first of them in this order: a change or an item the version owes, content of version 1 that is not yet settled while version 1 has had no reading, a sequential reading of the whole flow, a reading of the corrections, a format problem, the author's approval. When the directory holds no file of a flow, it SHALL say so and name `flow:flow-draft`; when it holds a file of a flow but no `FLOW.md`, it SHALL say which files it holds and name no skill; in both cases it SHALL read nothing more and report no condition. When the directory holds `FLOW.md` and no `SOURCES.md`, or a `SOURCES.md` whose first line is not its version line, it SHALL say which of the two is lacking, name no skill, read nothing more and report no condition. A report that a line `Read again in:` names and that a line `Releases:` of a later entry names SHALL NOT be reported as missing. The one command it runs SHALL be the one that computes the two SHA-256 values; it lists files with the Glob tool and counts by reading. It SHALL invoke no skill and no agent and SHALL write no file.

#### Scenario: The next skill is named, not run

- **WHEN** `flow:flow-status` finds that the version owes no change and no item and has had no sequential reading
- **THEN** its report names `propositions:prop-proofread` as the next step and no agent has been started

##### Example: a version with no sequential reading

| Version 3 has had no sequential reading, and | Next |
| -------------------------------------------- | ---- |
| owes no change and no item | `propositions:prop-proofread` |
| still owes an item | `flow:flow-revise` |

##### Example: the last line of a report of flow:flow-status

| The next step | Last line of the report |
| ------------- | ----------------------- |
| a sequential reading | `Next: propositions:prop-proofread; this skill started no skill and no agent.` |
| the author's approval | `Next: flow:flow-approve; this skill started no skill and no agent.` |

#### Scenario: A directory without a flow is reported and nothing more is read

- **WHEN** `flow:flow-status` is asked about a directory that holds no `FLOW.md`
- **THEN** it reports no condition, says which files of a flow the directory holds, and names `flow:flow-draft` only when it holds none

##### Example: directories without a flow

| The directory holds | The report | Next |
| ------------------- | ---------- | ---- |
| no file of a flow | there is no flow to report on | `flow:flow-draft` |
| `SOURCES.md` and `readers/` only | there is no flow to report on; it holds `SOURCES.md` and `readers/` | no skill |

#### Scenario: The first missing thing names the next skill

- **WHEN** version 3 still owes an item and has had no sequential reading
- **THEN** the report names `flow:flow-revise` as the next step

##### Example: what is missing and the skill named

| What is missing in version 3 | Next |
| ---------------------------- | ---- |
| an item owed, and the sequential reading | `flow:flow-revise` |
| the sequential reading, and the reading of the corrections | `propositions:prop-proofread` |
| the reading of the corrections, and a format problem is listed | `propositions:prop-proofread` |
| only a format problem is listed | `flow:flow-revise` |
| nothing; the flow does not stand as approved | `flow:flow-approve` |
| nothing; the flow stands as approved | `flow:flow-write`, when the author wants the sentences written |

#### Scenario: Version 1 holds content that is not yet settled

- **WHEN** version 1 has had no reading, owes no change and no item, and the source line of `K5.4` holds `author to decide`
- **THEN** the report lists `K5.4` and names `flow:flow-revise` as the next step

##### Example: version 1 and the skill named

| Version 1 | Next |
| --------- | ---- |
| a source line holds `author to decide`; no reading | `flow:flow-revise`, within version 1 |
| `K5.1` is listed as a claim with no support given, and no later entry names it; no reading | `flow:flow-revise`, within version 1 |
| `K5.1` was listed so, and a later entry records the author's word that it stays as it is; no reading | `propositions:prop-proofread` |
| a source line holds `author to decide`; a reading of the whole flow is in `readers/` | `flow:flow-approve`: the content is listed, and is not one of the four conditions |

#### Scenario: A flow with main sections needs a reading of the main sections

- **WHEN** an idea of `FLOW.md` of version 3 stands in its main sections, the flow has one appendix, Appendix A, which holds an idea, and `readers/` holds `v3-read-appendix-A-1.md`
- **THEN** the report gives the condition of the sequential reading as holding when `readers/` also holds `v3-read-main-1.md`, and otherwise as not holding, because there is no reading of the main sections

##### Example: the sequential reading of a flow with main sections

| The flow | Reports in `readers/` | The condition |
| -------- | --------------------- | ------------- |
| main sections and Appendix A | `v3-read-main-1.md`, `v3-read-appendix-A-1.md` | holds |
| main sections and Appendix A | `v3-read-appendix-A-1.md` | does not hold: no reading of the main sections |

#### Scenario: A flow of appendices only needs no reading of main sections

- **WHEN** the first idea of `FLOW.md` of version 3 stands after its first appendix line, the flow has one appendix, and `readers/` holds `v3-read-appendix-A-1.md`
- **THEN** the report gives the condition of the sequential reading as holding

##### Example: the sequential reading of version 3

| The flow | Reports in `readers/` | The condition |
| -------- | --------------------- | ------------- |
| Appendix A only, with no idea before it | `v3-read-appendix-A-1.md` | holds |

#### Scenario: An appendix with no idea needs no reading

- **WHEN** an idea of `FLOW.md` of version 3 stands before its first appendix line, the flow has two appendices, Appendix A, which holds an idea, and Appendix B, which holds none, and `readers/` holds `v3-read-main-1.md` and `v3-read-appendix-A-1.md`
- **THEN** the report gives the condition of the sequential reading as holding, and no reading of Appendix B as missing

##### Example: the sequential reading of a flow with an appendix that holds no idea

| The flow | Reports in `readers/` | The condition |
| -------- | --------------------- | ------------- |
| main sections, Appendix A, and Appendix B with no idea | `v3-read-main-1.md`, `v3-read-appendix-A-1.md` | holds |

#### Scenario: A version that cannot be read is reported and nothing more is read

- **WHEN** `flow:flow-status` is asked about a directory that holds `FLOW.md` and a `SOURCES.md` whose first line is `# Section 1. Introduction`
- **THEN** it reports no condition, says that the first line of `SOURCES.md` is not a version line, and names no skill

##### Example: a first line that is not a version line

| The directory holds | The report | Next |
| ------------------- | ---------- | ---- |
| `FLOW.md`, and a `SOURCES.md` whose first line is not a version line | the version cannot be read; the first line of `SOURCES.md` is not a version line | no skill |

#### Scenario: A flow file without a sources file is reported and nothing more is read

- **WHEN** `flow:flow-status` is asked about a directory that holds `FLOW.md` and no `SOURCES.md`
- **THEN** it reports no condition, says that `SOURCES.md` is lacking, points to the section "A flow in an earlier format" of the format document, and names no skill

##### Example: directories whose version cannot be read

| The directory holds | The report | Next |
| ------------------- | ---------- | ---- |
| `FLOW.md` and no `SOURCES.md` | the version cannot be read; it holds `FLOW.md` and no `SOURCES.md` | no skill |
