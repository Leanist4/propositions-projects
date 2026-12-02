# flow-skills Specification

## Purpose

An author plans an article as a flow before its sentences are written: lays it out, has it judged by readers who have not seen it, revises it one version at a time, approves it and sees where it stands. This capability states which skill answers each of those requests, in the `flow` plugin and in the `propositions` plugin, and what each does and does not do.

## Requirements

### Requirement: The flow plugin ships one skill for each request

The plugin `flow` SHALL ship exactly these four skills, each in `plugins/flow/skills/<name>/SKILL.md` declaring that name, and no other skill:

| Skill | The request it answers | What it writes |
| --- | --- | --- |
| `flow-draft` | lay out the flow of an article, a section or one idea | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-revise` | make the next version of a flow from the author's comments | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-approve` | record that the author approves a flow | one entry appended to `APPROVALS.md` |
| `flow-status` | say which version a flow is at and what is missing | nothing |

Each description SHALL state the request, and SHALL name `propositions:prop-proofread` for the request to have a flow judged. The plugin SHALL ship no skill that judges a flow.

#### Scenario: The skills directory holds the four names

- **WHEN** `plugins/flow/skills/` is listed
- **THEN** it holds the directories `flow-approve`, `flow-draft`, `flow-revise` and `flow-status` and no other, and each `SKILL.md` declares the name of its directory

##### Example: which skill a request goes to

| Request | Skill |
| ------- | ----- |
| lay out the flow of the Introduction | `flow:flow-draft` |
| get someone who has not seen it to read this flow from the top | `propositions:prop-proofread` |
| check every sentence of Section 2 of the flow | `propositions:prop-proofread` |
| apply my comments and give me the next version | `flow:flow-revise` |
| I approve this flow | `flow:flow-approve` |
| which version is this, and what is still missing | `flow:flow-status` |

---
### Requirement: The flow plugin depends on propositions and changes none of its files

The manifest `plugins/flow/.claude-plugin/plugin.json` SHALL declare the dependency `propositions`. The skills of `flow` SHALL NOT write a ledger, a structure sidecar, an outline file, a verification record or the manuscript. A skill of `flow` that needs something done to one of these SHALL name the skill of `propositions` that does it: `propositions:prop-onboard` and `propositions:prop-extract` for a manuscript without a ledger, `propositions:prop-validate` for checking the ledger.

#### Scenario: A manuscript without a ledger

- **WHEN** `flow:flow-draft` is asked to lay out the flow of a manuscript that has no ledger
- **THEN** it says that sources cannot cite ledger propositions, names `propositions:prop-onboard` and `propositions:prop-extract`, and writes no ledger file

---
### Requirement: The flow plugin ships no executable code

No file under `plugins/flow/` SHALL be a source file (`.py`, `.sh`, `.swift`, or a file with a shebang), and no `SKILL.md` or document of the plugin SHALL hold a program handed to an interpreter. The only command the plugin's text gives SHALL be the single command line `shasum -a 256 FLOW.md SOURCES.md`, run in the directory of the flow.

#### Scenario: The plugin directory holds no program

- **WHEN** the tracked files under `plugins/flow/` are listed and their fenced blocks and inline code are read
- **THEN** none is a source file, and the only command line among them is `shasum -a 256 FLOW.md SOURCES.md`

##### Example: text that is and is not allowed in the plugin

| Text in a `SKILL.md` or document of the plugin | Allowed |
| ---------------------------------------------- | ------- |
| `shasum -a 256 FLOW.md SOURCES.md` | yes |
| a fenced block beginning `python3 - <<'PY'` | no |
| `jq '.version' file.json` | no |
| a file `plugins/flow/scripts/check.sh` | no |

---
### Requirement: What no command checks is said in the output

Each skill of the `flow` plugin that reads a flow SHALL check, by reading, that both files follow the format, that ids are unique, that every position has one source line, and, in a revision, that every id of the previous version is in the flow file or the removed file. Its output SHALL say, for each of these, that no command checked it. `propositions:prop-proofread` reads only the version line of a flow itself and makes none of these checks; its output SHALL say that no command checked the format of the flow files and that it did not check them by reading. A skill SHALL NOT report a flow as valid, verified or passed.

#### Scenario: The output names the checks that were read

