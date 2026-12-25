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


<!-- @trace
source: idd-170-second-reading-fix1
updated: 2026-12-03
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->

---
### Requirement: Ideas and positions carry identifiers that are never reused

An idea id SHALL be one capital letter followed by an integer, optionally followed by one lower-case letter that marks an idea split off from, or inserted after, the idea with the same letter and integer. A position id SHALL be formed when the position is created, from the idea it is created in: the id of that idea without its lower-case letter, a period, and an integer. The prefix of a position id SHALL NOT change afterwards: a position that has moved to another idea stands under an idea whose id its own id need not begin with, and that SHALL NOT be reported as a format problem. Within one flow, every idea id SHALL be unique and every position id SHALL be unique. A position SHALL keep its id when it is reworded and when it moves to another idea. A new position SHALL take the next integer that has not been used for that letter and integer in the flow file or in the removed file. An id that has left the flow SHALL NOT be given to another position.

#### Scenario: A reworded position keeps its id

- **WHEN** the content of position `K3.4` is reworded in a revision
- **THEN** the line still begins `- K3.4 |`

##### Example: a position before and after it is reworded

| Version | Line of `FLOW.md` |
| ------- | ----------------- |
| 2 | `- K3.4 \| claim \| The second ferry was withdrawn in March.` |
| 3, after the rewording | `- K3.4 \| claim \| The second ferry was withdrawn on 4 March.` |

#### Scenario: A new position takes an unused number

- **WHEN** a position is added to idea `K3b` and the ids `K3.1` to `K3.6` are in the flow file and `K3.7` is in the removed file
- **THEN** the new position is `K3.8`

##### Example: the id a new position takes

| Ids in `FLOW.md` | Ids in `REMOVED.md` | Idea the position is added to | Id of the new position |
| ---------------- | ------------------- | ----------------------------- | ---------------------- |
| `K3.1` to `K3.6` | `K3.7` | `K3b` | `K3.8` |
| `K3.1` to `K3.6` | none | `K3` | `K3.7` |
| `K4.1`, `K4.2` | `K4.3` | `K4` | `K4.4` |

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
- **THEN** its line still begins `- K3.6 |`, now under `K4`, and a skill that checks the format of the file reports no format problem for it

##### Example: positions and the ideas they stand under

| Position | Created under | Stands under | Format problem |
| -------- | ------------- | ------------ | -------------- |
| `K3.6` | `K3` | `K4` | none: the prefix stays that of the idea it was created in |
| `K3.9` | `K3b` | `K3b` | none: a position of `K3b` is written `K3.<integer>` |
| `K4.2` | `K4` | `K4` | none |


<!-- @trace
source: idd-170-main-findings
updated: 2026-12-03
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->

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
- **THEN** a skill that checks the format of the file reports it as a format problem and names the nine roles


<!-- @trace
source: idd-170-main-findings
updated: 2026-12-03
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowPluginCase.swift
-->

---
### Requirement: Every idea states one point

Every idea line SHALL be followed immediately by one point line. The point SHALL be one proposition that the positions of the idea support, limit or yield, and SHALL add no claim, number, condition or citation that the positions lack. An idea that has a function and no proposition SHALL write `> point: — (function: road map)` or `> point: — (function: data availability)`; these two functions are the only exceptions, and each is written exactly so. A point line whose text begins with an em dash, or, spaces and dashes at its beginning aside, with `(function:`, is a function point; one that is not one of the two SHALL be reported as a format problem. A point that holds the word `function` elsewhere is a proposition.

#### Scenario: An idea without a point is a format problem

- **WHEN** an idea line is followed by a position line
- **THEN** a skill that checks the format of the file reports the idea as having no point

##### Example: the line after an idea line

| Line after `## K3 Why the timetable changed` | Result |
| -------------------------------------------- | ------ |
| `> point: The timetable changed because the second ferry was withdrawn.` | no problem |
| `- K3.1 \| question \| Why did the timetable change?` | the idea has no point |
| a blank line, then the point line | the idea has no point: the point line is the line immediately after |

#### Scenario: A function idea uses one of the two forms

- **WHEN** an idea only tells the reader the order of the sections
- **THEN** its point line is `> point: — (function: road map)`

#### Scenario: Another function is a format problem

- **WHEN** a point line reads `> point: — (function: summary)`
- **THEN** a skill or a command that checks the format of the file reports the line as a format problem


<!-- @trace
source: idd-170-main-findings
updated: 2026-12-03
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
-->

---
### Requirement: The order of a flow has six properties

The section "The order of a flow" of `plugins/flow/docs/FLOW.md` SHALL give six properties of the order, each of which can be decided for a flow: cases are named, with their order, before the first is treated, are treated in that order, and cover what the claim is about; a topic is treated in one idea or in ideas next to each other, and a statement stands at one position, where the reader first needs it, a discussion section that recalls a result to do something else with it being no return; a question the reader would ask at a position is answered before a step that depends on the answer; an order is changed only by named operations; the general case comes before the simple case that stands for it, unless the two differ in kind and the flow says in what; and a complete example or analysis that comes later can be announced, as a kind of road map, with its section and what it will do. It SHALL give three operations that leave the argument as it is: the exchange of two neighbouring ideas of which neither uses anything the other gives, the merging of an idea into the neighbouring idea of the same topic, and the moving of an idea to an earlier place before which everything it uses has been given. An operation SHALL move positions with their ids and sources and SHALL change no claim. Any other move of an idea SHALL be made only on the author's word for that move, and a request of the author to correct a finding that asks for the move is such a word; a single position is moved as any other change of it is made.

