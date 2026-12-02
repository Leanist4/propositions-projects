## Purpose

The `flow` plugin lets an author plan an article as a flow before its sentences are written: draft it, have it read by readers who have not seen it, revise it one version at a time, approve it and see where it stands. This capability states what each skill and agent of the plugin does and does not do.

## ADDED Requirements

### Requirement: The flow plugin ships one skill for each request

The plugin `flow` SHALL ship exactly these five skills, each in `plugins/flow/skills/<name>/SKILL.md` declaring that name, and no other skill:

| Skill | The request it answers | What it writes |
| --- | --- | --- |
| `flow-draft` | lay out the flow of an article, a section or one idea | `FLOW.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-proofread` | have a flow read by a reader who has not seen it, or checked sentence by sentence | reports under `readers/` |
| `flow-revise` | make the next version of a flow from the author's comments | `FLOW.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-approve` | record that the author approves a flow | one entry appended to `APPROVALS.md` |
| `flow-status` | say which version a flow is at and what is missing | nothing |

Each description SHALL state the request and SHALL name, for requests that belong to another skill, that skill.

#### Scenario: The skills directory holds the five names

- **WHEN** `plugins/flow/skills/` is listed
- **THEN** it holds the directories `flow-approve`, `flow-draft`, `flow-proofread`, `flow-revise` and `flow-status` and no other, and each `SKILL.md` declares the name of its directory

##### Example: which skill a request goes to

| Request | Skill |
| ------- | ----- |
| lay out the flow of the Introduction | `flow-draft` |
| get someone who has not seen it to read this flow from the top | `flow-proofread` |
| check every sentence of Section 2 of the flow | `flow-proofread` |
| apply my comments and give me the next version | `flow-revise` |
| I approve this flow | `flow-approve` |
| which version is this, and what is still missing | `flow-status` |

### Requirement: The flow plugin depends on propositions and changes none of its files

The manifest `plugins/flow/.claude-plugin/plugin.json` SHALL declare the dependency `propositions`. The skills of `flow` SHALL NOT write a ledger, a structure sidecar, an outline file, a verification record or the manuscript. A skill of `flow` that needs something done to one of these SHALL name the skill of `propositions` that does it: `propositions:prop-onboard` and `propositions:prop-extract` for a manuscript without a ledger, `propositions:prop-validate` for checking the ledger.

#### Scenario: A manuscript without a ledger

- **WHEN** `flow-draft` is asked to lay out the flow of a manuscript that has no ledger
- **THEN** it says that sources cannot cite ledger propositions, names `propositions:prop-onboard` and `propositions:prop-extract`, and writes no ledger file

### Requirement: The flow plugin ships no executable code

No file under `plugins/flow/` SHALL be a source file (`.py`, `.sh`, `.swift`, or a file with a shebang), and no `SKILL.md`, agent or document of the plugin SHALL hold a program handed to an interpreter. The only commands the plugin's text gives SHALL be single command lines of existing tools: the command of the reader's copy, and `shasum -a 256` on the flow file.

#### Scenario: The plugin directory holds no program

- **WHEN** the tracked files under `plugins/flow/` are listed and their fenced blocks are read
- **THEN** none is a source file, and no fenced block begins with `python3`, `bash`, `sh` or `jq` followed by a program

### Requirement: What no command checks is said in the output

Each skill of `flow` that reads a flow file SHALL check, by reading, that the file follows the format, that ids are unique, and, in a revision, that every id of the previous version is in the flow file or the removed file. Its output SHALL say, for each of these, that no command checked it. A skill SHALL NOT report a file as valid, verified or passed.

#### Scenario: The output names the checks that were read

- **WHEN** `flow-status` reads a flow file and finds no format problem
- **THEN** its output says that it found none by reading and that no command checked the format or the ids

### Requirement: Drafting keeps every claim of the base text

When `flow-draft` lays out a flow from an existing manuscript, it SHALL keep every claim of the base text in some position, SHALL keep the body of each theorem-like environment unchanged as one position, SHALL mark every position that says something the base text does not as `new` in its sources, and SHALL list those new positions and any problem it found in the base text for the author. It SHALL NOT state a result, a number or a citation that neither the base text nor the author supplied. It SHALL write the flow only after showing the author what it will write and receiving the author's agreement.

#### Scenario: A new sentence is marked and listed

- **WHEN** `flow-draft` adds a transition that the base text does not have
- **THEN** the position's sources hold `new`, and the position is in the list shown to the author

#### Scenario: A lemma is one position

- **WHEN** the base text holds a lemma environment
- **THEN** the flow holds one position whose content begins `[lemma <label>: <name>]` and whose body is the body of the environment, unchanged

### Requirement: Judging a flow is done by agents that can only read

`flow-proofread` SHALL judge and SHALL NOT change the flow file. It SHALL offer two procedures and run the one, or both, that the author asks for:

- the sequential reading: the agent `flow:flow-reader` is given the reader's copy and nothing else, reads the positions in order without looking ahead, and reports findings, each of one of the eight kinds `FORWARD`, `GAP`, `ORDER`, `RETURN`, `REPEAT`, `CONTRA`, `OVERCLAIM`, `WORDING`, with one of the severities `HIGH`, `MEDIUM`, `LOW`, the position, and the question a reader would ask there; at the end it lists the questions still open;
- the sentence check: the agent `flow:flow-sentence-checker` is given the reader's copy and the author's comments recorded for the version, and gives every point and every position one of `ok`, `finding` with the number of the item, or `cannot-tell`, against these five items and no other: one main proposition; what is referred to is named in the sentence; a criticism says what the problem is and whether the conclusion still holds; the point agrees with its positions; the sentence does what the author's recorded comment asks and no more.