- **WHEN** `flow:flow-status` reads a flow and finds no format problem
- **THEN** its output says that it found none by reading and that no command checked the format, the ids or the source lines

#### Scenario: The judging skill says it did not check

- **WHEN** `propositions:prop-proofread` finishes a sequential reading of a flow
- **THEN** its output says that no command checked the format of the flow files and that it did not check them by reading

---
### Requirement: Drafting keeps every claim of the base text

When `flow:flow-draft` lays out a flow from an existing manuscript, it SHALL keep every claim of the base text in some position, SHALL keep the body of each theorem-like environment unchanged as one position, SHALL write `new` in the sources of every position that says something the base text does not, and SHALL list those new positions and any problem it found in the base text for the author. It SHALL NOT state a result, a number or a citation that neither the base text nor the author supplied. It SHALL write the files only after showing the author what it will write and receiving the author's agreement, and SHALL NOT overwrite a flow that exists: a change to an existing flow is a revision.

#### Scenario: A new sentence is marked and listed

- **WHEN** `flow:flow-draft` adds a transition that the base text does not have
- **THEN** the source line of that position holds `new`, and the position is in the list shown to the author

#### Scenario: A lemma is one position

- **WHEN** the base text holds a lemma environment
- **THEN** the flow holds one position whose content begins `[lemma <label>: <name>]` and whose body is the body of the environment, unchanged

#### Scenario: An existing flow is not overwritten

- **WHEN** `flow:flow-draft` is asked to lay out a flow in a directory that already holds `FLOW.md`
- **THEN** it writes nothing and names `flow:flow-revise`

---
### Requirement: Judging a flow belongs to prop-proofread and is done by agents that can only read

The request to have a flow judged SHALL be answered by `propositions:prop-proofread`, which judges and SHALL NOT change `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` or `APPROVALS.md`. It SHALL offer two procedures for a flow and run the one, or both, that the author asks for:

- the sequential reading: the agent `propositions:flow-reader` is given the path of `FLOW.md` and the part to examine and nothing else, reads the positions in order without looking ahead, and reports findings, each of one of the eight kinds `FORWARD`, `GAP`, `ORDER`, `RETURN`, `REPEAT`, `CONTRA`, `OVERCLAIM`, `WORDING`, with one of the severities `HIGH`, `MEDIUM`, `LOW`, the position, and the question a reader would ask there; at the end it lists the questions still open;
- the sentence check: the agent `propositions:flow-sentence-checker` is given the paths of `FLOW.md` and `DECISIONS.md` and the range of ideas to examine, and gives every point and every position of the range one line with one of `ok`, `finding` with the number of the item, or `cannot-tell`, against these five items and no other: (1) the sentence holds one main proposition; (2) what the sentence refers to can be identified from this sentence and the ones before it; (3) a sentence that states a gap or a criticism says what the problem is and whether the conclusion still holds; (4) every thread in the positions of an idea is in its point or has a recorded reason for being left out; (5) the sentence does what the author's recorded comment asks of it and no more.

Both agents SHALL be shipped by the `propositions` plugin and SHALL have the tool `Read` and no other. A reader SHALL be a fresh agent for each reading and SHALL NOT be given `SOURCES.md`, `REMOVED.md`, the conversation, an earlier version or an earlier report. The main sections and each appendix SHALL be read by separate readers, the appendix reader reading the main sections first as context. `propositions:prop-proofread` SHALL save each report under `readers/` of the flow, named as the format gives, and SHALL write no other file of the flow. A point or position that a sentence report does not list has not been examined.

#### Scenario: The reader is not given the sources

- **WHEN** `propositions:prop-proofread` dispatches `propositions:flow-reader`
- **THEN** the task message names `FLOW.md` and the part to examine, and names no other file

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

#### Scenario: A sentence report lists every sentence it examined

- **WHEN** the sentence check is run on ideas `K1` to `K3`, which hold three points and eleven positions
- **THEN** the report holds fourteen lines, one for each, and each line gives `ok`, `finding` with an item number, or `cannot-tell`

##### Example: lines of a sentence report

| Sentence | Line of the report |
| -------- | ------------------ |
| a point that joins three unrelated statements | `K2 point \| finding 1 \| three statements: ...` |
| a position that says "its inequality" with no inequality named before | `K2.3 \| finding 2 \| "its inequality": none named in K2.3 or before` |
| a position with one statement and nothing unnamed | `K2.4 \| ok` |
| a point for which no record says what the author asked | `K3 point \| cannot-tell 5 \| no recorded comment` |