#### Scenario: The cases of an argument are framed

- **WHEN** an idea names calm days, windy days and storms, and the ideas after it treat windy days and then calm days
- **THEN** the order does not have the first property: the cases come in another order than the one named, and storms are not treated

##### Example: whether an order has a property

| In the flow | Property | Holds |
| ----------- | -------- | ----- |
| `K2` names calm days, windy days and storms; `K3` treats calm days, `K4` windy days and `K5` storms | 1 | yes |
| `K2` names calm days, windy days and storms; `K3` treats windy days and `K4` calm days | 1 | no: another order, and no idea treats storms |
| `K3` treats the fare, `K4` the timetable, and `K5` gives a further reason for the fare | 2 | no: the fare is taken up again |
| `K3` gives the change of the fare in the Results, and `K9` compares it in the Discussion with an earlier study | 2 | yes |
| `K2` introduces the fare, the time and the distance; `K3` compares the fare and the time, and no position before it says that the distance is the time | 3 | no |
| `K3` treats an island with one ferry, and `K4` extends it to any number of ferries, with nothing that differs in kind | 5 | no: the general case comes second |
| `K1` says that Section 5 works through one winter timetable from the data to the decision | 6 | yes |
| `K1` uses the fare that only Section 5 derives | 6 | no: a step uses what comes later |

#### Scenario: An idea is moved earlier

- **WHEN** a comment asks to bring together two ideas about the fare, and the second uses only terms given before the first
- **THEN** the second is moved next to the first or merged into it, its positions keep their ids and sources, and no claim is changed

##### Example: the operations that leave the argument as it is

| Operation | Allowed when |
| --------- | ------------ |
| exchange two ideas that stand next to each other | neither uses anything the other gives |
| merge an idea into the idea next to it | both are about the same topic, and one point covers the positions of both |
| move an idea earlier | everything it uses has been given before its new place |

<!-- @trace
source: idd-149-148-144-order-and-tables
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowOrderTests.swift
-->

---
### Requirement: Two tables can stand beside the flow

The directory of a flow MAY hold `CONTRIBUTIONS.md`, one row for each thing the article claims to have done with the place where it holds, its status and the ideas that carry it, and `DISPLAYS.md`, one row for each figure and table with what it shows, the idea it serves and its state. Neither is above the flow or made from it: they are for checking it, and where a table and the flow differ, the author SHALL say which is changed. A flow without them is in the format, a reader of the flow SHALL be given neither, an approval does not cover them, and a directory that holds only these two holds no flow. `flow:flow-draft` SHALL write them for a new flow and `flow:flow-revise` for a flow that exists, each only when the author asks for it. The status SHALL be one of `proved here`, `computed here`, `shown by the data here`, `published elsewhere` and `from another manuscript`; the state one of `exists`, `to be made` and `to be redrawn`. The rules for when an idea needs a display SHALL be written as the format's own and SHALL name the *Publication Manual of the American Psychological Association* as their source without quoting it.

#### Scenario: A contribution that no idea carries

- **WHEN** `CONTRIBUTIONS.md` holds a row `C2` with no idea of `FLOW.md`
- **THEN** the check of the table lists `C2`, and neither the table nor the flow is changed without the author's word

##### Example: what the check of the contributions lists

| `CONTRIBUTIONS.md` and the flow | Listed |
| ------------------------------- | ------ |
| `C2` names no idea | `C2`: no idea carries it |
| `C1` names `B9`, and `FLOW.md` has no `B9` | `C1`: `B9` is not in the flow |
| the discussion states a contribution that no row holds | the position that states it |
| `B1b` is in no row and not in the list below the table | `B1b`: serves no contribution, and no reason is given |
| `C3` has the status `published elsewhere`, and `B4.2` states it as a result of this article | `C3` and `B4.2` |
| each contribution has an idea, and each idea a contribution or a reason | nothing |

<!-- @trace
source: idd-149-148-144-order-and-tables
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
  - plugins/flow/skills/flow-status/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowOrderTests.swift
-->

---
### Requirement: An appendix records what it takes over from the main sections

Directly after the line of an appendix, `SOURCES.md` SHALL hold one note `> note: takes over: <idea id>: <what the appendix gives for it>` for each idea of the main sections that the appendix serves, or `> note: takes over: nothing: <why it is there>`. The main sections SHALL hold no such note, so that the list is kept in one place. The note is a section note of the kind `note` and needs no new kind of line. Two things SHALL be checked: every idea such a note names is an idea of the main sections, and every appendix has at least one such note; an appendix without one, as in a flow laid out before this rule, SHALL be listed for the author and SHALL NOT be a format problem. A note `> displays:` names figures and tables; one written before this rule that names an appendix stays as it is.

#### Scenario: The mapping stands at the appendix only

- **WHEN** Appendix B gives the proof of a claim of idea `K3`
- **THEN** `SOURCES.md` holds `> note: takes over: K3: …` under the line of Appendix B, and no note about it under the section of `K3`

##### Example: notes of an appendix

| Line of `SOURCES.md` | Under | In place |
| -------------------- | ----- | -------- |
| `> note: takes over: K3: the proof that two crossings a day are the most one ferry can run` | `# Appendix B. Proofs` | yes |
| `> note: takes over: nothing: the glossary` | `# Appendix C. Terms` | yes |
| `> note: the proof is in Appendix B` | `# Section 2. Setting` | no: the main sections do not repeat the list |

