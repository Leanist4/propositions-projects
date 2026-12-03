# flow-file Specification

## Purpose

A flow is the plan of an article written as the sequence of steps a reader takes: ideas in reading order, each with one point and the positions that carry it. This capability defines the flow file and the files kept beside it, so that every skill and agent that works on a flow reads and writes the same format.

## Requirements

### Requirement: A flow file is made of five kinds of line

The flow file `FLOW.md` SHALL consist only of lines of these five kinds, and continuation lines of a position:

| Kind | Form |
| --- | --- |
| title | `# <label of the article>: the flow`, the first line, once |
| section | `# Section <number>. <title>` or `# Appendix <capital letter>. <title>` |
| idea | `## <idea id> <name>` |
| point | `> point: <one proposition>`, the line immediately after an idea line |
| position | `- <position id> \| <role> \| <content>` |

In a position line the id ends at the first ` | `, the role at the second, and everything after the second is the content. A position SHALL be written on one line; when its content is continued on further lines, each continuation line SHALL begin with two spaces. Blank lines are allowed between lines and carry no meaning. A line of any other form SHALL be reported as a format problem by a skill that checks the format of the file.

#### Scenario: A file in the format is read without a problem

- **WHEN** a skill reads a flow file whose lines are all of the five kinds
- **THEN** it reports no format problem

##### Example: lines that are and are not in the format

| Line | In the format | Notes |
| ---- | ------------- | ----- |
| `# A ferry timetable study: the flow` | yes | title |
| `# Section 2. Setting` | yes | section |
| `# Appendix B. Proofs` | yes | section |
| `## K3 Why the timetable changed` | yes | idea |
| `## K3b The winter exception` | yes | idea split off from K3 |
| `> point: The timetable changed because the second ferry was withdrawn.` | yes | point |
| `- K3.4 \| claim \| The second ferry was withdrawn in March.` | yes | position |
| `> version: 3` | no | the version is kept in the sources file |
| `> hands on: To Section 3: the withdrawal date.` | no | section notes are kept in the sources file |
| `- K3.4 \| claim \| The second ferry was withdrawn in March. \|\| ledger: 0198f3a2` | no | sources are kept in the sources file |
| `### K3.4` | no | not one of the five kinds |

#### Scenario: A line outside the format is named

- **WHEN** a skill reads a flow file that holds the line `> hands on: To Section 3: the withdrawal date.`
- **THEN** it reports that line, with its line number, as a format problem and says that no command checked the file

---
### Requirement: Ideas and positions carry identifiers that are never reused

An idea id SHALL be one capital letter followed by an integer, optionally followed by one lower-case letter that marks an idea split off from, or inserted after, the idea with the same letter and integer. A position id SHALL be formed when the position is created, from the idea it is created in: the id of that idea without its lower-case letter, a period, and an integer. The prefix of a position id SHALL NOT change afterwards: a position that has moved to another idea stands under an idea whose id its own id need not begin with, and that SHALL NOT be reported as a format problem. Within one flow, every idea id SHALL be unique and every position id SHALL be unique. A position SHALL keep its id when it is reworded and when it moves to another idea. A new position SHALL take the next integer that has not been used for that letter and integer in the flow file or in the removed file. An id that has left the flow SHALL NOT be given to another position.

#### Scenario: A reworded position keeps its id

- **WHEN** the content of position `K3.4` is reworded in a revision
- **THEN** the line still begins `- K3.4 |`

#### Scenario: A new position takes an unused number

- **WHEN** a position is added to idea `K3b` and the ids `K3.1` to `K3.6` are in the flow file and `K3.7` is in the removed file
- **THEN** the new position is `K3.8`

##### Example: ids that are and are not well formed

| Id | Kind | Well formed | Notes |
| -- | ---- | ----------- | ----- |
| `K3` | idea | yes | |
| `K3b` | idea | yes | split off from K3 |
| `K03` | idea | yes | read as written; leading zeros are not removed |
| `k3` | idea | no | lower-case letter first |
| `K3.4` | position | yes | created under K3 or K3b |
| `K3b.4` | position | no | a position id drops the lower-case letter |
| `K3.4a` | position | no | no letter after the number |

#### Scenario: A moved position keeps the prefix of the idea it was created in

