# flow-skills Specification

## Purpose

An author plans an article as a flow, before its sentences or from a draft that already exists: lays it out, has it judged by readers who have not seen it, revises it one version at a time, approves it and sees where it stands. This capability states which skill answers each of those requests, in the `flow` plugin and in the `propositions` plugin, and what each does and does not do.

## Requirements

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

<!-- @trace
source: idd-189-flow-write
updated: 2026-12-25
code:
  - plugins/flow/skills/flow-approve/SKILL.md
  - plugins/flow/skills/flow-draft/SKILL.md
  - plugins/flow/skills/flow-revise/SKILL.md
  - plugins/flow/skills/flow-status/SKILL.md
  - plugins/flow/skills/flow-sync/SKILL.md
  - plugins/flow/docs/SKILLS.md
tests:

  - tests/PropositionsKitTests/FlowBoundaryTests.swift
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowSyncTests.swift
  - tests/PropositionsKitTests/FlowWriteSkillTests.swift
-->
---
### Requirement: The flow plugin depends on propositions and changes none of its files

The manifest `plugins/flow/.claude-plugin/plugin.json` SHALL declare the dependency `propositions`. The skills of `flow` SHALL NOT write a ledger, a structure sidecar, an outline file or a verification record, and no skill of `flow` but `flow:flow-write` SHALL write the manuscript. A skill of `flow` that needs something done to one of these SHALL name the skill of `propositions` that does it: `propositions:prop-onboard` and `propositions:prop-extract` for a manuscript without a ledger, `propositions:prop-validate` for checking the ledger.

#### Scenario: A manuscript without a ledger

- **WHEN** `flow:flow-draft` is asked to lay out the flow of a manuscript that has no ledger
- **THEN** it says that sources cannot cite ledger propositions, names `propositions:prop-onboard` and `propositions:prop-extract`, and writes no ledger file


<!-- @trace
source: idd-189-flow-write
updated: 2026-12-25
code:
  - plugins/flow/.claude-plugin/plugin.json
  - plugins/flow/skills/flow-draft/SKILL.md
tests:

  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowWriteSkillTests.swift
-->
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


<!-- @trace
source: idd-142-flow-plugin
updated: 2026-12-02
code:
  - plugins/flow/README.md
  - plugins/flow/docs/FLOW.md
  - plugins/flow/docs/SKILLS.md
  - plugins/flow/skills/flow-approve/SKILL.md
  - plugins/flow/skills/flow-draft/SKILL.md
  - plugins/flow/skills/flow-revise/SKILL.md
  - plugins/flow/skills/flow-status/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
-->

---
### Requirement: What no command checks is said in the output

Each skill of the `flow` plugin that reads a flow SHALL check, by reading, that both files follow the format, that ids are unique, that every position has one source line, and, in a revision, that every id of the previous version is in the flow file or the removed file. Its output SHALL say, for each of these, that no command checked it. `propositions:prop-proofread` makes none of these checks. To route its work it SHALL read, of the files of a flow, only the version line of `SOURCES.md` and the field line after it when there is one, the section, appendix and idea lines of `FLOW.md` and the ids of its position lines, and the headings and the lines `Read again in:` and `Releases:` of `DECISIONS.md`; reading them is not a check of their format. Every reply it gives the author about a flow, also one that stops before an agent is dispatched or that saves nothing, SHALL say that no command checked the format of the flow files and that it did not check them by reading. That statement is part of its reply; a report it saves under `readers/` is what the agent returned, unchanged. A skill SHALL NOT report a flow as valid, verified or passed.

#### Scenario: The output names the checks that were read

- **WHEN** `flow:flow-status` reads a flow and finds no format problem
- **THEN** its output says that it found none by reading and that no command checked the format, the ids or the source lines

##### Example: the checks in a reply of flow:flow-status

| Check | Line of the reply |
| ----- | ----------------- |
| the format | `- both files follow the format: no problem found (no command checked the format)` |
| the ids | `- ids are unique: no problem found (no command checked the ids)` |
| the source lines | `- every position has one source line: no problem found (no command checked the source lines)` |

#### Scenario: The judging skill says it did not check

- **WHEN** `propositions:prop-proofread` finishes a sequential reading of a flow
- **THEN** its output says that no command checked the format of the flow files and that it did not check them by reading

##### Example: the reply after a sequential reading

| Part of the reply | Text |
| ----------------- | ---- |
| the counts | `v3-read-main-1.md: 2 HIGH, 3 MEDIUM and 1 LOW findings; 2 questions left open.` |
| the statement | `No command checked the format of the flow files, and this skill did not check them by reading either: of SOURCES.md it reads only the version line and the field line, and flow:flow-status reports those checks.` |

#### Scenario: The judging skill reads to route, not to check

- **WHEN** `propositions:prop-proofread` is asked to read the corrected ideas again and an entry of `DECISIONS.md` for the current version holds a line `Read again in:` whose report is not in `readers/` and that no line `Releases:` of a later entry names
- **THEN** it reads that line and the idea lines of `FLOW.md` to dispatch the reading, reports no format problem of its own, and its reply says that no command checked the format and that it did not check it by reading

##### Example: one reading of corrected ideas, routed from the records

| Line read | File | What it routes |
| --------- | ---- | -------------- |
| `> version: 3` | `SOURCES.md` | the version in the name of the report |
| `- Read again in: v3-read-K3-K3-1.md` | `DECISIONS.md`, an entry headed version 3 | one reading of `K3` to `K3`, saved as `v3-read-K3-K3-1.md`, since `readers/` does not hold it |
| `## K3 Why the timetable changed` | `FLOW.md` | `K3` stands in the main sections, so one reader reads from the top to the end of `K3` |

##### Example: what the judging skill reads of each file

| File of the flow | What `propositions:prop-proofread` reads | What for |
| ---------------- | ---------------------------------------- | -------- |
| `SOURCES.md` | the version line and the field line | to name its reports, and to decide whether the task message holds the sentence on support by analogy |
| `FLOW.md` | the section, appendix and idea lines, and the ids of the position lines | to turn a section into a range of ideas and a range into one range for each part, to tell a part that holds no idea, and to tell whether a sentence report has a line for every point and position of its range |
| `DECISIONS.md` | the headings and the lines `Read again in:` and `Releases:` | to find the readings of corrections still owed |
| `REMOVED.md`, `APPROVALS.md` | nothing | |


<!-- @trace
source: idd-170-round5-flow
updated: 2026-12-03
code:
  - plugins/flow/skills/flow-status/SKILL.md
  - plugins/propositions/skills/prop-proofread/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowRound5Tests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->

---
### Requirement: Drafting keeps every claim of the base text

When `flow:flow-draft` lays out a flow from an existing manuscript, it SHALL keep every claim of the base text in some position, SHALL keep the body of each theorem-like environment unchanged as one position, SHALL write `new` in the sources of every position that says something the base text does not, and SHALL list those new positions and any problem it found in the base text for the author. It SHALL NOT state a result, a number or a citation that neither the base text nor the author supplied. It SHALL write the files only after showing the author what it will write and receiving the author's agreement, and SHALL NOT overwrite a flow that exists: a change to an existing flow is a revision. While it waits for the date for the heading of the entry of `DECISIONS.md` after the author's agreement, it SHALL write nothing yet, and its reply SHALL say that the agreement stands and that the date is still to come, distinct from the report of a stop that wrote nothing. It SHALL list a claim with no support given by the id of its position. Its report SHALL name `flow:flow-revise` as the next step when a position is marked `author to decide` or the entry lists a claim with no support given, and `propositions:prop-proofread` otherwise. A flow in an earlier format is a base text: `flow:flow-draft` SHALL lay out a new flow from it, in a directory of its own, as the section "A flow in an earlier format" of `plugins/flow/docs/FLOW.md` says.

#### Scenario: A new sentence is marked and listed

- **WHEN** `flow:flow-draft` adds a transition that the base text does not have
- **THEN** the source line of that position holds `new`, and the position is in the list shown to the author

##### Example: a transition the base text does not have

| Line of `FLOW.md` | Line of `SOURCES.md` | Shown to the author |
| ----------------- | -------------------- | ------------------- |
| `- K3.8 \| transition \| The next section asks what replaced it.` | `- K3.8 \| new` | `New positions: K3.8` |

##### Example: the next step after a draft

| What the draft holds | Next |
| -------------------- | ---- |
| a source line with `author to decide` | `flow:flow-revise`, within version 1, before the flow is read |
| a claim with no support given, listed for the author | `flow:flow-revise`, within version 1, before the flow is read |
| neither | `propositions:prop-proofread` |

#### Scenario: A lemma is one position

- **WHEN** the base text holds a lemma environment with a label and a name
- **THEN** the flow holds one position whose content begins `[lemma <label>: <name>]` and whose body is the body of the environment, unchanged, each further line of the body on a continuation line as it stands

##### Example: the beginning of the position of an environment

| The lemma of the base text has | The content of its position begins |
| ------------------------------ | ---------------------------------- |
| a label and a name | `[lemma <label>: <name>]` |
| a label and no name | `[lemma <label>]` |
| a name and no label | `[lemma: <name>]` |
| neither | `[lemma]` |

##### Example: a lemma of the base text and its position

| Line of the base text | Line of `FLOW.md` |
| --------------------- | ----------------- |
| `\begin{lemma}[Monotone fare]\label{lem:fare}` | none: it gives the label and the name |
| `The fare rises with the distance.` | `- K5.2 \| claim \| [lemma lem:fare: Monotone fare] The fare rises with the distance.` |
| `For every crossing it is at least 3 euros.` | `  For every crossing it is at least 3 euros.`, a continuation line |
| `\end{lemma}` | none |

#### Scenario: An existing flow is not overwritten

- **WHEN** `flow:flow-draft` is asked to lay out a flow in a directory that already holds `FLOW.md`
- **THEN** it writes nothing and names `flow:flow-revise`, or, when `SOURCES.md` is missing, itself, for a new flow in another directory with this one as its base text

##### Example: a directory that already holds a flow

| The directory holds | Files written | Skill named |
| ------------------- | ------------- | ----------- |
| `FLOW.md`, `SOURCES.md`, `REMOVED.md` and `DECISIONS.md` | none | `flow:flow-revise` |
| `FLOW.md` only | none | `flow:flow-draft`, with another directory |

#### Scenario: A file of a flow that appears before writing stops the draft

- **WHEN** `flow:flow-draft` has shown the author its draft and received the agreement, and a file of a flow has appeared in the directory since it first looked
- **THEN** it writes none of the four files, says which files of a flow the directory now holds, names a skill from all of them as it does for a directory that already holds a file of a flow, and gives no report of written files

##### Example: what appeared before writing