<!-- @trace
source: idd-149-148-144-order-and-tables
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowOrderTests.swift
-->

---
### Requirement: The flow file holds only what a reader is given

`FLOW.md` SHALL hold nothing that a reader of the flow is not to see: no source of a position, no note about a section, no version, no field, no record of a decision. Those SHALL be kept in the file `SOURCES.md` beside it, which SHALL consist only of lines of these five kinds:

| Kind | Form |
| --- | --- |
| version | `> version: <integer>`, the first line, once |
| field | `> field: <text>`, the line after the version line, when there is one |
| section | the section line of `FLOW.md`, repeated as written |
| section note | `> enters with: <text>`, `> hands on: <text>`, `> note: <text>` or `> displays: <text>`, one line each, after a section line |
| source | `- <position id> \| <sources>` |

`SOURCES.md` SHALL hold exactly one source line for every position of `FLOW.md` and no source line for an id that `FLOW.md` lacks, in the order of `FLOW.md`. The sources of a position name where its content comes from (a ledger proposition id, a place in the manuscript, a cited work with its page), and hold the word `new` when the content is in no base text, the words `author to decide` when the author has a decision to make about it, a part `analogy: <the direct evidence that is missing>` when the step is marked as supported only by analogy, and one tag `v<integer>: <what changed>` for each version that changed it. A reader of the flow SHALL be given `FLOW.md` and SHALL NOT be given `SOURCES.md`; no command is needed to prepare what the reader is given.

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


<!-- @trace
source: idd-142-flow-plugin
updated: 2026-12-02
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->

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


<!-- @trace
source: idd-142-flow-plugin
updated: 2026-12-02
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->

---
### Requirement: Decisions, reader reports and approvals are kept beside the flow

The directory of a flow SHALL hold, beside `FLOW.md`, `SOURCES.md` and `REMOVED.md`: `DECISIONS.md`, with one dated entry per decision that gives the author's words verbatim, how they were read, what was applied, what was not applied and why, and what is left for the author; a directory `readers/` with one report per reading, named `v<version>-<read or sentences>-<scope>-<integer>.md`, where the integer of a new name SHALL be one more than the largest integer of the reports of that kind, scope and version already in `readers/` and of the names of that kind, scope and version that lines `Read again in:` of the entries for that version already give, and 1 when there is neither, so that a missing number is not filled, a new name is never the name of a report that was already there, a name that a line `Read again in:` already gives is taken whether or not its report is in `readers/`, and no two lines `Read again in:` give the same name; a reading that answers a line `Read again in:` SHALL be saved under the name that line gives, and that is not a new name: the rule for a new name does not apply to it; and `APPROVALS.md`, to which one entry per approval is appended and in which no earlier entry is changed. An approval entry SHALL hold the time with its UTC offset, the version, the SHA-256 of `FLOW.md` and of `SOURCES.md` as they were shown, and the author's statement verbatim. Every heading of `DECISIONS.md` SHALL name one entry: when an entry with the same date, the same time of day when there is one, and the same version is already there, the heading of the new entry SHALL end with its count among them in brackets after the version, ` (2)` for the second and ` (3)` for the third, and a tag or a line that names an entry SHALL give its heading as written, the count included. An item of an entry SHALL be found by the heading of the entry and the position id, or the idea id and the word `point`, that it names, and the item of a position SHALL include the clause of `Read as:` that names that position, and the item of a point the clause of `Read as:` that names that point. An entry can hold more than one item for one position or point: a tag SHALL tell them apart by the description of each change before its heading, a changed point is shown by each of its items, and a finding of severity `HIGH` is answered by a change when any item found so names the report and quotes the question of that finding in its clause of `Read as:`; a finding whose question no such clause quotes is not answered by that change. In a tag, `and` SHALL join two changes only directly after the closing parenthesis of the heading of a change, and the description of a change SHALL hold no parenthesised heading. A reading SHALL be owed when a line `Read again in:` of an entry for the version gives its name, no line `Releases:` of a later entry names it, and its report is not in `readers/`. When a change ends the range of a reading that is owed, because an idea at an end of the range leaves the flow, the last end of the range now stands before the first, or the two ends of the range now stand in different parts of the flow, the main sections being one part and each appendix another, the entry that makes the change SHALL carry a line `Releases:` that names that report; the reading it names is no longer owed, the ideas of that range still in the flow count among the changed ideas of that entry, and the released name stays taken. Words of the author that settle a conflict or withdraw a request and also ask for a change SHALL be recorded as the section "Words that both settle and ask" of `plugins/flow/docs/FLOW.md` says: the settlement or the withdrawal always in an entry of the current version, the request only as an item of its own kind.

#### Scenario: An approval entry holds its five things

- **WHEN** an approval is recorded
- **THEN** the appended entry gives the time with its offset, the version, the two SHA-256 values and the author's words, and every earlier entry of `APPROVALS.md` is unchanged

##### Example: an approval entry

| Line of the entry | What it holds |
| ----------------- | ------------- |
| `## approval 2026-12-02 15:40 +08:00` | the time with its UTC offset |
| `- version: 4` | the version |
| `- FLOW.md: 9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5` | the SHA-256 of `FLOW.md` as shown |
| `- SOURCES.md: 4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | the SHA-256 of `SOURCES.md` as shown |
| `- Author's statement:` and, under it, `  > I approve this flow.` | the author's statement verbatim |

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

