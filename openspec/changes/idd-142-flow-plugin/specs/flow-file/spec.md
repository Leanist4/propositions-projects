## Purpose

A flow is the plan of an article written as the sequence of steps a reader takes: ideas in reading order, each with one point and the positions that carry it. This capability defines the flow file and the files kept beside it, so that every skill and agent of the `flow` plugin reads and writes the same format.

## ADDED Requirements

### Requirement: A flow file is made of seven kinds of line

The flow file `FLOW.md` SHALL consist only of lines of these seven kinds, and continuation lines of a position:

| Kind | Form |
| --- | --- |
| title | `# <label of the article>: the flow`, the first line, once |
| version | `> version: <integer>`, once, before the first section line |
| section | `# Section <number>. <title>` or `# Appendix <capital letter>. <title>` |
| idea | `## <idea id> <name>` |
| point | `> point: <one proposition>`, the line immediately after an idea line |
| position | `- <position id> \| <role> \| <content> \|\| <sources>` |
| section note | `> enters with: <text>`, `> hands on: <text>`, `> note: <text>` or `> displays: <text>`, one line each, after a section line |

A position SHALL be written on one line. When its content is continued on further lines, each continuation line SHALL begin with two spaces and the sources SHALL follow ` || ` on the last line of the position. Blank lines are allowed between lines and carry no meaning. A line of any other form SHALL be reported as a format problem by the skill that reads the file.

#### Scenario: A file in the format is read without a problem

- **WHEN** a skill of the plugin reads a flow file whose lines are all of the seven kinds
- **THEN** it reports no format problem

##### Example: lines that are and are not in the format

| Line | In the format | Notes |
| ---- | ------------- | ----- |
| `# A ferry timetable study: the flow` | yes | title |
| `> version: 3` | yes | version |
| `# Section 2. Setting` | yes | section |
| `# Appendix B. Proofs` | yes | section |
| `## K3 Why the timetable changed` | yes | idea |
| `## K3b The winter exception` | yes | idea split off from K3 |
| `> point: The timetable changed because the second ferry was withdrawn.` | yes | point |
| `- K3.4 \| claim \| The second ferry was withdrawn in March. \|\| ledger: 0198f3a2; v3: reworded` | yes | position |
| `> hands on: To Section 3: the withdrawal date.` | yes | section note |
| `## enters with` | no | a section note is one line beginning with `>`, not a heading |
| `- K3.4 \| claim \| The second ferry was withdrawn in March.` | no | a position without ` \|\| ` has no sources field |
| `### K3.4` | no | not one of the seven kinds |

#### Scenario: A line outside the format is named

- **WHEN** a skill reads a flow file that holds the line `## enters with`
- **THEN** it reports that line, with its line number, as a format problem and says that no command checked the file

### Requirement: Ideas and positions carry identifiers that are never reused

An idea id SHALL be one capital letter followed by an integer, optionally followed by one lower-case letter that marks an idea split off from, or inserted after, the idea with the same letter and integer. A position id SHALL be the idea id without its lower-case letter, a period, and an integer. Within one flow, every idea id SHALL be unique and every position id SHALL be unique. A position SHALL keep its id when it is reworded and when it moves to another idea. A new position SHALL take the next integer that has not been used for that letter and integer in the flow file or in the removed file. An id that has left the flow SHALL NOT be given to another position.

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
| `K3.4` | position | yes | under K3 or K3b |
| `K3b.4` | position | no | a position id drops the lower-case letter |
| `K3.4a` | position | no | no letter after the number |

### Requirement: A position has one of nine roles

The role of a position SHALL be one of these nine words and no other: `question`, `context`, `definition`, `claim`, `support`, `example`, `contrast`, `scope`, `transition`. The format document SHALL give, for each role, what the position does and its boundary, as follows.

| Role | What the position does | Boundary |
| --- | --- | --- |
| question | states a question the following positions answer | answerable by a later position of the same or the next idea |
| context | recalls a known fact, a cited result or the state of the literature | carries a citation, or is common knowledge of the field |
| definition | fixes the meaning of a term or symbol | the term is used only after it |
| claim | states a result or a thesis of the article or of a cited source | a claim of a cited source carries the citation |
| support | gives the reason for the preceding claim | follows the claim it supports |
| example | a concrete instance | the reader already has the question or the definition it illustrates |
| contrast | sets one statement against another | both sides are already in front of the reader |
| scope | states where a claim holds | follows the claim it limits |
| transition | hands the reader from one idea to the next | carries no new claim |

#### Scenario: A role outside the list is a format problem