| Files of a flow that appeared before writing | Files written | Skill named |
| -------------------------------------------- | ------------- | ----------- |
| `FLOW.md` | none | `flow:flow-revise` |
| `SOURCES.md` | none | none |
| `FLOW.md` and `SOURCES.md` | none | `flow:flow-revise` |
| none | the four files | `propositions:prop-proofread` |

#### Scenario: A draft that waits for its date writes nothing yet

- **WHEN** the author agrees to write the files and the conversation gives no date for the heading of the entry of `DECISIONS.md`
- **THEN** `flow:flow-draft` writes none of the four files, says that the agreement stands and that the date is still to come, and does not give the report of a stop that wrote nothing

##### Example: replies of flow:flow-draft that write nothing

| What happened | First line of the reply |
| ------------- | ----------------------- |
| the author agreed, and the date is still to come | `flow/: nothing is written yet. The agreement to write the four files stands; the date for the heading of the entry of DECISIONS.md is still to come. Give the date, and the files are written as shown.` |
| `FLOW.md` appeared in the directory before writing | `flow/: nothing was written. It holds FLOW.md.` |


<!-- @trace
source: idd-178-179-202-flow-rules
updated: 2026-12-25
code:
  - plugins/flow/skills/flow-draft/SKILL.md
tests:

  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowRuleQuestionsTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->
---
### Requirement: Judging a flow belongs to prop-proofread and is done by agents that can only read

The request to have a flow judged SHALL be answered by `propositions:prop-proofread`, which judges and SHALL NOT change `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` or `APPROVALS.md`. It SHALL offer two procedures for a flow and run the one, or both, that the author asks for:

- the sequential reading: the agent `propositions:flow-reader` is given the path of `FLOW.md`, the part to examine and, when the field line says that analogy is not accepted, the fixed sentence on support by analogy, and nothing else, reads the positions in order without looking ahead, and reports findings, each of one of the eight kinds `FORWARD`, `GAP`, `ORDER`, `RETURN`, `REPEAT`, `CONTRA`, `OVERCLAIM`, `WORDING`, with one of the severities `HIGH`, `MEDIUM`, `LOW`, the position, and the question a reader would ask there; at the end it lists the questions still open;
- the sentence check: the agent `propositions:flow-sentence-checker` is given the paths of `FLOW.md` and `DECISIONS.md`, the range of ideas to examine and, when the field line says that analogy is not accepted, the same sentence, and nothing else, and gives every point and every position of the range one line with one of `ok`, `finding` with the number of the item, or `cannot-tell`, against these six items and no other: (1) the sentence holds one main proposition; (2) what the sentence refers to can be identified from this sentence and the ones before it; (3) a sentence that states a gap or a criticism says what the problem is and whether the conclusion still holds; (4) every thread in the positions of an idea is in its point or has a recorded reason for being left out; (5) the sentence does what the author's recorded comment asks of it and no more; (6) the sentence is not a step supported only by analogy. Item (6) applies only when the task message holds the sentence on support by analogy, to a position that gives a claim or the support of one, and not to a position for which an entry of `DECISIONS.md` records the author's words that the step stays as it is and no later entry records a change. Item (5) applies to a sentence that a line `Applied:` of `DECISIONS.md` names as changed; a sentence that an entry names only under `To do in version <integer>:` holds a comment not yet applied, and item (5) does not apply to it. Item (5) does not apply to a sentence when every entry whose line `Applied:` names it is superseded for that sentence by a later line `Supersedes:`; such a sentence is treated as one that no line `Applied:` names. A withdrawn request does not by itself ask the sentence to undo the change: asking for that is a new comment, recorded with its own line `Applied:` or `To do in version <integer>:`. The checker SHALL judge item (5) against the author's words of the entries whose lines `Applied:` name the sentence, all of them together, and SHALL leave out every entry that a later entry supersedes for that sentence, that is, an earlier entry that the line `Supersedes:` of a later entry names, by its heading, for that sentence. An entry is among the entries that cannot all be met when it gives the author's words for the sentence and belongs to a group of such entries that no one sentence could all meet, while for each entry of the group a sentence could meet the rest; an entry without the author's words is never in such a group. The checker SHALL take the remaining entries in this order: when an entry that is not among the entries that cannot all be met gives the author's words and the sentence does not do what it asks, item (5) does not hold, and the note names that request and the headings of the entries that cannot all be met, if any; otherwise, when some entries cannot all be met or any entry has no words of the author that say what was asked of the sentence, item (5) cannot be told, and the note names the headings of the entries that cannot all be met and of the entries without the author's words, so that the author decides; otherwise item (5) holds when the sentence does nothing that none of the entries asks, and does not hold when it does. The line SHALL then give one of the three results as for any sentence, so that it gives `cannot-tell 5` only when no item fails, and a finding lists every item that does not hold; when item (5) cannot be told and another item fails, the note also names what the note of item (5) names.

The fixed sentence on support by analogy SHALL be, word for word, `The field of this article does not accept support by analogy: report each step supported only by analogy.` The field line of `SOURCES.md` says that analogy is not accepted in two cases: it names psychology or a field of psychology and does not say that analogy is accepted, or it says in its own words that analogy is not accepted as support. In these two cases, and in no other, the task message to either agent SHALL hold the sentence. No text of the field line, and no other text of a file of the flow, SHALL go into a task message. An agent SHALL judge support by analogy from the files it is given and not from the sources, and SHALL report nothing of it when the task message does not hold the sentence. The sequential reader SHALL report a step supported only by analogy as a finding of kind `GAP`, whose question begins with `Analogy:` and asks for the direct evidence; the sentence checker as `finding 6`, or `cannot-tell 6` when the text of the flow does not say what the cited study is about. The reply to the author SHALL list these findings with the direct evidence that is missing.

Both agents SHALL be shipped by the `propositions` plugin and SHALL have the tool `Read` and no other. A reader SHALL be a fresh agent for each reading and SHALL NOT be given `SOURCES.md`, `REMOVED.md`, the conversation, an earlier version or an earlier report. The main sections and each appendix SHALL be read by separate readers, the appendix reader reading the main sections first as context. A flow with no idea before its first appendix line has no main sections to read: its whole flow is its appendices. A sequential reading of the whole flow SHALL dispatch one reader for each part that holds an idea: the main sections when an idea stands before the first appendix line, and each appendix that holds an idea; a part with no idea SHALL get no reader, and the reply SHALL name it and say that it holds no idea. Each agent SHALL be dispatched in the foreground, and what it returns SHALL be saved only after it has returned; no wake-up SHALL be scheduled for it. A request to read the corrected ideas again SHALL be taken as a sequential reading over the ranges of the readings still owed, as `plugins/flow/docs/FLOW.md` defines them, without asking the author for a part. When the part the author names holds no idea, the main sections of a flow with no idea before its first appendix line, or a section or an appendix without ideas, no agent SHALL be dispatched and nothing saved, and the reply SHALL say that the part holds no idea. When the directory of the flow holds no `FLOW.md`, no agent SHALL be dispatched. `propositions:prop-proofread` SHALL save each finished report under `readers/` of the flow, named as the format gives, and SHALL write no other file of the flow; a reply that examined nothing, an empty reply and a reply that is not a finished report SHALL NOT be saved: a sequential-reading report is finished when it ends with its line `Read:`, and a sentence report when every point and every position of the range has its line. For a reply that examined nothing, the reply to the author SHALL give the reason the agent gave; for an empty reply or a reply that is not a finished report, it SHALL show the author what came back and say that the reading, or the check, is to be run again. A point or position that a sentence report does not list has not been examined.

#### Scenario: The reader is not given the sources

- **WHEN** `propositions:prop-proofread` dispatches `propositions:flow-reader`
- **THEN** the task message names `FLOW.md` and the part to examine, and names no other file, whether or not it holds the sentence on support by analogy

##### Example: the task message of a reader

| Part to examine | Task message | Files it names |
| --------------- | ------------ | -------------- |
| the main sections | `flow/FLOW.md; part: the main sections` | `FLOW.md` |
| Appendix B | `flow/FLOW.md; part: appendix B` | `FLOW.md` |
| ideas `K3` to `K5` | `flow/FLOW.md; part: K3-K5` | `FLOW.md` |

#### Scenario: A finding has a kind from the list

- **WHEN** a reader reports that a position uses a term defined two ideas later
- **THEN** the finding is of kind `FORWARD`, has a severity, names the position and is written as a question

##### Example: a finding line of a reader's report

| What the reader met at `K4.2` | Line of the report |
| ----------------------------- | ------------------ |
| "the second ferry", which only `K5.1` introduces | `FORWARD \| HIGH \| K4.2 \| What is the second ferry, which only K5.1 introduces?` |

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

- **WHEN** the sentence check is run on ideas `K1` to `K3`, which hold three points and eleven positions, and in each row of the Example below no item fails but the one its line names
- **THEN** the report holds fourteen lines, one for each, and each line gives `ok`, `finding` with an item number, or `cannot-tell`

##### Example: lines of a sentence report

| Sentence | Line of the report |
| -------- | ------------------ |
| a point that joins three unrelated statements | `K2 point \| finding 1 \| three statements: ...` |
| a position that says "its inequality" with no inequality named before | `K2.3 \| finding 2 \| "its inequality": none named in K2.3 or before` |
| a position with one statement and nothing unnamed | `K2.4 \| ok` |
| a point that a line `Applied:` names as changed, when the one entry that names it gives no words of the author for that change | `K3 point \| cannot-tell 5 \| Applied: names it as changed; 2026-12-01, version 2 gives no words of the author for that change` |

#### Scenario: The flow is unchanged by a judging

- **WHEN** `propositions:prop-proofread` finishes a procedure on a flow
- **THEN** the SHA-256 of `FLOW.md` and of `SOURCES.md` are what they were before, and the only new files are under `readers/`

##### Example: the directory before and after a sequential reading of the main sections