#### Scenario: Two entries of one minute and one version have different headings

- **WHEN** `DECISIONS.md` holds an entry headed `2026-11-30 10:15 +08:00, version 2` and a second entry of version 2 is written in the same minute
- **THEN** the second is headed `2026-11-30 10:15 +08:00, version 2 (2)`, and a tag that names it gives `(2026-11-30 10:15 +08:00, version 2 (2))`

##### Example: headings of entries of one minute and one version

| Entries already headed `2026-11-30 10:15 +08:00, version 2` | Heading of the new entry |
| ----------------------------------------------------------- | ------------------------ |
| none | `## 2026-11-30 10:15 +08:00, version 2` |
| one | `## 2026-11-30 10:15 +08:00, version 2 (2)` |
| two | `## 2026-11-30 10:15 +08:00, version 2 (3)` |

#### Scenario: A tag joins two changes only after a heading

- **WHEN** a source line holds `v3: reworded to add the date and the fare (2026-12-02, version 3) and moved to K4 (2026-12-02, version 3 (2))`
- **THEN** the tag names two changes: `reworded to add the date and the fare`, whose `and` is part of its description, and `moved to K4`

##### Example: the changes a tag names

| Tag | Changes it names |
| --- | ---------------- |
| `v3: reworded (2026-12-02, version 3)` | one |
| `v3: reworded to add the date and the fare (2026-12-02, version 3)` | one: the `and` is inside the description |
| `v3: reworded (2026-12-02, version 3) and moved to K4 (2026-12-02, version 3 (2))` | two |

#### Scenario: A reading whose range left the flow is released

- **WHEN** an entry of version 3 gives `Read again in: v3-read-K3-K3-1.md`, `readers/` does not hold that report, and a later entry of version 3 removes the positions of `K3`, so that idea `K3` leaves the flow
- **THEN** the later entry carries `- Releases: v3-read-K3-K3-1.md` and a line `Read again in:` for the ideas on either side of where `K3` stood, and no later line `Read again in:` gives `v3-read-K3-K3-1.md`

##### Example: readings released and readings still owed

| Line `Read again in:` of an earlier entry | What a later entry of version 3 did | Line `Releases:` of the later entry |
| ----------------------------------------- | ----------------------------------- | ----------------------------------- |
| `v3-read-K3-K3-1.md` | removed the positions of `K3`, so that `K3` left the flow | `- Releases: v3-read-K3-K3-1.md` |
| `v3-read-K3-K5-1.md` | moved idea `K5` before `K3` | `- Releases: v3-read-K3-K5-1.md` |
| `v3-read-K3-K5-1.md` | reworded `K4.2` | none |
| `v3-read-K3-K5-1.md` | moved idea `K5` into Appendix A, so that the two ends of the range stand in different parts | `- Releases: v3-read-K3-K5-1.md` |
| `v3-read-K3-K5-1.md`, which an entry before the later one already released | removed the positions of `K3`, so that `K3` left the flow | none |


<!-- @trace
source: idd-178-179-202-flow-rules
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
tests:

  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowRound4FixFlowTests.swift
  - tests/PropositionsKitTests/FlowRound5Tests.swift
  - tests/PropositionsKitTests/FlowRuleQuestionsTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingFix1Tests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->
---
### Requirement: The format is written in one document

The file `plugins/flow/docs/FLOW.md` SHALL state the five kinds of line, the identifier rules, the nine roles, the two point exceptions, the properties of the order and the operations that change it, the five kinds of line of the sources file, the notes of an appendix, the two tables beside the flow, the record of the writing, support by analogy and when it is marked, the removed file, the decisions file, the report names, the approval entry, what the records show about each condition of a complete version, version 1 as `flow:flow-draft` writes it and the content of it that is not yet settled included, a flow in an earlier format, where the words of each condition end (the text of its numbered item up to the first colon), and when a finding of severity `HIGH` counts as answered. The skills of the `flow` plugin SHALL name that document for the format and SHALL NOT restate its tables. The skill and the agents of the `propositions` plugin that judge a flow cannot read a file of another plugin; they SHALL state only what they need (which file a reader is given, which is never given, and the five kinds of line), in the words of that document.

#### Scenario: A skill of the flow plugin names the format document

- **WHEN** the `SKILL.md` of a skill of the `flow` plugin is read
- **THEN** it names `docs/FLOW.md` of the plugin as the format and holds no table of the kinds of line or of the roles

##### Example: what a skill of the flow plugin holds about the format

| Text in a `SKILL.md` of the `flow` plugin | Allowed |
| ----------------------------------------- | ------- |
| `First read ${CLAUDE_PLUGIN_ROOT}/docs/FLOW.md, the format of a flow and of the files beside it.` | yes: it names the document |
| `Decide each from the records, as the last section of the format document says.` | yes: it refers to the document |
| a table whose rows give `title`, `section`, `idea`, `point` and `position` with their forms | no: it restates the kinds of line |
| a table of the nine roles with what each position does | no: it restates the roles |

#### Scenario: The agents state the line kinds as the document does

- **WHEN** the definitions of the agents that judge a flow are compared with `plugins/flow/docs/FLOW.md`
- **THEN** the five forms of line they state are, character for character, the five forms of the document