#### Scenario: The flow is unchanged by a judging

- **WHEN** `propositions:prop-proofread` finishes a procedure on a flow
- **THEN** the SHA-256 of `FLOW.md` and of `SOURCES.md` are what they were before, and the only new files are under `readers/`

---
### Requirement: A flow is revised one version at a time

`flow:flow-revise` SHALL start a new version only when the previous version is complete, and otherwise SHALL list what is missing and stop. A version is complete when all four of these hold, and only these four are asked: every change the version called for is in the files; the whole flow has had a sequential reading by a reader who had read no earlier version; the corrections made after that reading have been read by another reader; every item that `DECISIONS.md` lists as to do for the version is done or carries the author's word to leave it. Within a version, only corrections of errors of fact, of mathematics and of citation, and the four items above, SHALL be applied; the author's comments on a version SHALL go to the next version unless the author says to apply one at once.

In a revision, `flow:flow-revise` SHALL record the author's comments verbatim in `DECISIONS.md` before changing the flow, SHALL leave every position line that no comment touches unchanged byte for byte, SHALL add a version tag naming the comment to the source line of each position it changes, SHALL keep the identifier rules of the format, SHALL move dropped positions to `REMOVED.md`, and SHALL raise the version line by one. It SHALL NOT change the body of a theorem-like environment without the author's word for that environment.

#### Scenario: A new version is refused while the previous one is incomplete

- **WHEN** `flow:flow-revise` is asked for version 4 and version 3 has had no reading of its corrections
- **THEN** it starts no version, names the missing reading and points to `propositions:prop-proofread`

#### Scenario: Untouched positions are unchanged

- **WHEN** a revision applies one comment about idea `K3`
- **THEN** every position line of `FLOW.md` outside the positions that comment touches is byte for byte the line of the previous version

##### Example: what a version accepts

| Change asked during version 3 | Applied in |
| ----------------------------- | ---------- |
| a date a reader found wrong against the cited page | version 3 |
| a sign error in a derivation | version 3 |
| the author's wish to move an example later | version 4 |
| the author's wish to move an example later, with the words "apply it now" | version 3 |

---
### Requirement: Only the author's statement in the current message approves a flow

`flow:flow-approve` SHALL append an approval entry only when the author, in the message being answered, states approval of the flow that was shown. These five SHALL NOT count as approval, and only these five are excluded by rule: a statement in an earlier message; a reply such as "continue" or "fine" that does not name the flow; the skill's own inference; the absence of findings; an answer chosen from a list of options. `flow:flow-approve` SHALL NOT record an approval of a version that is incomplete under the four conditions of a version, and SHALL show the author the findings of severity `HIGH` that no later version or decision has answered before asking; such findings do not prevent the approval. An approval SHALL be of the whole flow.

A flow stands as approved while the SHA-256 of `FLOW.md` and of `SOURCES.md` equal those of the last entry of `APPROVALS.md`.

#### Scenario: An earlier yes is not an approval

- **WHEN** the author approved version 3 yesterday and today asks for the status of version 4
- **THEN** no entry is appended for version 4

##### Example: replies and whether they approve

| The author's message, after version 4 was shown | An entry is appended |
| ----------------------------------------------- | -------------------- |
| "I approve this flow." | yes |
| "Version 4 is approved; go on to the sentences." | yes |
| "continue" | no |
| "fine" | no |
| the second option of a list the skill offered | no |

#### Scenario: A changed flow no longer stands as approved

- **WHEN** one word of `FLOW.md` is changed after an approval
- **THEN** `flow:flow-status` reports that the flow does not stand as approved

---
### Requirement: Reporting the state runs nothing and writes nothing

`flow:flow-status` SHALL report the version, which of the four conditions of the version hold and which do not, the positions whose source line holds `author to decide`, whether the flow stands as approved, and the skill that does the next thing. It SHALL invoke no skill and no agent and SHALL write no file.

#### Scenario: The next skill is named, not run

- **WHEN** `flow:flow-status` finds that the version has had no sequential reading
- **THEN** its report names `propositions:prop-proofread` as the next step and no agent has been started