| File | Before | After |
| ---- | ------ | ----- |
| `FLOW.md` | SHA-256 `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5` | SHA-256 `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5` |
| `SOURCES.md` | SHA-256 `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | SHA-256 `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` |
| `readers/` | `v3-read-appendix-A-1.md` | `v3-read-appendix-A-1.md` and `v3-read-main-1.md` |

#### Scenario: A flow with main sections is read by one reader for each part

- **WHEN** an idea of `FLOW.md` stands in its main sections, every appendix of the flow holds an idea, and the author asks for a sequential reading of the whole flow
- **THEN** one reader is dispatched for the main sections and one for each appendix

##### Example: the readers of a flow with main sections

| The flow | Readers for the whole flow |
| -------- | -------------------------- |
| main sections and Appendices A and B | three: the main sections, Appendix A, Appendix B |
| main sections and no appendix | one: the main sections |

#### Scenario: A flow of appendices only is read without a reading of the main sections

- **WHEN** the first idea of `FLOW.md` stands after its first appendix line and the author asks for a sequential reading of the whole flow
- **THEN** one reader is dispatched for each appendix that holds an idea and none for the main sections

##### Example: the readers of the whole flow

| The flow | Readers for the whole flow |
| -------- | -------------------------- |
| Appendix A only, with no idea before it | one: Appendix A |

#### Scenario: An appendix with no idea gets no reader

- **WHEN** an idea of `FLOW.md` stands before its first appendix line, the flow has two appendices, Appendix A, which holds an idea, and Appendix B, which holds none, and the author asks for a sequential reading of the whole flow
- **THEN** one reader is dispatched for the main sections and one for Appendix A, none for Appendix B, and the reply names Appendix B and says that it holds no idea

##### Example: the readers of a flow with an appendix that holds no idea

| The flow | Readers for the whole flow |
| -------- | -------------------------- |
| main sections, Appendix A, and Appendix B with no idea | two: the main sections, Appendix A |

#### Scenario: A reader is waited for in the foreground

- **WHEN** `propositions:prop-proofread` dispatches a reader
- **THEN** it waits for the reader to return before it saves the report, and schedules no wake-up for it

##### Example: one reading, dispatched and saved

| Step | What happens |
| ---- | ------------ |
| 1 | `propositions:flow-reader` is dispatched in the foreground for Appendix A of version 3 |
| 2 | the skill waits for it; no wake-up is scheduled |
| 3 | the reader returns a report that ends `Read: 4 points and 17 positions, from A1 to A4.` |
| 4 | the report is saved as `v3-read-appendix-A-1.md` |

##### Example: dispatching and saving

| How the agent was dispatched | When the report is saved |
| ---------------------------- | ------------------------ |
| in the foreground, waited for | after the agent has returned |
| in the background with a wake-up scheduled | not done: the procedure does not dispatch so |

#### Scenario: A comment not yet applied is not judged by item 5

- **WHEN** an entry of `DECISIONS.md` names `K2.3` only under `To do in version 4:` and the sentence check runs on version 3
- **THEN** the line of `K2.3` does not give `finding 5`

##### Example: when item 5 applies

| What `DECISIONS.md` says of `K2.3` | Item 5 for `K2.3` |
| ---------------------------------- | ----------------- |
| a line `Applied:` names `K2.3` as reworded | applies |
| only a line `To do in version 4:` names `K2.3` | does not apply |
| no entry names `K2.3` | does not apply |
| a line `Applied:` names `K2.3` only in entries that a later line `Supersedes:` replaces for `K2.3` | does not apply |

#### Scenario: Two entries that agree on a sentence are both met

- **WHEN** the lines `Applied:` of the entries `2026-12-01, version 2` and `2026-12-02, version 3` both name `K4.2`, the first asking it to name the second ferry and the second asking it to give that ferry's departure time, and no other item fails for `K4.2`
- **THEN** item 5 of `K4.2` is judged against both entries together: it holds when `K4.2` does what each of them asks and nothing that neither of them asks, and it does not hold when `K4.2` leaves one of them undone

##### Example: two entries that agree on a sentence

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: name the second ferry; `2026-12-02, version 3`: give its departure time | "The second ferry leaves at 7:10." | `K4.2 \| ok` |
| `2026-12-01, version 2`: name the second ferry; `2026-12-02, version 3`: give its departure time | "A second ferry also runs." | `K4.2 \| finding 5 \| no departure time, which 2026-12-02, version 3 asks for` |

#### Scenario: Two entries that conflict on a sentence go to the author

- **WHEN** the line `Applied:` of the entry `2026-12-01, version 2` names `K4.2` for adding the fare, the line `Applied:` of the entry `2026-12-02, version 3` names `K4.2` for dropping the fare, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `cannot-tell 5`, and its note names both entries by their headings

##### Example: two entries that conflict on a sentence

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare | "The fare of the second ferry is 40 crowns." | `K4.2 \| cannot-tell 5 \| conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)` |

#### Scenario: Reading the corrected ideas again takes its ranges from the records

- **WHEN** the author asks to read the corrected ideas again
- **THEN** the skill asks for no part, runs one sequential reading for each report named by a line `Read again in:` of an entry for the current version that is not yet in `readers/` and that no line `Releases:` of a later entry names, and runs none when there is no such report

##### Example: the readings of the corrections

| Lines `Read again in:` of version 3 and `readers/` | Readings run |
| -------------------------------------------------- | ------------ |
| `v3-read-K3-K3-1.md`, not in `readers/` | one, saved as `v3-read-K3-K3-1.md` |
| `v3-read-K3-K3-1.md` and `v3-read-B2-B2-1.md`, neither in `readers/` | two |
| `v3-read-K3-K3-1.md`, already in `readers/` | none: that reading has been made |
| no such line | none |

#### Scenario: A conflict on a sentence that fails another item gives that finding

- **WHEN** the lines `Applied:` of the entries `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2`, the first for adding the fare and the second for dropping it, and `K4.2` joins three unrelated statements, and no item other than item 1 fails for `K4.2`
- **THEN** the line of `K4.2` gives `finding 1`, and its note also names both entries by their headings

##### Example: a conflict on a sentence that fails another item

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare | "The second ferry leaves at 7:10, the harbour café opens at six, and the fare is 40 crowns." | `K4.2 \| finding 1 \| three statements: the departure, the café and the fare; conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)` |

#### Scenario: An entry without the author's words among several

- **WHEN** the lines `Applied:` of the entries `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2`, the first holds no words of the author that say what was asked of `K4.2`, and the second asks `K4.2` to give the departure time of the second ferry, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `finding 5` when `K4.2` gives no departure time, and `cannot-tell 5` when it gives one

##### Example: an entry without the author's words among several

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: no words of the author; `2026-12-02, version 3`: give the second ferry's departure time | "A second ferry also runs." | `K4.2 \| finding 5 \| no departure time, which 2026-12-02, version 3 asks for` |
| `2026-12-01, version 2`: no words of the author; `2026-12-02, version 3`: give the second ferry's departure time | "The second ferry leaves at 7:10." | `K4.2 \| cannot-tell 5 \| 2026-12-01, version 2 gives no words of the author for its change` |

#### Scenario: A superseded entry is left out of item 5

- **WHEN** the lines `Applied:` of `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2`, the first for adding the fare and the second for giving the departure time without the fare, and the line `Supersedes:` of the entry `2026-12-03, version 3` names `2026-12-01, version 2` for `K4.2`, or no entry supersedes it, and no other item fails for `K4.2`
- **THEN** with that line `K4.2` is judged against `2026-12-02, version 3` alone, and without it the two entries cannot all be met

##### Example: a superseded entry is left out

| Entries whose `Applied:` names `K4.2`, and what each asked | Line `Supersedes:` of `2026-12-03, version 3` | `K4.2` | Line of the report |
| ---------------------------------------------------------- | --------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: give the second ferry's departure time without the fare | `(2026-12-01, version 2) for K4.2` | "The second ferry leaves at 7:10." | `K4.2 \| ok` |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: give the second ferry's departure time without the fare | `(2026-12-01, version 2) for K4.2` | "The fare of the second ferry is 40 crowns." | `K4.2 \| finding 5 \| the fare, which 2026-12-02, version 3 leaves out` |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: give the second ferry's departure time without the fare | none | "The fare of the second ferry is 40 crowns." | `K4.2 \| cannot-tell 5 \| conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)` |

#### Scenario: A sentence whose every entry is withdrawn has no item 5

- **WHEN** the only entry whose line `Applied:` names `K4.2` is `2026-12-01, version 2`, which added the fare, the line `Supersedes:` of `2026-12-03, version 3`, written from the words "I withdraw my request to add the fare to K4.2.", names it for `K4.2`, and no other item fails for `K4.2`
- **THEN** item 5 does not apply to `K4.2`, and the line of `K4.2` gives `ok` whether or not `K4.2` gives the fare

##### Example: a sentence whose every entry is withdrawn

| Entries whose `Applied:` names `K4.2`, and what each asked | Line `Supersedes:` of `2026-12-03, version 3` | `K4.2` | Line of the report |
| ---------------------------------------------------------- | --------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare | `(2026-12-01, version 2) for K4.2` | "The fare of the second ferry is 40 crowns." | `K4.2 \| ok` |
| `2026-12-01, version 2`: add the fare | `(2026-12-01, version 2) for K4.2` | "The second ferry leaves at 7:10." | `K4.2 \| ok` |

#### Scenario: A conflict with a further entry that is not met gives finding 5

- **WHEN** the lines `Applied:` of `2026-12-01, version 2`, `2026-12-02, version 3` and `2026-12-02, version 3 (2)` name `K4.2`, the first two adding and dropping the fare and the third asking for the departure time of the second ferry, `K4.2` gives no departure time, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `finding 5`, and its note names the departure time asked for and both conflicting entries by their headings

##### Example: a conflict with a further entry that is not met

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare; `2026-12-02, version 3 (2)`: give the second ferry's departure time | "The fare of the second ferry is 40 crowns." | `K4.2 \| finding 5 \| no departure time, which 2026-12-02, version 3 (2) asks for; conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)` |

#### Scenario: An entry without the author's words while the others conflict

- **WHEN** the lines `Applied:` of `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2` for adding and dropping the fare, the line `Applied:` of `2026-12-02, version 3 (2)` names `K4.2` and that entry holds no words of the author that say what was asked of it, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `cannot-tell 5`, and its note names the two conflicting entries and the entry without the author's words

##### Example: an entry without the author's words while the others conflict

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare; `2026-12-02, version 3 (2)`: no words of the author | "The fare of the second ferry is 40 crowns." | `K4.2 \| cannot-tell 5 \| conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare); 2026-12-02, version 3 (2) gives no words of the author for its change` |

#### Scenario: More than one entry without the author's words

- **WHEN** the lines `Applied:` of `2026-12-01, version 2`, `2026-12-02, version 3` and `2026-12-02, version 3 (2)` name `K4.2`, the first two hold no words of the author that say what was asked of `K4.2`, the third asks for the departure time of the second ferry, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `finding 5` when `K4.2` gives no departure time, and `cannot-tell 5` naming both entries without words when it gives one

##### Example: more than one entry without the author's words

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: no words of the author; `2026-12-02, version 3`: no words of the author; `2026-12-02, version 3 (2)`: give the second ferry's departure time | "A second ferry also runs." | `K4.2 \| finding 5 \| no departure time, which 2026-12-02, version 3 (2) asks for` |
| `2026-12-01, version 2`: no words of the author; `2026-12-02, version 3`: no words of the author; `2026-12-02, version 3 (2)`: give the second ferry's departure time | "The second ferry leaves at 7:10." | `K4.2 \| cannot-tell 5 \| 2026-12-01, version 2 and 2026-12-02, version 3 give no words of the author for their changes` |

#### Scenario: A part that holds no idea is not dispatched

- **WHEN** the author asks for a sequential reading of the main sections of a flow whose first idea stands after its first appendix line
- **THEN** no reader is dispatched, nothing is saved, and the reply says that the main sections hold no idea

##### Example: parts that hold no idea

| The author asks to read | The flow | Dispatched |
| ----------------------- | -------- | ---------- |
| the main sections | its first idea stands after `# Appendix A. Proofs` | nothing: the part holds no idea |
| Section 3 | `# Section 3. Data` is followed by `# Section 4. Results`, with no idea between them | nothing: the part holds no idea |
| Appendix B | `# Appendix B. Tables` is the last line of the flow | nothing: the part holds no idea |
| Section 2 | Section 2 holds `K2` to `K4` | one reader, over `K2` to `K4` |