- **WHEN** position `K3.6`, created under idea `K3`, is moved to idea `K4`
- **THEN** its line still begins `- K3.6 |`, now under `K4`, and the skill that reads the file reports no format problem for it

##### Example: positions and the ideas they stand under

| Position | Created under | Stands under | Format problem |
| -------- | ------------- | ------------ | -------------- |
| `K3.6` | `K3` | `K4` | none: the prefix stays that of the idea it was created in |
| `K3.9` | `K3b` | `K3b` | none: a position of `K3b` is written `K3.<integer>` |
| `K4.2` | `K4` | `K4` | none |

---
### Requirement: A position has one of nine roles

The role of a position SHALL be one of these nine words and no other: `question`, `context`, `definition`, `claim`, `support`, `example`, `contrast`, `scope`, `transition`. The format document SHALL give, for each role, what the position does and its boundary, as follows.

| Role | What the position does | Boundary |
| --- | --- | --- |
| question | states a question the following positions answer | answerable by a later position of the same or the next idea |
| context | recalls a known fact, a cited result or the state of the literature | carries a citation in its sources, or is common knowledge of the field |
| definition | fixes the meaning of a term or symbol | the term is used only after it |
| claim | states a result or a thesis of the article or of a cited source | a claim of a cited source carries the citation in its sources |
| support | gives the reason for the preceding claim | follows the claim it supports |
| example | a concrete instance | the reader already has the question or the definition it illustrates |
| contrast | sets one statement against another | both sides are already in front of the reader |
| scope | states where a claim holds | follows the claim it limits |
| transition | hands the reader from one idea to the next | carries no new claim |

#### Scenario: A role outside the list is a format problem

- **WHEN** a position line has the role `remark`
- **THEN** the skill that reads the file reports it as a format problem and names the nine roles

---
### Requirement: Every idea states one point

Every idea line SHALL be followed immediately by one point line. The point SHALL be one proposition that the positions of the idea support, limit or yield, and SHALL add no claim, number, condition or citation that the positions lack. An idea that has a function and no proposition SHALL write `> point: — (function: road map)` or `> point: — (function: data availability)`; these two functions are the only exceptions.

#### Scenario: An idea without a point is a format problem

- **WHEN** an idea line is followed by a position line
- **THEN** the skill that reads the file reports the idea as having no point

##### Example: the line after an idea line

| Line after `## K3 Why the timetable changed` | Result |
| -------------------------------------------- | ------ |
| `> point: The timetable changed because the second ferry was withdrawn.` | no problem |
| `- K3.1 \| question \| Why did the timetable change?` | the idea has no point |
| a blank line, then the point line | the idea has no point: the point line is the line immediately after |

#### Scenario: A function idea uses one of the two forms

- **WHEN** an idea only tells the reader the order of the sections
- **THEN** its point line is `> point: — (function: road map)`

---
### Requirement: The flow file holds only what a reader is given

`FLOW.md` SHALL hold nothing that a reader of the flow is not to see: no source of a position, no note about a section, no version, no record of a decision. Those SHALL be kept in the file `SOURCES.md` beside it, which SHALL consist only of lines of these four kinds:

| Kind | Form |
| --- | --- |
| version | `> version: <integer>`, the first line, once |
| section | the section line of `FLOW.md`, repeated as written |
| section note | `> enters with: <text>`, `> hands on: <text>`, `> note: <text>` or `> displays: <text>`, one line each, after a section line |
| source | `- <position id> \| <sources>` |

`SOURCES.md` SHALL hold exactly one source line for every position of `FLOW.md` and no source line for an id that `FLOW.md` lacks, in the order of `FLOW.md`. The sources of a position name where its content comes from (a ledger proposition id, a place in the manuscript, a cited work with its page), and hold the word `new` when the content is in no base text, the words `author to decide` when the author has a decision to make about it, and one tag `v<integer>: <what changed>` for each version that changed it. A reader of the flow SHALL be given `FLOW.md` and SHALL NOT be given `SOURCES.md`; no command is needed to prepare what the reader is given.

#### Scenario: Every position has one source line

- **WHEN** `FLOW.md` holds the positions `K3.1`, `K3.2` and `K3.4`
- **THEN** `SOURCES.md` holds one source line for each of the three, in that order, and none for `K3.3`