- **WHEN** a position line has the role `remark`
- **THEN** the skill that reads the file reports it as a format problem and names the nine roles

### Requirement: Every idea states one point

Every idea line SHALL be followed immediately by one point line. The point SHALL be one proposition that the positions of the idea support, limit or yield, and SHALL add no claim, number, condition or citation that the positions lack. An idea that has a function and no proposition SHALL write `> point: — (function: road map)` or `> point: — (function: data availability)`; these two functions are the only exceptions.

#### Scenario: An idea without a point is a format problem

- **WHEN** an idea line is followed by a position line
- **THEN** the skill that reads the file reports the idea as having no point

#### Scenario: A function idea uses one of the two forms

- **WHEN** an idea only tells the reader the order of the sections
- **THEN** its point line is `> point: — (function: road map)`

### Requirement: The reader's copy leaves out sources and section notes

The copy of a flow given to a reader SHALL hold the title, section, idea, point and position lines, with each position cut at ` || `, and SHALL NOT hold the version line, the section notes or anything written after ` || `. The format document SHALL give this one command line as the way to make the copy, and no skill or document of the plugin SHALL make it with a program of its own:

`grep -v -E '^> (version|enters with|hands on|note|displays):' "$FLOW" | sed -E 's/ \|\| .*$//' > "$PACKET"`

The copy SHALL be written outside the repository.

#### Scenario: The copy of a small flow

- **WHEN** the command is run on a flow file
- **THEN** the output has no line beginning `> version:`, `> enters with:`, `> hands on:`, `> note:` or `> displays:`, and no line holds ` || `

##### Example: lines before and after

| Line of the flow file | Line of the reader's copy |
| --------------------- | ------------------------- |
| `> version: 3` | (left out) |
| `## K3 Why the timetable changed` | `## K3 Why the timetable changed` |
| `> point: The timetable changed because the second ferry was withdrawn.` | `> point: The timetable changed because the second ferry was withdrawn.` |
| `- K3.4 \| claim \| The second ferry was withdrawn in March. \|\| ledger: 0198f3a2; v3: reworded` | `- K3.4 \| claim \| The second ferry was withdrawn in March.` |
| `> note: The base text states this twice.` | (left out) |

### Requirement: A position that leaves the flow moves to the removed file

A position SHALL NOT be deleted. A position that leaves the flow SHALL be moved, as the same line, into the file `REMOVED.md` beside the flow file, under a line `## removed from <idea id> in version <integer>: <reason in one sentence>`. Every position id that was in the previous version SHALL be in the flow file or in the removed file, in exactly one of them and once.

#### Scenario: A dropped position is kept

- **WHEN** a revision drops position `K3.5` because its content is said by `K2.1`
- **THEN** the line of `K3.5` is in `REMOVED.md` under a heading that names `K3`, the version and the reason, and is not in `FLOW.md`

### Requirement: Decisions, reader reports and approvals are kept beside the flow

The directory of a flow SHALL hold, beside `FLOW.md` and `REMOVED.md`: `DECISIONS.md`, with one dated entry per decision that gives the author's words verbatim, how they were read, what was applied, what was not applied and why, and what is left for the author; a directory `readers/` with one report per reading, named `v<version>-<read or sentences>-<scope>-<integer>.md`; and `APPROVALS.md`, to which one entry per approval is appended and in which no earlier entry is changed. An approval entry SHALL hold the time with its UTC offset, the version, the SHA-256 of `FLOW.md` as it was shown, and the author's statement verbatim.

#### Scenario: An approval entry holds four things

- **WHEN** an approval is recorded
- **THEN** the appended entry gives the time with its offset, the version, the SHA-256 of the flow file and the author's words, and every earlier entry of `APPROVALS.md` is unchanged

##### Example: report file names

| Reading | File name |
| ------- | --------- |
| first blind reading of the main sections of version 3 | `v3-read-main-1.md` |
| second blind reading of Appendix B of version 3 | `v3-read-appendix-B-2.md` |
| sentence check of Section 2 of version 4 | `v4-sentences-section-2-1.md` |

### Requirement: The format is written in one document

The file `plugins/flow/docs/FLOW.md` SHALL state the seven kinds of line, the identifier rules, the nine roles, the two point exceptions, the command line of the reader's copy, the removed file, the decisions file, the report names and the approval entry. The skills and agents of the plugin SHALL name that document for the format and SHALL NOT restate its tables.

#### Scenario: A skill names the format document

- **WHEN** the `SKILL.md` of a skill of the plugin is read
- **THEN** it names `docs/FLOW.md` of the plugin as the format and holds no table of the kinds of line or of the roles