##### Example: forms of line in the document and in an agent

| Kind | Form in `plugins/flow/docs/FLOW.md` | Form in `propositions:flow-reader` |
| ---- | ----------------------------------- | ---------------------------------- |
| idea | `## <idea id> <name>` | `## <idea id> <name>` |
| point | `> point: <one proposition>` | `> point: <one proposition>` |
| position | `- <position id> \| <role> \| <content>` | `- <position id> \| <role> \| <content>` |

#### Scenario: Two skills name one place for an answered finding

- **WHEN** the `SKILL.md` of `flow:flow-approve` and of `flow:flow-status` are read
- **THEN** each refers to the last section of `docs/FLOW.md` for when a finding of severity `HIGH` counts as answered, and neither states the two cases itself

##### Example: how a skill refers to an answered finding

| Sentence in `flow-approve` or `flow-status` | Allowed |
| ------------------------------------------- | ------- |
| "the findings of severity HIGH that are not answered, as the last section of the format document defines it" | yes: it refers to the document |
| "a finding is answered when the position it names was changed after the reading in answer to it" | no: it states a case itself |

##### Example: when a finding of severity HIGH is answered

| What the records hold after `v3-read-main-1.md` found `HIGH` at `K3.4` | Answered |
| ---------------------------------------------------------------------- | -------- |
| the clause of `Read as:` for `K3.4` in the entry that records its rewording after the reading names `v3-read-main-1.md` and quotes the finding's question | yes |
| the report holds two `HIGH` findings at `K3.4`, and the clause quotes the question of one | only that one |
| an entry of `DECISIONS.md` records the author's word on that finding | yes |
| `K3.4` was reworded after the reading for another comment, and no entry names the report | no: the finding is listed with that change beside it |
| nothing about `K3.4` after the reading | no |

<!-- @trace
source: idd-178-179-202-flow-rules
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
  - plugins/flow/skills/flow-approve/SKILL.md
  - plugins/flow/skills/flow-draft/SKILL.md
  - plugins/flow/skills/flow-revise/SKILL.md
  - plugins/flow/skills/flow-status/SKILL.md
  - plugins/propositions/agents/flow-reader.md
  - plugins/propositions/agents/flow-sentence-checker.md
  - plugins/propositions/skills/prop-proofread/SKILL.md
tests:

  - tests/PropositionsKitTests/FlowMainFindingsTests.swift
  - tests/PropositionsKitTests/FlowPluginCase.swift
  - tests/PropositionsKitTests/FlowPluginTests.swift
  - tests/PropositionsKitTests/FlowRound4FixFlowTests.swift
  - tests/PropositionsKitTests/FlowRuleQuestionsTests.swift
  - tests/PropositionsKitTests/FlowSecondReadingTests.swift
-->
---
### Requirement: What the text needs from the flow is recorded in section notes and in WRITING.md

`SOURCES.md` MAY hold, after a section line, one note `> note: paragraph: <position ids>: <topic sentence>` for each paragraph of an idea, in the order of the text, and one note `> note: destination: <main text, appendix or supplement>` for a section or an appendix. The positions of a paragraph SHALL stand next to each other in `FLOW.md`; when an idea has such notes, each of its positions SHALL be in exactly one; and a topic sentence SHALL state nothing its positions lack. A skill that adds, moves or drops a position of such an idea SHALL bring its paragraph notes into line in the same change, and SHALL list a topic sentence that no longer fits for the author. Without a destination note a section is main text and an appendix is an appendix. Both are of the kind `note` and need no new kind of line.

`WRITING.md` SHALL be kept beside the flow by `flow:flow-write`, with the six sections `## Written from`, `## Style rules`, `## Environments`, `## Changes of environments`, `## Placeholders and open places` and `## Read by the author`. It is no part of the flow, a reader is not given it and an approval does not cover it. `## Written from` SHALL hold one line for each section written, with the version, the SHA-256 of `FLOW.md` and of `SOURCES.md` and the heading of the last entry of `DECISIONS.md`, all as they were when its text was prepared, since a change within a version is seen by its entry and not by the version. What is done with an environment SHALL be one of `kept`, `moved to <place>`, `reworded`, `taken apart`, `not printed` and `new`, with what decided it: the heading of the entry of `DECISIONS.md`, or the author's words with the date when the author decided it while the text was written and nothing the flow says changed.

Once there is text, a change of what is said SHALL begin in the flow, a change of wording alone in the manuscript, and a sentence the author has already rewritten SHALL be brought into the flow from the manuscript. A text SHALL cite a work as a whole and SHALL print a locator only for a direct quotation, a numbered result, equation, table or figure that the sentence uses, and a book or report in which the reader could not otherwise find the passage.

#### Scenario: A comment on the manuscript changes what is said

- **WHEN** the author writes on the printed text that a claim holds for the winter timetable only
- **THEN** the flow is changed first by `flow:flow-revise`, and then the text of that position by `flow:flow-write`

##### Example: where a change begins

| What is to change | Changed first | Then |
| ----------------- | ------------- | ---- |
| a claim, a condition, a number, a source, an example, or the order | the flow, by `flow:flow-revise` | the text of the changed positions, by `flow:flow-write` |
| the wording of a sentence, and nothing it says | the manuscript | nothing: the flow does not change |
| a sentence the author has already rewritten in the manuscript, whatever it changes | the manuscript, as it stands | the flow, by `flow:flow-sync` |