##### Example: lines of the two files side by side

| Line of `FLOW.md` | Line of `SOURCES.md` |
| ----------------- | -------------------- |
| (none) | `> version: 3` |
| `# Section 2. Setting` | `# Section 2. Setting` |
| (none) | `> hands on: To Section 3: the withdrawal date.` |
| `## K3 Why the timetable changed` | (none) |
| `> point: The timetable changed because the second ferry was withdrawn.` | (none) |
| `- K3.4 \| claim \| The second ferry was withdrawn in March.` | `- K3.4 \| ledger: 0198f3a2; v3: reworded (2026-12-02, version 3)` |
| `- K3.8 \| transition \| The next section asks what replaced it.` | `- K3.8 \| new; v3: added (2026-12-02, version 3)` |

#### Scenario: A position without a source line is reported

- **WHEN** a skill reads a flow whose `FLOW.md` holds `K3.8` and whose `SOURCES.md` has no line for `K3.8`
- **THEN** it reports `K3.8` as having no source line and says that no command checked the two files against each other

---
### Requirement: A position that leaves the flow moves to the removed file

A position SHALL NOT be deleted. A position that leaves the flow SHALL be moved into the file `REMOVED.md` beside the flow file: its position line as written, followed by its source line as written, under a line `## removed from <idea id> in version <integer>: <reason in one sentence>`. Every position id that was in the previous version SHALL be in the flow file or in the removed file, in exactly one of them and once.

#### Scenario: A dropped position is kept

- **WHEN** a revision drops position `K3.5` because its content is said by `K2.1`
- **THEN** the position line and the source line of `K3.5` are in `REMOVED.md` under a heading that names `K3`, the version and the reason, and neither `FLOW.md` nor `SOURCES.md` holds a line for `K3.5`

##### Example: where an id is after a revision

| Id in version 3 | What version 4 did | `FLOW.md` | `SOURCES.md` | `REMOVED.md` |
| --------------- | ------------------ | --------- | ------------ | ------------ |
| `K3.4` | reworded | one line | one line | none |
| `K3.5` | dropped | none | none | position line and source line |
| `K3.6` | moved to idea `K4` | one line, under `K4` | one line | none |

---
### Requirement: Decisions, reader reports and approvals are kept beside the flow

The directory of a flow SHALL hold, beside `FLOW.md`, `SOURCES.md` and `REMOVED.md`: `DECISIONS.md`, with one dated entry per decision that gives the author's words verbatim, how they were read, what was applied, what was not applied and why, and what is left for the author; a directory `readers/` with one report per reading, named `v<version>-<read or sentences>-<scope>-<integer>.md`, where the integer of a new name SHALL be one more than the largest integer of the reports of that kind, scope and version already in `readers/` and of the names of that kind, scope and version that lines `Read again in:` of the entries for that version already give, and 1 when there is neither, so that a missing number is not filled, a new name is never the name of a report that was already there, a name that a line `Read again in:` already gives is taken whether or not its report is in `readers/`, and no two lines `Read again in:` give the same name; a reading that answers a line `Read again in:` SHALL be saved under the name that line gives, and that is not a new name: the rule for a new name does not apply to it; and `APPROVALS.md`, to which one entry per approval is appended and in which no earlier entry is changed. An approval entry SHALL hold the time with its UTC offset, the version, the SHA-256 of `FLOW.md` and of `SOURCES.md` as they were shown, and the author's statement verbatim.

#### Scenario: An approval entry holds its five things

- **WHEN** an approval is recorded
- **THEN** the appended entry gives the time with its offset, the version, the two SHA-256 values and the author's words, and every earlier entry of `APPROVALS.md` is unchanged

##### Example: report file names

| Reading | File name |
| ------- | --------- |
| first sequential reading of the main sections of version 3 | `v3-read-main-1.md` |
| second sequential reading of Appendix B of version 3 | `v3-read-appendix-B-2.md` |
| sentence check of ideas K1 to K9 of version 4 | `v4-sentences-K1-K9-1.md` |

#### Scenario: The next report of a scope is numbered after the largest