#### Scenario: An unfinished report is not saved

- **WHEN** the sentence check of `K1` to `K3`, which hold three points and eleven positions, returns thirteen lines and none for `K3.4`
- **THEN** nothing is saved, the author is shown what came back, and the reply says that the check is to be run again

##### Example: replies that are and are not finished reports

| Procedure | What came back | Saved |
| --------- | -------------- | ----- |
| sequential reading of the main sections | findings, then `Read: 3 points and 11 positions, from K1 to K3.` | yes |
| sequential reading of the main sections | findings, and no line `Read:` at the end | no |
| sentence check of `K1` to `K3` | fourteen lines, one for each point and position | yes |
| sentence check of `K1` to `K3` | thirteen lines, none for `K3.4` | no |

#### Scenario: The field decides whether support by analogy is reported

- **WHEN** a judging is asked for and the second line of `SOURCES.md` is a field line that says that analogy is not accepted
- **THEN** the task message holds the fixed sentence and no word of the field line, and with any other second line it holds neither

##### Example: a step supported only by analogy, as the two agents report it

`K4.5` claims that ferry passengers who choose their seat judge the crossing as shorter, and `K4.6` gives as its support a study of office workers who chose their music.

| Second line of `SOURCES.md` | Line of the sequential reading | Line of the sentence check, when no other item fails |
| --------------------------- | ------------------------------ | ---------------------------------------------------- |
| `> field: psychology` | `GAP \| MEDIUM \| K4.6 \| Analogy: which study of ferry passengers, and not of office workers, shows that choosing shortens the time they feel?` | `K4.6 \| finding 6 \| the study is about office workers; missing: a study in which ferry passengers choose their seat` |
| `> field: mathematics` | none for the analogy | `K4.6 \| ok` |
| a section line | none for the analogy | `K4.6 \| ok` |


<!-- @trace
source: idd-170-round5-flow
updated: 2026-12-03
code:
  - plugins/flow/docs/FLOW.md
  - plugins/propositions/agents/flow-reader.md
  - plugins/propositions/agents/flow-sentence-checker.md
  - plugins/propositions/skills/prop-proofread/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowItem5EveryEntryTests.swift
  - tests/PropositionsKitTests/FlowItem5OpenCasesTests.swift
  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowRound4AgreementTests.swift
  - tests/PropositionsKitTests/FlowRound4FixFlowTests.swift
  - tests/PropositionsKitTests/FlowRound5Tests.swift
  - tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->

---
### Requirement: A report is not written through a link

Before `propositions:prop-proofread` dispatches an agent for a flow, and again before it saves a report, it SHALL look whether `readers/` of the flow is itself a symbolic link. When it is, the skill SHALL dispatch no agent and save nothing, SHALL leave the link as it is, and SHALL tell the author that `readers/` is a symbolic link, where it points, and that the reading or the check can be run once `readers/` is a directory of the flow. When the link is found only after the agent has returned, the reply SHALL also show the author what the agent returned.

#### Scenario: The readers folder leads out of the flow

- **WHEN** `readers/` of a flow is a symbolic link and the author asks for a sequential reading or a sentence check
- **THEN** no agent is dispatched, no file is written where the link leads or in the flow, and the author is told about the link

##### Example: a readers folder that is a link

| `readers/` | Report saved | The reply says |
| ---------- | ------------ | -------------- |
| a directory | yes | the findings |
| a symbolic link to `../shared/readers`, found before the agent is dispatched | no, and no agent is dispatched | `readers/` is a symbolic link to `../shared/readers` |
| a symbolic link to `../shared/readers`, found before the saving only | no | the same, with what the agent returned |

---
### Requirement: A flow is revised one version at a time

`flow:flow-revise` SHALL start a new version only when the previous version is complete, and otherwise SHALL list what is missing and stop. A version is complete when all four of these hold, and only these four are asked: every change the version called for is in the files; the whole flow has had a sequential reading by a reader who had read no earlier version; the corrections made after that reading have been read by another reader; every item that `DECISIONS.md` lists as to do for the version is done or carries the author's word to leave it. Within a version, only these SHALL be applied: the corrections, which are the correction of an error of fact, of mathematics or of citation, the addition of a unit that a number lacks, the removal of a clause that no source supports, and a change that answers a finding of a reading of this version; an item the version still owes; and a comment the author says to apply at once. A correction made after the version's sequential reading SHALL, like every other change made to `FLOW.md` after it, be recorded with its lines `Read again in:`. The author's comments on a version SHALL go to the next version unless the author says to apply one at once, or the comment settles a conflict or withdraws a request, which SHALL be recorded in an entry of the current version whether or not the same words also ask for a change, or it settles content of version 1 that was not yet settled and changes no position, which SHALL be recorded at once in an entry of version 1 that names each position under `Read as:` and carries `Applied: none`. The field line of `SOURCES.md` and the marks of support by analogy SHALL be written within the current version on the author's word: they change no line of `FLOW.md` and call for no line `Read again in:`.

In a revision, `flow:flow-revise` SHALL record the author's comments verbatim in `DECISIONS.md` before changing the flow, SHALL leave every position line that no comment touches unchanged byte for byte, SHALL add a version tag naming the comment to the source line of each position it changes, SHALL record each change of a point as an item of its own under `Applied:` that gives `<idea id> point`, says what was changed and, for a change that an earlier entry recorded as to do, names the heading of that entry, SHALL keep the identifier rules of the format, SHALL move dropped positions to `REMOVED.md`, and SHALL raise the version line by one. It SHALL NOT change the body of a theorem-like environment without the author's word for that environment. When the author's words settle a conflict that a sentence check reported, or withdraw a request that an earlier entry recorded, `flow:flow-revise` SHALL record it in the entry that records those words, which for words that ask for no change is a new entry of the current version, by a line `Supersedes:` that names the earlier entry by its heading and the position or point, written only from the author's words, and SHALL NOT change or remove the earlier entry. When the same words also ask for a change, the request SHALL take the branch it would take alone. Whether it is an item the version still owes SHALL be read from the entries and the tags and not from the content of the flow, so that a request that undoes an item applied in the current version is a new comment. When no entry of the run records those words, an entry of the current version SHALL be written for the settlement or the withdrawal alone, once it is known that no entry of the run records them: after the request has its branch and, when a new version was asked for, after that version was refused. That entry SHALL quote the author's whole sentence and SHALL say under `Read as:` which part it records and that the request is not recorded; a request is not recorded when no entry lists it as an item to do. A line `Supersedes:` replaces, and withdraws, every item of the earlier entry for that position or point; when the author withdraws one of two items to do that one entry records for one position or point, the entry that carries the line SHALL record the kept item anew under `To do in version <integer>:` with the same integer. A queued item that such a line withdraws SHALL NOT be applied; `flow:flow-revise` SHALL name it under `Not applied, and why:` with the heading of the entry that quotes the withdrawal, and it counts as left by the author's word. When the directory of the flow holds no `FLOW.md`, or holds no `SOURCES.md` whose first line gives the version, `flow:flow-revise` SHALL change no file and SHALL say what is missing. When a change ends the range of a reading that is still owed, one that a line `Read again in:` of an earlier entry for the version gives, that no line `Releases:` of a later entry names, and whose report is not in `readers/`, `flow:flow-revise` SHALL add to the entry a line `Releases:` that names that report. The range of a line `Read again in:` SHALL be fixed when its entry is completed, at the end of the run that began it, except for an entry written in one step; a later correction is a new entry with its own lines. An entry that `flow:flow-draft` writes, or that `flow:flow-revise` writes in one step to record comments, is completed when it is written; so is one it writes in one step for a settlement, a withdrawal or the author's word on content of version 1, and an entry written in one step carries no line `Read again in:`. When the author's words decide what a source line marks `author to decide`, `flow:flow-revise` SHALL take those words out of the source line in the same change, with no tag of its own for it. `flow:flow-revise` SHALL NOT change or remove a completed entry. When it has refused a new version and the author says to record the comments, it SHALL record them under `To do in version <next>`, change no other file, and reply with the entry that holds them, that no version was started, and which conditions the previous version lacks. When it refuses a new version, its reply SHALL say that no version was started and that no file of the flow was changed; when the run has recorded at once, in an entry of the current version, words that settle a conflict or withdraw a request, the reply SHALL instead name that entry and say that no other file of the flow was changed. Words that settle content of version 1 count there as a settlement, and the reply SHALL then say of which positions `author to decide` was taken out of the source line. While version 1 has had no reading and holds content that is not yet settled, the reply SHALL name that content first, with `flow:flow-revise`.

#### Scenario: A new version is refused while the previous one is incomplete

- **WHEN** `flow:flow-revise` is asked for version 4 and version 3 has had no reading of its corrections
- **THEN** it starts no version, names the missing reading and points to `propositions:prop-proofread`

##### Example: a refused version 4

| Records of version 3 | Line of the reply of `flow:flow-revise` |
| -------------------- | --------------------------------------- |
| an entry headed version 3 carries `- Read again in: v3-read-K3-K3-1.md`, and `readers/` does not hold it | `Missing: the reading v3-read-K3-K3-1.md (propositions:prop-proofread)` |
| an entry headed version 3 carries `- Read again in: v3-read-K3-K3-1.md`, a later entry carries `- Releases: v3-read-K3-K3-1.md` and `- Read again in: v3-read-K2-K4-1.md`, and `readers/` holds neither | `Missing: the reading v3-read-K2-K4-1.md (propositions:prop-proofread)` |

#### Scenario: Untouched positions are unchanged

- **WHEN** a revision applies one comment about idea `K3`
- **THEN** every position line of `FLOW.md` outside the positions that comment touches is byte for byte the line of the previous version

##### Example: lines before and after a comment on K3.4