Both agents SHALL have the tool `Read` and no other. A reader SHALL be a fresh agent for each reading and SHALL NOT be given the sources, the section notes, the conversation, an earlier version or an earlier report. The main sections and each appendix SHALL be read by separate readers, the appendix reader being given the main sections as context. `flow-proofread` SHALL save each report under `readers/` and SHALL write no other file of the flow.

#### Scenario: The reader is not given the sources

- **WHEN** `flow-proofread` dispatches `flow:flow-reader`
- **THEN** the task message names the reader's copy and no other file, and the copy holds no ` || `

#### Scenario: A finding has a kind from the list

- **WHEN** a reader reports that a position uses a term defined two ideas later
- **THEN** the finding is of kind `FORWARD`, has a severity, names the position and is written as a question

##### Example: findings and their kinds

| What the reader met | Kind |
| ------------------- | ---- |
| a symbol used before the position that defines it | `FORWARD` |
| a claim whose reason is not given before the next claim builds on it | `GAP` |
| an example placed before the question it illustrates | `ORDER` |
| a topic closed in one idea and taken up again three ideas later | `RETURN` |
| a sentence that says again what an earlier position said, with no new use | `REPEAT` |
| two positions that give the same quantity two different signs | `CONTRA` |
| a point that states more than its positions support | `OVERCLAIM` |
| a sentence the reader cannot parse | `WORDING` |

#### Scenario: The flow file is unchanged by a reading

- **WHEN** `flow-proofread` finishes
- **THEN** the SHA-256 of `FLOW.md` is what it was before, and the only new files are under `readers/`

### Requirement: A flow is revised one version at a time

`flow-revise` SHALL start a new version only when the previous version is complete, and otherwise SHALL list what is missing and stop. A version is complete when all four of these hold, and only these four are asked: every change the version called for is in `FLOW.md`; the whole flow has been read by a reader who had read no earlier version; the corrections made after that reading have been read by another reader; every item that `DECISIONS.md` lists as to do for the version is done or carries the author's word to leave it. Within a version, only corrections of errors of fact, of mathematics and of citation, and the four items above, SHALL be applied; the author's comments on a version SHALL go to the next version unless the author says to apply one at once.

In a revision, `flow-revise` SHALL record the author's comments verbatim in `DECISIONS.md` before changing the flow, SHALL leave every position that no comment touches unchanged byte for byte, SHALL append a version tag naming the comment to the sources of each position it changes, SHALL keep the identifier rules of the format, SHALL move dropped positions to `REMOVED.md`, and SHALL raise the version line by one. It SHALL NOT change the body of a theorem-like environment without the author's word for that environment.

#### Scenario: A new version is refused while the previous one is incomplete

- **WHEN** `flow-revise` is asked for version 4 and version 3 has had no reading of its corrections
- **THEN** it starts no version, names the missing reading and points to `flow:flow-proofread`

#### Scenario: Untouched positions are unchanged

- **WHEN** a revision applies one comment about idea `K3`
- **THEN** every position line outside the positions that comment touches is byte for byte the line of the previous version

##### Example: what a version accepts

| Change asked during version 3 | Applied in |
| ----------------------------- | ---------- |
| a date a reader found wrong against the cited page | version 3 |
| a sign error in a derivation | version 3 |
| the author's wish to move an example later | version 4 |
| the author's wish to move an example later, with the words "apply it now" | version 3 |

### Requirement: Only the author's statement in the current message approves a flow

`flow-approve` SHALL append an approval entry only when the author, in the message being answered, states approval of the flow that was shown. These five SHALL NOT count as approval, and only these five are excluded by rule: a statement in an earlier message; a reply such as "continue" or "fine" that does not name the flow; the skill's own inference; the absence of findings; an answer chosen from a list of options. `flow-approve` SHALL NOT record an approval of a version that is incomplete under the four conditions of a version, and SHALL show the author the findings of severity `HIGH` that no later version or decision has answered before asking; such findings do not prevent the approval. An approval SHALL be of the whole flow file.

A flow stands as approved while the SHA-256 of `FLOW.md` equals the SHA-256 of the last entry of `APPROVALS.md`.

#### Scenario: An earlier yes is not an approval

- **WHEN** the author approved version 3 yesterday and today asks for the status of version 4
- **THEN** no entry is appended for version 4

#### Scenario: A changed flow no longer stands as approved

- **WHEN** one word of `FLOW.md` is changed after an approval
- **THEN** `flow-status` reports that the flow does not stand as approved

### Requirement: Reporting the state runs nothing and writes nothing

`flow-status` SHALL report the version, which of the four conditions of the version hold and which do not, the positions whose sources hold `author to decide`, whether the flow stands as approved, and the skill that does the next thing. It SHALL invoke no skill and no agent and SHALL write no file.

#### Scenario: The next skill is named, not run

- **WHEN** `flow-status` finds that the version has had no blind reading
- **THEN** its report names `flow:flow-proofread` as the next step and no agent has been started