- **WHEN** `readers/` holds `v3-read-K3-K3-2.md` and no `v3-read-K3-K3-1.md`, no line `Read again in:` already gives a name of that kind, scope and version with a larger integer, and a reading of the range `K3` to `K3` of version 3 is to be named
- **THEN** its name is `v3-read-K3-K3-3.md`, not `v3-read-K3-K3-2.md`

#### Scenario: A name that a line Read again in already gives is taken

- **WHEN** `readers/` holds `v3-read-K3-K3-1.md`, a line `Read again in:` of an entry for version 3 already gives `v3-read-K3-K3-2.md`, whose report is not in `readers/`, and a new reading of the range `K3` to `K3` of version 3 is to be named
- **THEN** its name is `v3-read-K3-K3-3.md`, and no second line `Read again in:` gives `v3-read-K3-K3-2.md`

##### Example: the integer of the next report

| Reports of the scope `K3-K3` of version 3 in `readers/`, and names that lines `Read again in:` already give | Name of the next report |
| ------------------------------------------------------- | ----------------------- |
| none | `v3-read-K3-K3-1.md` |
| `v3-read-K3-K3-1.md` | `v3-read-K3-K3-2.md` |
| `v3-read-K3-K3-2.md` only | `v3-read-K3-K3-3.md` |
| `v3-read-K3-K3-1.md` and `v3-read-K3-K3-3.md` | `v3-read-K3-K3-4.md` |
| `v3-read-K3-K3-1.md`, and a line `Read again in:` already gives `v3-read-K3-K3-2.md`, whose report is not in `readers/` | `v3-read-K3-K3-3.md` |

#### Scenario: A reading that answers a line Read again in is saved under the name the line gives

- **WHEN** a line `Read again in:` of an entry for version 3 gives `v3-read-K3-K3-1.md`, `readers/` holds `v3-read-K3-K3-2.md`, and the reading that answers the line is saved
- **THEN** it is saved as `v3-read-K3-K3-1.md`, not under a new name

##### Example: the name a reading is saved under

| The reading | `readers/` holds | Saved as |
| ----------- | ---------------- | -------- |
| the reading that answers a line `Read again in:` giving `v3-read-K3-K3-1.md` | `v3-read-K3-K3-2.md` | `v3-read-K3-K3-1.md` |
| a new reading of `K3` to `K3`, when no line `Read again in:` gives a name of that scope | `v3-read-K3-K3-2.md` | `v3-read-K3-K3-3.md` |

---
### Requirement: The format is written in one document

The file `plugins/flow/docs/FLOW.md` SHALL state the five kinds of line, the identifier rules, the nine roles, the two point exceptions, the four kinds of line of the sources file, the removed file, the decisions file, the report names, the approval entry, what the records show about each condition of a complete version, and when a finding of severity `HIGH` counts as answered. The skills of the `flow` plugin SHALL name that document for the format and SHALL NOT restate its tables. The skill and the agents of the `propositions` plugin that judge a flow cannot read a file of another plugin; they SHALL state only what they need (which file a reader is given, which is never given, and the five kinds of line), in the words of that document.

#### Scenario: A skill of the flow plugin names the format document

- **WHEN** the `SKILL.md` of a skill of the `flow` plugin is read
- **THEN** it names `docs/FLOW.md` of the plugin as the format and holds no table of the kinds of line or of the roles

#### Scenario: The agents state the line kinds as the document does

- **WHEN** the definitions of the agents that judge a flow are compared with `plugins/flow/docs/FLOW.md`
- **THEN** the five forms of line they state are, character for character, the five forms of the document

#### Scenario: Two skills name one place for an answered finding

- **WHEN** the `SKILL.md` of `flow:flow-approve` and of `flow:flow-status` are read
- **THEN** each refers to the last section of `docs/FLOW.md` for when a finding of severity `HIGH` counts as answered, and neither states the two cases itself

##### Example: when a finding of severity HIGH is answered

| What the records hold after `v3-read-main-1.md` found `HIGH` at `K3.4` | Answered |
| ---------------------------------------------------------------------- | -------- |
| the entry of `DECISIONS.md` that records the rewording of `K3.4` after the reading names `v3-read-main-1.md` | yes |
| an entry of `DECISIONS.md` records the author's word on that finding | yes |
| `K3.4` was reworded after the reading for another comment, and no entry names the report | no: the finding is listed with that change beside it |
| nothing about `K3.4` after the reading | no |