| Line of version 2 | Line of version 3 |
| ----------------- | ----------------- |
| `- K3.4 \| claim \| The second ferry was withdrawn in March.` | `- K3.4 \| claim \| The second ferry was withdrawn on 4 March.`, which the comment touches |
| `- K3.5 \| support \| The timetable of April lists one ferry.` | the same, byte for byte |
| `- K4.1 \| question \| What replaced the second ferry?` | the same, byte for byte |

##### Example: what a version accepts

| Change asked during version 3 | Applied in |
| ----------------------------- | ---------- |
| a date a reader found wrong against the cited page | version 3 |
| a sign error in a derivation | version 3 |
| the author's wish to move an example later | version 4 |
| the author's wish to move an example later, with the words "apply it now" | version 3 |
| a unit missing after a number, as `2` written for `2 hours` | version 3 |
| a clause that no source supports, as "because the harbour was closed" in a position whose sources do not give it | version 3 |
| a move of `K2.3` after `K2.1` that answers an `ORDER` finding of `v3-read-main-1.md` | version 3 |
| the author's words "Keep the fare out of K4.2; the later request stands." after a sentence check reported a conflict on `K4.2`, and `K4.2` already gives no fare | recorded in version 3; nothing applied |
| the author's words "Keep the fare out of K4.2; the later request stands." after a sentence check reported a conflict on `K4.2`, `K4.2` gives the fare, and the author does not agree to record the request to drop it | the settlement recorded in version 3, nothing applied; the request to drop the fare goes to version 4 and is not recorded |
| the author's words "Put the fare back into K4.2; I withdraw my request to drop it." after version 3 dropped the fare at that request | the withdrawal recorded in version 3; the request to put the fare back is a new comment, not an item version 3 owes, and goes to version 4 |

#### Scenario: A directory without the flow file or the version is not revised

- **WHEN** `flow:flow-revise` is asked to revise a flow whose directory holds no `FLOW.md`, or holds `FLOW.md` and no `SOURCES.md`
- **THEN** it changes no file and says which file is missing

##### Example: what revising finds in the directory

| The directory holds | `flow:flow-revise` |
| ------------------- | ------------------ |
| `FLOW.md`, `SOURCES.md` with its version line, `REMOVED.md`, `DECISIONS.md` | revises |
| `SOURCES.md`, `DECISIONS.md` and no `FLOW.md` | changes no file; says `FLOW.md` is missing |
| `FLOW.md` and no `SOURCES.md` | changes no file; says the version cannot be read |

#### Scenario: A change of a point is an item of its own

- **WHEN** version 3 rewords the point of `K3` twice, once as the comment of its own entry asks and once for an item that the entry `2026-12-01, version 2` recorded as to do
- **THEN** the line `Applied:` of the entry headed version 3 holds two items for `K3 point`, each saying what was changed, and the second names `2026-12-01, version 2`

##### Example: items for a point under Applied:

| What version 3 did to the point of `K3` | Item under `Applied:` |
| --------------------------------------- | --------------------- |
| reworded it to name the second ferry, as the comment of the entry asks | `K3 point reworded to name the second ferry` |
| reworded it to drop the fare, an item the entry `2026-12-01, version 2` recorded as to do | `K3 point reworded to drop the fare (2026-12-01, version 2)` |

#### Scenario: An author's decision on a conflict is recorded by a line Supersedes

- **WHEN** a sentence check reported that `2026-12-01, version 2` and `2026-12-02, version 3` cannot all be met for `K4.2`, and the author answers
- **THEN** the new entry, headed with the current version, carries a line `Supersedes:` only when the author's words say which request stands or withdraw one, and neither earlier entry is changed

##### Example: a line Supersedes and the words it comes from

| The author's words | Line `Supersedes:` in the new entry |
| ------------------ | ----------------------------------- |
| "Keep the fare out of K4.2; the later request stands." | `- Supersedes: (2026-12-01, version 2) for K4.2` |
| "I withdraw my request to add the fare to K4.2." | `- Supersedes: (2026-12-01, version 2) for K4.2` |
| "Look at K4.2 again." | none |

#### Scenario: A withdrawn item to do is not applied

- **WHEN** the entry `2026-12-01, version 2` records "add the fare to K4.2" under `To do in version 3`, a later entry carries `- Supersedes: (2026-12-01, version 2) for K4.2` from the words "I withdraw my request to add the fare to K4.2.", and version 3 is started
- **THEN** `K4.2` is not changed, and the line `Not applied, and why:` of the entry of version 3 names the item with the heading of the entry that quotes the withdrawal

##### Example: an item to do that the author withdrew

| Records before version 3 | `K4.2` in version 3 | `Not applied, and why:` of the entry of version 3 |
| ------------------------ | ------------------- | ------------------------------------------------- |
| `2026-12-01, version 2` records `To do in version 3: add the fare to K4.2`; `2026-12-02 09:10 +08:00, version 2` carries `- Supersedes: (2026-12-01, version 2) for K4.2` | unchanged | `add the fare to K4.2 (2026-12-01, version 2): withdrawn in 2026-12-02 09:10 +08:00, version 2` |
| `2026-12-01, version 2` records `To do in version 3: add the fare to K4.2`, and no line `Supersedes:` names it | gives the fare | none |

#### Scenario: Comments recorded after a refused version

- **WHEN** `flow:flow-revise` refused version 4 because version 3 has had no reading of its corrections, and the author says to record the comments
- **THEN** it records them in `DECISIONS.md` under `To do in version 4`, changes no other file, and replies that no version was started, naming the entry and what version 3 still lacks

##### Example: the reply after recording the comments

| Line | Text |
| ---- | ---- |
| first | `flow/: version 3; no version was started. The comments were recorded in DECISIONS.md, in the entry 2026-12-03 10:05 +08:00, version 3, under To do in version 4; no other file of the flow was changed.` |
| second | `Version 3 still lacks: the reading v3-read-K3-K3-1.md (propositions:prop-proofread)` |

#### Scenario: A refused version after a settlement recorded at once

- **WHEN** `flow:flow-revise` refused version 4 because version 3 has had no reading of its corrections, and the run has recorded at once, in the entry `2026-12-03 10:05 +08:00, version 3`, the author's words that settle the conflict a sentence check reported on `K4.2`
- **THEN** no other file of the flow is changed, and the first line of the reply says that no version was started, names that entry, and says that no other file of the flow was changed

##### Example: the reply of a refused version after a settlement recorded at once

| Line | Text |
| ---- | ---- |
| first | `flow/: version 3; no version was started. The settlement was recorded in DECISIONS.md, in the entry 2026-12-03 10:05 +08:00, version 3; no other file of the flow was changed.` |

##### Example: the first line of a reply of flow:flow-revise

| What the run did | First line of the reply |
| ---------------- | ----------------------- |
| started version 4 | `flow/: version 4, a new version.` |
| applied a correction within version 3 | `flow/: version 3, changes within the version.` |
| refused version 4 and recorded nothing | `flow/: version 3; no version was started and no file of the flow was changed.` |
| refused version 4 and recorded a withdrawal at once | `flow/: version 3; no version was started. The withdrawal was recorded in DECISIONS.md, in the entry 2026-12-03 10:05 +08:00, version 3; no other file of the flow was changed.` |
| recorded the comments, after the refusal, at the author's word | `flow/: version 3; no version was started. The comments were recorded in DECISIONS.md, in the entry 2026-12-03 10:05 +08:00, version 3, under To do in version 4; no other file of the flow was changed.` |

#### Scenario: One of two items to do is withdrawn

- **WHEN** the entry `2026-12-01, version 2` records "add the fare" and "name the harbour" under `To do in version 3` for `K4.2`, and the author says "Do not add the fare; do name the harbour."
- **THEN** the new entry carries `- Supersedes: (2026-12-01, version 2) for K4.2`, which withdraws both items, and records "name the harbour" anew under `To do in version 3`

##### Example: the item the author keeps

| Item of `2026-12-01, version 2` for `K4.2` | After the new entry |
| ------------------------------------------ | ------------------- |
| add the fare | withdrawn; left by the author's word |
| name the harbour | to do in version 3, by the new entry |

#### Scenario: Content of version 1 is settled without a change

- **WHEN** the first entry of version 1 lists `K5.1` as a claim with no support given, and the author says "K5.1 is a result of our own; keep it as it is."
- **THEN** `flow:flow-revise` records the words in an entry of version 1 that names `K5.1` under `Read as:` and carries `Applied: none`, and changes no line of `FLOW.md`

##### Example: what settles content of version 1

| Before version 1 is read | The author's words | `FLOW.md` | `SOURCES.md` | The entry of version 1 |
| ------------------------ | ------------------ | --------- | ------------ | ---------------------- |
| `K5.1` listed as a claim with no support given | "K5.1 is a result of our own; keep it as it is." | unchanged | unchanged | `Applied: none` |
| the source line of `K5.4` holds `author to decide` | "The crossing takes 40 minutes; put it into K5.4 now." | `K5.4` gives the 40 minutes | the tag of the change; `author to decide` is taken out | `Applied: K5.4 reworded` |
| the source line of `K5.4` holds `author to decide` | "Leave K5.4 without the number." | unchanged | `author to decide` is taken out | `Applied: none` |


<!-- @trace
source: idd-178-179-202-flow-rules
updated: 2026-12-25
code:
  - plugins/flow/skills/flow-draft/SKILL.md
  - plugins/flow/skills/flow-revise/SKILL.md
tests:

  - tests/PropositionsKitTests/FlowItem5OpenCasesTests.swift
  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowRound4FixFlowTests.swift
  - tests/PropositionsKitTests/FlowRound5Tests.swift
  - tests/PropositionsKitTests/FlowRuleQuestionsTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->
---
### Requirement: Only the author's statement in the current message approves a flow