##### Example: notes for the text

| Line of `SOURCES.md` | In the format |
| -------------------- | ------------- |
| `> note: paragraph: K3.1, K3.2: Until March two ferries ran the crossings.` | yes |
| `> note: paragraph: K3.1, K3.4: Until March two ferries ran the crossings.`, with `K3.2` and `K3.3` between them | no: the positions do not stand next to each other |
| `> note: destination: supplement` under `# Appendix C. The program` | yes |

<!-- @trace
source: idd-189-flow-write
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowWriteSkillTests.swift
-->

---
### Requirement: A flow in an earlier format is a base text

No skill SHALL convert a flow written before this format, one whose `FLOW.md` holds the version, notes about sections or sources and which has no `SOURCES.md`. Such a flow SHALL be a base text for `flow:flow-draft`: the new flow has a directory of its own, begins at version 1, and has an empty `REMOVED.md`, no report and no approval; the earlier files are not changed. The four conditions SHALL be asked of the versions of the new flow and not of those of the earlier one, and no id of the earlier flow has to stand in the new files. A note SHALL go under the section it speaks of, judged by what it says; comment lines, separating rules, version tags and the marks `new` and `author to decide` SHALL NOT be carried over, and the new flow SHALL mark its own positions; a mention of an earlier id SHALL be changed to the id its content has in the new flow; and text that belongs to no section SHALL stay in the earlier file. The first entry of the new `DECISIONS.md` SHALL list the notes that were moved, the mentions that were changed or whose content is in no position, and the earlier file that holds the text not carried over.

#### Scenario: An earlier flow of seven versions is taken up

- **WHEN** `flow:flow-draft` lays out a flow from an earlier `FLOW.md` that holds `> version: 7` and no `SOURCES.md` stands beside it
- **THEN** the new flow, in another directory, is at version 1, no condition is asked about versions 2 to 7, and the earlier file is byte for byte what it was

##### Example: what is carried over from an earlier flow

| In the earlier flow | In the new flow |
| ------------------- | --------------- |
| `> version: 7` in `FLOW.md` | `> version: 1` in the new `SOURCES.md` |
| `> enters with: the two timetables.`, before the line `# Section 3. Results` and speaking of Section 3 | the same note under `# Section 3. Results`, listed in the first entry |
| `<!-- end of part 1 -->`, or a line `---` | nothing |
| a list of the changes made in versions 2 to 7 | nothing; the first entry names the earlier file that holds it |

<!-- @trace
source: idd-178-179-202-flow-rules
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
  - plugins/flow/skills/flow-draft/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowRuleQuestionsTests.swift
-->

---
### Requirement: The field line records the field in the author's words

The second line of `SOURCES.md` MAY be a field line, `> field: <text>`, which gives the field of the manuscript or the conventions the author names for it, in the author's words and on one line. It SHALL stand directly after the version line and nowhere else, and SHALL NOT stand in `FLOW.md`. It SHALL be written, changed or taken out only on the author's word. A flow without a field line is in the format, and everything the skills do for it is what they do without this requirement. The field line decides one thing, whether steps supported only by analogy are marked.

#### Scenario: A flow without a field line

- **WHEN** the line after the version line of `SOURCES.md` is a section line
- **THEN** no format problem is reported for it and no step is marked as supported only by analogy

---
### Requirement: A step supported only by analogy is marked where the field does not accept it

A step is supported only by analogy when no position of the flow gives direct evidence for its claim and either the study the step cites is about another construct, population or outcome than the claim and the text gives no direct link between the two, or the step says that the reasoning is the same as elsewhere and does not give it. A position of role `example` that only illustrates a claim is not such a step. Steps SHALL be marked only when the field line says that analogy is not accepted, which it does in two cases: it names psychology or a field of psychology and does not say that analogy is accepted, or it says in its own words that analogy is not accepted as support. In every other case, and in a flow without a field line, no step SHALL be marked.

The mark SHALL be one part of the source line of the step, `analogy: <the direct evidence that is missing>`, without a semicolon, after the sources and before the tags, and the step SHALL also be listed with that evidence under `Left for the author:` of the entry of the run that marks it. A mark SHALL change no line of `FLOW.md`; it is not a change of the position, has no tag, is not an item under `Applied:` and calls for no line `Read again in:`. A step SHALL NOT be removed, moved or reworded because of its mark without the author's word.

A mark is open until the author settles it: the step is changed on the author's word so that it no longer rests only on analogy, and the same change takes the mark out; or an entry of `DECISIONS.md` records the author's words that the step stays as it is and names the position under `Read as:`, and the mark stays and is no longer open, until a later entry records a change of the position. When the field line is changed or taken out so that it no longer says that analogy is not accepted, every mark SHALL be taken out in the same run. An open mark is not one of the four conditions of a complete version and does not prevent an approval.

#### Scenario: A hypothesis in psychology rests on a study of something else

- **WHEN** the field line is `> field: psychology`, a claim says that passengers who choose their seat judge the crossing as shorter, and its one supporting position cites a study in which office workers chose their music
- **THEN** the source line of that position holds a part `analogy:` that names the direct evidence that is missing, and its line in `FLOW.md` is unchanged

##### Example: field lines and whether analogy is marked