`flow:flow-approve` SHALL append an approval entry only when the author, in the message being answered, states approval of the flow that was shown. These five SHALL NOT count as approval, and only these five are excluded by rule: a statement in an earlier message; a reply such as "continue" or "fine" that does not name the flow; the skill's own inference; the absence of findings; an answer chosen from a list of options. `flow:flow-approve` SHALL NOT record an approval of a version that is incomplete under the four conditions of a version, and SHALL show the author the findings of severity `HIGH` that no later version or decision has answered before asking, answered as `plugins/flow/docs/FLOW.md` defines it; such findings do not prevent the approval. A statement of approval in the message that asks for `flow:flow-approve`, before the flow is shown, is a statement in an earlier message by the time the author is asked: no entry is appended for it, and the reply says why the author is asked again. An approval SHALL be of the whole flow. When the directory holds no `FLOW.md`, or holds `FLOW.md` and no `SOURCES.md` whose first line gives the version, `flow:flow-approve` SHALL stop, ask for no approval, record none, and say which is lacking. When the version is found incomplete before the flow is shown, its reply SHALL say which conditions do not hold and that no approval was asked for, and SHALL give no SHA-256 value and no list of findings. When the flow was shown, a value or the list differed while the four conditions still held, and the version is found incomplete when the flow is read again to be shown again, its reply SHALL say that approval was asked for in this run and is not recorded, and which conditions do not hold, and SHALL NOT say that no approval was asked for, and SHALL give no SHA-256 value and no list of findings. Before it records, it SHALL read `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` and the reports in `readers/` again; it SHALL compute the two SHA-256 values and the list of unanswered findings of severity `HIGH` again, the list from what it read again, and SHALL decide the four conditions again from it; when a condition no longer holds, it SHALL write no entry, ask nothing again, and say that approval was asked for and which condition no longer holds, whether or not a value or the list differs; when the four conditions still hold and either value or the list differs from what was shown, it SHALL write no entry, show the flow again and ask again, unless the version is found incomplete when the flow is read again to be shown again, when it shows nothing and asks nothing again.

A flow stands as approved while the SHA-256 of `FLOW.md` and of `SOURCES.md` equal those of the last entry of `APPROVALS.md`. When a condition of the version does not hold, the reply SHALL name the skill that does the next thing: first `flow:flow-revise`, within version 1, while version 1 has had no reading and holds content that is not yet settled.

#### Scenario: An earlier yes is not an approval

- **WHEN** the author stated approval of version 3 in an earlier conversation, and `flow:flow-approve` shows version 4 and the author replies "continue"
- **THEN** no entry is appended for version 4, and the reply says that "continue" does not name the flow

##### Example: replies and whether they approve

In the first five rows the message is the author's reply after version 4 was shown.

| The author's message | An entry is appended |
| -------------------- | -------------------- |
| "I approve this flow." | yes |
| "Version 4 is approved; go on to the sentences." | yes |
| "continue" | no |
| "fine" | no |
| the second option of a list the skill offered | no |
| "I approve this flow.", in the message that asked for this skill, before version 4 was shown | no |

#### Scenario: A changed flow no longer stands as approved

- **WHEN** one word of `FLOW.md` is changed after an approval
- **THEN** `flow:flow-status` reports that the flow does not stand as approved

##### Example: the last approval and the files now

| SHA-256 in the last entry of `APPROVALS.md` | SHA-256 now | Stands as approved |
| ------------------------------------------- | ----------- | ------------------ |
| `FLOW.md` `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5`, `SOURCES.md` `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | `FLOW.md` `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5`, `SOURCES.md` `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | yes |
| `FLOW.md` `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5`, `SOURCES.md` `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | `FLOW.md` `8b41dd1f18bb570caf9f68657712490391237d4b5fd8b2565a2e992023eed47c`, `SOURCES.md` `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | no |

#### Scenario: An incomplete version is not shown for approval

- **WHEN** `flow:flow-approve` is asked to record an approval of version 3 and `readers/` holds no report of a sequential reading of version 3
- **THEN** it records no approval, says that the second condition does not hold and that no approval was asked for, and its reply gives no SHA-256 value and no list of findings

##### Example: replies of flow:flow-approve that ask for nothing

| The directory | First line of the reply |
| ------------- | ----------------------- |
| version 3, with no sequential reading | `flow/: version 3 is not complete; no approval was asked for and none was recorded.` |
| `FLOW.md` and no `SOURCES.md` | `flow/: no approval was asked for and none was recorded. It holds FLOW.md and no SOURCES.md.` |
| `SOURCES.md` and `readers/`, and no `FLOW.md` | `flow/: no approval was asked for and none was recorded. There is no FLOW.md; it holds SOURCES.md and readers/.` |

#### Scenario: Findings that changed after the showing are shown again

- **WHEN** `flow:flow-approve` showed version 4 with no unanswered finding of severity `HIGH`, a reading saved a report with one before the author replied, and the author replies "I approve this flow."
- **THEN** no entry is appended; the flow is shown again with that finding, and the author is asked again

##### Example: what is computed again before recording

| Shown before the question | Computed again before recording | Entry appended |
| ------------------------- | ------------------------------- | -------------- |
| the two values, and no unanswered `HIGH` finding | the same two values, and one unanswered `HIGH` finding at `K4.2` | no: shown again |
| the two values | another value of `FLOW.md` | no: shown again |
| the two values, and one unanswered `HIGH` finding at `K4.2` | the same two values, and no unanswered `HIGH` finding, because a new entry of `DECISIONS.md` records the author's word on it | no: shown again |

#### Scenario: Nothing changed after the showing

- **WHEN** `flow:flow-approve` showed version 4, the author replies "I approve this flow.", and the two values, the list of unanswered findings of severity `HIGH` and the four conditions are, computed again, what was shown
- **THEN** one entry is appended to `APPROVALS.md`

##### Example: what is appended when nothing changed

| Shown before the question | Computed again before recording | Entry appended |
| ------------------------- | ------------------------------- | -------------- |
| the two values, and no unanswered `HIGH` finding | the same two values, and no unanswered `HIGH` finding | yes |

#### Scenario: A condition that no longer holds after the showing is said, and nothing is shown again

- **WHEN** `flow:flow-approve` showed version 4 with the four conditions holding and the author replies "I approve this flow.", and a condition no longer holds when the records are read again before recording, or holds then and no longer holds when the flow is read again to be shown again because a value or the list differs
- **THEN** no entry is appended, the flow is not shown again and the author is not asked again, and the reply says that approval was asked for and which condition does not hold

##### Example: a condition that no longer holds after the showing

| Shown before the question | Computed again before recording | Entry appended |
| ------------------------- | ------------------------------- | -------------- |
| the two values, and the four conditions hold | another value of `FLOW.md`, and the four conditions still hold; when the flow is read again to be shown again, a new entry of `DECISIONS.md` carries a line `Read again in:` whose report is not in `readers/`, so the third condition does not hold | no: says that approval was asked for in this run and which condition does not hold, not shown again |
| the two values, and the four conditions hold | another value of `FLOW.md`, and the third condition no longer holds | no: says which condition, not shown again |
| the two values, and the four conditions hold | the same two values, and the second condition no longer holds | no: says which condition, not shown again |


<!-- @trace
source: idd-178-179-202-flow-rules
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
  - plugins/flow/skills/flow-approve/SKILL.md
  - plugins/flow/skills/flow-status/SKILL.md
tests:

  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowRound4AgreementTests.swift
  - tests/PropositionsKitTests/FlowRound4FixFlowTests.swift
  - tests/PropositionsKitTests/FlowRound5Tests.swift
  - tests/PropositionsKitTests/FlowRuleQuestionsTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->
---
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

<!-- @trace
source: idd-178-179-202-flow-rules
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
  - plugins/flow/skills/flow-status/SKILL.md
tests:

  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowRound4FixFlowTests.swift
  - tests/PropositionsKitTests/FlowRound5Tests.swift
  - tests/PropositionsKitTests/FlowRuleQuestionsTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->
---
### Requirement: The flow documentation describes both orders of writing

The README of the plugin, `plugins/flow/README.md`, SHALL hold a section headed `## When to lay out the flow first` that says when the flow is laid out before the sentences are written and when a draft comes first. The section SHALL say that without a draft the flow is laid out first, from the author's plan, whether or not the content is settled, and SHALL say what the sources are that the sentences are checked against. For the order in which a draft comes first, the section SHALL name `flow:flow-draft`, `propositions:prop-proofread` and `flow:flow-revise`, and the section SHALL say, with the words `not yet tested`, that the rule it gives is a candidate. The `description` of `plugins/flow/.claude-plugin/plugin.json` and the `description` of the `flow` entry of `.claude-plugin/marketplace.json` SHALL have the same text before their first colon, and neither SHALL contain the words `before its sentences are written`. The first paragraph after the title of `plugins/flow/skills/flow-approve/SKILL.md` SHALL speak of a flow laid out from a draft, and SHALL NOT be the sentence `The whole flow is approved by the author before its sentences are written.` followed by the rest of that paragraph. The checks of this requirement and of the two after it compare words, not meaning: each run of white space counts as one space, and the first paragraph after a title is the first text that is not a heading. A text that gives a single order in other words passes them, and one that uses a refused phrase for something else fails them; whoever changes these texts reads them against the requirement.

#### Scenario: The README names both orders of writing

- **WHEN** `plugins/flow/README.md` is read
- **THEN** it holds a section headed `## When to lay out the flow first`, and that section, up to the next heading of the same level, names `flow:flow-draft`, `propositions:prop-proofread` and `flow:flow-revise` and holds the words `not yet tested`

##### Example: READMEs and whether they describe both orders

| What the README holds | Meets the requirement |
| --------------------- | --------------------- |
| a section `## When to lay out the flow first` naming `flow:flow-draft`, `propositions:prop-proofread` and `flow:flow-revise`, with the words `not yet tested` | yes |
| that section without `propositions:prop-proofread` | no |
| that section without the words `not yet tested` | no |
| no section headed `## When to lay out the flow first` | no |

#### Scenario: The two descriptions of the plugin agree and give no single order

- **WHEN** the `description` of `plugins/flow/.claude-plugin/plugin.json` and the `description` of the `flow` entry of `.claude-plugin/marketplace.json` are read
- **THEN** the text before the first colon is the same in both, and neither contains the words `before its sentences are written`

##### Example: descriptions of the flow plugin

| `plugin.json` begins | `marketplace.json` begins | Meets the requirement |
| -------------------- | ------------------------- | --------------------- |
| `Plan an article as a flow, before its sentences or from a draft: ` | `Plan an article as a flow, before its sentences or from a draft: ` | yes |
| `Plan an article as a flow before its sentences are written: ` | `Plan an article as a flow before its sentences are written: ` | no |
| `Plan an article as a flow, before its sentences or from a draft: ` | `Plan an article as a flow before its sentences are written: ` | no |

#### Scenario: flow-approve speaks of a flow laid out from a draft

- **WHEN** the first paragraph after the title of `plugins/flow/skills/flow-approve/SKILL.md` is read
- **THEN** it holds the word `draft`, and it does not begin with `The whole flow is approved by the author before its sentences are written.`

##### Example: opening paragraphs of flow-approve

| First paragraph after the title | Meets the requirement |
| ------------------------------- | --------------------- |
| `The author approves the whole flow: before its sentences are written, or, when the flow was laid out from a draft, before the draft is revised from it. This skill records …` | yes |
| `The whole flow is approved by the author before its sentences are written. This skill records …` | no |

##### Example: wrapped phrases and a heading after the title

- **GIVEN** a README whose section holds `in the next` at the end of a line and `version` at the beginning of the following one, and a README whose title is followed at once by `## Skills` and then by a paragraph that holds `before its sentences are written`
- **WHEN** the two are checked
- **THEN** the phrase is found in both

<!-- @trace
source: idd-198-when-to-lay-out-flow-first
updated: 2026-12-18
code:
  - .claude-plugin/marketplace.json
  - CHANGELOG.md
  - plugins/flow/.claude-plugin/plugin.json
  - plugins/flow/README.md
  - plugins/flow/docs/SKILLS.md
  - plugins/flow/skills/flow-approve/SKILL.md
  - tests/PropositionsKitTests/FlowWritingOrderDocsTests.swift
-->

---
### Requirement: The flow README settles a draft's unsettled content before the first reading

The section headed `## When to lay out the flow first` of `plugins/flow/README.md`, up to the next heading of the same level, SHALL say that when a flow laid out from a draft holds content that is not yet settled, the author settles that content with `flow:flow-revise` before the flow is read, as a change within version 1 that the author says to apply at once; the section SHALL hold the words `within version 1` and `at once`, and SHALL NOT hold the words `in the next version`. `flow:flow-revise` starts a new version only when the previous version is complete, and a complete version has had a sequential reading of the whole flow, so content settled in the next version is settled only after the reading.

#### Scenario: The README settles a draft's unsettled content within version 1

- **WHEN** the section headed `## When to lay out the flow first` of `plugins/flow/README.md` is read, up to the next heading of the same level
- **THEN** it holds the words `within version 1` and `at once`, and it does not hold the words `in the next version`

##### Example: READMEs and when they settle unsettled content

| What the section says of content not yet settled | Meets the requirement |
| ------------------------------------------------ | --------------------- |
| `the author settles that content before the flow is read: with flow:flow-revise, as a change within version 1 that the author says to apply at once` | yes |
| `the author settles those positions first, in the next version made with flow:flow-revise; the flow is then read in order` | no |
| `the flow is read in order with propositions:prop-proofread and revised with flow:flow-revise` | no |


<!-- @trace
source: idd-198-fix1
updated: 2026-12-18
code:
  - tests/PropositionsKitTests/FlowWritingOrderDocsTests.swift
-->

---
### Requirement: The openings of the flow README and of flow-approve give no single order

The first paragraph after the title of `plugins/flow/README.md` SHALL NOT hold the words `before its sentences are written`. The first paragraph after the title of `plugins/flow/skills/flow-approve/SKILL.md`, its front matter skipped, SHALL hold the words `from a draft`.

#### Scenario: The opening paragraphs give both orders

- **WHEN** the first paragraph after the title of `plugins/flow/README.md`, and the first paragraph after the title of `plugins/flow/skills/flow-approve/SKILL.md` with its front matter skipped, are read
- **THEN** the paragraph of the README does not hold the words `before its sentences are written`, and the paragraph of flow-approve holds the words `from a draft`

##### Example: opening paragraphs of the README and of flow-approve

| File | First paragraph after the title | Meets the requirement |
| ---- | ------------------------------- | --------------------- |
| `plugins/flow/README.md` | `A flow is the plan of an article … revises it one version at a time, and approves it. A flow can be laid out before the sentences are written or from a draft that already exists; …` | yes |
| `plugins/flow/README.md` | `A flow is the plan of an article … revises it one version at a time, and approves the whole flow before its sentences are written.` | no |
| `plugins/flow/skills/flow-approve/SKILL.md` | `The author approves the whole flow: before its sentences are written, or, when the flow was laid out from a draft, before the draft is revised from it. This skill records …` | yes |
| `plugins/flow/skills/flow-approve/SKILL.md` | `The whole flow is approved by the author before its sentences are written; a flow laid out by flow:flow-draft is no exception. This skill records …` | no |

<!-- @trace
source: idd-198-fix1
updated: 2026-12-18
code:
  - tests/PropositionsKitTests/FlowWritingOrderDocsTests.swift
-->

---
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

<!-- @trace
source: idd-149-148-144-order-and-tables
updated: 2026-12-25
code:
  - plugins/flow/skills/flow-draft/SKILL.md
  - plugins/flow/skills/flow-revise/SKILL.md
  - plugins/flow/skills/flow-status/SKILL.md
  - plugins/propositions/agents/flow-reader.md
tests:
  - tests/PropositionsKitTests/FlowOrderTests.swift
-->

---
### Requirement: The flow skills mark support by analogy and list it for the author

The skills of the `flow` plugin SHALL treat support by analogy as `plugins/flow/docs/FLOW.md` defines it, and SHALL NOT restate when a field line says that analogy is not accepted.

`flow:flow-draft` SHALL write the field line only from the author's word: the words in which the author named the field, or a line proposed in the words of the base text that the author agreed to with the draft. When neither the author nor the base text makes the field plain, it SHALL ask for the field once, in the question in which it shows the draft, and SHALL show beside it the steps that would be marked, so that one reply settles the field and the files; when the reply does not name the field, it SHALL write no field line and no mark. It SHALL show the field line and the marked steps before it writes them.

`flow:flow-revise` SHALL write, change or take out the field line only on the author's word, in an entry of the current version, and SHALL then mark the steps, or take the marks out, as the new line asks. While the field line says that analogy is not accepted it SHALL mark each position it writes or rewords that is supported only by analogy.

Both SHALL list each step they mark with the direct evidence that is missing, in the reply and under `Left for the author:`. `flow:flow-status` SHALL list the open marks with that evidence, and `flow:flow-approve` SHALL show them before it asks for the approval; neither SHALL look for steps to mark. No skill SHALL remove, move or reword a step because its support is an analogy without the author's word.

#### Scenario: The field is asked for once

- **WHEN** `flow:flow-draft` lays out a flow from a draft that does not say its field, and two steps of it are supported only by analogy
- **THEN** the question in which it shows the draft asks for the field and lists the two steps, and nothing is marked before the author has replied

##### Example: replies and what is written

| The author's reply | Field line | Marks |
| ------------------ | ---------- | ----- |
| "Write them. It is a psychology article." | `> field: a psychology article` | the two steps |
| "Write them. It is a theoretical paper in mathematics." | `> field: a theoretical paper in mathematics` | none |
| "Write them." | none | none |

#### Scenario: The field is named after the flow was laid out

- **WHEN** a flow at version 3 has no field line and the author says "This is for a psychology journal; mark the analogies."
- **THEN** `flow:flow-revise` writes the field line and the marks in an entry of version 3, changes no line of `FLOW.md`, starts no version, and names no reading in a line `Read again in:`

#### Scenario: Open marks are shown before an approval

- **WHEN** version 4 is complete, the mark of `P3.2` is open, and the author asks for `flow:flow-approve`
- **THEN** the reply that asks for the approval lists `P3.2` with the direct evidence that is missing, and "I approve this flow." is then recorded

---
### Requirement: The article is written from its flow by one procedure

`flow:flow-write` SHALL write the sentences of an article from its flow, and SHALL rewrite a manuscript that exists to follow its flow by the same procedure; the two differ only in what the table of environments holds before the first sentence is written. What is claimed, under which conditions, from which sources and in which order SHALL follow the flow; how a sentence is worded follows the manuscript. It SHALL write only LaTeX files, SHALL write a marker before the text of each position, each position once and in the order of the flow, and SHALL change no file of the flow: what the flow does not hold yet, a paragraph, a destination or a statement that stands twice, it SHALL propose for `flow:flow-revise`.

Before the first sentence it SHALL ask, once, for the style rules as a closed list, and SHALL say in its report when none was given; and it SHALL make the table of environments in `WRITING.md` once. When the table is there it SHALL NOT make it again: later changes are recorded beside it, by `flow:flow-revise` or by this skill. When a manuscript exists, it SHALL write nothing before the author has named its present revision or a copy of it that holds every edit made so far, and a main file to make that is there already SHALL be taken as a manuscript that exists. For an article without text, what the main file needs around the sections SHALL be taken from the author and shown with the first section before it is written. When the flow does not stand as approved, it SHALL say so, SHALL write only when the author says to go on, and SHALL record the text as a working draft.

It SHALL write one section as a trial before the others, SHALL show each section before writing it, and SHALL write a section only after the author agrees to that section in the current message; a yes given for all sections before they were shown agrees to none. The text of a position that a marker of the manuscript already names, and of one that the author has read, SHALL be shown as old and new before it is changed, also when only the wording changes, and the wording of a position whose content did not change SHALL be kept. Directly before writing it SHALL read the files again, SHALL write nothing where the text is not the one the section was prepared from, and SHALL change nothing outside the section. What the source line marks `author to decide` SHALL be printed as `{PENDING: <what is to be supplied>}` and listed. It SHALL check by reading the markers, the environments, the topic sentences, the connections between sentences and paragraphs, the style rules and that nothing is stated twice, and SHALL NOT judge whether its text says what the flow says: for that it SHALL name the agreement check of `propositions:prop-proofread`. It SHALL run no command but the one that computes the two SHA-256 values.

When the flow changed after text was written, it SHALL take, for each section `WRITING.md` lists, every position that an entry of `DECISIONS.md` after the one recorded for the section names under `Applied:`, whatever its version, every placeholder that has been settled since, and every change the author declined for the text at an earlier update, and SHALL rewrite no other position. A declined change SHALL be listed under `## Placeholders and open places` with its position, the heading of its entry and the date. When a recorded SHA-256 differs and neither gives a position, it SHALL say so and name the agreement check before anything is rewritten. When the manuscript has a ledger, its report SHALL say that the ledger was not changed and name `propositions:prop-sync`.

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

#### Scenario: One yes for all sections

- **WHEN** the author says after the trial that all other sections can be written
- **THEN** the next section is prepared and shown, and it is written only after the author agrees to it

#### Scenario: The manuscript was edited while a section was waiting

- **WHEN** the author agrees to a section, and its place in the file no longer reads as it did when the section was prepared
- **THEN** nothing is written, and the section is prepared again from the text as it is now and shown

##### Example: what an update takes

| Since the section was written from version 3 | Taken |
| -------------------------------------------- | ----- |
| an entry of version 4 rewords `K3.4` | `K3.4` |
| an entry of version 3 corrects a number in `K3.2` | `K3.2` |
| `flow:flow-sync` reworded `K4.1` to what the text says | `K4.1`, whose text is read and stays |
| the author gave the length of the crossing, and `K5.4` no longer says `author to decide` | `K5.4`, whose placeholder is replaced |
| nothing, and both SHA-256 values are the same | none |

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

<!-- @trace
source: idd-189-flow-write
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
  - plugins/flow/skills/flow-revise/SKILL.md
  - plugins/flow/skills/flow-write/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowWriteSkillTests.swift
-->