| Second line of `SOURCES.md` | Steps supported only by analogy are marked |
| --------------------------- | ------------------------------------------ |
| `> field: psychology` | yes |
| `> field: social psychology, three experiments` | yes |
| `> field: transport studies; an analogy is not accepted as support for a hypothesis` | yes |
| `> field: psychology; this article may argue by analogy` | no |
| `> field: mathematics` | no |
| `# Section 1. Setting`, there being no field line | no |

##### Example: steps with a mark

The field line is `> field: psychology`.

| Line of `FLOW.md` | Line of `SOURCES.md` |
| ----------------- | -------------------- |
| `- P3.1 \| claim \| Passengers who choose their seat judge the crossing as shorter.` | `- P3.1 \| manuscript: Section 2, fourth paragraph` |
| `- P3.2 \| support \| Office workers who chose their music judged a task as shorter.` | `- P3.2 \| manuscript: Section 2, fourth paragraph; analogy: a study in which passengers choose their seat and judge the length of the crossing` |
| `- P4.2 \| support \| The reasoning is the same as for the first hypothesis.` | `- P4.2 \| manuscript: Section 2, fifth paragraph; analogy: the reasoning for this hypothesis, written out, and a study of the fare` |

#### Scenario: The author keeps a marked step

- **WHEN** the source line of `P3.2` holds a mark and the author says that the step stays as it is
- **THEN** an entry of `DECISIONS.md` records those words and names `P3.2` under `Read as:`, the mark stays in the source line, and the mark is no longer listed as open

---
### Requirement: A manuscript written from a flow marks the text of each position

The format document SHALL state how the text of a manuscript written from a flow is linked to the positions of the flow, and these rules SHALL hold:

- A LaTeX manuscript is one whose files have names that end in `.tex`. In it a marker is a comment line of one of two forms, alone on its line, with spaces allowed before the `%`: `% flow: <position id>`, or `% flow: <position id>, <position id>` with as many ids as needed, for positions set together; and `% flow: end`, which carries no position. A comment line that is of neither form is a marker problem when, after its `%` signs and any white space, it begins with the word `flow`, in any letter case, and then has a colon, the full-width `：` included, with or without white space before it, or, after white space, a position id: `%flow:K3.4`, `% Flow: K3.4`, `% flow：K3.4` and `% flow K3.4` are such lines, and `% the flow: a plan` is a plain comment. A marker problem names no position, and it ends the text of the marker before it. A marker stands on a line that TeX reads as source: a line of an environment that prints its lines as they are, such as `verbatim`, or of a `comment` environment holds no marker. Nor does a line that TeX passes over hold a marker or text: a line between `\iffalse` and its `\fi`, or after `\endinput` or `\end{document}`. The text of a marker holds no other marker: a footnote or an added sentence that carries a position of its own inside the text of another position shares one marker with it.
- The text of a marker is the lines after it up to the line before the first of these: the next marker line of either form, the next marker problem, the next line that begins, after spaces, with one of the sectioning commands `\part`, `\chapter`, `\section`, `\subsection`, `\subsubsection`, `\paragraph` or `\appendix`, the whole name of the command, or the end of its file. Blank lines and comment lines are not text.
- Each position of `FLOW.md` whose text has been written is named by exactly one marker, and the markers stand in the order of the positions of `FLOW.md` across the files of the manuscript in the order they are read, those of a file that another includes with `\input` or `\include` at the line of that command. A marker names only positions that `FLOW.md` holds.
- A line of the manuscript that is text and lies in the text of no marker is outside the flow. A skill that compares a manuscript with its flow SHALL list every such run of lines, by file and lines, and SHALL NOT pass over it.
- A manuscript in a format other than LaTeX needs a comment form of its own, which the typesetting does not print and which stands alone on a line, and a rule for where the text of a marker ends. The format document defines only the LaTeX form; until another form is defined, a skill SHALL refuse a manuscript in another format and say why.
- The text of a position SHALL differ from its content only in wording and in two deliberate ways, and these are the only deliberate differences: a locator kept for checking, that is a page, section, equation or line of a cited work that the flow gives for the position and the text does not print; and a typesetting choice, that is positions set as a list, a table, a display or a footnote instead of as running sentences, with only the words that setting needs. A locator is recorded in the flow itself, in the content or the source line of its position; a typesetting choice is recorded in a section note of `SOURCES.md` of the form `> note: typeset: <position ids>: <how they are set>`. A check of agreement SHALL NOT report a deliberate difference as a difference. A placeholder `{PENDING: <what is to be supplied>}` in the text and the topic sentence of a paragraph are no differences either: a position whose text holds a placeholder and otherwise says what the position says SHALL have the result `cannot-tell`, no change of the flow SHALL be proposed because of a placeholder, and a topic sentence, which stands in the text of the first position of its paragraph, adds nothing when it only says together what positions or the point of its idea say.
- The agreement of a manuscript with its flow is judged by `propositions:prop-proofread`, whose report is saved under `readers/` as `v<version>-agreement-<first idea>-<last idea>-<integer>.md`, its integer one more than the largest integer of the agreement reports with that range and that version already in `readers/`, and 1 when there is none.
- A change that `flow:flow-sync` makes to bring the flow into line with its manuscript belongs to the current version and is recorded as a comment the author says to apply at once: `Author's words:` quotes the author's agreement and, for each position changed, the text of its marker as the author left it, after its file and line; a change made after the version's sequential reading gives the entry its lines `Read again in:` like any other change.

#### Scenario: The text of a marker ends at a heading

- **WHEN** a marker `% flow: K3.4` is followed by two lines of text, a blank line and the line `\section{Results}`
- **THEN** the text of `K3.4` is the two lines, and the line `\section{Results}` is outside the flow

##### Example: lines of a manuscript and what they are

| Line | What it is |
| ---- | ---------- |
| `% flow: K3.4` | a marker of `K3.4` |
| `% flow: K4.1, K4.2` | a marker of `K4.1` and `K4.2`, set together |
| `% flow: end` | the end of the text of the marker before it |
| `%flow:K3.4` | a marker problem: neither form |
| `% flow：K3.4`, with a full-width colon | a marker problem: neither form |
| `\section{Results}` | ends the text of the marker before it; outside the flow |
| `\begin{abstract}` before any marker | outside the flow |
| `The second ferry was withdrawn in April.` after `% flow: K3.4` | text of `K3.4` |

#### Scenario: A deliberate difference is not a difference

- **WHEN** the content of `K3.4` gives `Harbour Office (2025), p. 4`, its text cites `Harbour Office (2025)` without the page, and the text otherwise says what `K3.4` says
- **THEN** the agreement check gives `K3.4` the result `deliberate`, not `content`

##### Example: differences and whether they are deliberate

| Difference between the text and the position | Deliberate |
| -------------------------------------------- | ---------- |
| the page of a cited work is not printed | yes, a locator |
| `K4.1`, `K4.2` and `K4.3` are set as a list after `Three crossings ran:` | yes, a typesetting choice |
| the text says `April` where the position says `March` | no |
| the text adds `because the harbour was closed` | no |

#### Scenario: A manuscript in another format is refused

- **WHEN** the manuscript named for a comparison is a Markdown file
- **THEN** the skill compares nothing and says that only the LaTeX form of a marker is defined

##### Example: files of a manuscript and whether they are compared

| File named for the comparison | Compared |
| ----------------------------- | -------- |
| `main.tex` | yes |
| `sections/setting.tex` | yes |
| `paper.md` | no: only the LaTeX form of a marker is defined |
| `paper.docx` | no: only the LaTeX form of a marker is defined |

<!-- @trace
source: idd-190-flow-sync
updated: 2026-12-08
code:
  - plugins/flow/docs/FLOW.md
tests:
  - tests/PropositionsKitTests/FlowSyncTests.swift
-->

---

### Requirement: An abstract is outside the flow, and a content that no role names plainly has one

An abstract SHALL have no section line and no position in `FLOW.md`; it is outside the flow. `flow:flow-draft` SHALL list for the author each claim that only the abstract of the base text makes. The format document SHALL say which of the nine roles is given to an assumption, a step of a method, the body of an environment and a statement about a figure or a table, and SHALL add no role for them.

#### Scenario: A base text with an abstract and a method

- **WHEN** `flow:flow-draft` lays out an article whose abstract makes a claim that no section makes, and whose second section says how the crossings were counted
- **THEN** the flow has no section for the abstract, the claim is listed for the author, and the way of counting is a position with the role `claim`

##### Example: contents and their roles

| Content | Role |
| ------- | ---- |
| "We assume that no ferry runs in a storm.", before any claim that it limits | `claim` |
| "This holds when no ferry runs in a storm.", after the claim | `scope` |
| "Passengers were counted at each departure." | `claim` |
| the body of a proof in an appendix | `support` |
| "Figure 2 shows the winter crossings.", which says nothing about them | none: part of the position that uses the figure |

<!-- @trace
source: idd-178-trial
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
  - plugins/flow/skills/flow-draft/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowCompleteRunTests.swift
-->

---

### Requirement: A finding can be answered by a change made at another place

A finding of severity `HIGH` SHALL count as answered also when the change made in answer to it stands at another place than the one it names, as a position added for it does, when the item of that place names, in its clause of `Read as:`, the report and the position or point of the finding and quotes its question. A range of ideas SHALL run from its first idea to its last in the order of `FLOW.md`, and not by their numbers.

#### Scenario: A position is added for a missing step

- **WHEN** `v3-read-main-1.md` holds a finding `GAP | HIGH` at `K3.4`, and the entry that adds `K3.8` in answer to it says under `Read as:`, for `K3.8`, that it answers `v3-read-main-1.md` at `K3.4` and quotes the question
- **THEN** the finding is answered, although `K3.4` did not change

##### Example: a change at another place

| The clause of `Read as:` for the added `K3.8` | The finding at `K3.4` is answered |
| --------------------------------------------- | --------------------------------- |
| names `v3-read-main-1.md` and `K3.4`, and quotes the question | yes |
| names `v3-read-main-1.md` and quotes no question | no |
| names no report | no |

##### Example: a range in the order of the flow

| Ideas in the order of `FLOW.md` | Range | Ideas of the range |
| ------------------------------- | ----- | ------------------ |
| `K1`, `K2`, `K4`, `K3` | `K1-K3` | `K1`, `K2`, `K4`, `K3` |
| `K1`, `K2`, `K3`, `K4` | `K1-K3` | `K1`, `K2`, `K3` |

<!-- @trace
source: idd-178-trial
updated: 2026-12-25
code:
  - plugins/flow/docs/FLOW.md
  - plugins/flow/skills/flow-revise/SKILL.md
  - plugins/propositions/skills/prop-proofread/SKILL.md
tests:
  - tests/PropositionsKitTests/FlowCompleteRunTests.swift
-->