---
### Requirement: The agreement of a manuscript with its flow is judged by prop-proofread

Besides its two procedures for a flow, `propositions:prop-proofread` SHALL offer the agreement check of a manuscript with its flow, judged by the agent `propositions:flow-agreement-checker`, which has Read as its only tool, a fresh agent for every check. The task message SHALL hold the path of `FLOW.md`, the paths of the files of the manuscript in the order they are read, and the range of ideas to examine by its first and last idea id, and nothing else; the agent SHALL NOT be given `SOURCES.md`, `REMOVED.md`, `DECISIONS.md`, `APPROVALS.md`, the conversation or an earlier report. The agent SHALL find the text of each position by its marker, as the format document defines markers, and SHALL give every position of the range one line `<position id> | <result> | <file>:<line of its marker, or none> | <note>` with one of these seven results and no other:

| Result | When |
| ------ | ---- |
| `same` | the text says what the position says, in the same words or in other words |
| `deliberate` | the text says what the position says and differs from its content only by one or both of the two deliberate differences of the format document; the note names which |
| `content` | the text does not say what the position says: it says something else, says it more or less strongly or under other conditions, or leaves part of it out; the note says what. When the text also holds a sentence of the kind `added` describes, the result is `content` and the note names that sentence too |
| `added` | the text says what its positions say and also, in one or more sentences, a proposition that no position of the flow says; the note gives the first words of each such sentence. A sentence split into two whose second sentence carries a proposition of its own is of this kind; a topic sentence that only says together what positions or the point of its idea say is not |
| `removed` | no marker names the position, or its marker has no text, and no text of the manuscript, inside or outside the markers, says what the position says; the note says which of the two |
| `merged` | no marker names the position, or its marker has no text, and the text of the marker of another position says what it says; the note names that position |
| `cannot-tell` | the agent cannot decide between `same` and another result; the note names the results it cannot decide between, or the placeholder `{PENDING: …}` that stands in the text and leaves it open |

When part or all of what a position says stands in text that lies in the text of no marker, as when a heading was put between a marker and its sentence, the position SHALL be judged against that text too, its line SHALL give the place of that text when the position has no marker, and a line `marker` SHALL say that the text of the position stands outside its marker. A position that two markers name SHALL be judged against the texts of both. The report SHALL also give one line `order | <position id> | <file>:<line> | follows <position id>`, `follows none` for the first marker, for each position of the range whose marker stands out of the order of `FLOW.md`, these being the fewest positions whose markers, set aside, leave the others in that order, and, when more than one choice is fewest, the positions that come later in `FLOW.md`, the markers of a file that another includes standing at the line that includes it; one line `marker | <file>:<line> | <problem>` for each marker problem of these four kinds and no other: a line of neither form, as the format document says, a marker that names an id `FLOW.md` lacks, an id that a second marker names, and a position whose text stands outside its marker; and one line `outside | <file>:<first line>-<last line> | <first words>` for each run of lines of text that lies in the text of no marker. A report SHALL end with its line `Checked:`. When no file of the manuscript holds a marker or a line of neither form, or a file is not a LaTeX file, the agent SHALL return only one line `not examined | <the reason>`, and nothing SHALL be saved. A finished report SHALL be saved, unchanged, under `readers/` as `v<version>-agreement-<first idea>-<last idea>-<integer>.md`. The check SHALL change neither the files of the flow nor the manuscript.

#### Scenario: The checker is given the flow file and the manuscript only

- **WHEN** the author asks whether the manuscript still says what ideas `K1` to `K9` of the flow say
- **THEN** one `propositions:flow-agreement-checker` is dispatched with the path of `FLOW.md`, the paths of the manuscript files and the range `K1` to `K9`, and is given nothing else

##### Example: lines of an agreement report

| Line | What it says |
| ---- | ------------ |
| `K3.4 \| content \| main.tex:41 \| the text says April where the position says March` | the content of `K3.4` changed |
| `K3.5 \| same \| main.tex:44 \| ` | the text says what `K3.5` says |
| `K3.6 \| deliberate \| main.tex:47 \| the page of the cited work is not printed` | a locator kept for checking |
| `K3.7 \| merged \| main.tex:50 \| said in the text of K3.8` | `K3.7` and `K3.8` are now one sentence |
| `order \| K4.2 \| main.tex:66 \| follows K4.4` | the marker of `K4.2` stands after that of `K4.4` |
| `outside \| main.tex:1-12 \| \begin{abstract} Ferries link` | the abstract is outside the flow |
| `Checked: K1-K9; 48 positions; main.tex` | the last line |

#### Scenario: A manuscript without markers is not examined

- **WHEN** no file of the manuscript holds a marker or a line of neither form
- **THEN** the agent returns only `not examined | the manuscript holds no marker`, nothing is saved under `readers/`, and the author is told the reason

<!-- @trace
source: idd-190-flow-sync
updated: 2026-12-08
code:
  - plugins/propositions/skills/prop-proofread/SKILL.md
  - plugins/propositions/agents/flow-agreement-checker.md
tests:
  - tests/PropositionsKitTests/FlowSyncTests.swift
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
-->

---
### Requirement: Syncing brings the flow into line with its manuscript after the author agrees

`flow:flow-sync` SHALL bring the flow into line with its manuscript after the text of the manuscript was edited, from an agreement report of the current version that `propositions:prop-proofread` saved under `readers/`, and SHALL judge no agreement itself. When no file of the manuscript holds a marker or a line of neither form, it SHALL change no file and say that the manuscript holds no marker linking its text to the positions of the flow and that it does not guess which text carries which position; when a file of the manuscript is not a LaTeX file, it SHALL change no file and say that only the LaTeX form of a marker is defined. When `readers/` holds no agreement report of the current version that covers the positions the author edited, it SHALL change no file and name `propositions:prop-proofread` for the agreement check. It SHALL sort every line of the report into one of these kinds and no other, and propose for it the change of the flow the table gives:

| Line of the report | Kind | Proposed change of the flow |
| ------------------ | ---- | --------------------------- |
| `content` | content changed | reword the position so that it says what the text says; a sentence the note names as added is taken as `added` |
| `same` | wording changed, content the same | none |
| `deliberate` | a deliberate difference | none; for a typesetting choice that no section note records, a note `> note: typeset: …` in its section of `SOURCES.md` |
| `removed` | sentence removed | move the position to `REMOVED.md`; when no marker names the position, none unless the author says its sentence was removed, since its text may never have been written |
| `added` | sentence added with no position | a new position after the last position the marker holding the sentence names, and the marker line the author is to write before that sentence |
| `merged` | positions merged | none, and the author writes one marker naming the positions; or, when the author chooses it, move the merged positions to `REMOVED.md` and reword the position that carries them |
| `order` | position moved | move the position after the position it follows in the manuscript, or, for `follows none`, before the first position |
| `cannot-tell` | cannot be told | none unless the author says the content changed; then as `content`; none while its text holds a placeholder `{PENDING: …}` |
| `marker` | a marker problem | none; listed for the author |
| `outside` | text outside the flow | none; listed as a part of the manuscript the flow does not cover |

No change SHALL be proposed because of a placeholder. One added sentence SHALL be proposed as one new position, also when the lines of two positions name it, and not at all when a position of the flow already says it. Nothing SHALL be proposed for a position that a line `marker` concerns until the author has corrected the marker and the check has been made again. Before it proposes a change, it SHALL read the text of each position it would change, and the position as the flow has it now; a position whose text is not the text the report describes, or whose content the note no longer describes, SHALL be listed as changed after the report, and SHALL NOT be changed. It SHALL show every proposed change, numbered, with the kind the report gave it, and every line of the kinds `marker` and `outside`, and SHALL write only after the author agrees in the current message, and only the changes the author agrees to; when the author gives a position another kind, the proposal for it SHALL follow the author's kind and be shown again before anything is written for it. When the field line says that analogy is not accepted, it SHALL mark a position it writes or rewords that is supported only by analogy, as `flow:flow-revise` does. It SHALL record the changes in `DECISIONS.md` before changing the flow, as a change of the current version recorded as a comment the author says to apply at once, as the format document says; it SHALL keep the identifier rules and the tags of the format, SHALL bring the paragraph notes of an idea into line when it adds, moves or drops a position of it, SHALL leave every other position unchanged byte for byte, SHALL NOT change the body of a theorem-like environment without the author's word naming that environment, and SHALL NOT write the manuscript. After writing, its report SHALL say which of `FLOW.md` and `SOURCES.md` changed and that the flow therefore does not stand as approved, and SHALL name the skill that does the next thing: `propositions:prop-proofread` for each reading the version owes, and otherwise `flow:flow-approve`.

#### Scenario: A manuscript without markers is refused

- **WHEN** the author asks to bring the flow into line with a manuscript none of whose files holds a marker or a line of neither form
- **THEN** `flow:flow-sync` changes no file, says that the manuscript holds no marker linking its text to the positions of the flow and that it does not guess, and asks for no agreement

#### Scenario: Nothing is written before the author agrees

- **WHEN** the report gives `K3.4` the result `content` and the author has not yet answered the proposal
- **THEN** no file of the flow has changed

##### Example: what the author's answer allows

| The author's answer to the proposal | What is written |
| ----------------------------------- | --------------- |
| `Yes, update the flow.` | every proposed change |
| `Only K3.4.` | the change of `K3.4` |
| `K3.4 only changed its wording; do the others.` | every proposed change but that of `K3.4`, whose kind is now `same` |
| `Not now.` | nothing |
| no answer yet | nothing |

#### Scenario: After a sync the flow does not stand as approved

- **WHEN** `flow:flow-sync` rewords `K3.4` after the version's sequential reading
- **THEN** its entry in `DECISIONS.md` carries a line `Read again in:`, and its report says that the flow does not stand as approved and names `propositions:prop-proofread` for that reading

##### Example: the next skill after a sync

| After the sync | Next |
| -------------- | ---- |
| a reading named by a line `Read again in:` is owed | `propositions:prop-proofread` |
| no reading is owed | `flow:flow-approve` |
| nothing was written | none; the files of the flow are unchanged |

<!-- @trace
source: idd-190-flow-sync
updated: 2026-12-08
code:
  - plugins/flow/skills/flow-sync/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowSyncTests.swift
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
-->

---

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

<!-- @trace
source: idd-178-trial
updated: 2026-12-25
code:
  - plugins/flow/skills/flow-approve/SKILL.md
  - plugins/flow/skills/flow-revise/SKILL.md
  - plugins/flow/skills/flow-sync/SKILL.md
  - plugins/flow/skills/flow-write/SKILL.md
  - plugins/propositions/agents/flow-sentence-checker.md
tests:
  - tests/PropositionsKitTests/FlowCompleteRunTests.swift
-->
